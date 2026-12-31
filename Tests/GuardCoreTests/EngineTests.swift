import XCTest
@testable import GuardCore

final class FakeSystem: GuardSystem {
    static let original = "127.0.0.1\tlocalhost\n::1             localhost\n"
    var hosts = FakeSystem.original
    var dns: [String: Set<String>] = [:]
    var rules = ""
    var ids: [String] = []
    var now: TimeInterval = 1000
    var active = true
    var dropped: Set<String> = []
    var writes = 0
    var failWrites = false

    func readHosts() throws -> String { hosts }
    func writeHosts(_ contents: String) throws {
        if failWrites { throw GuardError.unknownSite }
        hosts = contents
        writes += 1
    }
    func flushDNS() {}
    func lookUp(_ hosts: [String], done: @escaping (Set<String>) -> Void) {
        done(hosts.reduce(into: []) { $0.formUnion(dns[$1] ?? []) })
    }
    /// Set to true to leave the firewall unfinished, as when a system tool hangs.
    var firewallHangs = false
    var failFirewall = false
    var firewallCalls = 0
    func applyFirewall(_ rules: String, reload: Bool, dropping: Set<String>, done: @escaping (Error?) -> Void) {
        firewallCalls += 1
        if firewallHangs { return }
        if failFirewall { return done(GuardError.unknownSite) }
        if reload || !active {
            self.rules = rules
            active = true
        }
        dropped.formUnion(dropping)
        done(nil)
    }
    func clearFirewall() throws { rules = "" }
    func loadSiteIDs() -> [String] { ids }
    func saveSiteIDs(_ ids: [String]) throws { self.ids = ids }
    func steadyTime() -> TimeInterval { now }
    var idle: TimeInterval = 0
    var savedSeconds: TimeInterval = 0
    func secondsSinceInput() -> TimeInterval { idle }
    func loadSecondsSaved() -> TimeInterval { savedSeconds }
    func storeSecondsSaved(_ seconds: TimeInterval) { savedSeconds = seconds }
    var routers: Set<String> = ["cafe"]
    var networks = ["cafe": false]
    func currentRouters() -> Set<String> { routers }
    func loadNetworks() -> [String: Bool] { networks }
    func saveNetworks(_ networks: [String: Bool]) throws { self.networks = networks }
}

func spoken(_ name: String) -> Proof {
    Proof(method: .spoken, text: "I'm being naughty and I want to use \(name)")
}

final class EngineTests: XCTestCase {
    var system: FakeSystem!
    var engine: Engine!

    override func setUpWithError() throws {
        system = FakeSystem()
        system.dns = ["x.com": ["162.159.140.229"], "www.facebook.com": ["157.240.11.35"]]
        engine = Engine(system: system)
        try engine.add(SiteCatalog.defaultIDs)
    }

    func testBlocksEverythingAndKeepsOtherLines() {
        for host in ["www.linkedin.com", "x.com", "substack.com", "www.facebook.com", "www.youtube.com"] {
            XCTAssertTrue(system.hosts.contains("0.0.0.0\t\(host)\n"), host)
            XCTAssertTrue(system.hosts.contains("::\t\(host)\n"), host)
        }
        XCTAssertTrue(system.hosts.hasSuffix(FakeSystem.original))
        XCTAssertFalse(system.hosts.contains("accounts.youtube.com"))
    }

    func testUnlockOpensOneSiteAndExpires() throws {
        try engine.unlock("x", minutes: 10, proof: spoken("X"))
        XCTAssertFalse(system.hosts.contains("\tx.com\n"))
        XCTAssertTrue(system.hosts.contains("\twww.linkedin.com\n"))
        XCTAssertEqual(engine.status().entries.first { $0.id == "x" }?.secondsLeft, 600)

        system.now += 599
        engine.tick()
        XCTAssertFalse(system.hosts.contains("\tx.com\n"))
        system.now += 1
        engine.tick()
        XCTAssertTrue(system.hosts.contains("\tx.com\n"))
        XCTAssertTrue(system.dropped.contains("162.159.140.229"), "open connections must end")
    }

    func testSharedNetworkIsBlockedOnlyForAShortTime() throws {
        system.now += 60
        engine.tick()
        XCTAssertFalse(system.rules.contains("162.159.140.229"))
        XCTAssertTrue(system.rules.contains("157.240.11.35"), "Meta owns this address")
        try engine.unlock("x", minutes: 5, proof: spoken("X"))
        try engine.relock("x")
        XCTAssertTrue(system.rules.contains("162.159.140.229"))
        system.now += Engine.drainSeconds + 1
        engine.tick()
        XCTAssertFalse(system.rules.contains("162.159.140.229"))
    }

