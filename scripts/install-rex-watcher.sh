#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

label="local.rexdock.watch-rex"
install_dir="$HOME/Library/Application Support/RexDock/bin"
agent_path="$HOME/Library/LaunchAgents/$label.plist"
log_dir="$HOME/Library/Logs/RexDock"
domain="gui/$(id -u)"

swift build -c release
build_dir="$(swift build -c release --show-bin-path)"
mkdir -p "$install_dir" "$log_dir" "$(dirname "$agent_path")"
if launchctl print "$domain/$label" >/dev/null 2>&1; then
    launchctl bootout "$domain/$label"
fi
install -m 755 "$build_dir/RexDock" "$install_dir/RexDock.new"
mv -f "$install_dir/RexDock.new" "$install_dir/RexDock"

/usr/libexec/PlistBuddy -c 'Clear dict' -c 'Add :Label string local.rexdock.watch-rex' \
    -c 'Add :ProgramArguments array' \
    -c "Add :ProgramArguments:0 string $install_dir/RexDock" \
    -c 'Add :ProgramArguments:1 string --watch-rex' \
    -c 'Add :RunAtLoad bool true' \
    -c 'Add :KeepAlive bool true' \
    -c 'Add :ThrottleInterval integer 10' \
    -c 'Add :LimitLoadToSessionType string Aqua' \
    -c "Add :StandardOutPath string $log_dir/watcher.log" \
    -c "Add :StandardErrorPath string $log_dir/watcher.log" \
    "$agent_path"
plutil -lint "$agent_path"
launchctl bootstrap "$domain" "$agent_path"
printf 'Installed Rex Dock watcher. It follows Rex now and after login.\n'
