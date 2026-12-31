import Foundation
import GuardCore
import IOKit

/// File locations. A developer can point the daemon at a test folder, but only when it does not run as root.
struct Locations {
    let hosts: String
    let support: String
    let isTest: Bool

    static func current() -> Locations {
        if geteuid() != 0, let root = ProcessInfo.processInfo.environment["AG_TEST_ROOT"] {
            return Locations(hosts: root + "/hosts", support: root, isTest: true)
        }
        return Locations(hosts: "/private/etc/hosts", support: Guard.supportPath, isTest: false)
    }

    var sites: String { support + "/sites.json" }
    var requirement: String { support + "/client-requirement" }
    var secondsSaved: String { support + "/seconds-saved.json" }
    var networks: String { support + "/networks.json" }
    /// Only for tests: a file with the name of a made-up router.
    var testRouter: String { support + "/router" }
    var pfToken: String { support + "/pf-token" }
}

@discardableResult
func run(_ tool: String, _ arguments: [String], input: String? = nil) -> (code: Int32, output: String) {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: tool)
    process.arguments = arguments
    let output = Pipe(), stdin = Pipe()
    process.standardOutput = output
    process.standardError = output
    process.standardInput = input == nil ? FileHandle.nullDevice : stdin
    do { try process.run() } catch { return (-1, error.localizedDescription) }
    if let input {
        try? stdin.fileHandleForWriting.write(contentsOf: Data(input.utf8))
        try? stdin.fileHandleForWriting.close()
    }
    let data = output.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    return (process.terminationStatus, String(decoding: data, as: UTF8.self))
}

struct SystemFailure: LocalizedError {
    let errorDescription: String?
    init(_ text: String) { errorDescription = text }
}

enum Processes {
    /// macOS keeps only the first 16 characters of a name.
    static func ids(named name: String) -> [pid_t] {
        var query = [CTL_KERN, KERN_PROC, KERN_PROC_ALL]
        var size = 0
        guard sysctl(&query, 3, nil, &size, nil, 0) == 0 else { return [] }
        // Room for processes that start between the two calls.
        size += 256 * MemoryLayout<kinfo_proc>.stride
        var list = [kinfo_proc](repeating: kinfo_proc(), count: size / MemoryLayout<kinfo_proc>.stride)
        guard sysctl(&query, 3, &list, &size, nil, 0) == 0 else { return [] }
        return list.prefix(size / MemoryLayout<kinfo_proc>.stride).filter { entry in
            withUnsafeBytes(of: entry.kp_proc.p_comm) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) } == name
        }.map(\.kp_proc.p_pid)
    }

    static func signal(_ name: String, _ signal: Int32) { ids(named: name).forEach { kill($0, signal) } }
}

final class LiveSystem: GuardSystem {
    private let locations: Locations
    private let queue: DispatchQueue
    private let lookups = OperationQueue()
    /// System tools can hang for many seconds. They run here, so the daemon always answers the app at once.
    private let firewall = DispatchQueue(label: Guard.daemonLabel + ".firewall")
    private let connections = DispatchQueue(label: Guard.daemonLabel + ".connections")
    private let cache = DispatchQueue(label: Guard.daemonLabel + ".cache")

    init(locations: Locations, queue: DispatchQueue) {
        self.locations = locations
        self.queue = queue
        lookups.maxConcurrentOperationCount = 8
        lookups.qualityOfService = .utility
    }

    func readHosts() throws -> String {
        // A deleted hosts file is a way to remove the block, so treat it as empty and write it again.
        guard FileManager.default.fileExists(atPath: locations.hosts) else {
            return "127.0.0.1\tlocalhost\n255.255.255.255\tbroadcasthost\n::1             localhost\n"
        }
        // Latin-1 keeps every byte of an unusual file unchanged.
        return try String(contentsOfFile: locations.hosts, encoding: .isoLatin1)
    }

    func writeHosts(_ contents: String) throws {
        guard let data = contents.data(using: .isoLatin1) else { throw SystemFailure("The hosts file could not be encoded.") }
        // A locked file cannot be replaced, so unlock it. This starts no tool, because the daemon must not wait for one.
        var info = stat()
        let locked = UInt32(UF_IMMUTABLE | SF_IMMUTABLE | UF_APPEND | SF_APPEND)
        if stat(locations.hosts, &info) == 0, info.st_flags & locked != 0 { chflags(locations.hosts, info.st_flags & ~locked) }
        try data.write(to: URL(fileURLWithPath: locations.hosts), options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: locations.hosts)
    }

    func flushDNS() {
        // This one makes the change work. It starts no tool, because on a busy Mac a tool can need minutes to start.
        if !locations.isTest { Processes.signal("mDNSResponder", SIGHUP) }
        cache.async { [self] in
            if locations.isTest { pretendToBeSlow() } else { run("/usr/bin/dscacheutil", ["-flushcache"]) }
        }
    }

    func lookUp(_ hosts: [String], done: @escaping (Set<String>) -> Void) {
        lookups.addOperation { [queue] in
            // dig asks the DNS server directly, so it does not see our own hosts entries.
            let questions = hosts.flatMap { [$0, "A", $0, "AAAA"] }
            let result = run("/usr/bin/dig", ["+short", "+time=1", "+tries=1"] + questions)
            let found = result.output.split(separator: "\n").map(String.init).filter(PacketFilter.isPublic)
            queue.async { done(Set(found)) }
        }
    }

