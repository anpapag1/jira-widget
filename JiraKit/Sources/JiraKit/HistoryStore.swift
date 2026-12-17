import Foundation

/// Rolling record of issue counts the widget has seen, used for the sparkline.
/// Holds only counts and timestamps, no credentials or issue content.
public struct HistoryStore {
    struct Point: Codable { let t: Double; let n: Int }
    let defaults: UserDefaults
    static let minGap: TimeInterval = 10 * 60
    static let cap = 40

    public init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    @discardableResult
    public func record(count: Int, key: String, now: Date = .now) -> [Int] {
        let k = "history.\(key)"
        var pts = (defaults.data(forKey: k).flatMap { try? JSONDecoder().decode([Point].self, from: $0) }) ?? []
        if let last = pts.last, now.timeIntervalSince1970 - last.t < Self.minGap {
            pts[pts.count - 1] = Point(t: last.t, n: count)
        } else {
            pts.append(Point(t: now.timeIntervalSince1970, n: count))
        }
        if pts.count > Self.cap { pts.removeFirst(pts.count - Self.cap) }
        if let d = try? JSONEncoder().encode(pts) { defaults.set(d, forKey: k) }
        return pts.map(\.n)
    }
}
