#!/usr/bin/env bash
# check-server.sh - a read-only health and exposure checker for the
# Secure VPS guide (Tailscale plus Cloudflare Tunnel).
#
# Safety promise:
#   - This script only reads. It writes no files and changes no settings.
#   - It never asks for sudo. Where a check needs admin rights, it says
#     SKIP and tells you the command you can run yourself.
#   - It never prints secrets, tokens, passwords, or private keys.
#   - It makes no network connections of its own.
#
# Exit codes:
#   0  No FAIL and no WARN. SKIP lines may still be present.
#   1  At least one WARN, and no FAIL.
#   2  At least one FAIL.
#
# Test hooks (optional, used by the test suite; defaults are the real
# system paths and normal readers never need these):
#   SECURE_VPS_CHECK_SSHD_CONFIG       path to sshd_config
#   SECURE_VPS_CHECK_SSHD_CONFIG_D     path to sshd_config.d folder
#   SECURE_VPS_CHECK_AUTO_UPGRADES     path to 20auto-upgrades
#   SECURE_VPS_CHECK_REBOOT_FILE       path to reboot-required flag
#   SECURE_VPS_CHECK_DISK_PATH         path whose disk usage is checked

set -u

# Colour only when output is a terminal, so piped or saved output stays
# plain text that is easy to read and share.
if [ -t 1 ]; then
  C_PASS=$(printf '\033[32m')
  C_WARN=$(printf '\033[33m')
  C_FAIL=$(printf '\033[31m')
  C_SKIP=$(printf '\033[36m')
  C_OFF=$(printf '\033[0m')
else
  C_PASS=''
  C_WARN=''
  C_FAIL=''
  C_SKIP=''
  C_OFF=''
fi

PASS_COUNT=0
WARN_COUNT=0
FAIL_COUNT=0
SKIP_COUNT=0

SSHD_CONFIG=${SECURE_VPS_CHECK_SSHD_CONFIG:-/etc/ssh/sshd_config}
SSHD_CONFIG_D=${SECURE_VPS_CHECK_SSHD_CONFIG_D:-/etc/ssh/sshd_config.d}
AUTO_UPGRADES=${SECURE_VPS_CHECK_AUTO_UPGRADES:-/etc/apt/apt.conf.d/20auto-upgrades}
REBOOT_FILE=${SECURE_VPS_CHECK_REBOOT_FILE:-/var/run/reboot-required}
DISK_PATH=${SECURE_VPS_CHECK_DISK_PATH:-/}

section() {
  printf '\n== %s ==\n' "$1"
}

pass() {
  PASS_COUNT=$((PASS_COUNT + 1))
  printf '%sPASS%s  %s\n' "$C_PASS" "$C_OFF" "$1"
}

warn() {
  WARN_COUNT=$((WARN_COUNT + 1))
  printf '%sWARN%s  %s\n' "$C_WARN" "$C_OFF" "$1"
}

fail() {
  FAIL_COUNT=$((FAIL_COUNT + 1))
  printf '%sFAIL%s  %s\n' "$C_FAIL" "$C_OFF" "$1"
}

skip() {
  SKIP_COUNT=$((SKIP_COUNT + 1))
  printf '%sSKIP%s  %s\n' "$C_SKIP" "$C_OFF" "$1"
}

detail() {
  printf '      %s\n' "$1"
}

have() {
  command -v "$1" >/dev/null 2>&1
}

