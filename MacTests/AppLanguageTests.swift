import XCTest

final class AppLanguageTests: XCTestCase {
    private var defaults: UserDefaults!
    private let suite = "AppLanguageTests"

    override func setUp() {
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
    }

    /// Only this domain's own value: `object(forKey:)` would fall back to the
    /// global domain, which always has an AppleLanguages list.
    private var ownAppleLanguages: [String]? {
        defaults.persistentDomain(forName: suite)?["AppleLanguages"] as? [String]
    }

    func testDefaultsToChinese() {
        XCTAssertEqual(AppLanguage.stored(in: defaults), .chinese)
    }

    func testGarbageFallsBackToChinese() {
        defaults.set("klingon", forKey: AppLanguage.key)
        XCTAssertEqual(AppLanguage.stored(in: defaults), .chinese)
    }

    func testStoredChoiceSurvives() {
        defaults.set(AppLanguage.english.rawValue, forKey: AppLanguage.key)
        XCTAssertEqual(AppLanguage.stored(in: defaults), .english)
        defaults.set(AppLanguage.system.rawValue, forKey: AppLanguage.key)
        XCTAssertEqual(AppLanguage.stored(in: defaults), .system)
    }

    func testAppleLanguagesPerChoice() {
        XCTAssertEqual(AppLanguage.chinese.appleLanguages, ["zh-Hans"])
        XCTAssertEqual(AppLanguage.english.appleLanguages, ["en"])
        XCTAssertNil(AppLanguage.system.appleLanguages)
    }

    func testApplyChineseWritesAppleLanguages() {
        AppLanguage.apply(.chinese, to: defaults)
        XCTAssertEqual(ownAppleLanguages, ["zh-Hans"])
    }

    func testApplyEnglishReplacesChinese() {
        AppLanguage.apply(.chinese, to: defaults)
        AppLanguage.apply(.english, to: defaults)
        XCTAssertEqual(ownAppleLanguages, ["en"])
    }

    func testApplyAtLaunchRecordsAndAppliesTheStoredChoice() {
        defaults.set(AppLanguage.english.rawValue, forKey: AppLanguage.key)
        AppLanguage.applyAtLaunch(defaults)
        XCTAssertEqual(AppLanguage.launched, .english)
        XCTAssertEqual(ownAppleLanguages, ["en"])
    }

    func testApplySystemRemovesAppleLanguages() {
        AppLanguage.apply(.chinese, to: defaults)
        AppLanguage.apply(.system, to: defaults)
        XCTAssertNil(ownAppleLanguages)
    }
}
