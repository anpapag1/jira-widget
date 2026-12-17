import XCTest
@testable import JiraKit

final class SortGroupTests: XCTestCase {
    private func day(_ d: Int) -> Date {
        var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!
        return c.date(from: DateComponents(year: 2026, month: 12, day: d))!
    }

    private func issue(_ key: String, status: String = "To Do", cat: String = "new",
                       priority: String? = nil, due: Date? = nil) -> JiraIssue {
        JiraIssue(key: key, summary: key, status: status, statusCategory: cat, priority: priority,
                  assigneeInitials: nil, dueDate: due)
    }

    func testJiraOrderIsUnchanged() {
        let list = [issue("B"), issue("A")]
        XCTAssertEqual(sortIssues(list, by: .jira).map(\.key), ["B", "A"])
    }

    func testDueDateSoonestFirstUndatedLastStable() {
        let list = [issue("none1"), issue("late", due: day(30)), issue("soon", due: day(18)), issue("none2")]
        XCTAssertEqual(sortIssues(list, by: .dueDate).map(\.key), ["soon", "late", "none1", "none2"])
    }

    func testPriorityHighestFirstUnknownLast() {
        let list = [issue("low", priority: "Low"), issue("none"), issue("hi", priority: "Highest"),
                    issue("med", priority: "Medium"), issue("high", priority: "High")]
        XCTAssertEqual(sortIssues(list, by: .priority).map(\.key), ["hi", "high", "med", "low", "none"])
    }

    func testStatusOrdersInProgressThenToDoThenDone() {
        let list = [issue("d", status: "Done", cat: "done"), issue("t"), issue("p", status: "In Progress", cat: "indeterminate")]
        XCTAssertEqual(sortIssues(list, by: .status).map(\.key), ["p", "t", "d"])
    }

    func testNoGroupingGivesPlainIssues() {
        let items = buildItems([issue("a"), issue("b")], groupByStatus: false)
        XCTAssertEqual(items.count, 2)
        XCTAssertEqual(items.compactMap(\.issue).map(\.key), ["a", "b"])
    }

    func testGroupingInsertsOneHeaderPerStatusInStatusOrder() {
        let list = [issue("t1"), issue("p1", status: "In Progress", cat: "indeterminate"),
                    issue("t2"), issue("d1", status: "Done", cat: "done")]
        let items = buildItems(list, groupByStatus: true)
        let described = items.map { $0.header ?? $0.issue!.key }
        XCTAssertEqual(described, ["IN PROGRESS", "p1", "TO DO", "t1", "t2", "DONE", "d1"])
    }

    func testEmptyListHasNoItems() {
        XCTAssertTrue(buildItems([], groupByStatus: true).isEmpty)
    }
}