# ---------------------------------------------------------------------
# 1. Listening ports and bind addresses.
# A service bound to 127.0.0.1 can only be reached from inside the
# server. A service bound to 0.0.0.0 or [::] listens on every network
# address, so your firewall is the only thing between it and the
# internet. That is sometimes intended (SSH before you close the public
# doors), so this is a WARN, not a FAIL. See guide chapters 8 and 11.
# ---------------------------------------------------------------------
check_listening_ports() {
  section 'Listening ports'
  if ! have ss; then
    skip 'The ss command is not installed, so listening ports were not checked.'
    return
  fi
  # -t TCP, -u UDP, -l listening only, -n numbers not names.
  # No -p flag: process names need admin rights and are not needed here.
  local out line addr wildcard='' count=0
  out=$(ss -tuln 2>/dev/null || true)
  if [ -z "$out" ]; then
    skip 'The ss command returned nothing, so listening ports were not checked.'
    return
  fi
  while IFS= read -r line; do
    case "$line" in
      Netid*|'') continue ;;
    esac
    # The local address and port is the 5th field in ss -tuln output.
    # shellcheck disable=SC2086
    set -- $line
    [ $# -ge 5 ] || continue
    addr=$5
    count=$((count + 1))
    case "$addr" in
      '0.0.0.0:'*|'[::]:'*|'*:'*)
        wildcard="${wildcard} ${addr}"
        ;;
    esac
  done <<EOF
$out
EOF
  if [ "$count" -eq 0 ]; then
    skip 'No listening sockets were reported, which is unusual on a server.'
  elif [ -n "$wildcard" ]; then
    warn 'Some services listen on every network address, so your firewall must block them from the public internet (guide chapter 11).'
    detail "Listening on all addresses:${wildcard}"
    detail 'Apps behind the tunnel should listen on 127.0.0.1 only (guide chapter 8).'
  else
    pass 'Every listening service is bound to a private or local address only.'
  fi
}

# ---------------------------------------------------------------------
# 2. UFW host firewall.
# "ufw status verbose" normally needs admin rights. Without them this
# check degrades to SKIP with the exact command to run yourself. It
# never runs sudo for you. Active alone is not enough to pass: the
# default incoming policy must be deny, and no rule may open port 22,
# 80, or 443 to everyone. A rule limited to the tailscale0 interface
# is the private corridor from guide chapter 11, not a public door.
# See guide chapter 11.
# ---------------------------------------------------------------------
check_ufw() {
  section 'Host firewall (UFW)'
  if ! have ufw; then
    skip 'UFW is not installed, so the host firewall was not checked (guide chapter 11).'
    return
  fi
  local out
  out=$(ufw status verbose 2>&1 || true)
  case "$out" in
    *'Status: inactive'*)
      warn 'UFW is installed but inactive, so only your provider firewall may be blocking public traffic (guide chapter 11).'
      return
      ;;
    *'Status: active'*)
      ;;
    *)
      skip 'UFW status needs admin rights, so run "sudo ufw status verbose" yourself to check it (guide chapter 11).'
      return
      ;;
  esac

  local problems=0 line port
  case "$out" in
    *'Default: deny (incoming)'*)
      ;;
    *'Default: allow (incoming)'*)
      warn 'UFW is active but its default incoming policy is allow, so any port without its own deny rule is open to everyone (guide chapter 11).'
      problems=$((problems + 1))
      ;;
    *)
      warn 'UFW is active but this checker could not confirm the default incoming policy is deny, so run "sudo ufw status verbose" yourself and look for "Default: deny (incoming)" (guide chapter 11).'
      problems=$((problems + 1))
      ;;
  esac

  while IFS= read -r line; do
    case "$line" in
      *' on tailscale0 '*) continue ;;
    esac
    case "$line" in
      *' ALLOW '*|*' ALLOW IN '*|*' LIMIT '*|*' LIMIT IN '*) ;;
      *) continue ;;
    esac
    case "$line" in
      *Anywhere*|*'0.0.0.0/0'*|*'::/0'*) ;;
      *) continue ;;
    esac
    port=''
    case "$line" in
      '22'|'22/'*|'22 '*|OpenSSH' '*|OpenSSH' ('*) port=22 ;;
      '443'|'443/'*|'443 '*|'WWW Secure'*|'WWW Full'*) port=443 ;;
      '80'|'80/'*|'80 '*|'WWW '*|'WWW ('*) port=80 ;;
    esac
    [ -n "$port" ] || continue
    problems=$((problems + 1))
    if [ "$port" = '22' ]; then
      warn 'UFW allows anyone on the internet to reach port 22, so the public SSH door is still open (guide chapter 11).'
    else
      warn "UFW allows anyone on the internet to reach port ${port}, so a web service there would be public instead of reachable only through the tunnel (guide chapters 9 and 11)."
    fi
  done <<EOF
