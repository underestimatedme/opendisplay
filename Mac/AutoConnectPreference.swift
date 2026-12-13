import Foundation

/// Whether the sender connects devices on its own: a cabled iPhone or iPad
/// on attach, a Mac receiver when its direct cable is plugged in, remembered
/// WiFi devices shortly after launch, and moving a live session between the
/// cable and WiFi. On by default. The "Connect automatically" switch writes
/// the same `autostart` key that `-autostart NO` and
/// `defaults write … autostart -bool NO` always used, so both keep working.
struct AutoConnectPreference {
    static let key = "autostart"

    private let defaults: UserDefaults
    private let arguments: [String]

    init(defaults: UserDefaults = .standard,
         arguments: [String] = ProcessInfo.processInfo.arguments) {
        self.defaults = defaults
        self.arguments = arguments
    }

    var enabled: Bool {
        // bool(forKey:), not `as? Bool`: a launch argument arrives as the
        // string "NO", which only bool(forKey:) reads as false.
        get { defaults.object(forKey: Self.key) == nil || defaults.bool(forKey: Self.key) }
        nonmutating set { defaults.set(newValue, forKey: Self.key) }
    }

    /// A `-autostart` launch argument sits in the argument domain, which
    /// outranks what the switch writes: for this run the switch cannot
    /// change the setting.
    var pinnedByLaunchArgument: Bool {
        arguments.dropFirst().contains("-\(Self.key)")
    }
}
