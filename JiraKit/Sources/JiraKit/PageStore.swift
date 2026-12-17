import Foundation

/// Remembers which page of a widget's list is showing. Pure counters, no issue content.
public struct PageStore {
    let defaults: UserDefaults
    public init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    public static func pageCount(items: Int, perPage: Int) -> Int {
        max(1, (items + max(perPage, 1) - 1) / max(perPage, 1))
    }

    public func setPages(_ n: Int, key: String) { defaults.set(max(1, n), forKey: "pages.\(key)") }

    private func pages(_ key: String) -> Int { max(1, defaults.integer(forKey: "pages.\(key)")) }

    public func current(key: String) -> Int {
        min(max(defaults.integer(forKey: "page.\(key)"), 0), pages(key) - 1)
    }

    @discardableResult
    public func move(key: String, delta: Int) -> Int {
        let next = min(max(current(key: key) + delta, 0), pages(key) - 1)
        defaults.set(next, forKey: "page.\(key)")
        return next
    }
}

/// Deterministic 64-bit FNV-1a hash as hex. Swift's own hashValue changes on every launch.
public func stableKey(_ s: String) -> String {
    var h: UInt64 = 0xcbf29ce484222325
    for b in s.utf8 { h ^= UInt64(b); h = h &* 0x100000001b3 }
    return String(h, radix: 16)
}
