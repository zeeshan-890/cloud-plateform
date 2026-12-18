#!/usr/bin/env bash
# Restore a backup made by scripts/backup.sh.
#
#   scripts/restore.sh <backup-dir> [--yes] [--restore-env] [--with-tenant-volumes] [--with-registry]
#
# What it does (DESTRUCTIVE for the current platform data):
#   1. verifies MANIFEST.sha256 and the pg archive
#   2. refuses to continue if the backup's SECRETS_MASTER_KEY differs from the current .env (stored secrets would be
#      unreadable) unless --restore-env is given, which puts the backup's .env in place (the old one is kept as .env.pre-restore)
#   3. stops every service except postgres, drops + recreates the database, pg_restore
#   4. restores the MinIO volume and Traefik state
#   5. starts the stack again and waits for the gateway to be healthy
# Tenant application containers are not part of a backup: redeploy projects afterwards (add-on volumes are restored only
# with --with-tenant-volumes and only if the backup contains them).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=scripts/lib.sh
source "$ROOT/scripts/lib.sh"

SRC="" YES=0 RESTORE_ENV=0 TENANT=0 REGISTRY=0
while (($#)); do
  case "$1" in
    --yes|-y) YES=1 ;;
    --restore-env) RESTORE_ENV=1 ;;
    --with-tenant-volumes) TENANT=1 ;;
    --with-registry) REGISTRY=1 ;;
    -h|--help) sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) die "unknown option: $1" ;;
    *) SRC="$1" ;;
  esac
  shift
done
[[ -n "$SRC" && -d "$SRC" ]] || die "usage: restore.sh <backup-dir> [--yes] [--restore-env]"
SRC="$(cd "$SRC" && pwd)"
jp_docker_cmd

