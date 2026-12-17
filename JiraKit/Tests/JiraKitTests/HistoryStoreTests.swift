import XCTest
@testable import JiraKit

final class HistoryStoreTests: XCTestCase {
    var defaults: UserDefaults!
    var store: HistoryStore!
    let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    override func setUp() {
        defaults = UserDefaults(suiteName: "test.history.\(UUID().uuidString)")!
        store = HistoryStore(defaults: defaults)
    }

    func testRecordsAndReturnsCounts() {
        XCTAssertEqual(store.record(count: 3, key: "a", now: t0), [3])
        XCTAssertEqual(store.record(count: 5, key: "a", now: t0.addingTimeInterval(20 * 60)), [3, 5])
    }

    func testIgnoresRecordsWithinTenMinutesButKeepsLatestValue() {
        _ = store.record(count: 3, key: "a", now: t0)
        XCTAssertEqual(store.record(count: 4, key: "a", now: t0.addingTimeInterval(5 * 60)), [4])
    }

    func testKeysAreIndependent() {
        _ = store.record(count: 3, key: "a", now: t0)
        XCTAssertEqual(store.record(count: 9, key: "b", now: t0), [9])
    }

    func testCapsAtFortyPoints() {
        var out: [Int] = []
        for i in 0..<50 { out = store.record(count: i, key: "a", now: t0.addingTimeInterval(Double(i) * 1200)) }
        XCTAssertEqual(out.count, 40)
        XCTAssertEqual(out.last, 49)
        XCTAssertEqual(out.first, 10)
    }
}