    /// The app opens a site when the challenge is passed, and sets the real time after that.
    func testSecondUnlockOnlyChangesTheTime() throws {
        try engine.unlock("x", minutes: 5, proof: spoken("X"))
        let open = system.hosts
        system.now += 60
        try engine.unlock("x", minutes: 30, proof: spoken("X"))
        XCTAssertEqual(system.hosts, open)
        XCTAssertEqual(engine.status().entries.first { $0.id == "x" }?.secondsLeft, 1800)
        XCTAssertEqual(engine.status().entries.first { $0.id == "x" }?.secondsTotal, 1800)
        system.now += 1799
        engine.tick()
        XCTAssertFalse(system.hosts.contains("\tx.com\n"))
        system.now += 1
        engine.tick()
        XCTAssertTrue(system.hosts.contains("\tx.com\n"))
    }

    func testUnlockLiftsFirewall() throws {
        try engine.unlock("facebook", minutes: 5, proof: spoken("Facebook"))
        XCTAssertFalse(system.rules.contains("157.240.11.35"))
    }

    func testRejectsBadUnlocks() {
        XCTAssertThrowsError(try engine.unlock("x", minutes: 61, proof: spoken("X")))
        XCTAssertThrowsError(try engine.unlock("x", minutes: 0, proof: spoken("X")))
        XCTAssertThrowsError(try engine.unlock("x", minutes: 5, proof: spoken("LinkedIn")))
        XCTAssertThrowsError(try engine.unlock("x", minutes: 5, proof: Proof(method: .written, text: "please")))
        XCTAssertThrowsError(try engine.unlock("nope", minutes: 5, proof: spoken("X")))
        XCTAssertTrue(system.hosts.contains("\tx.com\n"))
    }

    func testRepairsTampering() {
        let blocked = system.hosts
        system.hosts = FakeSystem.original
        engine.tick()
        XCTAssertEqual(system.hosts, blocked)

        system.hosts = blocked.replacingOccurrences(of: "0.0.0.0\tx.com\n", with: "")
        engine.tick()
        XCTAssertEqual(system.hosts, blocked)

        system.active = false
        system.now += 60
        engine.tick()
        XCTAssertTrue(system.active)
    }

    func testIdleTicksDoNotWrite() {
        let before = system.writes
        for _ in 0..<20 { system.now += 2; engine.tick() }
        XCTAssertEqual(system.writes, before)
    }

    func testRestartBlocksAgain() throws {
        try engine.unlock("x", minutes: 60, proof: spoken("X"))
        let restarted = Engine(system: system)
        restarted.tick()
        XCTAssertTrue(system.hosts.contains("\tx.com\n"))
    }

    func testRemoveNeedsProof() throws {
        XCTAssertThrowsError(try engine.remove("x", proof: spoken("YouTube")))
        try engine.remove("x", proof: spoken("X"))
        XCTAssertFalse(system.ids.contains("x"))
        XCTAssertFalse(system.hosts.contains("\tx.com\n"))
    }

    func testTearDownRestoresHostsExactly() throws {
        try engine.tearDown()
        XCTAssertEqual(system.hosts, FakeSystem.original)
        XCTAssertEqual(system.rules, "")
        engine.tick()
        XCTAssertEqual(system.hosts, FakeSystem.original)
    }

    func testReportsFault() {
        system.hosts = FakeSystem.original
        system.failWrites = true
        engine.tick()
        XCTAssertNotNil(engine.status().fault)
    }

    func testConnectionsEndOnceForEachBlock() throws {
        try engine.unlock("x", minutes: 5, proof: spoken("X"))
        try engine.relock("x")
        XCTAssertTrue(system.dropped.contains("162.159.140.229"))
        system.dropped = []
        for _ in 0..<5 { system.now += 2; engine.tick() }
        XCTAssertEqual(system.dropped, [], "one time is enough")
        try engine.unlock("x", minutes: 5, proof: spoken("X"))
        try engine.relock("x")
        XCTAssertTrue(system.dropped.contains("162.159.140.229"), "the next block ends them again")
    }

    func testConnectionsEndAfterAFirewallFailure() throws {
        try engine.unlock("x", minutes: 5, proof: spoken("X"))
        system.dropped = []
        system.failFirewall = true
        try engine.relock("x")
        XCTAssertEqual(system.dropped, [])
        system.failFirewall = false
        system.now += 2
        engine.tick()
        XCTAssertTrue(system.dropped.contains("162.159.140.229"))
    }

    func testSleepsUntilSomethingIsNecessary() throws {
        system.now += 60
        engine.tick()
        XCTAssertEqual(engine.pauseBeforeTick(), Engine.calmSeconds)
        try engine.unlock("x", minutes: 1, proof: spoken("X"))
        XCTAssertEqual(engine.pauseBeforeTick(), Engine.calmSeconds)
        system.now += 57
        XCTAssertEqual(engine.pauseBeforeTick(), 3, accuracy: 0.001)
        system.now += 3
        engine.tick()
        XCTAssertTrue(system.hosts.contains("\tx.com\n"))
        system.now += 60
        engine.tick()
        system.idle = 400
        XCTAssertEqual(engine.pauseBeforeTick(), Engine.asleepSeconds)
        let calls = system.firewallCalls
        for _ in 0..<10 { system.now += Engine.asleepSeconds; engine.tick() }
        XCTAssertEqual(system.firewallCalls, calls, "nobody uses the Mac")
        system.idle = 0
        engine.tick()
        XCTAssertGreaterThan(system.firewallCalls, calls)
    }

