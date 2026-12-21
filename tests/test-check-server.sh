#!/usr/bin/env bash
# Tests for scripts/check-server.sh. Plain bash, no test framework needed.
#
# What these tests prove, in reader language:
#   1. The checker finishes with a sane exit code on this machine.
#   2. It prints every section header and a summary.
#   3. It makes no file changes in the folder it runs from.
#   4. Missing tailscale, cloudflared, docker, and ufw tools degrade
#      to SKIP lines, not crashes.
#   5. Piped output contains no colour codes.
#   6. Output contains no private key material.
#   7. With stub tools that imitate a risky server, the checker
#      reports the expected WARN and FAIL lines and exit code 2.
#   8. With fixture config files, SSH and update settings are judged
#      correctly in both the safe and risky directions.
#   9. SSH drop-ins follow sshd order: first value wins across the
#      drop-in folder in name order, then the main file, Match blocks
#      are skipped, and "sshd -T" output wins over file reading.
#  10. UFW active alone does not pass: a default allow policy and
#      rules opening port 22, 80, or 443 to everyone are warned
#      about, and a clean active firewall passes.
#  11. Tailscale passes only on a recognised connected shape. Output
#      the checker does not recognise is a warning, never a pass.
#  12. The checker source contains no sudo call and no file-writing
#      commands, so the read-only promise holds by construction.
#
# Exit code 0 means every test passed. Exit code 1 means a test failed.

set -u

REPO_DIR=$(cd "$(dirname "$0")/.." && pwd)
CHECKER="$REPO_DIR/scripts/check-server.sh"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

TESTS_RUN=0
TESTS_FAILED=0

ok() {
  TESTS_RUN=$((TESTS_RUN + 1))
  printf 'ok %s - %s\n' "$TESTS_RUN" "$1"
}

not_ok() {
  TESTS_RUN=$((TESTS_RUN + 1))
  TESTS_FAILED=$((TESTS_FAILED + 1))
  printf 'FAIL %s - %s\n' "$TESTS_RUN" "$1"
}

assert_contains() {
  # $1 = haystack, $2 = needle, $3 = test name
  case "$1" in
    *"$2"*) ok "$3" ;;
    *) not_ok "$3 (missing: $2)" ;;
  esac
}

assert_not_contains() {
  case "$1" in
    *"$2"*) not_ok "$3 (unexpected: $2)" ;;
    *) ok "$3" ;;
  esac
}

# ---------------------------------------------------------------------
# Test group 1: real run on this machine, from a watched temp folder.
# ---------------------------------------------------------------------
WORK="$TMP/work"
mkdir -p "$WORK"
printf 'do not touch\n' > "$WORK/keep.txt"
BEFORE=$(cd "$WORK" && find . -type f -exec sha256sum {} + | sort)

OUT=$(cd "$WORK" && HOME="$WORK" bash "$CHECKER" 2>&1)
CODE=$?

AFTER=$(cd "$WORK" && find . -type f -exec sha256sum {} + | sort)

case "$CODE" in
  0|1|2) ok "real run exits with a sane code ($CODE)" ;;
  *) not_ok "real run exits with a sane code (got $CODE)" ;;
esac

for header in 'Listening ports' 'Host firewall (UFW)' 'SSH login settings' \
  'Tailscale private network' 'Cloudflare Tunnel' \
  'Automatic security updates' 'Pending reboot' 'Disk space' \
  'Failed services' 'Docker published ports' 'Summary'; do
  assert_contains "$OUT" "== $header ==" "section header printed: $header"
done

assert_contains "$OUT" 'Result:' 'summary result line printed'

if [ "$BEFORE" = "$AFTER" ]; then
  ok 'no file changes in the working folder'
else
  not_ok 'no file changes in the working folder'
fi

# Piped output must be plain: no escape character anywhere.
ESC=$(printf '\033')
assert_not_contains "$OUT" "$ESC" 'piped output has no colour codes'

assert_not_contains "$OUT" 'PRIVATE KEY' 'output contains no private key material'
assert_not_contains "$OUT" 'BEGIN' 'output contains no key block markers'

