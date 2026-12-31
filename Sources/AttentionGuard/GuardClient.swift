import Foundation
import GuardCore

struct GuardFailure: LocalizedError {
    let errorDescription: String?
    init(_ text: String) { errorDescription = text }
}

/// Talks to the root daemon.
final class GuardClient: @unchecked Sendable {
    private var connection: NSXPCConnection?
    private let lock = NSLock()

    private func service(onError: @escaping (Error) -> Void) -> GuardService? {
        lock.lock()
        defer { lock.unlock() }
        if connection == nil {
            var options: NSXPCConnection.Options = .privileged
            #if DEBUG
            if ProcessInfo.processInfo.environment["AG_TEST_ROOT"] != nil { options = [] }
            #endif
            let new = NSXPCConnection(machServiceName: Guard.daemonLabel, options: options)
            new.remoteObjectInterface = NSXPCInterface(with: GuardService.self)
            let drop: () -> Void = { [weak self, weak new] in
                guard let self else { return }
                self.lock.lock()
                if self.connection === new { self.connection = nil }
                self.lock.unlock()
            }
            new.invalidationHandler = drop
            new.interruptionHandler = drop
            new.resume()
            connection = new
        }
        return connection?.remoteObjectProxyWithErrorHandler(onError) as? GuardService
    }

    func status() async -> GuardStatus? {
        await withCheckedContinuation { done in
            let once = Once(done)
            guard let service = service(onError: { _ in once.resume(nil) }) else { return once.resume(nil) }
            service.status { data in
                once.resume(data.flatMap { try? JSONDecoder().decode(GuardStatus.self, from: $0) })
            }
        }
    }

    private func call(_ action: (GuardService, @escaping (String?) -> Void) -> Void) async throws {
        let problem: String? = await withCheckedContinuation { done in
            let once = Once(done)
            let lost = "The guard did not answer. Try again."
            guard let service = service(onError: { _ in once.resume(lost) }) else { return once.resume(lost) }
            action(service) { once.resume($0) }
        }
        if let problem { throw GuardFailure(problem) }
    }

    func add(_ inputs: [String]) async throws { try await call { $0.addSites(inputs, reply: $1) } }
    func relock(_ id: String) async throws { try await call { $0.relock(id, reply: $1) } }

    func unlock(_ id: String, minutes: Int, proof: Proof) async throws {
        let data = try JSONEncoder().encode(proof)
        try await call { $0.unlock(id, minutes: minutes, proof: data, reply: $1) }
    }

    func remove(_ id: String, proof: Proof) async throws {
        let data = try JSONEncoder().encode(proof)
        try await call { $0.removeSite(id, proof: data, reply: $1) }
    }

    func setNetwork(isHome: Bool, proof: Proof? = nil) async throws {
        let data = try proof.map { try JSONEncoder().encode($0) }
        try await call { $0.setNetwork(isHome: isHome, proof: data, reply: $1) }
    }

    func uninstall(proof: Proof) async throws {
        let data = try JSONEncoder().encode(proof)
        try await call { $0.uninstall(proof: data, reply: $1) }
    }
}

/// A lost connection and a reply can both arrive. Only the first one counts.
private final class Once<Value>: @unchecked Sendable {
    private var continuation: CheckedContinuation<Value, Never>?
    private let lock = NSLock()
    init(_ continuation: CheckedContinuation<Value, Never>) { self.continuation = continuation }
    func resume(_ value: Value) {
        lock.lock()
        let waiting = continuation
        continuation = nil
        lock.unlock()
        waiting?.resume(returning: value)
    }
}
