import AppKit
import SwiftUI

struct RexDinosaur: View {
    var dance: Double

    var body: some View {
        Canvas { context, _ in
            // Rounded cream/lilac silhouette and purple face inspired by Rex's app icon.
            var body = Path()
            body.move(to: CGPoint(x: 14, y: 24))
            body.addQuadCurve(to: CGPoint(x: 9, y: 35), control: CGPoint(x: 9, y: 29))
            body.addLine(to: CGPoint(x: 2, y: 29))
            body.addQuadCurve(to: CGPoint(x: 12, y: 41), control: CGPoint(x: 1, y: 41))
            body.addQuadCurve(to: CGPoint(x: 27, y: 29), control: CGPoint(x: 29, y: 44))
            body.closeSubpath()
            let lilac = Color(red: 0.83, green: 0.69, blue: 1)
            context.fill(body, with: .color(lilac))
            for x in [14.0, 23.0] {
                let lift = max(0, sin(dance + (x == 14 ? 0 : .pi))) * 2
                context.fill(Path(roundedRect: CGRect(x: x, y: 37 - lift, width: 5, height: 7), cornerRadius: 2), with: .color(lilac))
            }
            var head = Path()
            head.move(to: CGPoint(x: 10, y: 28))
            head.addQuadCurve(to: CGPoint(x: 6, y: 23), control: CGPoint(x: 1, y: 27))
            head.addQuadCurve(to: CGPoint(x: 5, y: 18), control: CGPoint(x: 0, y: 21))
            head.addQuadCurve(to: CGPoint(x: 6, y: 12), control: CGPoint(x: 0, y: 11))
            head.addQuadCurve(to: CGPoint(x: 10, y: 7), control: CGPoint(x: 11, y: 13))
            head.addQuadCurve(to: CGPoint(x: 15, y: 6), control: CGPoint(x: 6, y: 1))
            head.addQuadCurve(to: CGPoint(x: 20, y: 3), control: CGPoint(x: 14, y: -3))
            head.addCurve(to: CGPoint(x: 39, y: 16), control1: CGPoint(x: 32, y: 1), control2: CGPoint(x: 41, y: 8))
            head.addQuadCurve(to: CGPoint(x: 22, y: 29), control: CGPoint(x: 40, y: 26))
            head.addQuadCurve(to: CGPoint(x: 10, y: 28), control: CGPoint(x: 20, y: 36))
            context.fill(head, with: .linearGradient(Gradient(colors: [.init(red: 1, green: 0.96, blue: 0.85), lilac]), startPoint: .zero, endPoint: CGPoint(x: 10, y: 34)))
            let purple = Color(red: 0.28, green: 0.10, blue: 0.43)
            context.fill(Path(ellipseIn: CGRect(x: 14, y: 17, width: 4, height: 6)), with: .color(purple))
            var smile = Path()
            smile.move(to: CGPoint(x: 22, y: 27))
            smile.addQuadCurve(to: CGPoint(x: 31, y: 25), control: CGPoint(x: 27, y: 28))
            context.stroke(smile, with: .color(purple), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
        }
        .frame(width: 42, height: 44)
        .rotationEffect(.degrees(sin(dance) * 9), anchor: .bottom)
        .offset(y: -abs(sin(dance)) * 4)
        .accessibilityLabel("Rex dinosaur")
    }
}

struct SessionBadge: View {
    let session: SessionTile
    let connected: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20, paused: session.phase != .running || reduceMotion || !connected)) { tick in
            let active = session.phase == .running && connected && !reduceMotion
            let wave = active ? (1 - cos(tick.date.timeIntervalSinceReferenceDate * 2 * .pi / 1.6)) / 2 : 0
            Text("\(session.letter)")
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(.black.opacity(0.85))
                .frame(width: 16, height: 16)
                .background(session.color, in: RoundedRectangle(cornerRadius: 3))
                .opacity(1 - wave * 0.52)
                .scaleEffect(1 - wave * 0.06)
                .overlay {
                    if session.needsAttention { Text("!").bold().offset(x: 7, y: -6).foregroundStyle(.white) }
                    if session.phase == .unknown { Text("?").font(.system(size: 7)).offset(x: 6, y: -6).foregroundStyle(.white) }
                }
        }
    }

}

