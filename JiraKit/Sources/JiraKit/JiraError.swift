import Foundation

public enum JiraError: Error, Equatable, Sendable {
    case noCredentials
    case unauthorized
    case badQuery(String)
    case offline
    case server(Int)
    case decoding
    case noTransition

    public var userMessage: String {
        switch self {
        case .noCredentials: "Add your Jira login in the JiraWidget app"
        case .unauthorized: "Jira rejected the login (check email and API token)"
        case .badQuery(let m): m
        case .offline: "Can't reach Jira"
        case .server(let c): "Jira error \(c)"
        case .decoding: "Unexpected response from Jira"
        case .noTransition: "No next status available for this ticket"
        }
    }
}
