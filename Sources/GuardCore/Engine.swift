import Foundation

/// Everything the engine does to the outside world. Tests replace this.
public protocol GuardSystem: AnyObject {
    func readHosts() throws -> String
    func writeHosts(_ contents: String) throws
    /// Returns at once. The system can take half a minute for this.
    func flushDNS()
    /// Real addresses from DNS, not from the hosts file. Must call back on the engine's queue.
    func lookUp(_ hosts: [String], done: @escaping (Set<String>) -> Void)
    /// Returns at once. Loads the rules if `reload` is true or if they are not active, and then ends open connections
    /// to the `dropping` addresses. Must call back on the engine's queue after the rules are loaded.
    func applyFirewall(_ rules: String, reload: Bool, dropping: Set<String>, done: @escaping (Error?) -> Void)
    /// Waits until all rules are gone.
    func clearFirewall() throws
    func loadSiteIDs() -> [String]
    func saveSiteIDs(_ ids: [String]) throws
    /// Seconds that keep counting during sleep and ignore changes to the system clock.
    func steadyTime() -> TimeInterval
    /// Time since the last key press, click or mouse movement.
    func secondsSinceInput() -> TimeInterval
    func loadSecondsSaved() -> TimeInterval
    func storeSecondsSaved(_ seconds: TimeInterval)
    /// The routers that this Mac is connected to. Empty without a network.
    func currentRouters() -> Set<String>
    /// Every router that the person named. True means home.
    func loadNetworks() -> [String: Bool]
    func saveNetworks(_ networks: [String: Bool]) throws
}

public enum GuardError: LocalizedError, Equatable {
    case unknownSite, badAddress(String), badDuration, notProven, noNetwork

    public var errorDescription: String? {
        switch self {
        case .unknownSite: return "That site is not on the block list."
        case .badAddress(let text): return "“\(text)” is not a website address that can be blocked."
        case .badDuration: return "Choose a time from \(Guard.minUnlockMinutes) to \(Guard.maxUnlockMinutes) minutes."
        case .notProven: return "The unlock challenge was not completed."
        case .noNetwork: return "This Mac is not connected to a network."
        }
    }
}

/// Decides what is blocked and keeps the system in that state. Call it from one queue only.
public final class Engine {
    private let system: GuardSystem
    private(set) public var sites: [Site]
    /// Kept in memory only. If the daemon restarts, every site is blocked again.
    private var deadlines: [String: TimeInterval] = [:]
    private var totals: [String: Int] = [:]
    private var addresses: [String: Set<String>] = [:]
    /// Addresses that are blocked for a short time to end connections that were open at relock.
    private var draining: [String: TimeInterval] = [:]
    /// Addresses whose open connections did not end yet. Once is enough: the rules stop new ones.
    private var undropped: Set<String> = []
    /// The last rules that the system got. Nil after a failure, so the next tick tries again.
    private var sentRules: String?
    private var nextFirewallCheck: TimeInterval = 0
    private var nextLookup: TimeInterval = 0
    private var hostsFault: String?
    private var firewallFault: String?
    public var fault: String? { hostsFault ?? firewallFault }
    private var secondsSaved: TimeInterval
    private var storedSecondsSaved: TimeInterval
    private var lastTick: TimeInterval?
    private var networks: [String: Bool]

    static let drainSeconds: TimeInterval = 20
    static let firewallCheckSeconds: TimeInterval = 60
    static let lookupSeconds: TimeInterval = 1800
    /// Without input for this long, the person is away. Short pauses, such as reading, still count.
    static let awaySeconds: TimeInterval = 300
    /// A longer gap between two ticks means that the Mac slept.
    static let longestTick: TimeInterval = 35
    static let calmSeconds: TimeInterval = 10
    /// From this pause on, the exact moment of a tick is not important.
    public static let calmPause = calmSeconds
    static let asleepSeconds: TimeInterval = 30
    static let storeSeconds: TimeInterval = 60

