import XCTest
@testable import JiraKit

final class PreferencesStoreTests: XCTestCase {
    private func tempFile() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString).appendingPathComponent("settings.json")
    }

    func testMissingFileGivesNoDefaultTheme() {
        XCTAssertNil(PreferencesStore(file: tempFile()).load().defaultTheme)
    }

    func testSavedDefaultThemeRoundTrips() throws {
        let store = PreferencesStore(file: tempFile())
        try store.save(Preferences(defaultTheme: "sunset"))
        XCTAssertEqual(store.load().defaultTheme, "sunset")
    }

    func testCorruptFileFallsBackToDefaults() throws {
        let f = tempFile()
        try FileManager.default.createDirectory(at: f.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: f)
        XCTAssertNil(PreferencesStore(file: f).load().defaultTheme)
    }

    func testSettingsFileSitsNextToCredentials() {
        let c = URL(fileURLWithPath: "/Users/x/Library/Application Support/JiraWidget/credentials.json")
        XCTAssertEqual(PreferencesStore.settingsURL(besideCredentials: c).path,
                       "/Users/x/Library/Application Support/JiraWidget/settings.json")
    }
}
