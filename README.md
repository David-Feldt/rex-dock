<div align="center">

# Rex Dock

A native macOS companion for Claude Code and Codex sessions in Rex.

[Getting started](#getting-started) · [How it works](#how-it-works) · [Development](#development)

</div>

<p align="center">
  <img src="docs/images/overview.svg" alt="Illustrated overview of Rex Dock: pastel session tiles grouped into Idle and Running beside a small dinosaur" width="100%">
</p>

Rex Dock keeps agent activity visible in a compact glass bar above your Dock. Each terminal pane has a persistent letter and color. A small dinosaur moves its tile when work starts or finishes.

### At a glance

- **Live activity.** Claude Code and Codex status events update the companion, with periodic reconciliation after changes or reconnects.
- **Stable pane identity.** Letters and colors survive restarts. Click a tile to focus its terminal pane.
- **Split-aware.** Each terminal split and tab has its own tile and independent activity.
- **Minimal footprint.** A 28-point bar, subtle pulse animation, overflow controls, and support for Reduce Motion.

## Getting started

### Requirements

- macOS 14 or later.
- Swift 6 or later, available through Xcode or a compatible Swift toolchain.
- [Rex](https://www.superlogical.com/rex/docs) running locally with the `rex` CLI installed.
- Claude Code or Codex reporting program status to Rex.

### Run from source

```sh
git clone https://github.com/David-Feldt/rex-dock.git
cd rex-dock
swift run RexDock
```

The companion appears above the bottom Dock on your primary display. The dinosaur menu-bar icon provides **Show** and **Quit** actions.

To open sessions by clicking their tiles, enable **Remote Control** in Rex. Status monitoring does not require the companion to enable or change that setting.

### Start and stop with Rex

```sh
./scripts/install-rex-watcher.sh
```

This builds and installs a local copy and a per-user macOS LaunchAgent. A small background watcher starts at login, opens the companion when Rex launches, and closes it when Rex quits. If Rex is already open, the companion starts immediately. Closing a Rex window without quitting the app does not stop it.

Manually quitting the companion keeps it closed until you quit and reopen Rex. The watcher never launches or terminates Rex itself. Rerun the installer after pulling updates to refresh the installed copy.

To remove automatic following:

```sh
./scripts/uninstall-rex-watcher.sh
```

The uninstaller stops the managed companion and removes the LaunchAgent. Session preferences are preserved.

## How it works

| Indicator | Meaning |
| --- | --- |
| **Idle** | No supported agent in the pane reports active work. |
| **Running** | At least one Claude or Codex agent in the pane is working. Its tile gently pulses. |
| **!** | A pane needs input or approval. The dinosaur dances to draw attention. |
| **?** | No supported agent status is available. |
| **+N** | Additional panes are available in the overflow list. |

Click a tile to focus its terminal pane; hover to see its name and reported activity. Each section shows up to six tiles before using overflow.

A pane with both working and blocked agents stays in **Running** with a **!** marker. Completed turns return to **Idle**. The companion tracks activity, not whether you have read a result.

Pane letters are derived from saved Rex block IDs: **A–Z**, then **AA**, **AB**, and so on. Removing a pane does not renumber the others.

<details>
<summary>View a screenshot of the running app</summary>

<p align="center">
  <img src="docs/images/companion.png" alt="Actual Rex Dock screenshot with B and C idle, A and D running, and the dinosaur at the right edge" width="428">
</p>

Captured from the native app. Shown at 2× size for readability; the overview above is an illustration.

</details>

## Development

```sh
swift build
swift test
swift run RexDock --check
```

`--check` prints live pane states without opening the UI. Tests cover agent-event decoding, independent split-pane activity, stable labels, and layout bounds.

The app uses SwiftUI inside a transparent AppKit panel. It subscribes to the official local Rex CLI’s program-status events and refreshes its snapshot every two seconds. No third-party Swift packages are required.

See [CONTRIBUTING.md](CONTRIBUTING.md) for the project structure and development workflow.

## Current scope

Rex Dock is an early source-built macOS app. It is not distributed as a signed installer. Automatic launch is opt-in through the watcher installer above.

- Connects to the local Rex server only.
- Uses reported agent status; it does not infer activity from terminal text, CPU usage, or typing.
- Anchors above the reserved bottom Dock edge on the primary display. Side and auto-hidden Docks need further refinement.
- Respects the system’s Reduce Motion setting.

Independent project; not affiliated with or endorsed by Rex, Anthropic, or OpenAI.