$out
EOF

  if [ "$problems" -eq 0 ]; then
    pass 'UFW is active, incoming traffic is denied by default, and no rule opens port 22, 80, or 443 to everyone.'
  fi
}

# ---------------------------------------------------------------------
# 3. SSH server settings.
# Sshd uses the first value it finds for most settings. On Ubuntu the
# main config includes the sshd_config.d folder near the top, and the
# files in that folder are read in name order, so an early drop-in
# wins over a later drop-in and over the main file. That is why the
# guide names its file 00-hardening.conf. This checker follows the
# same order: drop-ins in name order first, then the main file, first
# value wins, and values inside Match blocks are skipped because they
# apply only to the matched login, not to everyone.
#
# When "sshd -T" runs without admin rights, its effective settings
# are preferred, because sshd itself worked them out. It often needs
# admin rights to read the host keys, so the checker never runs sudo
# for it and falls back to reading the files. Either way, the fully
# authoritative check is "sudo sshd -T" run by you (guide chapter 5).
# Only the four setting values below are ever printed.
# ---------------------------------------------------------------------
SSHD_T_OUT=''

sshd_file_value() {
  # Print the first global value for setting $1 in file $2.
  # Setting names and values are compared in lower case, because sshd
  # treats them without regard to case. A Match block runs to the end
  # of its file, so everything after a Match line is skipped here.
  local want=${1,,} file=$2 line key value
  [ -r "$file" ] || return 1
  while IFS= read -r line || [ -n "$line" ]; do
    if [[ $line =~ ^[[:space:]]*([^[:space:]=#]+)[[:space:]]*=?[[:space:]]*([^[:space:]]+) ]]; then
      key=${BASH_REMATCH[1],,}
      value=${BASH_REMATCH[2],,}
      [ "$key" = 'match' ] && return 1
      if [ "$key" = "$want" ]; then
        printf '%s' "$value"
        return 0
      fi
    fi
  done < "$file"
  return 1
}

sshd_value() {
  # Print the effective value for setting $1: from "sshd -T" when it
  # ran, otherwise the first value in drop-in name order, then the
  # main config file.
  local want=${1,,} line key value f
  if [ -n "$SSHD_T_OUT" ]; then
    while IFS= read -r line; do
      if [[ $line =~ ^([^[:space:]]+)[[:space:]]+([^[:space:]]+) ]]; then
        key=${BASH_REMATCH[1],,}
        value=${BASH_REMATCH[2],,}
        if [ "$key" = "$want" ]; then
          printf '%s' "$value"
          return 0
        fi
      fi
    done <<EOF
$SSHD_T_OUT
EOF
    return 1
  fi
  for f in "$SSHD_CONFIG_D"/*.conf; do
    [ -r "$f" ] || continue
    if value=$(sshd_file_value "$want" "$f"); then
      printf '%s' "$value"
      return 0
    fi
  done
  sshd_file_value "$want" "$SSHD_CONFIG"
}

check_ssh() {
  section 'SSH login settings'
  if [ ! -r "$SSHD_CONFIG" ]; then
    skip 'No readable SSH server config was found, so SSH settings were not checked (guide chapter 5).'
    return
  fi
  # Prefer the effective settings from sshd itself when it answers
  # read-only. No sudo: if it needs admin rights it fails quietly and
  # the file reading below is used instead.
  SSHD_T_OUT=''
  if have sshd; then
    local t_out
    t_out=$(sshd -T -f "$SSHD_CONFIG" 2>/dev/null) || t_out=''
    case "$t_out" in
      *passwordauthentication*) SSHD_T_OUT=$t_out ;;
    esac
  fi
  if [ -n "$SSHD_T_OUT" ]; then
    detail 'These SSH values come from "sshd -T", the effective settings sshd worked out itself.'
  else
    detail 'These SSH values come from reading the config files in sshd order. The authoritative check is "sudo sshd -T" run by you (guide chapter 5).'
  fi

  local pw kbd root pubkey
  pw=$(sshd_value PasswordAuthentication) || pw=''
  case "$pw" in
    no)
      pass 'SSH password login is switched off, so only key login works.'
      ;;
    yes)
      fail 'SSH password login is switched on, so anyone can try guessing passwords (guide chapter 5).'
      ;;
    '')
      warn 'SSH password login is not set in the config, and the default allows passwords (guide chapter 5).'
      ;;
    *)
      warn "SSH password login is set to \"$pw\", which this checker does not recognise (guide chapter 5)."
      ;;
  esac

  kbd=$(sshd_value KbdInteractiveAuthentication) || kbd=''
  case "$kbd" in
    no)
      pass 'SSH keyboard-interactive login is switched off, so no password-like prompt remains.'
      ;;
    yes)
      fail 'SSH keyboard-interactive login is switched on, which can still offer a password prompt (guide chapter 5).'
      ;;
    '')
      warn 'SSH keyboard-interactive login is not set in the config, and the default can still offer a password prompt (guide chapter 5).'
      ;;
    *)
      warn "SSH keyboard-interactive login is set to \"$kbd\", which this checker does not recognise (guide chapter 5)."
      ;;
  esac

  root=$(sshd_value PermitRootLogin) || root=''
  case "$root" in
    no)
      pass 'Direct SSH login as root is switched off.'
      ;;
    prohibit-password|forced-commands-only)
      warn 'Root can still log in by SSH with a key, and the guide recommends switching root login off fully (guide chapter 5).'
      ;;
    yes)
      fail 'Root can log in by SSH, which gives an attacker the most powerful account to aim at (guide chapter 5).'
      ;;
    '')
      warn 'Root SSH login is not set in the config, so check it against guide chapter 5.'
      ;;
    *)
      warn "Root SSH login is set to \"$root\", which this checker does not recognise (guide chapter 5)."
      ;;
  esac

  pubkey=$(sshd_value PubkeyAuthentication) || pubkey=''
  case "$pubkey" in
    yes|'')
      pass 'SSH key login is switched on, so your private key can still open the door.'
      ;;
    no)
      fail 'SSH key login is switched off, so the key door the guide relies on is closed (guide chapter 5).'
      ;;
    *)
      warn "SSH key login is set to \"$pubkey\", which this checker does not recognise (guide chapter 5)."
      ;;
  esac
  detail 'Confirm with a real test login in a second terminal before you close any doors (guide chapter 5).'
}

# ---------------------------------------------------------------------
# 4. Tailscale.
# "tailscale status" only asks the local daemon how it is doing. This
# checker prints none of the peer list, because device names and
# addresses are your private information.
#
# Honest limit: whether this VPS can start connections to your other
# tailnet devices is decided by the policy in the Tailscale admin
# console. There is no read-only local command that proves it, and
# pinging your laptop from the server would be a network action, not a
# read. So that part is always reported as SKIP with instructions.
# See guide chapters 6 and 7.
# ---------------------------------------------------------------------
check_tailscale() {
  section 'Tailscale private network'
  if ! have tailscale; then
    skip 'Tailscale is not installed, so the private network was not checked (guide chapter 6).'
  else
    local out line connected=''
    out=$(tailscale status 2>&1 || true)
    # A connected server lists itself with a Tailscale address, which
    # starts with 100. in the 100.64 to 100.127 range, or fd7a: for
    # the IPv6 form. Anything else is not proof of a connection: an
    # error from a dead daemon must never read as connected.
    while IFS= read -r line; do
      if [[ $line =~ ^100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\. ]] \
        || [[ $line =~ ^fd7a: ]]; then
        connected='yes'
      fi
    done <<EOF
$out
EOF
    case "$out" in
      *'Logged out'*|*'logged out'*|*NeedsLogin*|*NeedsMachineAuth*)
        fail 'Tailscale is installed but logged out, so your private corridor is closed (guide chapter 6).'
        ;;
      *'stopped'*|*'Stopped'*)
        fail 'Tailscale is installed but stopped, so your private corridor is closed (guide chapter 6).'
        ;;
      '')
        skip 'Tailscale gave no answer, so its state could not be checked (guide chapter 6).'
        ;;
      *)
        if [ "$connected" = 'yes' ]; then
          pass 'Tailscale reports that this server is connected to your private network.'
        else
          warn 'Tailscale answered in a way this checker does not recognise, so it cannot confirm the private corridor is connected. Run "tailscale status" yourself and read what it says (guide chapter 6).'
        fi
        ;;
    esac
  fi
  skip 'Whether this server can start connections to your other devices cannot be proven read-only here, so check the policy in the Tailscale admin console (guide chapter 7).'
}

# ---------------------------------------------------------------------
# 5. Cloudflare Tunnel connector.
# Only the service state is read. The tunnel token and config are never
# opened or printed. See guide chapter 9.
# ---------------------------------------------------------------------
check_cloudflared() {
  section 'Cloudflare Tunnel'
  if ! have systemctl; then
    skip 'systemctl is not available, so the tunnel service was not checked (guide chapter 9).'
    return
  fi
  local active enabled
  # is-active exits non-zero when a service is inactive, and the word
  # it prints is the answer, so keep the output either way.
  active=$(systemctl is-active cloudflared 2>/dev/null || true)
  enabled=$(systemctl is-enabled cloudflared 2>/dev/null || true)
  case "$active" in
    active)
      pass 'The cloudflared tunnel service is running.'
      ;;
    inactive|failed)
      if have cloudflared; then
        fail 'cloudflared is installed but its service is not running, so tunnelled apps are unreachable (guide chapter 9).'
      else
        skip 'No cloudflared service was found, which is fine if you do not use the tunnel yet (guide chapter 9).'
      fi
      ;;
    *)
      skip 'The cloudflared service state could not be read, which is fine if you do not use the tunnel yet (guide chapter 9).'
      ;;
  esac
  if [ "$active" = 'active' ] && [ "$enabled" != 'enabled' ]; then
    warn 'cloudflared is running now but may not start again after a reboot (guide chapter 9).'
  fi
}

# ---------------------------------------------------------------------
# 6. Automatic security updates.
# Reads the apt periodic settings file only. See guide chapter 5.
# ---------------------------------------------------------------------
check_auto_updates() {
  section 'Automatic security updates'
  if [ ! -r "$AUTO_UPGRADES" ]; then
    warn 'No automatic update settings file was found, so security updates may wait for you (guide chapter 5).'
    return
  fi
  local line found=''
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      *'Unattended-Upgrade'*'"1"'*)
        found='yes'
        ;;
    esac
  done < "$AUTO_UPGRADES"
  if [ "$found" = 'yes' ]; then
    pass 'Automatic security updates are switched on.'
  else
    warn 'Automatic security updates do not look switched on in the settings file (guide chapter 5).'
  fi
}

# ---------------------------------------------------------------------
# 7. Pending reboot.
# Ubuntu leaves a flag file when an update needs a restart to finish.
# The checker only tests whether the file exists. See guide chapter 13.
# ---------------------------------------------------------------------
check_reboot() {
  section 'Pending reboot'
  if [ -e "$REBOOT_FILE" ]; then
    warn 'An update is waiting for a reboot to finish, so plan a restart window (guide chapter 13).'
  else
    pass 'No reboot is waiting to finish an update.'
  fi
}

# ---------------------------------------------------------------------
# 8. Disk space.
# A full disk stops apps, databases, and updates. Thresholds: 80
# percent used is a warning, 90 percent is a failure. See chapter 13.
# ---------------------------------------------------------------------
check_disk() {
  section 'Disk space'
  if ! have df || ! have awk; then
    skip 'The df command is not available, so disk space was not checked (guide chapter 13).'
    return
  fi
  local pct
  pct=$(df -P "$DISK_PATH" 2>/dev/null | awk 'NR==2 {gsub(/%/,"",$5); print $5}') || pct=''
  case "$pct" in
    ''|*[!0-9]*)
      skip 'Disk usage could not be read, so disk space was not checked (guide chapter 13).'
      ;;
    *)
      if [ "$pct" -ge 90 ]; then
        fail "The disk is ${pct} percent full, and apps can stop without warning when it fills (guide chapter 13)."
      elif [ "$pct" -ge 80 ]; then
        warn "The disk is ${pct} percent full, so plan a cleanup soon (guide chapter 13)."
      else
        pass "The disk is ${pct} percent full, which leaves comfortable room."
      fi
      ;;
  esac
}

# ---------------------------------------------------------------------
# 9. Failed systemd services.
# Unit names only are printed. Logs are never read, because logs can
# contain private details. See guide chapter 13.
# ---------------------------------------------------------------------
check_failed_units() {
  section 'Failed services'
  if ! have systemctl || ! have awk; then
    skip 'systemctl is not available, so failed services were not checked (guide chapter 13).'
    return
  fi
  local out count
  out=$(systemctl --failed --no-legend --no-pager 2>/dev/null || true)
  if [ -z "$out" ]; then
    # An empty answer can mean "none failed" or "no systemd here".
    # is-system-running separates the two without changing anything.
    local state
    state=$(systemctl is-system-running 2>/dev/null || true)
    case "$state" in
      running|degraded)
        pass 'No services are in a failed state.'
        ;;
      *)
        skip 'systemd does not appear to be running here, so failed services were not checked (guide chapter 13).'
        ;;
    esac
    return
  fi
  count=$(printf '%s\n' "$out" | awk 'END {print NR}')
  warn "${count} service(s) are in a failed state, so check what they do before ignoring them (guide chapter 13)."
  printf '%s\n' "$out" | awk '{print "      failed: " $1}'
}

# ---------------------------------------------------------------------
# 10. Docker published ports.
# Docker can publish a container port on every address, and that can
# bypass the host firewall. Only container names and port mappings are
# printed, never environment variables or config. Listing containers
# needs Docker group membership or admin rights; without them this
# degrades to SKIP. See guide chapter 8.
# ---------------------------------------------------------------------
check_docker() {
  section 'Docker published ports'
  if ! have docker || ! have grep; then
    skip 'Docker is not installed, so container ports were not checked (guide chapter 8).'
    return
  fi
  local out
  out=$(docker ps --format '{{.Names}} {{.Ports}}' 2>/dev/null) || out='__docker_error__'
  if [ "$out" = '__docker_error__' ]; then
    skip 'Docker is installed but its containers could not be listed without extra rights, so run "docker ps" yourself (guide chapter 8).'
    return
  fi
  if [ -z "$out" ]; then
    pass 'Docker is installed and no containers are running.'
    return
  fi
  local exposed
  exposed=$(printf '%s\n' "$out" | grep -E '0\.0\.0\.0:|\[::\]:' || true)
  if [ -n "$exposed" ]; then
    warn 'Some containers publish ports on every address, which can bypass the host firewall (guide chapter 8).'
    printf '%s\n' "$exposed" | while IFS= read -r line; do
      detail "published: $line"
    done
    detail 'Publish app ports as 127.0.0.1:PORT:PORT so only the tunnel can reach them (guide chapter 8).'
  else
    pass 'Running containers publish no ports on every address.'
  fi
}

main() {
  printf 'Secure VPS checker (read-only)\n'
  printf 'This script only reports. It changes nothing and asks for no password.\n'

  check_listening_ports
  check_ufw
  check_ssh
  check_tailscale
  check_cloudflared
  check_auto_updates
  check_reboot
  check_disk
  check_failed_units
  check_docker

  section 'Summary'
  printf 'PASS %s, WARN %s, FAIL %s, SKIP %s\n' \
    "$PASS_COUNT" "$WARN_COUNT" "$FAIL_COUNT" "$SKIP_COUNT"
  if [ "$FAIL_COUNT" -gt 0 ]; then
    printf 'Result: fix the FAIL lines first, using the guide chapter named in each line.\n'
    return 2
  fi
  if [ "$WARN_COUNT" -gt 0 ]; then
    printf 'Result: nothing is failing, but read the WARN lines when you have a quiet ten minutes.\n'
    return 1
  fi
  printf 'Result: every check that could run has passed.\n'
  return 0
}

main "$@"