# The honest Tailscale isolation limit must be stated on every run.
assert_contains "$OUT" 'cannot be proven read-only' \
  'tailscale isolation limit is stated honestly'

# ---------------------------------------------------------------------
# Test group 2: almost no tools on PATH.
# The checker is started with an absolute bash path and a PATH that
# contains nothing, so ss, ufw, tailscale, systemctl, docker, df, awk,
# and grep are all missing. It must still finish and summarise.
# ---------------------------------------------------------------------
OUT2=$(PATH=/nonexistent /bin/bash "$CHECKER" 2>&1)
CODE2=$?
case "$CODE2" in
  0|1|2) ok "missing-tools run exits with a sane code ($CODE2)" ;;
  *) not_ok "missing-tools run exits with a sane code (got $CODE2)" ;;
esac
assert_contains "$OUT2" 'SKIP' 'missing tools degrade to SKIP lines'
assert_contains "$OUT2" '== Summary ==' 'missing-tools run still prints a summary'
assert_contains "$OUT2" 'Tailscale is not installed' \
  'missing tailscale is reported, not crashed on'
assert_contains "$OUT2" 'Docker is not installed' \
  'missing docker is reported, not crashed on'

# ---------------------------------------------------------------------
# Test group 3: stub tools imitate a risky server.
# ss shows a wildcard bind, ufw is inactive, tailscale is logged out,
# cloudflared is installed but failed, docker publishes on 0.0.0.0.
# Fixture configs allow SSH passwords and root login, automatic
# updates are off, and a reboot is pending. Expect FAIL lines and
# exit code 2.
# ---------------------------------------------------------------------
STUB="$TMP/stub"
mkdir -p "$STUB"

cat > "$STUB/ss" <<'EOF'
#!/bin/sh
printf '%s\n' 'Netid State Recv-Q Send-Q Local Address:Port Peer Address:Port'
printf '%s\n' 'tcp LISTEN 0 4096 0.0.0.0:22 0.0.0.0:*'
printf '%s\n' 'tcp LISTEN 0 4096 127.0.0.1:3000 0.0.0.0:*'
EOF

cat > "$STUB/ufw" <<'EOF'
#!/bin/sh
printf '%s\n' 'Status: inactive'
EOF

cat > "$STUB/tailscale" <<'EOF'
#!/bin/sh
printf '%s\n' 'Logged out.'
EOF

cat > "$STUB/cloudflared" <<'EOF'
#!/bin/sh
printf '%s\n' 'cloudflared stub'
EOF

cat > "$STUB/systemctl" <<'EOF'
#!/bin/sh
case "$1" in
  is-active) printf '%s\n' 'failed'; exit 3 ;;
  is-enabled) printf '%s\n' 'enabled' ;;
  is-system-running) printf '%s\n' 'degraded' ;;
  --failed) printf '%s\n' 'cloudflared.service loaded failed failed Tunnel' ;;
  *) printf '%s\n' 'unknown' ;;
esac
EOF

cat > "$STUB/docker" <<'EOF'
#!/bin/sh
printf '%s\n' 'myapp 0.0.0.0:3000->3000/tcp'
EOF

chmod +x "$STUB/ss" "$STUB/ufw" "$STUB/tailscale" "$STUB/cloudflared" \
  "$STUB/systemctl" "$STUB/docker"

mkdir -p "$TMP/sshd_config_d_empty"
printf '%s\n' 'PasswordAuthentication yes' 'PermitRootLogin yes' \
  > "$TMP/sshd_config_risky"
printf '%s\n' 'APT::Periodic::Unattended-Upgrade "0";' \
  > "$TMP/auto_upgrades_off"
printf 'reboot please\n' > "$TMP/reboot-required"

OUT3=$(PATH="$STUB:/usr/bin:/bin" \
  SECURE_VPS_CHECK_SSHD_CONFIG="$TMP/sshd_config_risky" \
  SECURE_VPS_CHECK_SSHD_CONFIG_D="$TMP/sshd_config_d_empty" \
  SECURE_VPS_CHECK_AUTO_UPGRADES="$TMP/auto_upgrades_off" \
  SECURE_VPS_CHECK_REBOOT_FILE="$TMP/reboot-required" \
  bash "$CHECKER" 2>&1)
