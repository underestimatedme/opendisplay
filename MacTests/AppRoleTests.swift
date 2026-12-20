import AppKit
import XCTest

final class AppRoleTests: XCTestCase {
    private var own: UserDefaults!
    private let ownSuite = "AppRoleTests.own"
    /// The old receiver app's preferences domain, as persistentDomain(forName:)
    /// returns it: only that app's own values.
    private var receiverApp: [String: Any] = [:]

    override func setUp() {
        own = UserDefaults(suiteName: ownSuite)
        own.removePersistentDomain(forName: ownSuite)
        receiverApp = [:]
    }

    override func tearDown() {
        own.removePersistentDomain(forName: ownSuite)
    }

    private func preference(arguments: [String] = []) -> RolePreference {
        RolePreference(defaults: own, arguments: arguments)
    }

    // MARK: - Role at launch

    func testFreshMacStartsAsSender() {
        XCTAssertEqual(preference().launchRole(receiverApp: nil), .send)
    }

    func testReceiverOnlyMacStartsAsReceiver() {
        receiverApp["installID"] = "2FED1417-ABFB-446F-B1C4-164C6E913447"

        XCTAssertEqual(preference().launchRole(receiverApp: receiverApp), .receive)
    }

    func testSenderHistoryWinsOverOldReceiver() {
        receiverApp["installID"] = "2FED1417-ABFB-446F-B1C4-164C6E913447"
        for key in ["presentation", "quality", "wifiRemembered", "installIDByUDID", "usbDisabled"] {
            own.removePersistentDomain(forName: ownSuite)
            own.set("x", forKey: key)

            XCTAssertEqual(preference().launchRole(receiverApp: receiverApp), .send, key)
        }
    }

    func testOldReceiverWithoutInstallIDIsNotEnough() {
        receiverApp["receiverName"] = "Joey's MacBook Air"

        XCTAssertEqual(preference().launchRole(receiverApp: receiverApp), .send)
    }

    func testStoredRoleSurvivesRelaunch() {
        preference().stored = .receive

        XCTAssertEqual(preference().launchRole(receiverApp: nil), .receive)
    }

    func testStoredRoleWinsOverInitialRule() {
        receiverApp["installID"] = "2FED1417-ABFB-446F-B1C4-164C6E913447"
        preference().stored = .send

        XCTAssertEqual(preference().launchRole(receiverApp: receiverApp), .send)
    }

    func testGarbageStoredRoleFallsBackToInitial() {
        own.set("dock", forKey: RolePreference.key)
        receiverApp["installID"] = "2FED1417-ABFB-446F-B1C4-164C6E913447"

        XCTAssertNil(preference().stored)
        XCTAssertEqual(preference().launchRole(receiverApp: receiverApp), .receive)
    }

    // The argument domain is process-wide, so a test can't put `-role` in it;
    // the pin is read from the arguments the preference was given.
    func testLaunchArgumentPins() {
        XCTAssertTrue(preference(arguments: ["OpenDisplay", "-role", "receive"]).pinnedByLaunchArgument)
        XCTAssertFalse(preference(arguments: ["OpenDisplay"]).pinnedByLaunchArgument)
        XCTAssertFalse(preference(arguments: ["-role"]).pinnedByLaunchArgument,
                       "the executable path is not an argument")
    }

    // MARK: - Settings migration

    func testSourceSuiteNames() {
        XCTAssertEqual(ReceiverSettingsMigration.sourceSuiteName(forBundleID: "com.peetzweg.opensidecar.mac.debug"),
                       "com.peetzweg.opensidecar.mac.receiver.debug")
        XCTAssertEqual(ReceiverSettingsMigration.sourceSuiteName(forBundleID: "com.peetzweg.opensidecar.mac"),
                       "com.peetzweg.opensidecar.mac.receiver")
        XCTAssertNil(ReceiverSettingsMigration.sourceSuiteName(forBundleID: "com.example.app"))
        XCTAssertNil(ReceiverSettingsMigration.sourceSuiteName(forBundleID: "com.peetzweg.opensidecar.mac.receiver"))
    }

    func testMigrationCopiesMissingKeysOnce() {
        let values: [String: Any] = [
            "receiverName": "Joey's MacBook Air",
            "receiverFullscreen": false,
            "forwardOwnMouse": true,
            "forwardOwnKeyboard": false,
            "forwardKeysOffCable": true,
            "sharedInput": false,
            "showAnalytics": true,
            "installID": "2FED1417-ABFB-446F-B1C4-164C6E913447",
            "hasConnectedBefore": true,
        ]
        XCTAssertEqual(Set(values.keys), Set(ReceiverSettingsMigration.keys))
        receiverApp = values

        let copied = ReceiverSettingsMigration.run(into: own, from: receiverApp)

        XCTAssertEqual(Set(copied), Set(values.keys))
        XCTAssertEqual(own.string(forKey: "receiverName"), "Joey's MacBook Air")
        XCTAssertEqual(own.string(forKey: "installID"), "2FED1417-ABFB-446F-B1C4-164C6E913447")
        XCTAssertEqual(own.object(forKey: "forwardOwnKeyboard") as? Bool, false)
        XCTAssertEqual(own.object(forKey: "forwardKeysOffCable") as? Bool, true)

        receiverApp["receiverName"] = "Renamed later"
        XCTAssertEqual(ReceiverSettingsMigration.run(into: own, from: receiverApp), [])
        XCTAssertEqual(own.string(forKey: "receiverName"), "Joey's MacBook Air")
    }

    func testMigrationKeepsExistingValues() {
        own.set("Mine", forKey: "receiverName")
        receiverApp["receiverName"] = "Old"
        receiverApp["forwardKeysOffCable"] = true

        let copied = ReceiverSettingsMigration.run(into: own, from: receiverApp)

        XCTAssertEqual(copied, ["forwardKeysOffCable"])
        XCTAssertEqual(own.string(forKey: "receiverName"), "Mine")
    }

    func testMigrationDoesNotCopyOtherKeys() {
        receiverApp["NSWindow Frame ReceiverPanel"] = "515 223 440 652 0 0 1470 923 "
        receiverApp["SUUpdateGroupIdentifier"] = 2315531863

        XCTAssertEqual(ReceiverSettingsMigration.run(into: own, from: receiverApp), [])
        XCTAssertNil(own.object(forKey: "NSWindow Frame ReceiverPanel"))
        XCTAssertNil(own.object(forKey: "SUUpdateGroupIdentifier"))
    }

    func testMigrationWithoutSourceOnlyMarksDone() {
        XCTAssertEqual(ReceiverSettingsMigration.run(into: own, from: nil), [])
        XCTAssertTrue(own.bool(forKey: ReceiverSettingsMigration.doneKey))

        receiverApp["receiverName"] = "Old"
        XCTAssertEqual(ReceiverSettingsMigration.run(into: own, from: receiverApp), [])
    }

    // MARK: - Dock icon

    func testActivationPolicy() {
        XCTAssertEqual(AppRole.activationPolicy(dockPresentation: true, role: .send, videoWindowShown: false), .regular)
        XCTAssertEqual(AppRole.activationPolicy(dockPresentation: false, role: .send, videoWindowShown: true), .accessory)
        XCTAssertEqual(AppRole.activationPolicy(dockPresentation: false, role: .receive, videoWindowShown: true), .regular)
        XCTAssertEqual(AppRole.activationPolicy(dockPresentation: false, role: .receive, videoWindowShown: false), .accessory)
        XCTAssertEqual(AppRole.activationPolicy(dockPresentation: true, role: .receive, videoWindowShown: false), .regular)
    }
}
