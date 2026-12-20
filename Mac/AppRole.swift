import AppKit

// One app, two roles: this Mac sends its screen (the sender) or is a display
// for another Mac (the receiver, which used to be only the separate
// OpenDisplay Receiver app). One role runs at a time; the panel switches.
// The decisions here are pure so the tests can pin them; RoleController
// acts on them.

enum AppRole: String, CaseIterable {
    case send, receive

    /// The keys a Mac that ran the sender has. Any one of them means this is
    /// not a Mac that only ever was a display.
    static let senderHistoryKeys = ["presentation", "quality", "wifiRemembered",
                                    "installIDByUDID", "usbDisabled"]

    /// The first launch of the one app: a Mac that had only the old receiver
    /// app (it has an install id there and no sender settings here) carries
    /// on as a display; every other Mac starts as a sender.
    /// `receiverApp` is that app's preferences domain alone
    /// (`persistentDomain(forName:)`): a suite-named UserDefaults would also
    /// search this app's own values.
    static func initialRole(own: UserDefaults, receiverApp: [String: Any]?) -> AppRole {
        guard receiverApp?["installID"] is String else { return .send }
        let usedAsSender = senderHistoryKeys.contains { own.object(forKey: $0) != nil }
        return usedAsSender ? .send : .receive
    }

    /// A Dock icon (and Cmd-Tab) when the user chose the Dock, or while this
    /// Mac shows a stream: the video window is what the user switches back
    /// to. Otherwise the app stays out of the Dock.
    static func activationPolicy(dockPresentation: Bool, role: AppRole,
                                 videoWindowShown: Bool) -> NSApplication.ActivationPolicy {
        dockPresentation || (role == .receive && videoWindowShown) ? .regular : .accessory
    }
}

/// The role this Mac runs as. The panel's switch writes the `role` key;
/// `-role receive` on the command line overrides it for one run.
struct RolePreference {
    static let key = "role"

    private let defaults: UserDefaults
    private let arguments: [String]

    init(defaults: UserDefaults = .standard,
         arguments: [String] = ProcessInfo.processInfo.arguments) {
        self.defaults = defaults
        self.arguments = arguments
    }

    /// The stored role, nil when there is none or it is not a role. A
    /// `-role` launch argument is read here too (the argument domain).
    var stored: AppRole? {
        get { defaults.string(forKey: Self.key).flatMap(AppRole.init(rawValue:)) }
        nonmutating set { defaults.set(newValue?.rawValue, forKey: Self.key) }
    }

    /// A `-role` launch argument outranks what the switch writes: for this
    /// run the switch cannot change the role.
    var pinnedByLaunchArgument: Bool {
        arguments.dropFirst().contains("-\(Self.key)")
    }

    func launchRole(receiverApp: [String: Any]?) -> AppRole {
        stored ?? AppRole.initialRole(own: defaults, receiverApp: receiverApp)
    }
}

/// Settings of the old OpenDisplay Receiver app, copied once into the one
/// app, so a Mac that switches apps keeps its name and switches, and the
/// other Mac still knows it (`installID` is its identity in the sender's
/// remembered devices). Only keys this app does not have yet are copied.
enum ReceiverSettingsMigration {
    static let doneKey = "receiverSettingsMigrated"
    static let keys = ["receiverName", "receiverFullscreen", "forwardOwnMouse",
                       "forwardOwnKeyboard", "forwardKeysOffCable", "sharedInput",
                       "showAnalytics", "installID", "hasConnectedBefore"]

    private static let senderID = "com.peetzweg.opensidecar.mac"

    /// The old receiver's preferences domain for this app's bundle id: the
    /// release app's for the release app, the Debug one's for "OpenDisplay Dev".
    static func sourceSuiteName(forBundleID id: String) -> String? {
        switch id {
        case senderID: return senderID + ".receiver"
        case senderID + ".debug": return senderID + ".receiver.debug"
        default: return nil
        }
    }

    /// Returns the keys copied. Runs once: later calls copy nothing.
    @discardableResult
    static func run(into own: UserDefaults, from source: [String: Any]?) -> [String] {
        guard !own.bool(forKey: doneKey) else { return [] }
        var copied: [String] = []
        if let source {
            for key in keys where own.object(forKey: key) == nil {
                guard let value = source[key] else { continue }
                own.set(value, forKey: key)
                copied.append(key)
            }
        }
        own.set(true, forKey: doneKey)
        return copied
    }
}