CODE3=$?

if [ "$CODE3" -eq 2 ]; then
  ok 'risky server run exits with code 2'
else
  not_ok "risky server run exits with code 2 (got $CODE3)"
fi
assert_contains "$OUT3" 'WARN  Some services listen on every network address' \
  'wildcard bind is warned about'
assert_contains "$OUT3" 'WARN  UFW is installed but inactive' \
  'inactive ufw is warned about'
assert_contains "$OUT3" 'FAIL  SSH password login is switched on' \
  'ssh password login fails'
assert_contains "$OUT3" 'FAIL  Root can log in by SSH' \
  'root ssh login fails'
assert_contains "$OUT3" 'FAIL  Tailscale is installed but logged out' \
  'logged out tailscale fails'
assert_contains "$OUT3" 'FAIL  cloudflared is installed but its service is not running' \
  'dead tunnel service fails'
assert_contains "$OUT3" 'WARN  Automatic security updates do not look switched on' \
  'updates off is warned about'
assert_contains "$OUT3" 'WARN  An update is waiting for a reboot' \
  'pending reboot is warned about'
assert_contains "$OUT3" 'WARN  Some containers publish ports on every address' \
  'docker wildcard publish is warned about'
assert_contains "$OUT3" 'service(s) are in a failed state' \
  'failed services are warned about'

# ---------------------------------------------------------------------
# Test group 4: fixture configs imitate the guide end state.
# SSH passwords off, root login off, automatic updates on, no reboot
# pending. Those four checks must PASS.
# ---------------------------------------------------------------------
printf '%s\n' 'PubkeyAuthentication yes' 'PasswordAuthentication no' \
  'KbdInteractiveAuthentication no' 'PermitRootLogin no' \
  > "$TMP/sshd_config_safe"
printf '%s\n' 'APT::Periodic::Unattended-Upgrade "1";' \
  > "$TMP/auto_upgrades_on"

OUT4=$(PATH="$STUB:/usr/bin:/bin" \
  SECURE_VPS_CHECK_SSHD_CONFIG="$TMP/sshd_config_safe" \
  SECURE_VPS_CHECK_SSHD_CONFIG_D="$TMP/sshd_config_d_empty" \
  SECURE_VPS_CHECK_AUTO_UPGRADES="$TMP/auto_upgrades_on" \
  SECURE_VPS_CHECK_REBOOT_FILE="$TMP/no-such-reboot-file" \
  bash "$CHECKER" 2>&1)

assert_contains "$OUT4" 'PASS  SSH password login is switched off' \
  'ssh password login off passes'
assert_contains "$OUT4" 'PASS  Direct SSH login as root is switched off' \
  'root ssh login off passes'
assert_contains "$OUT4" 'PASS  SSH keyboard-interactive login is switched off' \
  'keyboard-interactive login off passes'
assert_contains "$OUT4" 'PASS  SSH key login is switched on' \
  'key login on passes'
assert_contains "$OUT4" 'PASS  Automatic security updates are switched on' \
  'automatic updates on passes'
assert_contains "$OUT4" 'PASS  No reboot is waiting' \
  'no pending reboot passes'

# ---------------------------------------------------------------------
# Test group 5: SSH drop-ins in the shape guide chapter 5 builds.
# The main file includes the drop-in folder and even allows passwords
# itself. The guide file 00-hardening.conf comes first in name order,
# so its values win over a later 50 file and over the main file,
# because sshd uses the first value it finds. The reverse order must
# fail, which is the trap the old 99 name fell into.
# ---------------------------------------------------------------------
GUIDE_D="$TMP/guide_sshd_config_d"
mkdir -p "$GUIDE_D"
printf '%s\n' 'Include /etc/ssh/sshd_config.d/*.conf' \
  'PasswordAuthentication yes' 'PermitRootLogin yes' \
  > "$TMP/sshd_config_guide"
printf '%s\n' 'PubkeyAuthentication yes' 'PasswordAuthentication no' \
  'KbdInteractiveAuthentication no' 'PermitRootLogin no' \
  > "$GUIDE_D/00-hardening.conf"
