import Foundation

public struct GuardStatus: Codable, Equatable, Sendable {
    public struct Entry: Codable, Equatable, Identifiable, Sendable {
        public let site: Site
        /// Nil means blocked.
        public let secondsLeft: Int?
        /// How long the site was unblocked for. Nil means blocked.
        public let secondsTotal: Int?
        public var id: String { site.id }

        public init(site: Site, secondsLeft: Int?, secondsTotal: Int? = nil) {
            self.site = site
            self.secondsLeft = secondsLeft
            self.secondsTotal = secondsTotal
        }
    }

    public let version: String
    public let entries: [Entry]
    /// Set when the daemon could not write the block.
    public let fault: String?
    /// Time the person used this Mac while every site on the list was blocked. Nil from an older daemon.
    public let secondsSaved: Int?
    /// Where the Mac is. Nil from an older daemon.
    public let place: Place?

    public init(version: String, entries: [Entry], fault: String?, secondsSaved: Int? = nil, place: Place? = nil) {
        self.place = place
        self.version = version
        self.entries = entries
        self.fault = fault
        self.secondsSaved = secondsSaved
    }
}

/// Replies carry an error message, or nil on success.
@objc public protocol GuardService {
    func status(reply: @escaping (Data?) -> Void)
    func addSites(_ inputs: [String], reply: @escaping (String?) -> Void)
    func unlock(_ siteID: String, minutes: Int, proof: Data, reply: @escaping (String?) -> Void)
    func relock(_ siteID: String, reply: @escaping (String?) -> Void)
    func removeSite(_ siteID: String, proof: Data, reply: @escaping (String?) -> Void)
    /// Says if the current network is home. The proof is necessary only to change "home" into "public".
    func setNetwork(isHome: Bool, proof: Data?, reply: @escaping (String?) -> Void)
    func uninstall(proof: Data, reply: @escaping (String?) -> Void)
}

public enum Shell {
    public static func quote(_ text: String) -> String {
        "'" + text.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    public static func appleScriptString(_ text: String) -> String {
        "\"" + text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }
}
