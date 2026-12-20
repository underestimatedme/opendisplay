import XCTest

/// The fork ships Simplified Chinese by default: every string in the Mac
/// app's catalogs needs a finished zh-Hans translation that keeps the
/// English string's placeholders.
final class LocalizationCatalogTests: XCTestCase {
    private static let repo = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()

    private func catalog(_ name: String) throws -> [String: [String: Any]] {
        let data = try Data(contentsOf: Self.repo.appendingPathComponent("Mac/\(name).xcstrings"))
        let json = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        return try XCTUnwrap(json["strings"] as? [String: [String: Any]])
    }

    /// "%@", "%lld", "%1$@" … in order of appearance, positions dropped.
    private func placeholders(_ text: String) -> [String] {
        let regex = try! NSRegularExpression(pattern: #"%(?:\d+\$)?(?:lld|ld|d|@|f|\.\d+f)"#)
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).map {
            String(text[Range($0.range, in: text)!]).replacingOccurrences(
                of: #"\d+\$"#, with: "", options: .regularExpression)
        }.sorted()
    }

    private func missingChinese(in name: String, sourceText: (String, [String: Any]) -> String) throws -> [String] {
        var problems: [String] = []
        for (key, entry) in try catalog(name) {
            if entry["shouldTranslate"] as? Bool == false { continue }
            let unit = ((entry["localizations"] as? [String: Any])?["zh-Hans"] as? [String: Any])?["stringUnit"]
                as? [String: Any]
            guard let value = unit?["value"] as? String, !value.isEmpty,
                  unit?["state"] as? String == "translated" else {
                problems.append("no Chinese: \(key)")
                continue
            }
            let source = sourceText(key, entry)
            if placeholders(source) != placeholders(value) {
                problems.append("placeholders differ: \(key) → \(value)")
            }
        }
        return problems.sorted()
    }

    func testEveryAppStringHasChinese() throws {
        let problems = try missingChinese(in: "Localizable") { key, _ in key }
        XCTAssertEqual(problems, [], problems.joined(separator: "\n"))
    }

    func testPermissionPromptsHaveChinese() throws {
        let strings = try catalog("InfoPlist")
        XCTAssertNotNil(strings["NSLocalNetworkUsageDescription"])
        XCTAssertNotNil(strings["NSAppleEventsUsageDescription"])
        let problems = try missingChinese(in: "InfoPlist") { _, _ in "" }
        XCTAssertEqual(problems, [], problems.joined(separator: "\n"))
    }
}
