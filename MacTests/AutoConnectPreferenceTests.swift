import XCTest

final class AutoConnectPreferenceTests: XCTestCase {
    private var defaults: UserDefaults!
    private let suite = "AutoConnectPreferenceTests"

    override func setUp() {
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
    }

    private func preference(arguments: [String] = []) -> AutoConnectPreference {
        AutoConnectPreference(defaults: defaults, arguments: arguments)
    }

    func testOnByDefault() {
        XCTAssertTrue(preference().enabled)
    }

    func testTurningOffSurvivesRelaunch() {
        preference().enabled = false

        XCTAssertFalse(preference().enabled)
    }

    func testTurningOnAgainSurvivesRelaunch() {
        preference().enabled = false
        preference().enabled = true

        XCTAssertTrue(preference().enabled)
    }

    // `defaults write <bundle id> autostart -bool NO` was the only way to
    // turn auto-connect off before the switch existed: it must keep working
    // and show as off.
    func testReadsTheExistingAutostartSetting() {
        defaults.set(false, forKey: "autostart")

        XCTAssertFalse(preference().enabled)
    }

    // A `-autostart NO` launch argument (and `defaults write … -string NO`)
    // arrives as the string "NO", not a Bool.
    func testReadsAnAutostartStringAsOff() {
        defaults.set("NO", forKey: "autostart")

        XCTAssertFalse(preference().enabled)
    }

    func testReadsAZeroStringAsOff() {
        defaults.set("0", forKey: "autostart")

        XCTAssertFalse(preference().enabled)
    }

    func testNotPinnedWithoutALaunchArgument() {
        XCTAssertFalse(preference(arguments: ["/Applications/OpenDisplay.app/Contents/MacOS/OpenDisplay"])
            .pinnedByLaunchArgument)
    }

    // `-autostart NO` on the command line lands in the argument domain,
    // which outranks anything the switch writes: the switch must say so
    // instead of flipping to no effect.
    func testPinnedByAnAutostartLaunchArgument() {
        XCTAssertTrue(preference(arguments: ["OpenDisplay", "-autostart", "NO"]).pinnedByLaunchArgument)
    }

    func testOtherLaunchArgumentsDoNotPin() {
        XCTAssertFalse(preference(arguments: ["OpenDisplay", "-mode", "mirror", "-host", "10.0.0.2"])
            .pinnedByLaunchArgument)
    }
}
