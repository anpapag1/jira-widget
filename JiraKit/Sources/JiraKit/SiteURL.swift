import Foundation

public func normalizeSiteURL(_ raw: String) -> URL? {
    var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !s.isEmpty, !s.contains(" ") else { return nil }
    if !s.contains("://") { s = "https://" + s }
    guard let comps = URLComponents(string: s), let host = comps.host, host.contains(".") else { return nil }
    var out = URLComponents()
    out.scheme = "https"
    out.host = host
    out.port = comps.port
    return out.url
}