    func testSlowFirewallDoesNotDelayTheAnswer() throws {
        try engine.unlock("x", minutes: 10, proof: spoken("X"))
        system.firewallHangs = true
        try engine.relock("x")
        XCTAssertNil(engine.status().entries.first { $0.id == "x" }?.secondsLeft)
        XCTAssertTrue(system.hosts.contains("\tx.com\n"))
        let calls = system.firewallCalls
        system.now += 2
        engine.tick()
        XCTAssertEqual(system.firewallCalls, calls, "the same rules are not sent again while the first call runs")
    }

    func testFirewallFaultIsReportedAndRepaired() throws {
        system.failFirewall = true
        try engine.unlock("facebook", minutes: 5, proof: spoken("Facebook"))
        XCTAssertNotNil(engine.status().fault)
        system.failFirewall = false
        system.now += 2
        engine.tick()
        XCTAssertNil(engine.status().fault)
        XCTAssertFalse(system.rules.contains("157.240.11.35"))
    }

    func testStatusHasTheFullTime() throws {
        try engine.unlock("x", minutes: 10, proof: spoken("X"))
        system.now += 60
        let entry = engine.status().entries.first { $0.id == "x" }
        XCTAssertEqual(entry?.secondsTotal, 600)
        XCTAssertEqual(entry?.secondsLeft, 540)
        XCTAssertNil(engine.status().entries.first { $0.id == "linkedin" }?.secondsTotal)
    }

    func testCountsSavedTime() throws {
        func use(_ seconds: Int) { for _ in 0..<seconds / 2 { system.now += 2; engine.tick() } }
        engine.tick()
        use(120)
        XCTAssertEqual(engine.status().secondsSaved, 120)
        XCTAssertEqual(system.savedSeconds, 120)

        system.idle = 400
        use(120)
        XCTAssertEqual(engine.status().secondsSaved, 120, "away from the Mac")

        system.idle = 0
        system.now += 3600
        engine.tick()
        XCTAssertEqual(engine.status().secondsSaved, 120, "the Mac slept")

        try engine.unlock("x", minutes: 1, proof: spoken("X"))
        use(58)
        XCTAssertEqual(engine.status().secondsSaved, 120, "a site is open")
        try engine.relock("x")
        use(60)
        XCTAssertEqual(engine.status().secondsSaved, 180)
        XCTAssertEqual(Engine(system: system).status().secondsSaved, 180, "kept after a restart")
    }

    func testCustomSite() throws {
        try engine.add(["https://News.YCombinator.com/news?p=2"])
        XCTAssertTrue(system.hosts.contains("0.0.0.0\tnews.ycombinator.com\n"))
        XCTAssertThrowsError(try engine.add(["evil.com\n1.2.3.4 bank.com"]))
        XCTAssertThrowsError(try engine.add(["apple.com"]))
    }

    func testVoiceWorksOnlyInPublic() throws {
        for routers in [["home"], ["cafe", "home"], ["unknown"], []] as [Set<String>] {
            system.networks = ["cafe": false, "home": true]
            system.routers = routers
            engine = Engine(system: system)
            XCTAssertThrowsError(try engine.unlock("x", minutes: 5, proof: spoken("X")), "\(routers)")
            // Taking a site off the list must not be the easy way in.
            XCTAssertThrowsError(try engine.remove("x", proof: spoken("X")), "\(routers)")
            XCTAssertFalse(spoken("everything").isValidForUninstall(at: engine.place))
            try engine.unlock("x", minutes: 5, proof: Proof(method: .written, text: RulesTests.post))
            try engine.relock("x")
            try engine.unlock("x", minutes: 5, proof: Proof(method: .coded, text: "const total = items.length;"))
        }
        system.routers = ["cafe"]
        XCTAssertEqual(engine.place, .away)
        try engine.unlock("x", minutes: 5, proof: spoken("X"))
    }

    func testHomeIsHardToTakeBack() throws {
        system.routers = ["new"]
        XCTAssertEqual(engine.place, .new)
        try engine.setNetwork(isHome: false, proof: nil)
        XCTAssertEqual(engine.place, .away)
        try engine.setNetwork(isHome: true, proof: nil)
        XCTAssertEqual(engine.status().place, .home)
        XCTAssertThrowsError(try engine.setNetwork(isHome: false, proof: nil))
        XCTAssertThrowsError(try engine.setNetwork(isHome: false, proof: spoken("everything")))
        XCTAssertEqual(Engine(system: system).place, .home)
        try engine.setNetwork(isHome: false, proof: Proof(method: .written, text: RulesTests.post))
        XCTAssertEqual(engine.place, .away)
        system.routers = []
        XCTAssertThrowsError(try engine.setNetwork(isHome: true, proof: nil))
    }
}
