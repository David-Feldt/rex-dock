import Foundation
import SwiftUI

struct RexSessionList: Decodable { let sessions: [RexSession] }
struct RexSession: Decodable, Sendable { let session_id: String; let label: String? }
struct RexBlockList: Decodable { let blocks: [RexBlock] }
struct RexBlock: Decodable { let block_id: String; let creator_name: String; let label: String? }
struct RexStatusList: Decodable { let records: [RexRecord] }
struct RexRecord: Decodable, Sendable {
    let id: String?
    let state: String
    let updated_at: String
    let app: String?
    let effective_app: String?
    var isAgent: Bool { ["claude-code", "claude", "codex"].contains((effective_app ?? app ?? "").lowercased()) }
}
struct RexClientList: Decodable { let clients: [RexClient] }
struct RexClient: Decodable {
    struct Info: Decodable { let kind: String?; let platform: String? }
    let client_id: String
    let info: Info?
    let connection_state: String?
}
// One snapshot entry per terminal block; sessionID is only its current parent.
struct LiveSession: Sendable {
    let id: String
    let sessionID: String
    let label: String
    let states: [String]
    let completions: [String]
    var summary: String = ""
}
struct RexFailure: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

// Process I/O runs on this actor, never on the UI actor. Each CLI call has a timeout.
actor RexConnection {
    private func run(_ args: [String]) throws -> Data {
        let candidates = ["/usr/local/bin/rex", "/opt/homebrew/bin/rex", "/Applications/Rex.app/Contents/MacOS/rex"]
        guard let executable = candidates.first(where: { FileManager.default.isExecutableFile(atPath: $0) }) else {
            throw RexFailure(message: "Rex CLI not found")
        }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = args
        var environment = ProcessInfo.processInfo.environment
        for key in ["REX_BLOCK", "REX_CLIENT", "REX_SESSION", "REX_SERVER"] { environment.removeValue(forKey: key) }
        process.environment = environment
        let output = Pipe()
        process.standardOutput = output
        process.standardError = output
        try process.run()
        let timeout = DispatchSource.makeTimerSource(queue: .global())
        timeout.schedule(deadline: .now() + 6)
        timeout.setEventHandler { if process.isRunning { process.terminate() } }
        timeout.resume()
        defer { timeout.cancel() }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw RexFailure(message: String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "Rex is unavailable")
        }
        return data
    }

    func snapshot() throws -> [LiveSession] {
        let decoder = JSONDecoder()
        let list = try decoder.decode(RexSessionList.self, from: run(["ls", "--json"]))
        return try list.sessions.flatMap { session in
            let blocks = try decoder.decode(RexBlockList.self, from: run(["block", "ls", "-s", session.session_id, "--json"]))
            return try blocks.blocks.filter { $0.creator_name == "com.superlogical.terminal" }.map { block in
                let result = try decoder.decode(RexStatusList.self, from: run(["block", "call", "-s", session.session_id, "-b", block.block_id, "program_status"]))
                return Self.pane(session: session, block: block, records: result.records)
            }
        }
    }

    static func pane(session: RexSession, block: RexBlock, records: [RexRecord]) -> LiveSession {
        let agents = records.filter(\.isAgent)
        return LiveSession(
            id: block.block_id, sessionID: session.session_id,
            label: "\(session.label ?? "Rex session") · \(block.label ?? "Terminal")",
            states: agents.map(\.state),
            completions: agents.filter { ["done", "error"].contains($0.state) }.map {
                "\(block.block_id)|\($0.id ?? "root")|\($0.updated_at)|\($0.state)"
            },
            summary: agents.map { "\($0.effective_app ?? $0.app ?? "Agent"): \($0.state)" }.joined(separator: " · ")
        )
    }

    func open(_ pane: LiveSession) throws {
        let clients = try JSONDecoder().decode(RexClientList.self, from: run(["client", "ls", "--json"])).clients.filter {
            $0.info?.kind == "app" && $0.info?.platform == "macos" && $0.connection_state == "connected"
        }
        guard clients.count == 1, let client = clients.first else {
            throw RexFailure(message: "Open one local Rex app to select sessions")
        }
        _ = try run(["-C", client.client_id, "do", "session.select", "session_id=\(pane.sessionID)"])
        _ = try run(["focus", "-s", pane.sessionID, pane.id])
    }
}

