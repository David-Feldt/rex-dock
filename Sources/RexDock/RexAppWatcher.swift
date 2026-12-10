import AppKit
import Darwin

/// Owns only the companion it launched; never launches or terminates Rex itself.
@MainActor
final class RexLifecycleController {
    private let executable: URL
    private let arguments: [String]
    private var wasRunning = false
    private(set) var companion: Process?

    init(executable: URL, arguments: [String] = ["--managed"]) {
        self.executable = executable
        self.arguments = arguments
    }

    func reconcile(rexRunning: Bool) throws {
        guard rexRunning != wasRunning else { return }
        if rexRunning {
            let process = Process()
            process.executableURL = executable
            process.arguments = arguments
            // Launching through launchd must not inherit the agent terminal's targets.
            var environment = ProcessInfo.processInfo.environment
            for key in ["REX_BLOCK", "REX_CLIENT", "REX_SESSION", "REX_SERVER"] { environment.removeValue(forKey: key) }
            process.environment = environment
            try process.run()
            companion = process
            print("Rex opened: started companion (pid \(process.processIdentifier))")
        } else {
            stop()
            print("Rex closed: stopped companion")
        }
        wasRunning = rexRunning
    }

    func stop() {
        guard let process = companion else { return }
        if process.isRunning {
            process.terminate()
            let deadline = Date().addingTimeInterval(3)
            while process.isRunning && Date() < deadline { Thread.sleep(forTimeInterval: 0.02) }
            if process.isRunning { kill(process.processIdentifier, SIGKILL) }
            process.waitUntilExit()
        }
        companion = nil
    }
}

@MainActor
final class RexAppWatcher: NSObject, NSApplicationDelegate {
    private let controller: RexLifecycleController
    private var timer: Timer?
    private var terminationSource: DispatchSourceSignal?

    override init() {
        controller = RexLifecycleController(executable: URL(fileURLWithPath: CommandLine.arguments[0]).standardizedFileURL)
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.prohibited)
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(self, selector: #selector(reconcile), name: NSWorkspace.didLaunchApplicationNotification, object: nil)
        center.addObserver(self, selector: #selector(reconcile), name: NSWorkspace.didTerminateApplicationNotification, object: nil)
        center.addObserver(self, selector: #selector(reconcile), name: NSWorkspace.didWakeNotification, object: nil)
        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.reconcile() }
        }
        signal(SIGTERM, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        source.setEventHandler { NSApp.terminate(nil) }
        source.resume()
        terminationSource = source
        reconcile()
    }

    @objc private func reconcile() {
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: "com.superlogical.rex").contains { !$0.isTerminated }
        do { try controller.reconcile(rexRunning: running) }
        catch { print("Could not start companion: \(error.localizedDescription)") }
    }

    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        controller.stop()
    }
}
