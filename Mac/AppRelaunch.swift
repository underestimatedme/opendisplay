import AppKit

/// Quits and opens OpenDisplay again (fork: the language setting applies at
/// launch). A shell waits for this process to exit, then opens the bundle.
enum AppRelaunch {
    static func now() {
        let pid = ProcessInfo.processInfo.processIdentifier
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/sh")
        // The bundle path arrives as $0, so no quoting of it is needed.
        task.arguments = ["-c", "while kill -0 \(pid) 2>/dev/null; do sleep 0.2; done; exec /usr/bin/open \"$0\"",
                          Bundle.main.bundlePath]
        do {
            try task.run()
        } catch {
            Log.info("reopen failed to start: \(error)")
            return
        }
        Log.info("reopening for the language setting")
        NSApp.terminate(nil)
    }
}
