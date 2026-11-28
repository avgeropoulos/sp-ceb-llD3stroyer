#!/usr/bin/env bash
# Sets up a Linux server (Debian or Ubuntu) to run Prior Auth Desk.
#
# It installs Docker if needed, asks a few questions, writes the settings file (.env), starts the
# service with HTTPS, and creates your first sign-in. It is safe to run again: your settings are
# kept, and each question shows the current answer so you can press Enter to keep it.
#
#   sudo bash scripts/server-setup.sh
#
# To run it without questions, set SETUP_DOMAIN, SETUP_SUPPORT_EMAIL, SETUP_COMPANY and SETUP_EMAIL
# (and optionally SETUP_API_KEY) first. SETUP_PUBLIC_IP and SETUP_REGION override what is detected
# about this server.

set -euo pipefail

APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="$APP_DIR/.env"
LOG=/tmp/prior-auth-setup.log
UP_ARGS="${SETUP_UP_ARGS:---build}" # advanced: arguments for "docker compose up -d"
cd "$APP_DIR"

say() { printf '\n%s\n' "$*"; }
note() { printf '  %s\n' "$*"; }
die() {
  printf '\nStopped: %s\n' "$*" >&2
  exit 1
}

[ "$(id -u)" -eq 0 ] || die "this needs administrator rights. Run:  sudo bash $0"
interactive=0
[ -t 0 ] && interactive=1

# ---------- settings file helpers ----------
get_env() {
  [ -f "$ENV_FILE" ] || return 0
  sed -n "s/^$1=//p" "$ENV_FILE" | tail -n 1
}
# Replaces a setting where it stands, or adds it at the end. The file is readable by the administrator only.
set_env() {
  local key=$1 value=$2 tmp
  value=${value//[$'\r\n']/} # one setting per line, always
  tmp=$(mktemp)
  if [ -f "$ENV_FILE" ] && grep -q "^${key}=" "$ENV_FILE"; then
    KEY="$key" VALUE="$value" awk 'BEGIN { k = ENVIRON["KEY"]; v = ENVIRON["VALUE"] } index($0, k "=") == 1 { print k "=" v; next } { print }' "$ENV_FILE" >"$tmp"
  else
    {
      [ -f "$ENV_FILE" ] && cat "$ENV_FILE"
      printf '%s=%s\n' "$key" "$value"
    } >"$tmp"
  fi
  install -m 600 "$tmp" "$ENV_FILE"
  rm -f "$tmp"
}
# ask "Question" "current answer"  ->  prints the answer (the current one if Enter is pressed)
ask() {
  local question=$1 current=${2:-} answer=""
  if [ "$interactive" -eq 1 ]; then
    read -r -p "$question${current:+ [$current]}: " answer || true
  fi
  printf '%s' "${answer:-$current}"
}
valid_domain() { [[ $1 == localhost || $1 =~ ^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,}$ ]]; }
valid_email() { [[ $1 =~ ^[^[:space:]@]+@[^[:space:]@]+\.[a-zA-Z]{2,}$ ]]; }
# Asks until the answer passes a check. In a run without a keyboard, a bad or missing answer stops the script.
ask_valid() {
  local check=$1 question=$2 answer=$3 variable=$4
  while :; do
    [ -n "$answer" ] || answer=$(ask "$question" "")
    "$check" "$answer" && break
    [ "$interactive" -eq 1 ] || die "set $variable ($question)."
    # To the screen, not into the answer: this function's output is the answer itself.
    note "That does not look right. Please try again." >&2
    answer=""
  done
  printf '%s' "$answer"
}

say "Prior Auth Desk: server setup"

# ---------- 1. Docker ----------
if ! docker compose version >/dev/null 2>&1; then
  say "Installing Docker (a minute or two)..."
  if ! bash "$APP_DIR/scripts/install-docker.sh" >"$LOG" 2>&1; then
    tail -n 15 "$LOG"
    die "Docker could not be installed. The lines above say why; the full log is in $LOG"
  fi
fi
docker info >/dev/null 2>&1 || systemctl start docker >/dev/null 2>&1 || true
docker info >/dev/null 2>&1 || die "Docker is installed but not running. Try:  sudo systemctl start docker"

# ---------- 2. Small servers need swap space to build the app ----------
memory_kb=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
if [ "$memory_kb" -lt 1800000 ] && [ -z "$(swapon --show --noheadings 2>/dev/null)" ] && [ ! -e /swapfile ]; then
  say "This is a small server, so adding 2 GB of swap space..."
  if (fallocate -l 2G /swapfile || dd if=/dev/zero of=/swapfile bs=1M count=2048 status=none) &&
    chmod 600 /swapfile && mkswap /swapfile >/dev/null && swapon /swapfile; then
    echo '/swapfile none swap sw 0 0' >>/etc/fstab
  else
    rm -f /swapfile
    note "Could not add swap space. Carrying on without it."
  fi
fi

