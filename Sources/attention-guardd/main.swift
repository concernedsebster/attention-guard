import Foundation
import GuardCore

final class Service: NSObject, GuardService, NSXPCListenerDelegate {
    private let queue: DispatchQueue
    private let engine: Engine
    private let locations: Locations
    /// Plans the next tick. An action can change when it is necessary.
    var afterAction: () -> Void = {}

    init(queue: DispatchQueue, engine: Engine, locations: Locations) {
        self.queue = queue
        self.engine = engine
        self.locations = locations
    }

    func listener(_ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection) -> Bool {
        connection.exportedInterface = NSXPCInterface(with: GuardService.self)
        connection.exportedObject = self
        connection.resume()
        return true
    }

    private func perform(_ reply: @escaping (String?) -> Void, _ action: @escaping () throws -> Void) {
        queue.async {
            do { try action(); reply(nil) } catch { reply(error.localizedDescription) }
            self.afterAction()
        }
    }

    private func decode(_ proof: Data) throws -> Proof {
        guard let proof = try? JSONDecoder().decode(Proof.self, from: proof) else { throw GuardError.notProven }
        return proof
    }

    func status(reply: @escaping (Data?) -> Void) {
        queue.async { reply(try? JSONEncoder().encode(self.engine.status())) }
    }

    func addSites(_ inputs: [String], reply: @escaping (String?) -> Void) {
        perform(reply) { try self.engine.add(inputs) }
    }

    func unlock(_ siteID: String, minutes: Int, proof: Data, reply: @escaping (String?) -> Void) {
        perform(reply) { try self.engine.unlock(siteID, minutes: minutes, proof: self.decode(proof)) }
    }

    func relock(_ siteID: String, reply: @escaping (String?) -> Void) {
        perform(reply) { try self.engine.relock(siteID) }
    }

    func removeSite(_ siteID: String, proof: Data, reply: @escaping (String?) -> Void) {
        perform(reply) { try self.engine.remove(siteID, proof: self.decode(proof)) }
    }

    func setNetwork(isHome: Bool, proof: Data?, reply: @escaping (String?) -> Void) {
        perform(reply) { try self.engine.setNetwork(isHome: isHome, proof: proof.map(self.decode)) }
    }

    func uninstall(proof: Data, reply: @escaping (String?) -> Void) {
        perform(reply) {
            guard try self.decode(proof).isValidForUninstall(at: self.engine.place) else { throw GuardError.notProven }
            try self.engine.tearDown()
            guard !self.locations.isTest else { return }
            Installer.removeFiles()
            // Let the reply leave first. This command also ends the current process.
            self.queue.asyncAfter(deadline: .now() + 0.5) {
                run("/bin/launchctl", ["bootout", "system/" + Guard.daemonLabel])
                exit(0)
            }
        }
    }
}

func runDaemon() throws -> Never {
    let locations = Locations.current()
    guard geteuid() == 0 || locations.isTest else { throw SystemFailure("The guard must run as root.") }

    let queue = DispatchQueue(label: Guard.daemonLabel)
    let engine = Engine(system: LiveSystem(locations: locations, queue: queue))
    let service = Service(queue: queue, engine: engine, locations: locations)

    let listener = NSXPCListener(machServiceName: Guard.daemonLabel)
    listener.setConnectionCodeSigningRequirement(try String(contentsOfFile: locations.requirement, encoding: .utf8))
    listener.delegate = service
    listener.resume()

    // The daemon sleeps until there is something to do: the hosts file changed, an unlock ends, or a slow regular check.
    let timer = DispatchSource.makeTimerSource(queue: queue)
    let plan = {
        let pause = engine.pauseBeforeTick()
        timer.schedule(deadline: .now() + pause, leeway: .milliseconds(pause >= Engine.calmPause ? 2000 : 50))
    }
    timer.setEventHandler { engine.tick(); plan() }
    timer.schedule(deadline: .now())
    timer.resume()
    service.afterAction = plan
    let watcher = FileWatcher(path: locations.hosts, queue: queue) { engine.tick(); plan() }

    withExtendedLifetime((listener, timer, service, watcher)) { dispatchMain() }
}

let arguments = CommandLine.arguments
do {
    switch arguments.dropFirst().first {
    case "run":
        try runDaemon()
    case "install" where arguments.count >= 3:
        // The answer about the network can come before the sites.
        let answer = arguments.dropFirst(3).first.flatMap { ["--home": true, "--away": false][$0] }
        try Installer.install(app: arguments[2], sites: Array(arguments.dropFirst(answer == nil ? 3 : 4)), isHome: answer)
    case "requirement" where arguments.count == 3:
        print(try Installer.requirement(forAppAt: arguments[2]))
    default:
        print("Attention Guard \(Guard.version). This program is managed by the Attention Guard app.")
    }
} catch {
    FileHandle.standardError.write(Data((error.localizedDescription + "\n").utf8))
    exit(1)
}