    public init(system: GuardSystem) {
        self.system = system
        sites = system.loadSiteIDs().compactMap(SiteCatalog.resolve)
        secondsSaved = system.loadSecondsSaved()
        storedSecondsSaved = secondsSaved
        networks = system.loadNetworks()
    }

    public var place: Place { Place(routers: system.currentRouters(), known: networks) }

    /// Home is the strict answer, so it is always accepted. To take it back, the person needs a challenge.
    public func setNetwork(isHome: Bool, proof: Proof?) throws {
        let routers = system.currentRouters()
        guard !routers.isEmpty else { throw GuardError.noNetwork }
        if !isHome, place == .home {
            guard let proof, proof.isValid(for: Phrase.uninstallTarget, at: .home) else { throw GuardError.notProven }
        }
        var updated = networks
        routers.forEach { updated[$0] = isHome }
        try system.saveNetworks(updated)
        networks = updated
    }

    public var blockedHosts: [String] {
        sites.filter { deadlines[$0.id] == nil }.flatMap(\.hosts)
    }

    public func status() -> GuardStatus {
        let now = system.steadyTime()
        return GuardStatus(version: Guard.version, entries: sites.map { site in
            GuardStatus.Entry(site: site, secondsLeft: deadlines[site.id].map { max(0, Int(($0 - now).rounded(.up))) },
                              secondsTotal: deadlines[site.id] == nil ? nil : totals[site.id])
        }, fault: fault, secondsSaved: Int(secondsSaved), place: place)
    }

    public func add(_ inputs: [String]) throws {
        var updated = sites
        for input in inputs {
            guard let site = SiteCatalog.resolve(input) else { throw GuardError.badAddress(input) }
            if !updated.contains(where: { $0.id == site.id }) { updated.append(site) }
        }
        try system.saveSiteIDs(updated.map(\.id))
        let added = updated.filter { site in !sites.contains { $0.id == site.id } }
        sites = updated
        added.forEach(drain)
        enforce(force: true)
    }

    public func unlock(_ id: String, minutes: Int, proof: Proof) throws {
        guard let site = sites.first(where: { $0.id == id }) else { throw GuardError.unknownSite }
        guard (Guard.minUnlockMinutes...Guard.maxUnlockMinutes).contains(minutes) else { throw GuardError.badDuration }
        guard proof.isValid(for: site, at: place) else { throw GuardError.notProven }
        deadlines[id] = system.steadyTime() + TimeInterval(minutes * 60)
        totals[id] = minutes * 60
        addresses[id, default: []].forEach { draining[$0] = nil }
        enforce(force: true)
    }

    public func relock(_ id: String) throws {
        guard let site = sites.first(where: { $0.id == id }) else { throw GuardError.unknownSite }
        guard deadlines.removeValue(forKey: id) != nil else { return }
        drain(site)
        enforce(force: true)
    }

    public func remove(_ id: String, proof: Proof) throws {
        guard let site = sites.first(where: { $0.id == id }) else { throw GuardError.unknownSite }
        guard proof.isValid(for: site, at: place) else { throw GuardError.notProven }
        let updated = sites.filter { $0.id != id }
        try system.saveSiteIDs(updated.map(\.id))
        sites = updated
        deadlines[id] = nil
        addresses[id]?.forEach { draining[$0] = nil }
        addresses[id] = nil
        enforce(force: true)
    }

    /// Takes every rule off the system. The caller removes the files.
    public func tearDown() throws {
        sites = []
        deadlines = [:]
        draining = [:]
        try system.writeHosts(HostsFile.removingSection(from: try system.readHosts()))
        try system.clearFirewall()
        system.flushDNS()
    }

    /// Seconds until the next tick is necessary. The caller also ticks when the hosts file changes.
    public func pauseBeforeTick() -> TimeInterval {
        let now = system.steadyTime()
        let calm = fault != nil ? 2 : system.secondsSinceInput() < Self.awaySeconds ? Self.calmSeconds : Self.asleepSeconds
        // An unlock ends exactly on time, and the short block of its addresses too.
        let ends = Array(deadlines.values) + Array(draining.values)
        return max(0.05, min(calm, (ends.min() ?? .infinity) - now))
    }