log "verifying backup integrity"
(cd "$SRC" && sha256sum -c --quiet MANIFEST.sha256) || die "checksum mismatch - backup is damaged"
verify_file() {
  [[ -f "$SRC/$1" && ! -L "$SRC/$1" ]] || die "$1 missing or not a regular file"
  grep -Fxq "$(cd "$SRC" && sha256sum "./$1")" "$SRC/MANIFEST.sha256" || die "$1 is not covered by the backup manifest"
}
verify_file postgres.dump
archives=(minio.tar.gz acme.tar.gz traefik_dynamic.tar.gz)
if ((REGISTRY)); then archives+=(registry.tar.gz); fi
if ((TENANT)); then
  [[ -d "$SRC/tenant-volumes" && ! -L "$SRC/tenant-volumes" ]] || die "tenant-volumes directory missing"
  for f in "$SRC"/tenant-volumes/*.tar.gz; do
    [[ -f "$f" ]] || continue
    v="$(basename "$f" .tar.gz)"
    [[ "$v" =~ ^jp-(addon|db)-[a-zA-Z0-9_.-]+$ ]] || die "invalid tenant volume name: $v"
    users="$("${JP_DOCKER_CMD[@]}" ps -q --filter "volume=$v")"
    [[ -z "$users" ]] || die "stop containers using $v before restoring tenant data"
    archives+=("tenant-volumes/$v.tar.gz")
  done
fi
for archive in "${archives[@]}"; do
  verify_file "$archive"
  tar -tzf "$SRC/$archive" >/dev/null || die "invalid archive: $archive"
done

# --- env / master key check
BK_ENV="$SRC/env.backup"
if [[ -f "$SRC/env.backup.enc" ]]; then
  verify_file env.backup.enc
  [[ -n "${BACKUP_PASSPHRASE:-}" ]] || die "backup env is encrypted: export BACKUP_PASSPHRASE"
  BK_ENV="$(mktemp)"; trap 'rm -f "$BK_ENV"' EXIT
  openssl enc -d -aes-256-cbc -pbkdf2 -pass env:BACKUP_PASSPHRASE -in "$SRC/env.backup.enc" -out "$BK_ENV"
else
  verify_file env.backup
fi
for key in SECRETS_MASTER_KEY AI_ENC_KEY REPO_ENC_KEY IDENTITY_ENC_KEY JWT_SECRET; do
  bk_key="$(env_get "$key" "$BK_ENV" || true)"
  [[ -n "$bk_key" ]] || die "$key missing from backup environment"
  if ((!RESTORE_ENV)) && [[ "$bk_key" != "$(env_get "$key" "$ROOT/.env" || true)" ]]; then
    die "$key differs from the current .env or is missing. Review the backup before using --restore-env."
  fi
done

# Verify the archive before overwriting .env, stopping services or dropping the current database.
jp_compose --env-file "$BK_ENV" run --rm --no-deps -T postgres pg_restore --list <"$SRC/postgres.dump" |
  awk '/ TABLE DATA /{ok=1} END{exit !ok}' || die "invalid postgres.dump or no table data"

if ((YES == 0)); then
  warn "This REPLACES the platform database and MinIO data of this server with the backup from $(basename "$SRC")."
  if ((TENANT)); then warn "Tenant volume contents will also be replaced."; fi
  if ((REGISTRY)); then warn "Registry contents will also be replaced."; fi
  read -r -p "Type 'restore' to continue: " ans
  [[ "$ans" == "restore" ]] || die "aborted"
fi

if ((RESTORE_ENV)); then
  [[ -f "$ROOT/.env" ]] && cp -p "$ROOT/.env" "$ROOT/.env.pre-restore"
  install -m 600 "$BK_ENV" "$ROOT/.env"
  ok ".env restored from backup (previous one: .env.pre-restore)"
fi
PG_USER="$(env_get POSTGRES_USER || echo jp)"; PG_DB="$(env_get POSTGRES_DB || echo jp)"
[[ "$PG_DB" =~ ^[a-zA-Z_][a-zA-Z0-9_-]*$ && "$PG_USER" =~ ^[a-zA-Z_][a-zA-Z0-9_-]*$ ]] || die "unsupported database or owner name"
case "$PG_DB" in postgres|template0|template1) die "cannot restore over a PostgreSQL system database" ;; esac

log "stopping services (keeping postgres)"
running="$(jp_compose ps --services)"
mapfile -t svcs < <(awk 'NF && $1!="postgres" && $1!="init-volumes"' <<<"$running")
if ((${#svcs[@]})); then jp_compose stop "${svcs[@]}" >/dev/null; fi
jp_compose up -d postgres >/dev/null
ready=0
for _ in $(seq 1 30); do
  if jp_compose exec -T postgres pg_isready -U "$PG_USER" >/dev/null 2>&1; then ready=1; break; fi
  sleep 2
done
((ready)) || die "postgres did not become ready"

log "restoring database"
jp_compose exec -T postgres psql -U "$PG_USER" -d postgres -v ON_ERROR_STOP=1 \
  -c "DROP DATABASE IF EXISTS \"$PG_DB\" WITH (FORCE)" -c "CREATE DATABASE \"$PG_DB\" OWNER \"$PG_USER\""
jp_compose exec -T postgres pg_restore -U "$PG_USER" -d "$PG_DB" --no-owner --exit-on-error <"$SRC/postgres.dump"

restore_volume() { # restore_volume <volume> <tarball>
  local labels=()
  if [[ "$1" == jp-addon-* || "$1" == jp-db-* ]]; then
    labels+=(--label jp.managed=true)
  else
    labels+=(--label com.docker.compose.project=jp --label "com.docker.compose.volume=${1#jp_}")
  fi
  "${JP_DOCKER_CMD[@]}" volume create "${labels[@]}" "$1" >/dev/null
  "${JP_DOCKER_CMD[@]}" run --rm -i -v "$1":/data busybox:1.37 \
    sh -c 'find /data -mindepth 1 -delete && tar xzf - -C /data' <"$2"
}
log "restoring MinIO and Traefik state"
restore_volume jp_minio_data "$SRC/minio.tar.gz"
restore_volume jp_traefik_acme "$SRC/acme.tar.gz"
restore_volume jp_traefik_dynamic "$SRC/traefik_dynamic.tar.gz"
if ((REGISTRY)); then restore_volume jp_registry_data "$SRC/registry.tar.gz"; fi
if ((TENANT)) && [[ -d "$SRC/tenant-volumes" ]]; then
  for f in "$SRC"/tenant-volumes/*.tar.gz; do
    [[ -f "$f" ]] || continue
    v="$(basename "$f" .tar.gz)"; log "tenant volume $v"; restore_volume "$v" "$f"
  done
fi

log "starting the stack"
jp_compose up -d >/dev/null
GW="$(env_get GATEWAY_PORT || echo 8000)"; GW="${GW:-8000}"
for _ in $(seq 1 60); do
  if curl -fsS --max-time 3 "http://127.0.0.1:${GW}/healthz" >/dev/null 2>&1; then ok "restore complete, gateway healthy"; exit 0; fi
  sleep 3
done
die "restore finished but the gateway is not healthy: scripts/jp-compose.sh logs --tail=80 gateway"
