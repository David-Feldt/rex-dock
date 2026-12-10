#!/bin/bash
set -euo pipefail
label="local.rexdock.watch-rex"
agent_path="$HOME/Library/LaunchAgents/$label.plist"
domain="gui/$(id -u)"
if launchctl print "$domain/$label" >/dev/null 2>&1; then
    launchctl bootout "$domain/$label"
fi
if [ -f "$agent_path" ]; then rm "$agent_path"; fi
printf 'Removed automatic Rex following. Preferences and installed binary are preserved.\n'