printf '%s\n' 'PasswordAuthentication yes' \
  'KbdInteractiveAuthentication yes' 'PermitRootLogin yes' \
  'PubkeyAuthentication no' \
  > "$GUIDE_D/50-cloud-init.conf"

OUT5=$(PATH="$STUB:/usr/bin:/bin" \
  SECURE_VPS_CHECK_SSHD_CONFIG="$TMP/sshd_config_guide" \
  SECURE_VPS_CHECK_SSHD_CONFIG_D="$GUIDE_D" \
  SECURE_VPS_CHECK_AUTO_UPGRADES="$TMP/auto_upgrades_on" \
  SECURE_VPS_CHECK_REBOOT_FILE="$TMP/no-such-reboot-file" \
  bash "$CHECKER" 2>&1)

assert_contains "$OUT5" 'PASS  SSH password login is switched off' \
  'guide drop-in shape: early hardening file wins for passwords'
assert_contains "$OUT5" 'PASS  Direct SSH login as root is switched off' \
  'guide drop-in shape: root login read from the drop-in'
assert_contains "$OUT5" 'PASS  SSH keyboard-interactive login is switched off' \
  'guide drop-in shape: keyboard-interactive read from the drop-in'
assert_contains "$OUT5" 'PASS  SSH key login is switched on' \
  'guide drop-in shape: key login read from the drop-in'
assert_contains "$OUT5" 'authoritative check is "sudo sshd -T"' \
  'file reading names the authoritative sshd -T check'

REVERSE_D="$TMP/reverse_sshd_config_d"
mkdir -p "$REVERSE_D"
printf '%s\n' 'Include /etc/ssh/sshd_config.d/*.conf' \
  > "$TMP/sshd_config_reverse"
printf '%s\n' 'PasswordAuthentication yes' \
  'KbdInteractiveAuthentication yes' 'PermitRootLogin yes' \
  > "$REVERSE_D/00-cloud-init.conf"
printf '%s\n' 'PubkeyAuthentication yes' 'PasswordAuthentication no' \
  'KbdInteractiveAuthentication no' 'PermitRootLogin no' \
  > "$REVERSE_D/50-hardening.conf"

OUT5B=$(PATH="$STUB:/usr/bin:/bin" \
  SECURE_VPS_CHECK_SSHD_CONFIG="$TMP/sshd_config_reverse" \
  SECURE_VPS_CHECK_SSHD_CONFIG_D="$REVERSE_D" \
  SECURE_VPS_CHECK_AUTO_UPGRADES="$TMP/auto_upgrades_on" \
  SECURE_VPS_CHECK_REBOOT_FILE="$TMP/no-such-reboot-file" \
  bash "$CHECKER" 2>&1)

assert_contains "$OUT5B" 'FAIL  SSH password login is switched on' \
  'reverse drop-in order: early allow file wins for passwords'
assert_contains "$OUT5B" 'FAIL  Root can log in by SSH' \
  'reverse drop-in order: early allow file wins for root'
assert_contains "$OUT5B" 'FAIL  SSH keyboard-interactive login is switched on' \
  'reverse drop-in order: early allow file wins for keyboard-interactive'

# Values inside a Match block apply only to the matched login, so
# they must not decide the global verdict.
MATCH_D="$TMP/match_sshd_config_d"
mkdir -p "$MATCH_D"
printf '%s\n' 'Match User someone' 'PasswordAuthentication yes' \
  'PermitRootLogin yes' > "$MATCH_D/00-match.conf"

OUT5C=$(PATH="$STUB:/usr/bin:/bin" \
  SECURE_VPS_CHECK_SSHD_CONFIG="$TMP/sshd_config_safe" \
  SECURE_VPS_CHECK_SSHD_CONFIG_D="$MATCH_D" \
  SECURE_VPS_CHECK_AUTO_UPGRADES="$TMP/auto_upgrades_on" \
  SECURE_VPS_CHECK_REBOOT_FILE="$TMP/no-such-reboot-file" \
  bash "$CHECKER" 2>&1)

assert_contains "$OUT5C" 'PASS  SSH password login is switched off' \
  'match block values do not decide the global password verdict'
assert_contains "$OUT5C" 'PASS  Direct SSH login as root is switched off' \
  'match block values do not decide the global root verdict'

