# Contributing

Rex Dock is a small native macOS app built with SwiftUI and AppKit. Changes should preserve its compact layout, stable session identity, and low-distraction behavior.

## Local setup

Use macOS 14 or later and Swift 6 or later. A local Rex installation is needed for live integration checks, but not for the unit tests.

```sh
swift build
swift test
swift run RexDock
```

To inspect the local connection without opening the companion:

```sh
swift run RexDock --check
```

## Project structure

| File | Responsibility |
| --- | --- |
| `Sources/RexDock/main.swift` | SwiftUI views, dinosaur drawing, AppKit panel, and display anchoring |
| `Sources/RexDock/RexConnection.swift` | Official CLI adapter, activity aggregation, and persistent session labels |
| `Sources/RexDock/RexEvents.swift` | Program-status event subscriptions |
| `Sources/RexDock/DockMovement.swift` | Section layout and movement between activity groups |
| `Tests/RexDockTests/` | Activity and layout tests |
| `previews/` | Standalone animation explorations; not the production UI |

## Before submitting a change

1. Run `swift test` and `git diff --check`.
2. For UI changes, check both activity groups, empty sections, overflow, and Reduce Motion.
3. For connection changes, check session creation/removal, split panes, and server disconnect/reconnect.
4. Include a screenshot for visible changes. Use example session names and avoid including terminal content or other private desktop information.

Use the supported Rex CLI/API with explicit session, block, and client targets. Do not scrape terminal contents or infer agent activity from process resource usage. Do not change Rex permissions or settings automatically.

Keep pull requests focused. Describe the user-visible behavior and how you verified it.