struct SessionRow: View {
    let tiles: [SessionTile]
    let section: DockSection
    let carrying: String?
    @ObservedObject var store: SessionStore
    @State private var expanded = false

    var body: some View {
        HStack(spacing: 6) {
            ForEach(tiles.prefix(6)) { session in
                Button { store.open(session.id) } label: {
                    SessionBadge(session: session, connected: store.connected)
                }
                .buttonStyle(.plain)
                .disabled(!store.connected || store.opening != nil || carrying == session.id)
                .opacity(carrying == session.id ? 0 : 1)
                .help("\(session.letter) · \(session.name) · \(session.summary)")
            }
            if tiles.isEmpty {
                RoundedRectangle(cornerRadius: 3).stroke(.white.opacity(0.3), lineWidth: 1).frame(width: 16, height: 16)
            }
            if tiles.count > 6 {
                Button("+\(tiles.count - 6)") { expanded.toggle() }
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .buttonStyle(.plain)
                    .foregroundStyle(.white)
                    .help("Show all \(tiles.count) sessions")
            }
        }
        .frame(height: 22, alignment: .bottom)
        .popover(isPresented: $expanded, arrowEdge: .bottom) {
            VStack(alignment: .leading, spacing: 10) {
                Text("\(section.title) · \(tiles.count) sessions").font(.headline)
                if tiles.isEmpty { Text("No sessions").foregroundStyle(.secondary) }
                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(tiles) { session in
                            Button {
                                expanded = false
                                store.open(session.id)
                            } label: {
                                HStack(spacing: 10) {
                                    SessionBadge(session: session, connected: store.connected)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("\(session.letter) · \(session.name)").font(.system(size: 12, weight: .semibold))
                                        Text(session.summary.isEmpty ? "No agent status reported" : session.summary)
                                            .font(.system(size: 10)).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if session.needsAttention { Text("!").foregroundStyle(.orange) }
                                }
                                .padding(7)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .disabled(!store.connected || store.opening != nil)
                        }
                    }
                }
                .frame(height: min(280, CGFloat(tiles.count) * 52))
            }
            .foregroundStyle(.primary)
            .padding(14)
            .frame(width: 310)
        }
    }
}