enum SessionPhase: String { case idle = "Idle", running = "Running", attention = "Needs you", unknown = "No status" }
struct SessionTile: Identifiable {
    let id: String
    let number: Int
    let name: String
    var phase: SessionPhase
    var needsAttention: Bool
    var summary: String
    var letter: String {
        var value = number
        var result = ""
        while value > 0 {
            value -= 1
            result = String(UnicodeScalar(65 + value % 26)!) + result
            value /= 26
        }
        return result
    }
    var color: Color { Color(hue: (Double(number - 1) * 0.61803398875 + 0.48).truncatingRemainder(dividingBy: 1), saturation: 0.28, brightness: 0.98) }
}

enum AgentActivity {
    static func phase(for session: LiveSession) -> SessionPhase {
        if session.states.contains("working") { return .running }
        if session.states.contains("blocked") { return .attention }
        if session.states.isEmpty { return .unknown }
        return .idle
    }
}

@MainActor
final class SessionStore: ObservableObject {
    @Published var sessions: [SessionTile] = []
    @Published var connectionMessage = "Connecting to Rex…"
    @Published var connected = false
    @Published var opening: String?
    private let connection = RexConnection()
    private var task: Task<Void, Never>?
    private var latest: [LiveSession] = []
    private var streams: [String: RexEventStream] = [:]
    private var refreshing = false
    private var refreshAgain = false
    private var numbers: [String: Int]
    private let defaults = UserDefaults.standard
    var onUpdate: (() -> Void)?

    init() {
        numbers = defaults.dictionary(forKey: "paneNumbers") as? [String: Int] ?? [:]
    }
    func start() {
        guard task == nil else { return }
        task = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                await self.refresh()
                try? await Task.sleep(for: .seconds(self.connected ? 2 : 5))
            }
        }
    }
    private func refresh() async {
        guard !refreshing else { refreshAgain = true; return }
        refreshing = true
        repeat {
            refreshAgain = false
            do {
                let snapshot = try await connection.snapshot()
                latest = snapshot
                let ids = Set(snapshot.map(\.sessionID))
                for id in Array(streams.keys) where !ids.contains(id) { streams.removeValue(forKey: id)?.stop() }
                for session in snapshot {
                    if numbers[session.id] == nil { numbers[session.id] = (numbers.values.max() ?? 0) + 1 }
                }
                for id in ids {
                    if streams[id]?.isRunning != true {
                        streams[id]?.stop()
                        streams[id] = try? RexEventStream(sessionID: id) { [weak self] _, _ in
                            guard let self else { return }
                            Task { await self.refresh() }
                        }
                    }
                }
                connected = true
                connectionMessage = "Live Claude/Codex activity · \(snapshot.count) terminal panes"
                publish()
            } catch {
                connected = false
                connectionMessage = "Disconnected: \(error.localizedDescription)"
                onUpdate?()
            }
        } while refreshAgain
        refreshing = false
    }
    func stop() {
        task?.cancel()
        for stream in streams.values { stream.stop() }
        streams.removeAll()
    }
    private func publish() {
        sessions = latest.map { session in
            SessionTile(id: session.id, number: numbers[session.id]!, name: session.label,
                        phase: AgentActivity.phase(for: session), needsAttention: session.states.contains("blocked"), summary: session.summary)
        }.sorted { $0.number < $1.number }
        defaults.set(numbers, forKey: "paneNumbers")
        onUpdate?()
    }
    func open(_ id: String) {
        guard opening == nil, let pane = latest.first(where: { $0.id == id }) else { return }
        opening = id
        Task {
            defer { opening = nil }
            do {
                try await connection.open(pane)
                NSRunningApplication.runningApplications(withBundleIdentifier: "com.superlogical.rex").first?.activate()
                publish()
            } catch {
                let alert = NSAlert()
                alert.messageText = "Couldn’t open this Rex pane"
                alert.informativeText = error.localizedDescription
                alert.runModal()
            }
        }
    }
}
