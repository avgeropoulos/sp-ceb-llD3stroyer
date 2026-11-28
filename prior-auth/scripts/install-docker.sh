#!/usr/bin/env bash
# Installs Docker Engine and the Compose plugin on Debian or Ubuntu from Docker's own package
# repository (the method in Docker's install guide). Used by server-setup.sh; safe to run again.

set -euo pipefail
[ "$(id -u)" -eq 0 ] || {
  echo "Run this with sudo." >&2
  exit 1
}
if docker compose version >/dev/null 2>&1; then
  echo "Docker is already installed."
  exit 0
fi

. /etc/os-release
case "${ID:-}" in
  debian | ubuntu) ;;
  *)
    echo "This installer knows Debian and Ubuntu, and this server runs ${PRETTY_NAME:-something else}." >&2
    echo "Install Docker Engine with the Compose plugin by hand (docs.docker.com/engine/install), then run setup again." >&2
    exit 1
    ;;
esac

export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq ca-certificates curl >/dev/null
install -m 0755 -d /etc/apt/keyrings
curl -fsSL "https://download.docker.com/linux/$ID/gpg" -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/$ID $VERSION_CODENAME stable" \
  >/etc/apt/sources.list.d/docker.list
apt-get update -qq
apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin >/dev/null
docker compose version
