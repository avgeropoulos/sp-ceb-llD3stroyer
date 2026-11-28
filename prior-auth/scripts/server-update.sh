#!/usr/bin/env bash
# Updates a server that was set up with server-setup.sh to the newest version of the app:
# writes a backup, downloads the latest code, rebuilds and restarts. Your data and settings stay.
#
#   sudo bash scripts/server-update.sh

set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
[ "$(id -u)" -eq 0 ] || {
  echo "This needs administrator rights. Run:  sudo bash $0" >&2
  exit 1
}

if docker compose exec -T app node scripts/backup.js </dev/null >/dev/null 2>&1; then
  echo "Backup written."
else
  echo "Could not write a backup first (is the service running, and is BACKUP_PASSPHRASE set?). Carrying on."
fi

echo "Downloading the latest version..."
# The code belongs to the person who downloaded it, so fetch as them rather than as the administrator.
if [ -n "${SUDO_USER:-}" ] && [ "$SUDO_USER" != root ]; then
  sudo -u "$SUDO_USER" git pull --ff-only --no-tags --quiet
else
  git pull --ff-only --no-tags --quiet
fi

echo "Rebuilding and restarting (a few minutes)..."
# shellcheck disable=SC2086
docker compose up -d ${UPDATE_UP_ARGS:---build} </dev/null >/tmp/prior-auth-update.log 2>&1 || {
  tail -n 25 /tmp/prior-auth-update.log
  echo "The update did not start. The lines above say why." >&2
  exit 1
}
for _ in $(seq 1 45); do
  if docker compose exec -T app node -e "fetch('http://127.0.0.1:3000/healthz').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))" </dev/null >/dev/null 2>&1; then
    echo "Updated and running."
    exit 0
  fi
  sleep 2
done
echo "The app restarted but is not answering yet. Check:  sudo docker compose logs --tail 30 app" >&2
exit 1
