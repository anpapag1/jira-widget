import Foundation

public struct Transition: Equatable, Sendable {
    public let id: String
    public let name: String
    public let toName: String
    public let toCategory: String
}

/// Jira issue keys look like ABC-123; anything else must never reach a URL path.
public func isValidIssueKey(_ key: String) -> Bool {
    key.range(of: #"^[A-Za-z][A-Za-z0-9_]*-[0-9]+$"#, options: .regularExpression) != nil
}

public func nextCategory(after category: String) -> String? {
    switch category { case "new": "indeterminate"; case "indeterminate": "done"; default: nil }
}

public func parseTransitions(_ data: Data) throws -> [Transition] {
    struct Root: Decodable {
        struct T: Decodable {
            struct To: Decodable {
                struct Cat: Decodable { let key: String }
                let name: String; let statusCategory: Cat
            }
            let id: String; let name: String; let to: To
        }
        let transitions: [T]
    }
    do {
        return try JSONDecoder().decode(Root.self, from: data).transitions.map {
            Transition(id: $0.id, name: $0.name, toName: $0.to.name, toCategory: $0.to.statusCategory.key)
        }
    } catch { throw JiraError.decoding }
}

public func pickTransition(_ list: [Transition], from category: String) -> Transition? {
    guard let target = nextCategory(after: category) else { return nil }
    return list.first { $0.toCategory == target }
}
