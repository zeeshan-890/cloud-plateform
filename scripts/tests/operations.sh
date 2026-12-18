#!/usr/bin/env bash
# Offline checks of operational failure handling. Do not contact a Docker engine or use the checkout's .env.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
sandbox="$(mktemp -d)"
trap 'rm -rf -- "$sandbox"' EXIT
mkdir "$sandbox/scripts" "$sandbox/bin" "$sandbox/backups"
cp "$root"/scripts/{backup,restore,upgrade,lib,jp-up,size-host}.sh "$sandbox/scripts/"
cp "$root/uninstall.sh" "$sandbox/"
cd "$sandbox"
export PATH="$sandbox/bin:$PATH" JP_DOCKER=docker
unset JP_ROOT JP_DEV JP_E2E BACKUP_PASSPHRASE COMPOSE_PROFILES
export TRACE="$sandbox/trace"
cat >bin/docker <<'EOF'
#!/usr/bin/env bash
echo "${COMPOSE_PROFILES:-} $*" >>"$TRACE"
case "$*" in
  *" ps --status running --services") echo postgres ;;
  *" pg_dump "*) echo dump ;;
  *" pg_restore --list") cat >/dev/null; [[ "${FAIL:-}" != pg ]] || exit 1; echo ' TABLE DATA ' ;;
  "run --rm -v "*) [[ "${FAIL:-}" != volume ]] || exit 1; tar czf - --files-from /dev/null ;;
  *" down "*) exit 1 ;;
  *" ps -q") echo gateway-container ;;
  "inspect -f "*) echo 'ghcr.io/example/platform/gateway:sha-abc1234 sha256:deadcafe gateway' ;;
  *" config --services") printf 'gateway\ninit-volumes\n' ;;
  *" --wait-timeout 150 gateway") exit 1 ;;
esac
EOF
cat >bin/git <<'EOF'
#!/usr/bin/env bash
echo "git $*" >>"$TRACE"
echo abc1234
EOF
chmod +x bin/*
must_fail() {
  if "$@" >output 2>&1; then echo "unexpected success: $*" >&2; exit 1; fi
}
cat >.env <<'EOF'
JP_ENV=production
SECRETS_MASTER_KEY=test
AI_ENC_KEY=test
IDENTITY_ENC_KEY=test
REPO_ENC_KEY=test
JWT_SECRET=test
JP_IMAGE_TAG=sha-abc1234
EOF
mkdir backups/jp-backup-unrelated
must_fail env FAIL=volume bash scripts/backup.sh --dir backups --keep 1
[[ -z "$(find backups -name MANIFEST.sha256)" ]]
for stamp in 20200101T000000Z 20200102T000000Z; do
  mkdir "backups/jp-backup-$stamp"
  touch "backups/jp-backup-$stamp/MANIFEST.sha256" "backups/jp-backup-$stamp/backup.json"
done
bash scripts/backup.sh --dir backups --keep 1 --with-registry >output 2>&1
[[ -d backups/jp-backup-unrelated ]]
[[ ! -e backups/jp-backup-20200101T000000Z && ! -e backups/jp-backup-20200102T000000Z ]]
backup="$(tail -n 1 output)"
[[ -s "$backup/registry.tar.gz" ]]
must_fail env FAIL=pg bash scripts/restore.sh "$backup" --yes
grep -q 'invalid postgres.dump' output
if grep -qE ' (stop|psql) ' "$TRACE"; then exit 1; fi
must_fail bash uninstall.sh --yes --purge-data
[[ -f .env ]]
must_fail bash scripts/upgrade.sh --no-pull --no-backup
grep -q 'run --rm --no-deps -T init-volumes' "$TRACE"
grep -q 'tag sha256:deadcafe ghcr.io/example/platform/gateway:sha-abc1234' "$TRACE"
grep -qx 'JP_IMAGE_TAG=sha-abc1234' .env
must_fail bash scripts/jp-up.sh --dev
grep -q 'refusing to mix dev settings' output
mv .env production.env
bash scripts/jp-up.sh --dev --monitoring --wait >output 2>&1
grep -q '^dev,monitoring compose .* --wait --wait-timeout 300' "$TRACE"
echo 'Operational failure checks passed'