# ---------- 3. Where is this server? ----------
# Florida requires clinics' patient information, backups included, to be kept in the continental
# United States, a US territory or Canada. Google and Amazon say which region a server is in.
detect_region() {
  local zone token
  if zone=$(curl -fsS -m 3 -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/zone 2>/dev/null); then
    printf '%s' "${zone##*/}" | sed 's/-[a-z]$//'
    return 0
  fi
  token=$(curl -fsS -m 3 -X PUT -H 'X-aws-ec2-metadata-token-ttl-seconds: 60' http://169.254.169.254/latest/api/token 2>/dev/null) &&
    curl -fsS -m 3 -H "X-aws-ec2-metadata-token: $token" http://169.254.169.254/latest/meta-data/placement/region 2>/dev/null
}
region=${SETUP_REGION:-$(detect_region || true)}
[ -n "$region" ] || region=$(get_env DATA_LOCATION)
[ -n "$region" ] || region=$(ask "Where is this server? Type the region or place your hosting company shows (for example us-central1, or Iowa)" "")
region=$(printf '%s' "$region" | tr -d '\r\n' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')
case "$region" in
  us-* | northamerica-northeast* | ca-central-* | ca-west-*) note "This server is in $region. Good: that is inside the United States or Canada." ;;
  europe-* | asia-* | australia-* | southamerica-* | northamerica-south* | me-* | africa-* | eu-* | ap-* | sa-* | af-* | il-* | mx-* | cn-*)
    say "Warning: this server is in $region, which is outside the United States and Canada."
    note "Florida law requires clinics' patient information to be kept in the continental United States,"
    note "a US territory or Canada. Create the server in a United States region before a Florida clinic uses it."
    if [ "$interactive" -eq 1 ]; then
      read -r -p "Type yes to carry on anyway, or press Enter to stop: " carry_on || true
      [ "${carry_on:-}" = yes ] || die "nothing was changed. Create the server in a United States region and run this again."
    fi
    ;;
esac

# ---------- 4. A few questions ----------
say "A few questions. Press Enter to keep an answer shown in [brackets]."

domain=${SETUP_DOMAIN:-$(ask "Your site address, for example app.yourcompany.com" "$(get_env DOMAIN)")}
domain=$(printf '%s' "$domain" | tr 'A-Z' 'a-z' | sed -e 's#^[a-z]*://##' -e 's#/.*$##' -e 's/[[:space:]]//g')
domain=$(ask_valid valid_domain "Your site address, for example app.yourcompany.com (just the name, no https://)" "$domain" SETUP_DOMAIN)

support=${SETUP_SUPPORT_EMAIL:-$(ask "Email address clinics can write to for help" "$(get_env SUPPORT_EMAIL)")}
support=$(ask_valid valid_email "Email address clinics can write to for help" "$support" SETUP_SUPPORT_EMAIL)

current_key=$(get_env ANTHROPIC_API_KEY)
if [ -n "${SETUP_API_KEY+set}" ]; then
  api_key=$SETUP_API_KEY
elif [ "$interactive" -eq 1 ]; then
  if [ -n "$current_key" ]; then
    question="AI drafting key: already saved. Paste a new one to replace it, or press Enter to keep it"
  else
    question="Anthropic API key for AI-drafted letters (optional: press Enter to skip and use the built-in letter template)"
  fi
  read -r -s -p "$question: " api_key || true
  echo
  api_key=${api_key:-$current_key}
else
  api_key=$current_key
fi
api_key=$(printf '%s' "$api_key" | tr -d '[:space:]')

passphrase=$(get_env BACKUP_PASSPHRASE)
new_passphrase=0
if [ -z "$passphrase" ]; then
  passphrase=$(openssl rand -base64 24 2>/dev/null || head -c 24 /dev/urandom | base64)
  new_passphrase=1
fi

set_env DOMAIN "$domain"
set_env SUPPORT_EMAIL "$support"
set_env BACKUP_PASSPHRASE "$passphrase"
set_env ANTHROPIC_API_KEY "$api_key"
set_env DATA_LOCATION "$region"
# Self-service sign-up stays closed until you open it (after your agreements and email are in place).
[ -n "$(get_env SIGNUP_ENABLED)" ] || set_env SIGNUP_ENABLED 0

