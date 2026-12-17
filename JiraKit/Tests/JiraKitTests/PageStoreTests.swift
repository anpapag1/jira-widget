import XCTest
@testable import JiraKit

final class PageStoreTests: XCTestCase {
    var store: PageStore!

    override func setUp() { store = PageStore(defaults: UserDefaults(suiteName: "test.pages.\(UUID().uuidString)")!) }

    func testMoveClampsToRange() {
        store.setPages(4, key: "k")
        XCTAssertEqual(store.current(key: "k"), 0)
        XCTAssertEqual(store.move(key: "k", delta: 1), 1)
        XCTAssertEqual(store.move(key: "k", delta: 10), 3)
        XCTAssertEqual(store.move(key: "k", delta: -10), 0)
    }

    func testCurrentClampsWhenPagesShrink() {
        store.setPages(4, key: "k")
        _ = store.move(key: "k", delta: 3)
        store.setPages(2, key: "k")
        XCTAssertEqual(store.current(key: "k"), 1)
    }

    func testKeysAreIndependent() {
        store.setPages(3, key: "a"); store.setPages(3, key: "b")
        _ = store.move(key: "a", delta: 2)
        XCTAssertEqual(store.current(key: "b"), 0)
    }

    func testPagesFor() {
        XCTAssertEqual(PageStore.pageCount(items: 0, perPage: 6), 1)
        XCTAssertEqual(PageStore.pageCount(items: 6, perPage: 6), 1)
        XCTAssertEqual(PageStore.pageCount(items: 7, perPage: 6), 2)
        XCTAssertEqual(PageStore.pageCount(items: 30, perPage: 6), 5)
    }

    func testStableKeyIsDeterministicAndDistinct() {
        XCTAssertEqual(stableKey("project = A"), stableKey("project = A"))
        XCTAssertNotEqual(stableKey("project = A"), stableKey("project = B"))
        XCTAssertEqual(stableKey("abc"), "e71fa2190541574b") // FNV-1a 64
    }
}
