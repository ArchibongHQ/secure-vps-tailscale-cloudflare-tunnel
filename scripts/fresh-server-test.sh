#!/usr/bin/env bash
# Fresh-server test draft for the Secure VPS guide.
#
# Status: UNRUN on a real server. This draft was written and syntax
# checked on a development machine. It has not been run end to end on
# a fresh Ubuntu 24.04 VPS, and no result from a real server is
# claimed anywhere in this file.
#
# What it does: it only reads. It prints PASS, FAIL, WARN, or SKIP
# lines that mirror the guide chapters, then a summary. It does not
# harden the server, install anything, change any setting, open or
# close any port, or ask for a password. It never uses sudo.
#
# Optional steps that would change something are marked OPTIONAL,
# default to off, and stay off unless you set the named variable to
# 1 yourself on a throwaway server. Read each optional block before
# you turn it on.
#
# Safe use: copy this file to a throwaway Ubuntu 24.04 VPS that you
# can delete afterwards, read it once, then run: bash fresh-server-test.sh
# Run it once before the guide setup and once after. The before run
# should show several FAIL and SKIP lines. The after run is the one
# that should be mostly PASS.
#
# Exit codes: 0 means no FAIL lines. 1 means at least one FAIL line.
# WARN and SKIP lines do not change the exit code, but read them.

set -u

PASS_COUNT=0
FAIL_COUNT=0
WARN_COUNT=0
SKIP_COUNT=0

# Optional changing steps. All default off. See the marked blocks
# near the end of this file before setting any of these to 1.
OPTIONAL_WRITE_TMP_MARKER="${OPTIONAL_WRITE_TMP_MARKER:-0}"
OPTIONAL_CURL_LOCAL_APP="${OPTIONAL_CURL_LOCAL_APP:-0}"
LOCAL_APP_URL="${LOCAL_APP_URL:-http://127.0.0.1:3000/}"

pass() { PASS_COUNT=$((PASS_COUNT + 1)); printf 'PASS  %s\n' "$1"; }
fail() { FAIL_COUNT=$((FAIL_COUNT + 1)); printf 'FAIL  %s\n' "$1"; }
warn() { WARN_COUNT=$((WARN_COUNT + 1)); printf 'WARN  %s\n' "$1"; }
skip() { SKIP_COUNT=$((SKIP_COUNT + 1)); printf 'SKIP  %s\n' "$1"; }
section() { printf '\n== %s ==\n' "$1"; }
have() { command -v "$1" >/dev/null 2>&1; }

printf 'Fresh-server test draft (read-only, unrun on a real server)\n'
printf 'This script only reports. It changes nothing and asks for no password.\n'

section 'Chapter 4: the server itself'
if [ -r /etc/os-release ]; then
  OS_LINE=$(grep -E '^PRETTY_NAME=' /etc/os-release | head -n 1)
  case "$OS_LINE" in
    *'Ubuntu 24.04'*) pass "Operating system is Ubuntu 24.04, as the guide assumes." ;;
    *Ubuntu*) warn "Operating system is Ubuntu but not 24.04. Guide steps may differ: $OS_LINE" ;;
    *) fail "Operating system is not Ubuntu. The guide steps may not fit: $OS_LINE" ;;
  esac
else
  skip 'No readable /etc/os-release file, so the operating system was not checked.'
fi
if [ "$(id -u)" -eq 0 ]; then
  warn 'You are running as root. The guide expects a normal user with sudo for daily work (chapter 5).'
else
  pass "You are running as a normal user ($(id -un)), not root."
fi

