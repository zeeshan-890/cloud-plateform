#!/usr/bin/env bash
# CloudPerch - uninstaller.
#
#   ./uninstall.sh                 stop + remove platform containers, tenant containers/networks. KEEPS all data volumes and .env
#   ./uninstall.sh --purge-data    also delete volumes (database, MinIO, registry, certificates, tenant add-on data) and .env
#   ./uninstall.sh --remove-images also remove configured platform images and rollback tags
#   ./uninstall.sh -y              no confirmation prompt
#
# Tenant containers/networks are identified by the label jp.managed=true (created by the runtime service) and the
# networks named jp_p_*; they are removed in every mode because they cannot run without the platform.
# Back up first if unsure: scripts/backup.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=scripts/lib.sh
source "$ROOT/scripts/lib.sh"

PURGE=0 IMAGES=0 YES=0
for a in "$@"; do
  case "$a" in
    --purge-data) PURGE=1 ;;
    --remove-images) IMAGES=1 ;;
    -y|--yes) YES=1 ;;
    -h|--help) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "unknown option: $a" ;;
  esac
done

have docker || die "docker not found"
jp_docker_cmd

if ((PURGE && !YES)); then
  warn "--purge-data PERMANENTLY DELETES the database, storage buckets, certificates, add-on data and .env (including SECRETS_MASTER_KEY)."
  read -r -p "Type 'delete everything' to continue: " ans
  [[ "$ans" == "delete everything" ]] || die "aborted"
elif ((!YES)); then
  read -r -p "Stop and remove the platform and all tenant containers? Data volumes are kept. [y/N] " ans
  [[ "$ans" =~ ^[Yy]$ ]] || die "aborted"
fi

log "removing tenant containers (label jp.managed=true)"
if [[ ! -f "$ROOT/.env" ]]; then export JP_DEV=1; fi
jp_compose --profile '*' config --quiet
imgs=()
if ((IMAGES)); then
  prefix="${JP_IMAGE_REGISTRY:-$(env_get JP_IMAGE_REGISTRY || true)}"
  prefix="${prefix:-ghcr.io/zeeshan-890/cloud-plateform}"
  images="$(jp_compose --profile '*' config --images)"
  while read -r image; do
    if [[ "$image" == "$prefix/"* || "$image" == jp-minio:* ]]; then imgs+=("$image"); fi
  done <<<"$images"
  services="$(jp_compose --profile '*' config --services)"
  while read -r svc; do imgs+=("jp-rollback/$svc:previous"); done <<<"$services"
fi
tenant_ids="$("${JP_DOCKER_CMD[@]}" ps -aq --filter label=jp.managed=true)"
if [[ -n "$tenant_ids" ]]; then
  mapfile -t tc <<<"$tenant_ids"
  "${JP_DOCKER_CMD[@]}" rm -f "${tc[@]}" >/dev/null
fi

log "stopping the platform stack"
DOWN=(down --remove-orphans)
if ((PURGE)); then DOWN+=(--volumes); fi
JP_E2E=1 jp_compose --profile '*' "${DOWN[@]}" || die "stack removal failed; preserving .env"

log "removing tenant networks (jp_p_*)"
networks="$("${JP_DOCKER_CMD[@]}" network ls -q --filter label=jp.managed=true)"
for n in $networks; do
  "${JP_DOCKER_CMD[@]}" network rm "$n" >/dev/null 2>&1 || warn "network $n still in use"
done

if ((PURGE)); then
  log "removing tenant volumes"
  volumes="$("${JP_DOCKER_CMD[@]}" volume ls -q --filter label=jp.managed=true)"
  for v in $volumes; do
    "${JP_DOCKER_CMD[@]}" volume rm "$v" >/dev/null || die "failed to remove $v; preserving .env"
  done
  rm -f "$ROOT/.env" "$ROOT/.env.resources" "$ROOT/.env.pre-restore"
  ok "all data and configuration removed"
else
  ok "containers removed; volumes and .env kept. Start again with ./install.sh or scripts/jp-up.sh"
fi

if ((IMAGES)); then
  log "removing platform images"
  for image in "${imgs[@]}"; do
    if "${JP_DOCKER_CMD[@]}" image inspect "$image" >/dev/null 2>&1; then
      "${JP_DOCKER_CMD[@]}" image rm "$image" >/dev/null || warn "could not remove $image"
    fi
  done
fi
echo "Firewall rules, Docker itself and ${ROOT} are left untouched."
