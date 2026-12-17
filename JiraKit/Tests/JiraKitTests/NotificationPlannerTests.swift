import XCTest
@testable import JiraKit

final class NotificationPlannerTests: XCTestCase {
    private var cal: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }
    private let now = Date(timeIntervalSince1970: 1_797_000_000)   // 2026-12-11 or so; day math uses `now`

    private func issue(_ key: String, due: Date? = nil) -> JiraIssue {
        JiraIssue(key: key, summary: "Sum \(key)", status: "To Do", priority: nil, assigneeInitials: nil, dueDate: due)
    }

    func testFirstRunOnlyBaselinesAndNotifiesNothing() {
        let plan = planNotifications(current: [issue("A-1"), issue("A-2")], state: nil, now: now, calendar: cal)
        XCTAssertTrue(plan.notifications.isEmpty)
        XCTAssertEqual(plan.state.knownKeys, ["A-1", "A-2"])
    }

    func testNewlyAssignedIssueNotifiesOnce() {
        var state = NotificationState(knownKeys: ["A-1"], dueNotified: [])
        let first = planNotifications(current: [issue("A-1"), issue("A-2")], state: state, now: now, calendar: cal)
        XCTAssertEqual(first.notifications.map(\.issueKey), ["A-2"])
        XCTAssertEqual(first.notifications.first?.kind, .assigned)
        state = first.state
        let second = planNotifications(current: [issue("A-1"), issue("A-2")], state: state, now: now, calendar: cal)
        XCTAssertTrue(second.notifications.isEmpty)
    }

    func testIssueLeavingAndReturningNotifiesAgain() {
        let s1 = planNotifications(current: [issue("A-1")], state: NotificationState(knownKeys: ["A-1"], dueNotified: []), now: now, calendar: cal)
        let gone = planNotifications(current: [], state: s1.state, now: now, calendar: cal)
        let back = planNotifications(current: [issue("A-1")], state: gone.state, now: now, calendar: cal)
        XCTAssertEqual(back.notifications.map(\.issueKey), ["A-1"])
    }

    func testDueTodayNotifiesOncePerDay() {
        let today = cal.startOfDay(for: now)   // due dates are UTC-midnight day values
        let state = NotificationState(knownKeys: ["A-1"], dueNotified: [])
        let first = planNotifications(current: [issue("A-1", due: today)], state: state, now: now, calendar: cal)
        XCTAssertEqual(first.notifications.map(\.kind), [.dueToday])
        let second = planNotifications(current: [issue("A-1", due: today)], state: first.state, now: now, calendar: cal)
        XCTAssertTrue(second.notifications.isEmpty)
    }

    func testNotDueTodayIsQuiet() {
        let tomorrow = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: now))!
        let state = NotificationState(knownKeys: ["A-1"], dueNotified: [])
        XCTAssertTrue(planNotifications(current: [issue("A-1", due: tomorrow)], state: state, now: now, calendar: cal).notifications.isEmpty)
    }

    func testNewIssueDueTodayGivesOneNotificationNotTwo() {
        let today = cal.startOfDay(for: now)
        let state = NotificationState(knownKeys: [], dueNotified: [])
        let plan = planNotifications(current: [issue("A-9", due: today)], state: state, now: now, calendar: cal)
        XCTAssertEqual(plan.notifications.count, 1)
    }

    func testStateRoundTripsThroughJSON() throws {
        let s = NotificationState(knownKeys: ["A-1"], dueNotified: ["A-1@2026-12-11"])
        XCTAssertEqual(try JSONDecoder().decode(NotificationState.self, from: JSONEncoder().encode(s)), s)
    }
}
