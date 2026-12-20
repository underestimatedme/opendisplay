import Foundation

/// The language OpenDisplay shows (fork). Simplified Chinese unless the user
/// picks English or the system's language in the panel.
///
/// It works through `AppleLanguages` in the app's own preferences domain: the
/// key macOS itself writes for a per-app language (System Settings →
/// General → Language & Region → Applications). It is read when the app
/// first looks up a localized string, so `apply` runs at the very start of
/// launch and a change in the panel takes effect on the next launch.
enum AppLanguage: String, CaseIterable {
    case chinese = "zh-Hans"
    case english = "en"
    case system

    static let key = "appLanguage"

    static func stored(in defaults: UserDefaults) -> AppLanguage {
        defaults.string(forKey: key).flatMap(AppLanguage.init(rawValue:)) ?? .chinese
    }

    /// What `AppleLanguages` should hold, or nil to follow the system.
    var appleLanguages: [String]? {
        switch self {
        case .chinese: return ["zh-Hans"]
        case .english: return ["en"]
        case .system: return nil
        }
    }

    /// The language this run applied at launch, to tell whether the panel's
    /// choice still waits for a relaunch.
    private(set) static var launched: AppLanguage = .chinese

    /// At the very start of launch, before any localized string is read.
    static func applyAtLaunch(_ defaults: UserDefaults = .standard) {
        launched = stored(in: defaults)
        apply(launched, to: defaults)
    }

    static func apply(_ language: AppLanguage, to defaults: UserDefaults) {
        if let languages = language.appleLanguages {
            defaults.set(languages, forKey: "AppleLanguages")
        } else {
            defaults.removeObject(forKey: "AppleLanguages")
        }
    }
}
