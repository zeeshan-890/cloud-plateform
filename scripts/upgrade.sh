#!/usr/bin/env bash
# Upgrade an installed platform in place, with automatic rollback when a service does not become healthy.
#
#   scripts/upgrade.sh [--ref BRANCH_OR_TAG] [--no-pull] [--no-backup] [--prune]
#
#   1. backup (scripts/backup.sh) unless --no-backup
#   2. git pull --ff-only (or checkout --ref)
#   3. tags the currently running images as :previous, builds the new ones
#   4. restarts services one by one in dependency order and waits for each healthcheck
#   5. on any failure: checks out the previous git revision, re-tags :previous as the running image, recreates the
#      services and exits non-zero. Previous images are always kept (until --prune removes dangling layers).
#
# Database migrations run when a service starts and are forward-only: a rollback restores old CODE, not old SCHEMA.
# If a migration changed the schema incompatibly, restore the backup taken in step 1 with scripts/restore.sh.
# Tenant application containers are separate containers and keep running during the upgrade.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=scripts/lib.sh
source "$ROOT/scripts/lib.sh"

REF="" PULL=1 BACKUP=1 PRUNE=0
while (($#)); do
  case "$1" in
    --ref) REF="${2:?}"; shift ;;
    --no-pull) PULL=0 ;;
    --no-backup) BACKUP=0 ;;
    --prune) PRUNE=1 ;;
    -h|--help) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "unknown option: $1" ;;
  esac
  shift
done
cd "$ROOT"
[[ -f .env ]] || die ".env not found"
jp_docker_cmd

# order: infra -> data plane -> control plane -> edge. Anything not listed is appended afterwards.
ORDER=(init-volumes docker-socket-proxy postgres redis registry minio prober identity organization project notification secret
       repository build deployment registry-api runtime scheduler domain certificate logging metrics storage database addon
       ai worker gateway dashboard traefik)

PREV_REV="$(git rev-parse HEAD)"
if ((BACKUP)); then
  log "backup before upgrade"
  "$ROOT/scripts/backup.sh" --quiet --keep 5 >/dev/null || die "backup failed; fix it or pass --no-backup"
fi

# Snapshot the actual images before changing revisions. The service name is not
# necessarily the repository name (registry-api), and tags may be commit-specific.
declare -A previous=()
previous_tag="$(env_get JP_IMAGE_TAG || echo local)"
containers="$(jp_compose ps -q)"
[[ -n "$containers" ]] || die "no running stack to upgrade"
while read -r id; do
  image="$("${JP_DOCKER_CMD[@]}" inspect -f '{{.Config.Image}} {{.Image}} {{index .Config.Labels "com.docker.compose.service"}}' "$id")"
  read -r ref digest svc <<<"$image"
  [[ -n "$ref" && -n "$digest" && "$svc" =~ ^[a-z0-9_-]+$ ]] || die "cannot identify running image for $id"
  [[ "$ref" == *@* || "$ref" == sha256:* ]] && continue
  if [[ -n "${previous[$ref]:-}" && "${previous[$ref]}" != "$digest" ]]; then
    die "running containers disagree about the digest of $ref"
  fi
  previous[$ref]="$digest"
  "${JP_DOCKER_CMD[@]}" tag "$digest" "jp-rollback/$svc:previous"
done <<<"$containers"

rollback() {
  err "upgrade failed - rolling back to $PREV_REV"
  git checkout --quiet "$PREV_REV" 2>/dev/null || warn "could not check out $PREV_REV; restore it manually"
  env_set JP_IMAGE_TAG "$previous_tag" || die "restore JP_IMAGE_TAG in .env before restarting"
  for ref in "${!previous[@]}"; do
    "${JP_DOCKER_CMD[@]}" tag "${previous[$ref]}" "$ref" || warn "cannot restore $ref"
  done
  jp_compose up -d --no-build --pull never --remove-orphans || warn "could not restart the previous stack"
  warn "repo is now at $PREV_REV (detached). Fix the problem, then: git checkout main && scripts/upgrade.sh"
  warn "if the schema was migrated incompatibly, restore the pre-upgrade backup: scripts/restore.sh backups/<latest>"
  exit 1
}

if ((PULL)); then
  log "fetching code"
  git fetch --quiet origin
  if [[ -n "$REF" ]]; then
    git checkout --quiet "$REF"
    if git symbolic-ref -q HEAD >/dev/null; then git pull --ff-only --quiet || rollback; fi
  else
    git pull --ff-only --quiet || die "git pull failed; use --ref for a detached checkout"
  fi
fi
NEW_REV="$(git rev-parse HEAD)"
if [[ "$NEW_REV" == "$PREV_REV" ]]; then warn "no new commits; rebuilding anyway"; fi
all_services="$(jp_compose config --services)" || rollback
[[ -n "$all_services" ]] || rollback
mapfile -t ALL <<<"$all_services"
SERVICES=()
for s in "${ORDER[@]}"; do for a in "${ALL[@]}"; do [[ "$a" == "$s" ]] && SERVICES+=("$s"); done; done
for a in "${ALL[@]}"; do [[ " ${SERVICES[*]} " == *" $a "* ]] || SERVICES+=("$a"); done

log "building new images"
env_set JP_IMAGE_TAG local || rollback
jp_compose build --pull || rollback

for s in "${SERVICES[@]}"; do
  log "restarting $s"
  if [[ "$s" == init-volumes ]]; then
    jp_compose run --rm --no-deps -T "$s" || rollback
    continue
  fi
  jp_compose up -d --no-deps --no-build --wait --wait-timeout 150 "$s" >/dev/null ||
    { err "$s did not become healthy"; jp_compose logs --tail=40 "$s" || true; rollback; }
done

GW="$(env_get GATEWAY_PORT || echo 8000)"; GW="${GW:-8000}"
curl -fsS --max-time 5 "http://127.0.0.1:${GW}/healthz" >/dev/null || { err "gateway /healthz failed"; rollback; }

if ((PRUNE)); then "${JP_DOCKER_CMD[@]}" image prune -f --filter "until=168h" >/dev/null; fi
ok "upgraded $(git rev-parse --short "$PREV_REV") -> $(git rev-parse --short HEAD); previous images kept as jp-rollback/<service>:previous"