    func applyFirewall(_ rules: String, reload: Bool, dropping: Set<String>, done: @escaping (Error?) -> Void) {
        firewall.async { [self] in
            do {
                if reload || !firewallIsActive() {
                    if locations.isTest { pretendToBeSlow() }
                    try loadFirewall(rules)
                }
                // On its own queue: this takes a while, and the next change of the rules must not wait for it.
                if !dropping.isEmpty { connections.async { self.dropConnections(to: dropping) } }
                queue.async { done(nil) }
            } catch {
                queue.async { done(error) }
            }
        }
    }

    func clearFirewall() throws { try firewall.sync { try loadFirewall("") } }

    /// AG_TEST_SLOW: seconds that each system tool takes in a test.
    private func pretendToBeSlow() {
        if let seconds = ProcessInfo.processInfo.environment["AG_TEST_SLOW"].flatMap(Double.init) { Thread.sleep(forTimeInterval: seconds) }
    }

    private func loadFirewall(_ rules: String) throws {
        guard !locations.isTest else {
            try rules.write(toFile: locations.support + "/pf-rules", atomically: true, encoding: .utf8)
            return
        }
        let load = run("/sbin/pfctl", ["-q", "-a", PacketFilter.anchor, "-f", "-"], input: rules)
        guard load.code == 0 else { throw SystemFailure("The firewall rules did not load: \(load.output)") }
        if rules.isEmpty { releaseFirewall() } else { holdFirewall() }
    }

    /// macOS counts who needs the firewall. We hold one reference, so we never switch it off for others.
    private func holdFirewall() {
        let previous = try? String(contentsOfFile: locations.pfToken, encoding: .utf8)
        let output = run("/sbin/pfctl", ["-E"]).output
        if let line = output.split(separator: "\n").first(where: { $0.hasPrefix("Token : ") }) {
            try? line.dropFirst("Token : ".count).description
                .write(toFile: locations.pfToken, atomically: true, encoding: .utf8)
        }
        if let previous { run("/sbin/pfctl", ["-X", previous]) }
    }

    private func releaseFirewall() {
        guard let token = try? String(contentsOfFile: locations.pfToken, encoding: .utf8) else { return }
        run("/sbin/pfctl", ["-X", token])
        try? FileManager.default.removeItem(atPath: locations.pfToken)
    }

    private func firewallIsActive() -> Bool {
        guard !locations.isTest else { return true }
        return run("/sbin/pfctl", ["-s", "info"]).output.contains("Status: Enabled")
            && run("/sbin/pfctl", ["-a", PacketFilter.anchor, "-s", "rules"]).output.contains("block")
    }

    private func dropConnections(to addresses: Set<String>) {
        guard !locations.isTest else { return }
        let list = Array(addresses)
        let workers = min(8, list.count)
        DispatchQueue.concurrentPerform(iterations: workers) { worker in
            for index in stride(from: worker, to: list.count, by: workers) {
                run("/sbin/pfctl", ["-q", "-k", list[index].contains(":") ? "::/0" : "0.0.0.0/0", "-k", list[index]])
            }
        }
    }

    func loadSiteIDs() -> [String] {
        guard let data = FileManager.default.contents(atPath: locations.sites) else { return [] }
        return (try? JSONDecoder().decode([String].self, from: data)) ?? []
    }

    func saveSiteIDs(_ ids: [String]) throws {
        try JSONEncoder().encode(ids).write(to: URL(fileURLWithPath: locations.sites), options: .atomic)
    }

    func steadyTime() -> TimeInterval {
        // On macOS this clock counts sleep and ignores changes to the date and time.
        TimeInterval(clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW)) / 1_000_000_000
    }

    func secondsSinceInput() -> TimeInterval {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOHIDSystem"))
        guard service != 0 else { return .infinity }
        defer { IOObjectRelease(service) }
        let value = IORegistryEntryCreateCFProperty(service, "HIDIdleTime" as CFString, nil, 0)?.takeRetainedValue()
        guard let nanoseconds = value as? NSNumber else { return .infinity }
        return nanoseconds.doubleValue / 1_000_000_000
    }

    func loadSecondsSaved() -> TimeInterval {
        guard let data = FileManager.default.contents(atPath: locations.secondsSaved),
              let seconds = try? JSONDecoder().decode([Double].self, from: data).first, seconds.isFinite, seconds >= 0 else { return 0 }
        return seconds
    }

    func storeSecondsSaved(_ seconds: TimeInterval) {
        try? JSONEncoder().encode([seconds]).write(to: URL(fileURLWithPath: locations.secondsSaved), options: .atomic)
    }

    func currentRouters() -> Set<String> {
        guard locations.isTest else { return Router.current() }
        let name = (try? String(contentsOfFile: locations.testRouter, encoding: .utf8))?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return name.isEmpty ? [] : [name]
    }

    func loadNetworks() -> [String: Bool] {
        FileManager.default.contents(atPath: locations.networks).flatMap { try? JSONDecoder().decode([String: Bool].self, from: $0) } ?? [:]
    }

    func saveNetworks(_ networks: [String: Bool]) throws {
        try JSONEncoder().encode(networks).write(to: URL(fileURLWithPath: locations.networks), options: .atomic)
        // The address of a router can tell where a home is, so other accounts on this Mac cannot read it.
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: locations.networks)
    }
}