    /// Ends expired unlocks and repairs the block if something changed it.
    public func tick() {
        let now = system.steadyTime()
        countSavedTime(until: now)
        let expired = sites.filter { site in deadlines[site.id].map { $0 <= now } ?? false }
        for site in expired {
            deadlines[site.id] = nil
            drain(site)
        }
        enforce(force: !expired.isEmpty)
    }

    /// Counts time only while the person uses the Mac and no site on the list is open.
    private func countSavedTime(until now: TimeInterval) {
        defer { lastTick = now }
        guard let lastTick, now - lastTick <= Self.longestTick, !sites.isEmpty, deadlines.isEmpty,
              system.secondsSinceInput() < Self.awaySeconds else { return }
        secondsSaved += now - lastTick
        if secondsSaved - storedSecondsSaved >= Self.storeSeconds {
            system.storeSecondsSaved(secondsSaved)
            storedSecondsSaved = secondsSaved
        }
    }

    /// Editing the hosts file does not end connections that are already open. This does.
    private func drain(_ site: Site) {
        let until = system.steadyTime() + Self.drainSeconds
        addresses[site.id]?.forEach { draining[$0] = until }
        undropped.formUnion(addresses[site.id] ?? [])
        system.lookUp(site.hosts) { [weak self] found in
            guard let self, self.isBlocked(site.id) else { return }
            let new = found.subtracting(self.addresses[site.id] ?? [])
            guard !new.isEmpty else { return }
            self.addresses[site.id, default: []].formUnion(new)
            new.forEach { self.draining[$0] = until }
            self.undropped.formUnion(new)
            self.enforce(force: true)
        }
    }

    private func isBlocked(_ id: String) -> Bool {
        sites.contains { $0.id == id } && deadlines[id] == nil
    }

    private func enforce(force: Bool) {
        let now = system.steadyTime()
        do {
            let current = try system.readHosts()
            let wanted = HostsFile.applying(hosts: blockedHosts, to: current)
            if wanted != current {
                try system.writeHosts(wanted)
                system.flushDNS()
            }
            hostsFault = nil
        } catch {
            hostsFault = error.localizedDescription
        }

        let isUsed = system.secondsSinceInput() < Self.awaySeconds
        if now >= nextLookup, isUsed {
            nextLookup = now + Self.lookupSeconds
            for site in sites {
                system.lookUp(site.hosts) { [weak self] found in
                    // Keep old answers when the network is down.
                    guard let self, !found.isEmpty, self.sites.contains(where: { $0.id == site.id }) else { return }
                    self.addresses[site.id] = found
                }
            }
        }

        draining = draining.filter { $0.value > now }
        let open = sites.filter { deadlines[$0.id] != nil }
            .reduce(into: Set<String>()) { $0.formUnion(addresses[$1.id] ?? []) }
        let steady = sites.filter { deadlines[$0.id] == nil }
            .reduce(into: Set<String>()) { $0.formUnion(addresses[$1.id] ?? []) }
            .filter(PacketFilter.isOwned)
        // An open site wins if it shares an address with a blocked one.
        let rules = PacketFilter.rules(blocking: steady.union(draining.keys).subtracting(open))

        let reload = rules != sentRules
        var check = false
        if force || (now >= nextFirewallCheck && isUsed) {
            nextFirewallCheck = now + Self.firewallCheckSeconds
            check = !rules.isEmpty
        }
        let dropping = undropped.intersection(draining.keys).subtracting(open)
        guard reload || check || !dropping.isEmpty else { return }
        undropped = []
        sentRules = rules
        system.applyFirewall(rules, reload: reload, dropping: dropping) { [weak self] error in
            guard let self else { return }
            self.firewallFault = error?.localizedDescription
            if error != nil {
                self.sentRules = nil
                self.undropped.formUnion(dropping)
            }
        }
    }
}