section 'Chapter 5: first login and hardening'
if [ -r /etc/ssh/sshd_config ]; then
  if grep -Eiq '^[[:space:]]*PasswordAuthentication[[:space:]]+no' /etc/ssh/sshd_config /etc/ssh/sshd_config.d/*.conf 2>/dev/null; then
    pass 'SSH password login is set to no in the config files that could be read.'
  else
    warn 'SSH password login set to no was not found in readable config. Confirm with a real test login before you trust this.'
  fi
  if grep -Eiq '^[[:space:]]*PermitRootLogin[[:space:]]+(no|prohibit-password)' /etc/ssh/sshd_config /etc/ssh/sshd_config.d/*.conf 2>/dev/null; then
    pass 'SSH root login is restricted in the config files that could be read.'
  else
    warn 'Restricted SSH root login was not found in readable config. Confirm by hand (chapter 5).'
  fi
else
  skip 'No readable SSH server config, so SSH settings were not checked. Config files alone are a hint, not proof.'
fi
if [ -e /etc/apt/apt.conf.d/20auto-upgrades ]; then
  pass 'Automatic update settings file exists (chapter 5).'
else
  warn 'No automatic update settings file found, so security updates may wait for you (chapter 5).'
fi
if [ -e /var/run/reboot-required ]; then
  warn 'A reboot is waiting to finish an update. Reboot in a planned window, then test login again.'
else
  pass 'No reboot is waiting to finish an update.'
fi

section 'Chapters 6 and 7: Tailscale corridor'
if have tailscale; then
  TS_OUT=$(tailscale status 2>&1)
  case "$TS_OUT" in
    *'Logged out'*|*'stopped'*|*'NeedsLogin'*)
      fail 'Tailscale is installed but not connected. Finish chapter 6 before closing public doors.' ;;
    '')
      skip 'Tailscale printed nothing, so its state was not judged.' ;;
    *)
      pass 'Tailscale reports a connected state. Policy direction still needs the admin console check in chapter 7.' ;;
  esac
  if have tailscale; then
    TS_IP=$(tailscale ip -4 2>/dev/null | head -n 1)
    case "$TS_IP" in
      100.*) pass "Tailscale address looks like a private tailnet address ($TS_IP)." ;;
      '') skip 'No Tailscale IPv4 address was printed.' ;;
      *) warn "Tailscale address was unexpected: $TS_IP" ;;
    esac
  fi
else
  skip 'Tailscale is not installed yet (chapter 6).'
fi
skip 'Whether this server can start connections to your other devices cannot be proven read-only here. Check the policy tests in the Tailscale admin console (chapter 7).'

section 'Chapter 8: one small app in Docker'
if have docker; then
  pass "Docker command is present ($(docker --version 2>/dev/null | head -n 1))."
  if docker ps >/dev/null 2>&1; then
    PORTS=$(docker ps --format '{{.Names}} {{.Ports}}' 2>/dev/null)
    case "$PORTS" in
      *'0.0.0.0:'*|*':::'*)
        fail 'A container publishes a port on every address. The guide shape binds to 127.0.0.1 only (chapter 8).' ;;
      '')
        skip 'No running containers were listed, so published ports were not judged.' ;;
      *)
        pass 'No container publishes a port on every address in the list that could be read.' ;;
    esac
  else
    skip 'Docker is present but containers could not be listed without more rights. This script does not use sudo, by design.'
  fi
else
  skip 'Docker is not installed yet (chapter 8).'
fi

section 'Chapters 9 and 10: Cloudflare Tunnel and Access'
if have systemctl; then
  if systemctl cat cloudflared >/dev/null 2>&1; then
    CF_STATE=$(systemctl is-active cloudflared 2>/dev/null)
    case "$CF_STATE" in
      active) pass 'The cloudflared service is active (chapter 9). Access policy still needs the browser check in chapter 10.' ;;
      inactive|failed) fail "The cloudflared service exists but is $CF_STATE. The tunnel will not carry traffic (chapter 9)." ;;
      *) skip 'The cloudflared service state could not be judged.' ;;
    esac
  else
    skip 'No cloudflared service exists yet. That is fine before chapter 9.'
  fi
else
  skip 'systemctl is not available, so the tunnel service was not checked.'
fi
skip 'Cloudflare Access cannot be proven from the server. Open the private hostname in a private browser window and confirm it asks you to sign in (chapter 10).'

section 'Chapter 11: public doors'
if have ss; then
  # Local address is the fourth field. The peer column also holds
  # 0.0.0.0:* on a healthy local-only listener, so never match the
  # whole line or every local service looks public.
  LISTEN=$(ss -tlnH 2>/dev/null | awk '{print $4}')
  PUBLIC=$(printf '%s\n' "$LISTEN" | grep -E '^(0\.0\.0\.0|\[::\]|\*):' | grep -vE ':22$' || true)
  if [ -n "$PUBLIC" ]; then
    warn 'Something listens on every address on a port other than 22. Read the list below and match each line to a chapter 11 decision.'
    printf '%s\n' "$PUBLIC"
  else
    pass 'No listening service on every address was found apart from a possible SSH port 22 line, which chapter 11 handles last.'
  fi
else
  skip 'The ss command is not available, so listening ports were not checked.'
fi
if have ufw; then
  UFW_OUT=$(ufw status 2>&1)
  case "$UFW_OUT" in
    *'Status: active'*) pass 'UFW reports active (chapter 11).' ;;
    *'Status: inactive'*) fail 'UFW reports inactive. Public doors are not closed by the host firewall yet (chapter 11).' ;;
    *) skip 'UFW status could not be read without more rights. This script does not use sudo, by design.' ;;
  esac
else
  skip 'UFW is not installed, so the host firewall was not checked (chapter 11).'
fi

section 'Chapter 12: tested backups'
if have restic; then
  pass 'restic is present, so the chapter 12 backup tool exists on this server.'
else
  skip 'restic is not present. That is fine before chapter 12, and a gap after it.'
fi
skip 'A backup is only proven by a restore. Restore one file to a scratch folder by hand and compare it (chapter 12). This script never restores anything.'

section 'Chapter 13: daily care'
DISK_PCT=$(df -P / 2>/dev/null | awk 'NR==2 {gsub(/%/,"",$5); print $5}')
case "$DISK_PCT" in
  ''|*[!0-9]*) skip 'Disk use could not be read.' ;;
  *)
    if [ "$DISK_PCT" -ge 90 ]; then
      fail "The disk is $DISK_PCT percent full. Free space before it fills (chapter 13)."
    elif [ "$DISK_PCT" -ge 80 ]; then
      warn "The disk is $DISK_PCT percent full. Plan cleanup soon (chapter 13)."
    else
      pass "The disk is $DISK_PCT percent full, which leaves comfortable room."
    fi
    ;;
esac
if have systemctl; then
  FAILED_UNITS=$(systemctl --failed --no-legend 2>/dev/null | grep -c . || true)
  case "$FAILED_UNITS" in
    0) pass 'No services are in a failed state.' ;;
    ''|*[!0-9]*) skip 'Failed services could not be counted.' ;;
    *) warn "$FAILED_UNITS service line or lines are in a failed state. Read them with: systemctl --failed" ;;
  esac
else
  skip 'systemctl is not available, so failed services were not checked.'
fi

section 'Chapters 14 to 16: recovery, Coolify, Headscale'
skip 'Lockout recovery (chapter 14) is proven by using the provider console once on a throwaway server, not by this script.'
if have docker && docker ps >/dev/null 2>&1; then
  if docker ps --format '{{.Names}}' 2>/dev/null | grep -qi coolify; then
    warn 'A Coolify container is running. Confirm its dashboard is private only, never public (chapter 15).'
  else
    skip 'No Coolify container was seen. That matches the main guide path (chapter 15 is optional).'
  fi
else
  skip 'Coolify presence was not checked because containers could not be listed (chapter 15 is optional).'
fi
skip 'Headscale (chapter 16) is an appendix path. Nothing here proves it, and the main path does not need it.'

section 'Optional steps (all default off)'
# OPTIONAL: writes one small marker file in /tmp and deletes it.
# It changes nothing outside /tmp. Default off.
if [ "$OPTIONAL_WRITE_TMP_MARKER" = '1' ]; then
  MARKER=$(mktemp /tmp/fresh-server-test-marker.XXXXXX)
  printf 'marker\n' > "$MARKER"
  rm -f "$MARKER"
  pass 'OPTIONAL marker file in /tmp was written and removed.'
else
  skip 'OPTIONAL marker write is off. Set OPTIONAL_WRITE_TMP_MARKER=1 only on a throwaway server.'
fi
# OPTIONAL: sends one HTTP request to your local app address.
# It changes no setting, but the app may log the visit. Default off.
if [ "$OPTIONAL_CURL_LOCAL_APP" = '1' ]; then
  if have curl; then
    if curl -fsS --max-time 5 "$LOCAL_APP_URL" >/dev/null 2>&1; then
      pass "OPTIONAL local app answered at $LOCAL_APP_URL (chapter 8)."
    else
      fail "OPTIONAL local app did not answer at $LOCAL_APP_URL (chapter 8)."
    fi
  else
    skip 'OPTIONAL local app check needs curl, which is not present.'
  fi
else
  skip 'OPTIONAL local app request is off. Set OPTIONAL_CURL_LOCAL_APP=1 only on a throwaway server.'
fi

section 'Summary'
printf 'PASS %s, FAIL %s, WARN %s, SKIP %s\n' "$PASS_COUNT" "$FAIL_COUNT" "$WARN_COUNT" "$SKIP_COUNT"
if [ "$FAIL_COUNT" -gt 0 ]; then
  printf 'Result: at least one FAIL line. Fix those first, in chapter order, and keep a working login open while you do.\n'
  exit 1
fi
printf 'Result: no FAIL lines. Read every WARN and SKIP line, then do the human checks the SKIP lines name.\n'
exit 0