# ---------------------------------------------------------------------
# Test group 6: "sshd -T" effective settings win over file reading.
# A stub sshd prints the effective settings. Safe files with an
# unsafe effective answer must fail, and risky files with a safe
# effective answer must pass, because sshd itself worked it out.
# ---------------------------------------------------------------------
STUB_SSHD_BAD="$TMP/stub_sshd_bad"
mkdir -p "$STUB_SSHD_BAD"
cat > "$STUB_SSHD_BAD/sshd" <<'EOF'
#!/bin/sh
printf '%s\n' 'passwordauthentication yes' \
  'kbdinteractiveauthentication no' 'permitrootlogin no' \
  'pubkeyauthentication yes'
EOF
chmod +x "$STUB_SSHD_BAD/sshd"

OUT6=$(PATH="$STUB_SSHD_BAD:$STUB:/usr/bin:/bin" \
  SECURE_VPS_CHECK_SSHD_CONFIG="$TMP/sshd_config_safe" \
  SECURE_VPS_CHECK_SSHD_CONFIG_D="$TMP/sshd_config_d_empty" \
  SECURE_VPS_CHECK_AUTO_UPGRADES="$TMP/auto_upgrades_on" \
  SECURE_VPS_CHECK_REBOOT_FILE="$TMP/no-such-reboot-file" \
  bash "$CHECKER" 2>&1)

assert_contains "$OUT6" 'FAIL  SSH password login is switched on' \
  'sshd -T unsafe answer beats safe files'
assert_contains "$OUT6" 'come from "sshd -T"' \
  'sshd -T source is named in the output'

STUB_SSHD_GOOD="$TMP/stub_sshd_good"
mkdir -p "$STUB_SSHD_GOOD"
cat > "$STUB_SSHD_GOOD/sshd" <<'EOF'
#!/bin/sh
printf '%s\n' 'passwordauthentication no' \
  'kbdinteractiveauthentication no' 'permitrootlogin no' \
  'pubkeyauthentication yes'
EOF
chmod +x "$STUB_SSHD_GOOD/sshd"

OUT6B=$(PATH="$STUB_SSHD_GOOD:$STUB:/usr/bin:/bin" \
  SECURE_VPS_CHECK_SSHD_CONFIG="$TMP/sshd_config_risky" \
  SECURE_VPS_CHECK_SSHD_CONFIG_D="$TMP/sshd_config_d_empty" \
  SECURE_VPS_CHECK_AUTO_UPGRADES="$TMP/auto_upgrades_on" \
  SECURE_VPS_CHECK_REBOOT_FILE="$TMP/no-such-reboot-file" \
  bash "$CHECKER" 2>&1)

assert_contains "$OUT6B" 'PASS  SSH password login is switched off' \
  'sshd -T safe answer beats risky files'
assert_contains "$OUT6B" 'PASS  Direct SSH login as root is switched off' \
  'sshd -T safe answer covers root login too'

# ---------------------------------------------------------------------
# Test group 7: UFW active must still audit policy and rules.
# ---------------------------------------------------------------------
STUB_UFW_RISKY="$TMP/stub_ufw_risky"
mkdir -p "$STUB_UFW_RISKY"
cat > "$STUB_UFW_RISKY/ufw" <<'EOF'
#!/bin/sh
printf '%s\n' 'Status: active' 'Logging: on (low)' \
  'Default: deny (incoming), allow (outgoing), disabled (routed)' '' \
  'To                         Action      From' \
  '--                         ------      ----' \
  '22/tcp                     ALLOW       Anywhere' \
  '80/tcp                     ALLOW       Anywhere' \
  '443/tcp (v6)               ALLOW       Anywhere (v6)' \
  '22/tcp on tailscale0       ALLOW IN    Anywhere'
EOF
chmod +x "$STUB_UFW_RISKY/ufw"

OUT7=$(PATH="$STUB_UFW_RISKY:$STUB:/usr/bin:/bin" \
  SECURE_VPS_CHECK_SSHD_CONFIG="$TMP/sshd_config_safe" \
  SECURE_VPS_CHECK_SSHD_CONFIG_D="$TMP/sshd_config_d_empty" \
  SECURE_VPS_CHECK_AUTO_UPGRADES="$TMP/auto_upgrades_on" \
  SECURE_VPS_CHECK_REBOOT_FILE="$TMP/no-such-reboot-file" \
  bash "$CHECKER" 2>&1)

