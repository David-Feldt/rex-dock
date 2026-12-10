import XCTest
@testable import RexDock

final class AgentActivityTests: XCTestCase {
    func session(_ states: [String]) -> LiveSession {
        LiveSession(id: "session:test", label: "Test", states: states, completions: [])
    }
    func testCodexStatusEventAndAgentFiltering() throws {
        let json = #"{"type":"session_event","payload":{"session_id":"session:test","event":{"type":"block_event","payload":{"block_id":"block:test","name":"program_status_changed","payload":{"record":{"state":"working","app":"codex","updated_at":"2026-12-09T19:00:00Z"}}}}}}"#
        let event = try JSONDecoder().decode(AgentStatusEvent.self, from: Data(json.utf8))
        let record = try XCTUnwrap(event.payload.event.payload?.payload?.record)
        XCTAssertTrue(record.isAgent)
        XCTAssertEqual(record.state, "working")
        let unrelated = #"{"state":"working","app":"cargo","updated_at":"2026-12-09T19:00:00Z"}"#
        XCTAssertFalse(try JSONDecoder().decode(RexRecord.self, from: Data(unrelated.utf8)).isAgent)
    }
    func testCompletedTurnsAreIdleWithoutAcknowledgement() {
        XCTAssertEqual(AgentActivity.phase(for: session(["done", "idle"])), .idle)
        XCTAssertEqual(AgentActivity.phase(for: session(["error"])), .idle)
    }
    func testOneWorkingSplitKeepsSessionRunning() {
        XCTAssertEqual(AgentActivity.phase(for: session(["done", "working"])), .running)
        XCTAssertEqual(AgentActivity.phase(for: session(["blocked", "working"])), .running)
    }
    func testBlockedAndUnsupportedRemainDistinct() {
        XCTAssertEqual(AgentActivity.phase(for: session(["blocked", "done"])), .attention)
        XCTAssertEqual(AgentActivity.phase(for: session([])), .unknown)
    }
    func tile(_ number: Int, _ phase: SessionPhase = .running) -> SessionTile {
        SessionTile(id: "s\(number)", number: number, name: "Test", phase: phase, needsAttention: false, summary: "")
    }
    func testRowsStopExpandingAtOverflow() {
        XCTAssertEqual(DockLayout.width(sessions: (1...20).map { tile($0) }), DockLayout.width(sessions: (1...200).map { tile($0) }))
    }
    func testIdleSpacingDependsOnlyOnIdleTiles() {
        let few = [tile(1, .idle), tile(2)]
        let many = [tile(1, .idle)] + (2...12).map { tile($0) }
        XCTAssertEqual(DockLayout.sectionWidth(.idle, sessions: few, placements: [:]), DockLayout.sectionWidth(.idle, sessions: many, placements: [:]))
        XCTAssertEqual(DockLayout.sectionWidth(.idle, sessions: few, placements: [:]), 54)
    }
    func testStableAlphabeticLabels() {
        XCTAssertEqual(tile(1).letter, "A")
        XCTAssertEqual(tile(26).letter, "Z")
        XCTAssertEqual(tile(27).letter, "AA")
        XCTAssertEqual(tile(52).letter, "AZ")
    }
}
