<div align="center">

# 🦖 Rex Dock

**A tiny dinosaur for your busy little agents.**

Claude is thinking. Codex is coding. Rex is keeping an eye on both.

<sub>macOS · SwiftUI · Claude Code + Codex · No extra dependencies</sub>

<br><br>

<img src="docs/images/companion.png" alt="Rex Dock's translucent bar with pastel lettered sessions in Idle and Running, and a tiny dinosaur at the right edge" width="642">

<sub>A real screenshot of the companion, enlarged so you can see the details.<br>The app itself is just 28 points tall.</sub>

</div>

## Small feet. Big help.

- **A home for every session.** Pastel blocks keep their letters and colors across restarts.
- **A little delivery service.** The dinosaur carries blocks between **Idle** and **Running** as your agents work.
- **Quiet by design.** Working blocks gently pulse. The dinosaur dances when an agent needs your input. No notification sounds.
- **Split-pane friendly.** Every terminal pane and tab contributes to its parent session’s activity.
- **Right above your Dock.** A translucent grey bar stays on your primary display, with compact spacing and room for overflow.

## Get your dinosaur

You’ll need **macOS 14 or later**, a **Swift 6+ toolchain**, and [Rex](https://www.superlogical.com/rex/docs) running locally with its `rex` CLI installed. Claude Code or Codex must report program status to Rex.

From the project directory:

```sh
swift run RexDock
```

The companion appears above the bottom Dock. Use the **🦖 menu-bar icon** to show it or quit.

> Opening a session from a block requires **Remote Control** to already be enabled in Rex. The companion never changes that setting for you.

## Read the little blocks

| What you see | What it means |
| --- | --- |
| **Idle** | No Claude/Codex pane in that session reports active work. Finished turns return here automatically. |
| **Running** + a gentle pulse | At least one Claude/Codex pane is working. |
| **!** + a dancing dinosaur | An agent needs input, such as an answer or approval. |
| **?** | No supported agent status has been reported. Activity is unknown. |
| **+N** | More than six sessions are in that section. Click to see the full list. |

**Click a letter** to open its Rex session. Hover for its name and reported agent states. Each block represents a whole session, not an individual split.

Letters are saved by Rex session ID: **A–Z, then AA, AB, …**. Deleting a session doesn’t renumber the others. A newly created session gets a new identity, even if its name is reused.

## Watch it wiggle

<img src="docs/images/animation-preview.png" alt="Screenshot of the standalone animation comparison, showing the spinner option and variant selector" width="720">

*Animation comparison preview, separate from the live app.*

[Open the animation comparison](previews/rex-loading-options.html) locally in a browser to compare **Spinner**, **Pulse**, and **Running dinosaur**. The app currently uses **Pulse**. GitHub displays the file as source; download it to try the interactive preview.

## Under the hood

Native SwiftUI content lives in a transparent AppKit panel. The app listens to the official local Rex CLI’s program-status events and reconciles its snapshot every two seconds. It reads agent-reported activity—not CPU usage, typing, or terminal text.

A session can contain both a working pane and a blocked pane: it stays in **Running** and keeps its **!** marker. Read/unread tracking is deliberately absent; looking at a session doesn’t need a separate acknowledgement.

<details>
<summary><strong>Development & checks</strong></summary>

```sh
swift build
swift test
swift run RexDock --check
```

`--check` prints live session states without opening the companion.

| File | Purpose |
| --- | --- |
| `Sources/RexDock/main.swift` | Dinosaur, session blocks, glass bar, and native panel |
| `Sources/RexDock/RexConnection.swift` | Local CLI connection, activity aggregation, and stable labels |
| `Sources/RexDock/RexEvents.swift` | Live program-status event subscription |
| `Sources/RexDock/DockMovement.swift` | Section spacing and dinosaur deliveries |
| `Tests/RexDockTests/` | Activity, label, and layout checks |

</details>

## A few small footprints

- This is an early local prototype, not a signed installer. It doesn’t install itself at login.
- It follows sessions on the local Rex server. Agent programs without compatible status reports remain **?**.
- Placement targets the primary display’s reserved bottom Dock edge. Side or auto-hidden Docks don’t reserve that edge.
- Motion respects macOS **Reduce Motion**.
- This is an independent companion inspired by Rex, not an official Rex product.

---

<div align="center"><sub>Let the agents work. Let the little dinosaur do the carrying. 🦖</sub></div>