# ---------- 5. Does the site address point at this server? ----------
public_ip() {
  local token
  curl -fsS -m 3 -H 'Metadata-Flavor: Google' \
    'http://metadata.google.internal/computeMetadata/v1/instance/network-interfaces/0/access-configs/0/external-ip' 2>/dev/null && return 0
  token=$(curl -fsS -m 3 -X PUT -H 'X-aws-ec2-metadata-token-ttl-seconds: 60' http://169.254.169.254/latest/api/token 2>/dev/null) &&
    curl -fsS -m 3 -H "X-aws-ec2-metadata-token: $token" http://169.254.169.254/latest/meta-data/public-ipv4 2>/dev/null && return 0
  curl -fsS -m 5 https://checkip.amazonaws.com 2>/dev/null | tr -d '[:space:]'
}
address_ok=1
if [ "$domain" != localhost ]; then
  server_ip=${SETUP_PUBLIC_IP:-$(public_ip || true)}
  points_to=$(getent ahostsv4 "$domain" 2>/dev/null | awk '{print $1; exit}' || true)
  if [ -n "$server_ip" ] && [ "$points_to" != "$server_ip" ]; then
    address_ok=0
    say "Heads up: $domain does not point at this server yet."
    note "This server's address is $server_ip; $domain currently points to ${points_to:-nothing}."
    note "At the company where you bought the domain, add an \"A record\" for it with the value $server_ip."
    note "Setup will carry on. The secure connection starts working by itself a few minutes after the record is in place."
  fi
fi

# ---------- 6. Start everything ----------
say "Starting the service. The first time takes a few minutes; dots mean it is still working."
# shellcheck disable=SC2086
docker compose up -d $UP_ARGS </dev/null >"$LOG" 2>&1 &
compose_pid=$!
while kill -0 "$compose_pid" 2>/dev/null; do
  printf '.'
  sleep 5
done
echo
if ! wait "$compose_pid"; then
  tail -n 25 "$LOG"
  die "the service did not start. The lines above say why; the full log is in $LOG"
fi

healthy=0
for _ in $(seq 1 45); do
  if docker compose exec -T app node -e "fetch('http://127.0.0.1:3000/healthz').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))" </dev/null >/dev/null 2>&1; then
    healthy=1
    break
  fi
  sleep 2
done
if [ "$healthy" -ne 1 ]; then
  docker compose logs --tail 20 app </dev/null 2>&1 | tail -n 20
  die "the app started but is not answering. The lines above are its last messages."
fi

# ---------- 7. Your first sign-in ----------
temporary_password=""
owner_email=""
clinics=$(docker compose exec -T app node scripts/add-clinic.js --list </dev/null 2>/dev/null | grep -c . || true)
if [ "${clinics:-0}" -eq 0 ]; then
  say "Now your own sign-in."
  company=${SETUP_COMPANY:-$(ask "Your company name" "")}
  [ -n "$company" ] || company="My Company"
  owner_email=${SETUP_EMAIL:-$(ask "Your own email address (you will sign in with it)" "$support")}
  owner_email=$(ask_valid valid_email "Your own email address (you will sign in with it)" "$owner_email" SETUP_EMAIL)
  owner_email=$(printf '%s' "$owner_email" | tr 'A-Z' 'a-z')
  created=$(docker compose exec -T app node scripts/add-clinic.js "$company" "$owner_email" --active </dev/null 2>&1) || die "could not create your account: $(printf '%s' "$created" | tail -n 1)"
  temporary_password=$(printf '%s\n' "$created" | tr -d '\r' | sed -n 's/^Temporary password (shown once): //p')
  docker compose exec -T app node scripts/add-operator.js "$owner_email" </dev/null >/dev/null 2>&1 || note "Could not mark $owner_email as an operator. Run:  sudo docker compose exec app node scripts/add-operator.js $owner_email"
fi

# ---------- 8. Is it reachable from the internet? ----------
live=0
if [ "$domain" = localhost ]; then
  live=1
elif [ "$address_ok" -eq 1 ]; then
  say "Checking the secure connection (up to two minutes)..."
  for _ in $(seq 1 24); do
    if curl -fsS -m 5 "https://$domain/healthz" >/dev/null 2>&1; then
      live=1
      break
    fi
    sleep 5
  done
fi

line="================================================================"
say "$line"
if [ "$live" -eq 1 ]; then
  note "Your site is live:  https://$domain"
else
  note "The service is running, but https://$domain is not reachable yet."
  if [ "$address_ok" -eq 1 ]; then
    note "Check that the server's firewall allows web traffic (ports 80 and 443), then run this again."
  else
    note "Add the A record described above, wait a few minutes, then run this again."
  fi
fi
note "Sign in at:         https://$domain/app"
if [ -n "$temporary_password" ]; then
  note ""
  note "Your sign-in:       $owner_email"
  note "Temporary password: $temporary_password"
  note "(You choose your own password the first time you sign in.)"
fi
if [ "$new_passphrase" -eq 1 ]; then
  note ""
  note "SAVE THIS NOW in a password manager. Without it, nobody can open your backups:"
  note "Backup passphrase:  $passphrase"
fi
note ""
note "AI drafting:        $([ -n "$api_key" ] && echo "on (the AI is given billing codes and menu choices only)" || echo "off (letters use the built-in template). Run this again to add a key.")"
note "New clinic sign-up: $([ "$(get_env SIGNUP_ENABLED)" = 1 ] && echo "open" || echo "closed. Add clinics yourself for now:")"
[ "$(get_env SIGNUP_ENABLED)" = 1 ] || note "                    sudo docker compose exec app node scripts/add-clinic.js \"Clinic name\" admin@clinic.com"
echo "$line"
say "Next: sign in, choose your password, turn on two-factor sign-in under Account, sign out and back in,"
note "then open Account > Operator console > HIPAA readiness and work down the list."