struct CompanionView: View {
    @ObservedObject var store: SessionStore
    @StateObject private var movement = DockMovement()
    var onWidthChange: (CGFloat) -> Void = { _ in }
    private var layoutWidth: CGFloat { DockLayout.width(sessions: store.sessions, placements: movement.placements) }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var signature: [String] {
        store.sessions.map { "\($0.id)|\($0.phase.rawValue)|\($0.needsAttention)" } + ["\(reduceMotion)"]
    }

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Color.gray.opacity(0.16))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(
                            LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0.08)], startPoint: .top, endPoint: .bottom),
                            lineWidth: 0.5
                        )
                }
                .frame(width: layoutWidth - 2, height: 23)
                .offset(x: 1)
                .allowsHitTesting(false)
            ForEach(DockSection.allCases, id: \.self) { section in
                HStack(spacing: 6) {
                    if section != .idle { Rectangle().fill(.white.opacity(0.3)).frame(width: 1, height: 11) }
                    Text(section.title).font(.system(size: 8, weight: .medium))
                }
                .offset(x: DockLayout.start(section, sessions: store.sessions, placements: movement.placements) + 4, y: -3)
                .allowsHitTesting(false)
            }
            ForEach(DockSection.allCases, id: \.self) { section in
                let tiles = store.sessions.filter { movement.placements[$0.id] == section }
                SessionRow(tiles: tiles, section: section, carrying: movement.carrying, store: store)
                .offset(x: DockLayout.start(section, sessions: store.sessions, placements: movement.placements) + DockLayout.labelWidth(section), y: -1)
                .help("\(section.title): \(tiles.count) sessions. Click to choose a session; all split panes are included.")
            }
            TimelineView(.animation(minimumInterval: 1.0 / 20, paused: (!movement.travelling && !store.sessions.contains(where: \.needsAttention)) || reduceMotion || !store.connected)) { timeline in
                let active = store.connected && (movement.travelling || store.sessions.contains(where: \.needsAttention)) && !reduceMotion
                HStack(alignment: .bottom, spacing: 0) {
                    RexDinosaur(dance: active ? timeline.date.timeIntervalSinceReferenceDate * (movement.travelling ? 15 : 9) : 0)
                        .scaleEffect(0.48, anchor: .bottomLeading)
                        .frame(width: 21, height: 23, alignment: .bottomLeading)
                    if let id = movement.carrying, let tile = store.sessions.first(where: { $0.id == id }) {
                        SessionBadge(session: tile, connected: store.connected).offset(y: -3)
                    }
                }
            }
            .offset(x: movement.dinosaurX)
            .allowsHitTesting(false)
        }
        .frame(width: layoutWidth, height: 28, alignment: .bottomLeading)
        .foregroundStyle(.white)
        .opacity(store.connected ? 1 : 0.5)
        .shadow(color: .black.opacity(0.6), radius: 1, y: 0)
        .help(store.connectionMessage)
        .onChange(of: signature, initial: true) { _, _ in movement.update(store.sessions, reduceMotion: reduceMotion) }
        .onChange(of: layoutWidth, initial: true) { _, width in onWidthChange(width) }
        .onDisappear { movement.stop() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = SessionStore()
    var panel: NSPanel!
    var statusItem: NSStatusItem!
    private var lastSummary = ""
    private var positionTimer: Timer?
    private var terminationSource: DispatchSourceSignal?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        // A managed quit must stop event-stream children before the app exits.
        signal(SIGTERM, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        source.setEventHandler { NSApp.terminate(nil) }
        source.resume()
        terminationSource = source
        panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: DockLayout.width(sessions: []), height: 28),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = false
        panel.isMovable = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentView = NSHostingView(rootView: CompanionView(store: store, onWidthChange: { [weak self] width in
            self?.panel.setContentSize(NSSize(width: width, height: 28))
            self?.positionPanel()
        }))
        positionPanel()
        panel.orderFrontRegardless()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.title = "🦖"
        statusItem.button?.toolTip = "Rex Dock — live sessions"
        let menu = NSMenu()
        menu.addItem(withTitle: "Show Dinosaur", action: #selector(showPanel), keyEquivalent: "")
        
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Rex Dock", action: #selector(quit), keyEquivalent: "q")
        for item in menu.items { item.target = self }
        statusItem.menu = menu
        store.onUpdate = { [weak self] in
            guard let self else { return }
            self.statusItem.button?.toolTip = self.store.connectionMessage
            let summary = self.store.sessions.map { "\($0.number):\($0.phase.rawValue),needsInput=\($0.needsAttention)" }.joined(separator: " ")
            if summary != self.lastSummary {
                print("Live companion: \(summary)")
                self.lastSummary = summary
            }
            self.positionPanel()
        }
        store.start()
        NotificationCenter.default.addObserver(self, selector: #selector(positionPanel), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(positionPanel), name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(positionPanel), name: NSWorkspace.didWakeNotification, object: nil)
        // Dock resizing and position changes do not always emit a display-change notification.
        positionTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.positionPanel() }
        }
    }

    @objc func positionPanel() {
        // The first screen is the primary/menu-bar display. NSScreen.main follows
        // the key window and can jump to a secondary monitor when focus changes.
        guard let screen = NSScreen.screens.first else { return }
        let frame = screen.visibleFrame
        let origin = NSPoint(x: frame.midX - panel.frame.width / 2, y: frame.minY)
        if panel.frame.origin != origin { panel.setFrameOrigin(origin) }
    }

    @objc func showPanel() { positionPanel(); panel.orderFrontRegardless() }
    func applicationWillTerminate(_ notification: Notification) { positionTimer?.invalidate(); store.stop() }
    @objc func quit() { NSApp.terminate(nil) }
}

if CommandLine.arguments.contains("--check") {
    Task {
        do {
            let sessions = try await RexConnection().snapshot()
            for session in sessions {
                print("\(session.label): \(session.states.joined(separator: ", ")); completions=\(session.completions.count)")
            }
            print("Connected: \(sessions.count) live sessions")
            exit(0)
        } catch {
            print("Rex connection failed: \(error.localizedDescription)")
            exit(1)
        }
    }
    RunLoop.main.run()
}

let app = NSApplication.shared
let delegate: any NSApplicationDelegate = CommandLine.arguments.contains("--watch-rex") ? RexAppWatcher() : AppDelegate()
app.delegate = delegate
app.run()
