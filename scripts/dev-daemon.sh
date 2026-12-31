#!/bin/bash
# Runs the daemon as you, against a copy of the hosts file. Nothing on the Mac is blocked.
#
#   scripts/dev-daemon.sh start|stop
#   AG_TEST_ROOT="$PWD/build/test-root" "build/Attention Guard.app/Contents/MacOS/AttentionGuard"
#
# AG_TEST_SLOW=5 makes the system tools take 5 seconds, to check that the app does not wait for them.
# Needs a debug build: scripts/build-app.sh --debug
set -euo pipefail
cd "$(dirname "$0")/.."
LABEL=app.attentionguard.daemon
ROOT="$PWD/build/test-root"
DAEMON="$PWD/build/Attention Guard.app/Contents/MacOS/attention-guardd"

launchctl bootout "gui/$UID/$LABEL" 2>/dev/null || true
[[ "${1:-}" == "start" ]] || exit 0

mkdir -p "$ROOT"
# Leave out the lines of an installed Attention Guard.
sed '/BEGIN ATTENTION GUARD/,/END ATTENTION GUARD/d' /etc/hosts > "$ROOT/hosts"
cp "$ROOT/hosts" "$ROOT/hosts.before"
echo '["linkedin","x","substack","facebook","youtube"]' > "$ROOT/sites.json"
# A made-up public network, where the sentence works. Write another name into "router" to move.
echo cafe > "$ROOT/router"
echo '{"cafe":false}' > "$ROOT/networks.json"
"$DAEMON" requirement "$PWD/build/Attention Guard.app" > "$ROOT/client-requirement"
cat > "$ROOT/agent.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array><string>$DAEMON</string><string>run</string></array>
  <key>EnvironmentVariables</key><dict><key>AG_TEST_ROOT</key><string>$ROOT</string><key>AG_TEST_SLOW</key><string>${AG_TEST_SLOW:-0}</string></dict>
  <key>MachServices</key><dict><key>$LABEL</key><true/></dict>
  <key>RunAtLoad</key><true/>
  <key>StandardErrorPath</key><string>$ROOT/log</string>
</dict></plist>
PLIST
sleep 0.5
launchctl bootstrap "gui/$UID" "$ROOT/agent.plist"
