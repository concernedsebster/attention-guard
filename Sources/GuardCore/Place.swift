/// Where the Mac is. The guard knows this from the router, and not from GPS or the name of the Wi-Fi network,
/// because macOS shows those only to apps with permission for the location.
public enum Place: String, Codable, Equatable, Sendable {
    /// The person said that this network is home.
    case home
    /// The person said that this network is a public one.
    case away
    /// The person did not say yet what this network is.
    case new
    /// There is no network, or its router has no address that the guard can see.
    case offline

    /// The sentence works because other people can hear it. So it counts only where other people are.
    public var allowsVoice: Bool { self == .away }

    public init(routers: Set<String>, known: [String: Bool]) {
        if routers.isEmpty {
            self = .offline
        } else if routers.contains(where: { known[$0] == true }) {
            self = .home
        } else {
            self = routers.contains { known[$0] == nil } ? .new : .away
        }
    }
}
