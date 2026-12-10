import Foundation

// Only status events are decoded; terminal output and clipboard contents are ignored.
struct AgentStatusEvent: Decodable {
    struct Outer: Decodable {
        struct Event: Decodable {
            struct Block: Decodable {
                struct Status: Decodable { let record: RexRecord? }
                let name: String?
                let block_id: String?
                let payload: Status?
            }
            let type: String
            let payload: Block?
        }
        let session_id: String
        let event: Event
    }
    let type: String
    let payload: Outer
}

@MainActor
final class RexEventStream {
    private let process = Process()
    private let pipe = Pipe()
    private var buffer = Data()
    var isRunning: Bool { process.isRunning }

    init(sessionID: String, onStatus: @escaping @MainActor (String, RexRecord?) -> Void) throws {
        let candidates = ["/usr/local/bin/rex", "/opt/homebrew/bin/rex"]
        guard let executable = candidates.first(where: { FileManager.default.isExecutableFile(atPath: $0) }) else {
            throw RexFailure(message: "Rex CLI not found")
        }
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = ["events", "-s", sessionID, "--json"]
        var environment = ProcessInfo.processInfo.environment
        for key in ["REX_BLOCK", "REX_CLIENT", "REX_SESSION", "REX_SERVER"] { environment.removeValue(forKey: key) }
        process.environment = environment
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            Task { @MainActor [weak self] in
                guard let self else { return }
                if data.isEmpty { self.pipe.fileHandleForReading.readabilityHandler = nil; return }
                self.buffer.append(data)
                while let newline = self.buffer.firstIndex(of: 10) {
                    let line = self.buffer.subdata(in: 0..<newline)
                    self.buffer.removeSubrange(0...newline)
                    guard let event = try? JSONDecoder().decode(AgentStatusEvent.self, from: line),
                          event.type == "session_event",
                          event.payload.session_id == sessionID,
                          event.payload.event.type == "block_event",
                          let block = event.payload.event.payload,
                          block.name == "program_status_changed", let id = block.block_id else { continue }
                    onStatus(id, block.payload?.record)
                }
                if self.buffer.count > 1_000_000 { self.buffer.removeAll() }
            }
        }
        try process.run()
    }
    func stop() {
        pipe.fileHandleForReading.readabilityHandler = nil
        if process.isRunning { process.terminate() }
    }
}
