import XCTest
@testable import JiraKit

final class ModelsTests: XCTestCase {
    func testParsesFullIssue() throws {
        let json = """
        {"issues":[{"key":"ABC-1","fields":{"summary":"Fix login","status":{"name":"In Progress"},
        "priority":{"name":"High"},"assignee":{"displayName":"Ada Lovelace"},"duedate":"2026-12-20"}}],"total":7}
        """
        let r = try parseSearchResponse(Data(json.utf8))
        XCTAssertEqual(r.issues.count, 1)
        let i = r.issues[0]
        XCTAssertEqual(i.key, "ABC-1")
        XCTAssertEqual(i.summary, "Fix login")
        XCTAssertEqual(i.status, "In Progress")
        XCTAssertEqual(i.priority, "High")
        XCTAssertEqual(i.assigneeInitials, "AL")
        var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "UTC")!
        let c = cal.dateComponents([.year, .month, .day], from: try XCTUnwrap(i.dueDate))
        XCTAssertEqual([c.year, c.month, c.day], [2026, 12, 20])
        XCTAssertEqual(r.total, 7)
    }

    func testParsesIssueWithNulls() throws {
        let json = """
        {"issues":[{"key":"ABC-2","fields":{"summary":"No extras","status":{"name":"To Do"},
        "priority":null,"assignee":null,"duedate":null}}]}
        """
        let i = try parseSearchResponse(Data(json.utf8)).issues[0]
        XCTAssertEqual(i.summary, "No extras")
        XCTAssertNil(i.priority)
        XCTAssertNil(i.assigneeInitials)
        XCTAssertNil(i.dueDate)
    }

    func testParsesEmptyIssues() throws {
        let r = try parseSearchResponse(Data(#"{"issues":[]}"#.utf8))
        XCTAssertTrue(r.issues.isEmpty)
    }

    func testGarbageThrows() {
        XCTAssertThrowsError(try parseSearchResponse(Data("nope".utf8)))
    }
}
