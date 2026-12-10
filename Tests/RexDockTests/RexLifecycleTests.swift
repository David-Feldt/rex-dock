import XCTest
@testable import RexDock

final class RexLifecycleTests: XCTestCase {
    @MainActor func testStartsWithRexAndStopsOnlyItsChild() throws {
        let controller = RexLifecycleController(executable: URL(fileURLWithPath: "/bin/sleep"), arguments: ["30"])
        defer { controller.stop() }
        try controller.reconcile(rexRunning: false)
        XCTAssertNil(controller.companion)
        try controller.reconcile(rexRunning: true)
        let child = try XCTUnwrap(controller.companion)
        XCTAssertTrue(child.isRunning)
        try controller.reconcile(rexRunning: true)
        XCTAssertEqual(controller.companion?.processIdentifier, child.processIdentifier)
        try controller.reconcile(rexRunning: false)
        XCTAssertFalse(child.isRunning)
        XCTAssertNil(controller.companion)
    }

    @MainActor func testManualQuitStaysClosedUntilRexReopens() throws {
        let controller = RexLifecycleController(executable: URL(fileURLWithPath: "/bin/sleep"), arguments: ["30"])
        defer { controller.stop() }
        try controller.reconcile(rexRunning: true)
        let first = try XCTUnwrap(controller.companion)
        first.terminate()
        first.waitUntilExit()
        try controller.reconcile(rexRunning: true)
        XCTAssertFalse(first.isRunning)
        XCTAssertEqual(controller.companion?.processIdentifier, first.processIdentifier)
        try controller.reconcile(rexRunning: false)
        try controller.reconcile(rexRunning: true)
        XCTAssertTrue(controller.companion?.isRunning == true)
        XCTAssertNotEqual(controller.companion?.processIdentifier, first.processIdentifier)
    }

    @MainActor func testFailedLaunchCanRetry() {
        let controller = RexLifecycleController(executable: URL(fileURLWithPath: "/nonexistent/rexdock"))
        XCTAssertThrowsError(try controller.reconcile(rexRunning: true))
        XCTAssertThrowsError(try controller.reconcile(rexRunning: true))
        XCTAssertNil(controller.companion)
    }
}
