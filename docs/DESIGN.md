# Design brief

## Intent

A miniature Rex-themed dinosaur lives above the bottom Dock. He carries small numbered squares between three groups, making background work visible without sound or intrusive banners.

## Visual behavior

- Idle: resting sessions.
- Running: active work.
- Unseen: finished or failed work that has not been acknowledged, marked with a white dot.
- Needs attention: an additional `!` marker for approval/question/authentication blocks. Never silently classify blocked work as idle.
- Dinosaur: rounded cream/lilac silhouette with purple facial features inspired by the Rex app icon. Feet rest on the Dock’s reserved top edge. Dance with a gentle hop and wiggle while any session is unseen; stop when all are acknowledged.
- Assign a stable color per session, independent of state; demo colors are cyan, orange, pink, and purple.
- On a transition, dinosaur carries the numbered tile toward its destination group. Queue simultaneous transitions in the live implementation.
- Respect Reduce Motion; provide an instant state change instead of travel.
- Keep the UI silent, legible, keyboard accessible, and compact. Use text and symbols in addition to color.

## Session identity and state

Use persistent Rex session IDs as identity; maintain stable display numbers across launches. Session names belong in tooltips and the expanded list. A session may contain several programs, so aggregate their states without losing unseen results: attention first, then active work, then unseen completion, then idle. Preserve an unseen count even while more work starts.

“Unseen” is companion-owned acknowledgement state, not a claim that the user has read a macOS notification. Record each completion/error event with an ID. Clear it only on explicit acknowledgement, or after a successful tile click opens the corresponding Rex session under an agreed viewing rule. Simply opening the companion must not clear every item.

## Native implementation

SwiftUI content inside a transparent, nonactivating AppKit panel. Position above `NSScreen.visibleFrame.minY` for the bottom Dock and update when display configuration changes. Allow manual dragging. Current prototype uses the main display and a fixed compact width; display selection, edge clamping, overflow, auto-hide Dock behavior, and full-screen behavior need validation before release.

## Rex integration plan

1. Discover installed Rex CLI and query its documented API (`rex api describe`), session list, and clients. Do not use inherited `REX_BLOCK` or `rex whoami` to identify this companion's target.
2. Connect through the official CLI/API; use explicit session/block/client IDs for every targeted operation. Do not scrape terminal content or access Rex's private socket protocol.
3. Read current state then subscribe to documented events, including `terminal.program_status_changed`. Reconcile after reconnect; show disconnected/stale status instead of fabricated idle states.
4. Confirm status reporting support per program. Unsupported programs appear as unknown, not guessed to be finished.
5. Open tiles using the verified client `session.select` action. Respect Rex Remote Control being disabled; never enable it automatically. A failed open must not mark the result seen.
6. Persist display numbering and acknowledged event IDs locally. Bound history and reconnect backoff.

Reference: https://www.superlogical.com/rex/docs/build/program-status

## Milestones

- [x] Local Swift package and runnable native demo.
- [x] Dinosaur, numbered tiles, three state groups, and demo transitions.
- [ ] Live Rex adapter with reconnect handling and explicit client selection.
- [ ] Reliable acknowledgement, blocked markers, session overflow, and stable numbering.
- [ ] Verify placement with Dock auto-hide, multiple displays, Spaces, and full-screen apps.
- [ ] Bundle/sign the app; optional user-controlled launch at login.

## Implemented live revision

Replaced the stacked groups with a 28-point transparent single row. Session colors and numbers persist; activity appears as a dash, attention as `!`, unsupported status as `?`, and unseen as a dot. The dinosaur is scaled to about 21 points wide and dances on unseen results.

The production adapter polls the verified local Rex CLI every two seconds with explicit session/block IDs. It reads `program_status` records and their `updated_at` timestamps, preserving unseen completions independently of active work. On errors it dims stale tiles and retries. Session clicks discover the connected Mac client and use `session.select`; failures never acknowledge results. Explicit Mark seen is available in each tile’s context menu. Five ledger tests cover acknowledgement, restart persistence, mixed states, and completion races.

Event streaming, bounded history retention, and comprehensive Dock/multi-display validation remain future work.

## Current design: two activity stacks

Supersedes earlier unseen/acknowledgement proposals. The companion now has only Idle and Running stacks, fixed at 220 × 28 points total. Each stack displays up to three layered session tiles and its total count, with a menu exposing all sessions. Tiles retain their session numbers and colors, and the dinosaur carries them between stacks.

Every split pane is read independently, then aggregated per session: any working agent means Running; otherwise Idle. Blocked agents retain an independent needs-input marker and trigger dancing. Missing reports remain unknown (`?`). No inference of having read a result is made. Current Rex client inspection does not expose a reliable active visible session, so automatic seen tracking was removed. Session selection opens the session, not a particular split.


## Per-terminal tiles

Supersedes session aggregation above. Each terminal block now has its own persistent letter, color, activity, and attention marker. Identity follows the block ID even when it moves between sessions. Pane numbers use a separate preference key from the former session numbers. Event subscriptions remain shared per session. Clicking a tile selects its parent session and focuses the exact terminal block. Overflow counts and tooltips refer to panes.