assert_contains "$OUT7" \
  'WARN  UFW allows anyone on the internet to reach port 22' \
  'ufw public ssh rule is warned about'
assert_contains "$OUT7" \
  'WARN  UFW allows anyone on the internet to reach port 80' \
  'ufw public port 80 rule is warned about'
assert_contains "$OUT7" \
  'WARN  UFW allows anyone on the internet to reach port 443' \
  'ufw public port 443 rule is warned about'
assert_not_contains "$OUT7" 'PASS  UFW is active' \
  'ufw active with public rules does not pass'

STUB_UFW_CLEAN="$TMP/stub_ufw_clean"
mkdir -p "$STUB_UFW_CLEAN"
cat > "$STUB_UFW_CLEAN/ufw" <<'EOF'
#!/bin/sh
printf '%s\n' 'Status: active' 'Logging: on (low)' \
  'Default: deny (incoming), allow (outgoing), disabled (routed)' '' \
  'To                         Action      From' \
  '--                         ------      ----' \
  '22/tcp on tailscale0       ALLOW IN    Anywhere' \
  '22/tcp                     ALLOW IN    203.0.113.10'
EOF
chmod +x "$STUB_UFW_CLEAN/ufw"

OUT7B=$(PATH="$STUB_UFW_CLEAN:$STUB:/usr/bin:/bin" \
  SECURE_VPS_CHECK_SSHD_CONFIG="$TMP/sshd_config_safe" \
  SECURE_VPS_CHECK_SSHD_CONFIG_D="$TMP/sshd_config_d_empty" \
  SECURE_VPS_CHECK_AUTO_UPGRADES="$TMP/auto_upgrades_on" \
  SECURE_VPS_CHECK_REBOOT_FILE="$TMP/no-such-reboot-file" \
  bash "$CHECKER" 2>&1)

assert_contains "$OUT7B" \
  'PASS  UFW is active, incoming traffic is denied by default' \
  'ufw clean active firewall passes, tailscale rule is not public'

STUB_UFW_ALLOW="$TMP/stub_ufw_allow"
mkdir -p "$STUB_UFW_ALLOW"
cat > "$STUB_UFW_ALLOW/ufw" <<'EOF'
#!/bin/sh
printf '%s\n' 'Status: active' \
  'Default: allow (incoming), allow (outgoing), disabled (routed)'
EOF
chmod +x "$STUB_UFW_ALLOW/ufw"

OUT7C=$(PATH="$STUB_UFW_ALLOW:$STUB:/usr/bin:/bin" \
  SECURE_VPS_CHECK_SSHD_CONFIG="$TMP/sshd_config_safe" \
  SECURE_VPS_CHECK_SSHD_CONFIG_D="$TMP/sshd_config_d_empty" \
  SECURE_VPS_CHECK_AUTO_UPGRADES="$TMP/auto_upgrades_on" \
  SECURE_VPS_CHECK_REBOOT_FILE="$TMP/no-such-reboot-file" \
  bash "$CHECKER" 2>&1)

assert_contains "$OUT7C" \
  'WARN  UFW is active but its default incoming policy is allow' \
  'ufw default allow policy is warned about'
assert_not_contains "$OUT7C" 'PASS  UFW is active' \
  'ufw active with default allow does not pass'

# ---------------------------------------------------------------------
# Test group 8: Tailscale passes only on a recognised connected
# shape. Unknown output is a warning, never a pass.
# ---------------------------------------------------------------------
STUB_TS_UNKNOWN="$TMP/stub_ts_unknown"
mkdir -p "$STUB_TS_UNKNOWN"
cat > "$STUB_TS_UNKNOWN/tailscale" <<'EOF'
#!/bin/sh
printf '%s\n' 'failed to connect to local tailscaled; it does not seem to be running'
EOF
chmod +x "$STUB_TS_UNKNOWN/tailscale"

