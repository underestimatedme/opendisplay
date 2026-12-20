import AppKit
import Combine

/// Which role this Mac runs (AppRole), and switching between them: one role
/// at a time, the sender (SenderController) or the receiver
/// (ReceiverController). Also owns the activation policy, since a receiving
/// Mac shows a Dock icon while its video window is up.
@MainActor
final class RoleController: ObservableObject {
    static let shared = RoleController()

    @Published private(set) var role: AppRole
    /// `-role` on the command line: the switch can't change it this run.
    let pinned: Bool
    /// The old OpenDisplay Receiver app is running: it holds port 9000, so
    /// this Mac can't be a display through this app until it quits.
    @Published private(set) var oldReceiverRunning = false

    private let preference = RolePreference()
    private let oldReceiverID: String?
    private var launched = false
    private var cancellables = Set<AnyCancellable>()
    private var workspaceObservers: [NSObjectProtocol] = []

    private init() {
        oldReceiverID = ReceiverSettingsMigration.sourceSuiteName(
            forBundleID: Bundle.main.bundleIdentifier ?? "")
        // That app's domain alone; a suite-named UserDefaults would also
        // search this app's own values.
        let oldReceiverSettings = oldReceiverID.flatMap {
            UserDefaults.standard.persistentDomain(forName: $0)
        }
        pinned = preference.pinnedByLaunchArgument
        role = preference.launchRole(receiverApp: oldReceiverSettings)
        if !pinned, preference.stored == nil { preference.stored = role }
        // Before anything reads StreamReceiver.installID or the receiver's
        // settings: the receive role must start with what the old app had.
        let copied = ReceiverSettingsMigration.run(into: .standard, from: oldReceiverSettings)
        if !copied.isEmpty {
            Log.info("copied OpenDisplay Receiver settings: \(copied.joined(separator: ", "))")
        }
    }

    /// At app launch: start the role, and keep the Dock icon in step with
    /// the video window from now on.
    func launch() {
        guard !launched else { return }
        launched = true
        Log.info("launching as \(role.rawValue)\(pinned ? " (-role)" : "")")
        // Synchronous (no receive(on:)): the policy must be .regular before
        // the new video window is made key. @Published sends before the
        // property changes, so the new value comes from the sink, not the
        // property.
        ReceiverController.shared.$videoWindowShown
            .removeDuplicates()
            .sink { [weak self] shown in self?.applyActivationPolicy(videoWindowShown: shown) }
            .store(in: &cancellables)
        watchOldReceiver()
        start(role)
        applyActivationPolicy()
    }

    func applyActivationPolicy(videoWindowShown: Bool? = nil) {
        let policy = AppRole.activationPolicy(
            dockPresentation: SenderController.shared.presentation == .dock,
            role: role,
            videoWindowShown: videoWindowShown ?? ReceiverController.shared.videoWindowShown)
        if NSApp.activationPolicy() != policy { NSApp.setActivationPolicy(policy) }
    }

    /// The panel's switch. A live session ends only after the user agrees.
    func requestSwitch(to newRole: AppRole) {
        guard newRole != role, !pinned else { return }
        if let lost = whatSwitchingEnds(), !confirmSwitch(to: newRole, ending: lost) { return }
        stop(role)
        role = newRole
        preference.stored = newRole
        Log.info("role → \(newRole.rawValue)")
        start(newRole)
        applyActivationPolicy()
    }

    /// Quitting: a receiving Mac tells the sender it's closing first, so it
    /// ends the session instead of redialing (as the old receiver app did).
    /// Returns whether the quit has to wait; `done` is called only then, once
    /// the goodbye is out or a second has passed.
    func terminate(then done: @escaping () -> Void) -> Bool {
        guard role == .receive, ReceiverController.shared.active else { return false }
        ReceiverController.shared.stop {
            DispatchQueue.main.async { done() }
        }
        return true
    }

    /// Ask the old receiver app to quit (the panel's button).
    func quitOldReceiver() {
        guard let oldReceiverID else { return }
        NSRunningApplication.runningApplications(withBundleIdentifier: oldReceiverID)
            .forEach { $0.terminate() }
    }

    // MARK: - Private

    private func start(_ role: AppRole) {
        switch role {
        case .send: SenderController.shared.start()
        case .receive: ReceiverController.shared.start()
        }
    }

    private func stop(_ role: AppRole) {
        switch role {
        case .send: SenderController.shared.stop()
        case .receive: ReceiverController.shared.stop()
        }
    }

    /// What a switch would cut off right now, nil when nothing is connected.
    private func whatSwitchingEnds() -> String? {
        switch role {
        case .send:
            let names = SenderController.shared.sessions.map(\.name)
            guard !names.isEmpty else { return nil }
            return String(localized: "This ends the stream to \(ListFormatter.localizedString(byJoining: names)).")
        case .receive:
            guard ReceiverController.shared.connected else { return nil }
            return String(localized: "This disconnects the Mac that is using this one as a display.")
        }
    }

    private func confirmSwitch(to newRole: AppRole, ending lost: String) -> Bool {
        let alert = NSAlert()
        alert.messageText = newRole == .receive
            ? String(localized: "Make this Mac a display?") : String(localized: "Send this Mac's screen?")
        alert.informativeText = lost
        alert.addButton(withTitle: String(localized: "Switch"))
        alert.addButton(withTitle: String(localized: "Cancel"))
        NSApp.activate(ignoringOtherApps: true)
        return alert.runModal() == .alertFirstButtonReturn
    }

    private func watchOldReceiver() {
        guard let oldReceiverID else { return }
        let refresh: (Notification?) -> Void = { [weak self] _ in
            MainActor.assumeIsolated {
                let running = !NSRunningApplication.runningApplications(
                    withBundleIdentifier: oldReceiverID).isEmpty
                if self?.oldReceiverRunning != running { self?.oldReceiverRunning = running }
            }
        }
        let center = NSWorkspace.shared.notificationCenter
        workspaceObservers = [NSWorkspace.didLaunchApplicationNotification,
                              NSWorkspace.didTerminateApplicationNotification].map {
            center.addObserver(forName: $0, object: nil, queue: .main, using: refresh)
        }
        refresh(nil)
    }
}
