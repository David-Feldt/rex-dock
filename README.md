# Rex Dock

A tiny Rex-inspired dinosaur carries colored session tiles between two rows above the bottom Dock: Idle and Running. The transparent companion is 28 points tall, with capped row widths.

## Run

```sh
swift run RexDock
```

Requires macOS 14+, Swift, and a running local Rex server. Uses the official local Rex CLI. Does not change Rex settings or contact remote hosts.

## Behavior

- Subscribes to Claude/Codex program-status changes, with a two-second reconciliation poll and reconnect handling.
- One persistent number/color per Rex session. Includes every terminal split and tab in that session.
- Any agent reporting working puts the session in Running. Once none are working, it moves to Idle.
- A blocked pane adds `!` even if another pane is working. The dinosaur dances while input is needed. Missing status is marked `?`, not inferred from CPU or terminal text.
- Completed results are idle immediately. There is no unread/seen tracking or manual acknowledgement.
- Each section shows up to six colored tiles side by side. Click a tile to open its session. A +N button opens the full list when more sessions exist.
- The dinosaur carries tiles on startup and when their section changes. Reduce Motion disables travel/dancing.
- Opening sessions requires Rex Remote Control already enabled. The companion never enables it; it displays any error returned by Rex.
- The menu-bar dinosaur shows/quits the companion.

Rex's inspected APIs expose focus within each session but do not reliably identify the Mac client's currently visible session. That is why the companion uses activity rather than read/unread labels.

## Verification

```sh
swift test
swift run RexDock --check
```

Tests cover agent event decoding, completed/blocked states, mixed split-pane activity, and constant stack width.

Pinned to the primary/menu-bar display above the reserved bottom Dock edge. Cannot be dragged off its anchor. Repositions after display changes, Space changes, wake, and Dock resizing. Auto-hidden or side Docks do not reserve a bottom edge. Not installed at login.