OUT8=$(PATH="$STUB_TS_UNKNOWN:$STUB:/usr/bin:/bin" \
  SECURE_VPS_CHECK_SSHD_CONFIG="$TMP/sshd_config_safe" \
  SECURE_VPS_CHECK_SSHD_CONFIG_D="$TMP/sshd_config_d_empty" \
  SECURE_VPS_CHECK_AUTO_UPGRADES="$TMP/auto_upgrades_on" \
  SECURE_VPS_CHECK_REBOOT_FILE="$TMP/no-such-reboot-file" \
  bash "$CHECKER" 2>&1)

assert_contains "$OUT8" \
  'WARN  Tailscale answered in a way this checker does not recognise' \
  'unknown tailscale output is warned about'
assert_not_contains "$OUT8" \
  'PASS  Tailscale reports that this server is connected' \
  'unknown tailscale output does not pass as connected'

STUB_TS_OK="$TMP/stub_ts_ok"
mkdir -p "$STUB_TS_OK"
cat > "$STUB_TS_OK/tailscale" <<'EOF'
#!/bin/sh
printf '%s\n' '100.101.102.103  my-server  youruser@  linux  -' \
  '100.104.105.106  laptop     youruser@  macOS  idle'
EOF
chmod +x "$STUB_TS_OK/tailscale"

OUT8B=$(PATH="$STUB_TS_OK:$STUB:/usr/bin:/bin" \
  SECURE_VPS_CHECK_SSHD_CONFIG="$TMP/sshd_config_safe" \
  SECURE_VPS_CHECK_SSHD_CONFIG_D="$TMP/sshd_config_d_empty" \
  SECURE_VPS_CHECK_AUTO_UPGRADES="$TMP/auto_upgrades_on" \
  SECURE_VPS_CHECK_REBOOT_FILE="$TMP/no-such-reboot-file" \
  bash "$CHECKER" 2>&1)

assert_contains "$OUT8B" \
  'PASS  Tailscale reports that this server is connected' \
  'recognised connected tailscale output passes'

# ---------------------------------------------------------------------
# Test group 9: read-only by construction.
# Scan the checker source for commands that could change the system.
# Comment lines are excluded. Redirection to /dev/null is allowed
# because it discards output and writes no file.
# ---------------------------------------------------------------------
CODE_LINES=$(grep -v '^[[:space:]]*#' "$CHECKER")

# Single-word commands are matched in command position only, so the
# word sudo inside a help sentence ("run sudo ufw status yourself")
# does not count as running sudo.
assert_no_command() {
  if printf '%s\n' "$CODE_LINES" \
    | grep -Eq "(^|[;|&]|\$\()[[:space:]]*$1([[:space:]]|\$)"; then
    not_ok "checker source never runs: $1"
  else
    ok "checker source never runs: $1"
  fi
}

for bad in sudo rm mv cp tee chmod chown curl wget apt-get; do
  assert_no_command "$bad"
done

for bad in 'sed -i' 'systemctl start' 'systemctl stop' \
  'systemctl enable' 'systemctl disable' 'systemctl restart' \
  'ufw allow' 'ufw deny' 'ufw enable' 'tailscale up' \
  'tailscale down' 'docker run' 'docker stop' 'apt install'; do
  assert_not_contains "$CODE_LINES" "$bad" "checker source has no: $bad"
done

# No redirection that writes a real file. Allowed forms in the source
# are 2>/dev/null, >/dev/null, 2>&1, and here-documents feeding loops.
WRITE_REDIRECTS=$(printf '%s\n' "$CODE_LINES" \
  | grep -E '>>?[[:space:]]*[^&[:space:]]' \
  | grep -v '/dev/null' || true)
if [ -z "$WRITE_REDIRECTS" ]; then
  ok 'checker source has no file-writing redirection'
else
  not_ok "checker source has no file-writing redirection (found: $WRITE_REDIRECTS)"
fi

# ---------------------------------------------------------------------
printf '\n%s tests run, %s failed\n' "$TESTS_RUN" "$TESTS_FAILED"
if [ "$TESTS_FAILED" -eq 0 ]; then
  printf 'All tests passed.\n'
  exit 0
fi
printf 'Some tests failed. Read the FAIL lines above.\n'
exit 1
