import AppKit
import GuardCore
import Observation
import SwiftUI

@MainActor @Observable
final class AppModel {
    enum Phase: Equatable {
        case loading
        /// The daemon is not on this Mac.
        case setup
        /// The daemon is there but was installed by a different copy or version of the app.
        case repair
        case ready(GuardStatus)
    }

    var phase: Phase = .loading
    /// The sheet over the window.
    var panel: Panel? {
        didSet {
            guard panel != oldValue else { return }
            switch panel {
            case .pick:
                warmUp()
            case .way:
                if oldValue != .pick { warmUp() }
            case .challenge:
                if oldValue == nil { capture = Capture() }
            case nil:
                capture.close()
                if let opening, opening.studio == nil { takeBack() }
            }
        }
    }
    private(set) var capture = Capture()
    /// The window for writing and coding.
    var studio: Studio? {
        didSet {
            // The person closed the window and did not choose a time.
            if let opening, let old = opening.studio, studio?.id != old { takeBack() }
        }
    }
    /// The site that is already open while the person chooses the time.
    private var opening: Opening?

    private struct Opening {
        let site: Site
        /// The window that asked. Nil for the sheet with the camera.
        let studio: UUID?
        let isOpen: Task<Bool, Never>
    }

    /// If the app ends before the person chooses, the daemon blocks the site again after this time.
    static let openingMinutes = 5
    let journal = Journal()

    /// Starts the slow parts early, so the camera is on when the person chooses to speak.
    private func warmUp() {
        capture.close()
        capture = Capture()
        if place.allowsVoice { capture.warmUp() }
    }

    func open(_ kind: Journal.Entry.Kind, for goal: ChallengeGoal) {
        panel = nil
        studio = Studio(goal: goal, kind: kind)
    }

    var place: Place {
        if case .ready(let status) = phase { return status.place ?? .offline }
        return .offline
    }
    /// True from the click on the lock until the sheet covers it.
    private(set) var isUnlocking = false
    /// The change that is on its way. The lock is closed during a change, and then shows the result.
    private(set) var change: Change?

    enum Change: Equatable {
        case unblock(Site), block(Site)

        var site: Site { switch self { case .unblock(let site), .block(let site): return site } }
        var title: String { switch self {
        case .unblock(let site): return "Unblocking \(site.name)"
        case .block(let site): return "Blocking \(site.name)"
        } }
    }

    /// True for a moment after a site is unblocked.
    private(set) var justUnblocked = false

    /// What the large lock shows. It closes again after an unblock, because it is the button to unblock the next site.
    var isLockOpen: Bool { change == nil && (isUnlocking || justUnblocked || (blockedEntries.isEmpty && !entries.isEmpty)) }
    var message: String?
    let swipe = RowSwipe()
    private let client = GuardClient()
    private var misses = 0
    #if DEBUG
    /// Stops updates from the daemon while the screens are drawn.
    var isFrozen = false
    #endif

    var entries: [GuardStatus.Entry] {
        if case .ready(let status) = phase { return status.entries }
        return []
    }

    var isReady: Bool { if case .ready = phase { return true } else { return false } }

    var blockedEntries: [GuardStatus.Entry] { entries.filter { $0.secondsLeft == nil } }

    var openEntries: [GuardStatus.Entry] { entries.filter { $0.secondsLeft != nil } }

    /// Opens the lock, and then asks which site to unblock.
    func startUnlock() {
        guard !isUnlocking, change == nil, panel == nil, !blockedEntries.isEmpty else { return }
        isUnlocking = true
        Sounds.unlock.play()
        Task {
            // Just long enough to see the lock jump open. The sheet needs a moment to come down too.
            try? await Task.sleep(for: .milliseconds(150))
            // The menu can open another sheet in the meantime.
            if panel == nil { panel = .pick }
            // The sheet covers the lock now. Close it, so it can open again when the site is unblocked.
            try? await Task.sleep(for: .milliseconds(500))
            isUnlocking = false
        }
    }

    @ObservationIgnored private var watcher: Task<Void, Never>?

    func restartWatch() {
        watcher?.cancel()
        watcher = Task { [weak self] in
            while !Task.isCancelled, let self {
                await self.refresh()
                let pause = self.pollPause
                try? await Task.sleep(for: pause, tolerance: pause / 10)
            }
        }
    }

    /// How long to wait before the next question to the daemon. Only a countdown that somebody sees needs every second.
    /// Everything that the person does here also asks at once.
    private var pollPause: Duration {
        guard isReady else { return .seconds(1) }
        guard NSApp?.occlusionState.contains(.visible) ?? true else { return .seconds(20) }
        return openEntries.isEmpty ? .seconds(5) : .seconds(1)
    }

    func refresh() async {
        #if DEBUG
        if isFrozen { return }
        #endif
        if let status = await client.status() {
            misses = 0
            // The result of a change appears together with the lock.
            guard change == nil else { return }
            let next: Phase = status.version == Guard.version ? .ready(status) : .repair
            if phase != next { phase = next }
        } else {
            misses += 1
            let installed = FileManager.default.fileExists(atPath: Guard.daemonPlistPath)
            // The daemon may be starting, so wait for a few misses before asking for a repair.
            if !installed { phase = .setup } else if misses >= 4 { phase = .repair }
        }
        updateBadge()
    }

    private func updateBadge() {
        let soonest = openEntries.compactMap(\.secondsLeft).min()
        NSApp?.dockTile.badgeLabel = soonest.map { "\(($0 + 59) / 60)m" }
    }

    /// Runs the daemon's installer as administrator. macOS shows its own password window.
    func install(sites: [String], isHome: Bool?) {
        let daemon = Bundle.main.bundlePath + "/Contents/MacOS/attention-guardd"
        let command = ([daemon, "install", Bundle.main.bundlePath] + (isHome.map { [$0 ? "--home" : "--away"] } ?? []) + sites).map(Shell.quote).joined(separator: " ")
        let source = "do shell script \(Shell.appleScriptString(command)) with prompt "
            + Shell.appleScriptString("Attention Guard needs your password to block sites for the whole Mac.")
            + " with administrator privileges"
        var error: NSDictionary?
        NSAppleScript(source: source)?.executeAndReturnError(&error)
        if let error {
            let cancelled = error[NSAppleScript.errorNumber] as? Int == -128
            if !cancelled { message = error[NSAppleScript.errorMessage] as? String ?? "The setup did not finish." }
            return
        }
        misses = 0
        phase = .loading
        Task { await refresh() }
    }

    func perform(_ action: @escaping (GuardClient) async throws -> Void) {
        Task {
            do { try await action(client) } catch { message = error.localizedDescription }
            await refresh()
        }
    }

    /// True until the person answered the question about the network once. The daemon keeps the answers.
    var asksForNetwork: Bool { !FileManager.default.fileExists(atPath: Guard.supportPath + "/networks.json") }

    func setNetwork(isHome: Bool) { perform { try await $0.setNetwork(isHome: isHome) } }

    func add(_ input: String) { perform { try await $0.add([input]) } }

    func relock(_ site: Site) {
        guard change == nil else { return }
        Sounds.lock.play()
        // Long enough to see the lock close, also when another site stays open.
        run(.block(site), atLeast: .milliseconds(650)) { try await $0.relock(site.id) }
    }

    /// Shows the change at once, and the result when the daemon confirms it.
    private func run(_ next: Change, atLeast shortest: Duration, _ action: @escaping (GuardClient) async throws -> Void) {
        withAnimation(.snappy) { change = next }
        Task {
            async let pause: Void? = try? Task.sleep(for: shortest)
            var isDone = true
            do { try await action(client) } catch {
                isDone = false
                message = error.localizedDescription
            }
            let status = await client.status()
            _ = await pause
            if isDone, case .unblock = next { celebrate() }
            withAnimation(.snappy) {
                change = nil
                if let status, status.version == Guard.version { phase = .ready(status) }
            }
            updateBadge()
            restartWatch()
        }
    }

    /// The challenge is passed. Opens the site now, so the last click has nothing to wait for.
    func prepare(_ goal: ChallengeGoal, proof: Proof, in studio: UUID? = nil) {
        guard case .unblock(let site) = goal, opening == nil, change == nil, blockedEntries.contains(where: { $0.site.id == site.id }) else { return }
        let client = client
        opening = Opening(site: site, studio: studio, isOpen: Task {
            // An error is not shown here. The last click tries again, and shows it.
            do { try await client.unlock(site.id, minutes: Self.openingMinutes, proof: proof) } catch { return false }
            await refresh()
            return true
        })
    }

    private func takeBack() {
        guard let last = opening else { return }
        opening = nil
        Task {
            guard await last.isOpen.value else { return }
            do { try await client.relock(last.site.id) } catch { message = error.localizedDescription }
            await refresh()
        }
    }

    private func celebrate() {
        Sounds.unlock.play()
        justUnblocked = true
        Task {
            try? await Task.sleep(for: .milliseconds(900))
            justUnblocked = false
        }
    }

    /// The site is open already. This only sets the time that the person chose.
    private func keepOpen(_ site: Site, minutes: Int, proof: Proof) {
        Task {
            do { try await client.unlock(site.id, minutes: minutes, proof: proof) } catch {
                message = error.localizedDescription
                return await refresh()
            }
            let status = await client.status()
            celebrate()
            withAnimation(.snappy) { if let status, status.version == Guard.version { phase = .ready(status) } }
            updateBadge()
            restartWatch()
        }
    }

    func finish(_ goal: ChallengeGoal, proof: Proof, minutes: Int) {
        // Takes it out first, so closing the window does not block the site again.
        var early: Opening?
        if case .unblock(let site) = goal, opening?.site.id == site.id { (early, opening) = (opening, nil) }
        panel = nil
        studio = nil
        switch goal {
        case .unblock(let site):
            Task {
                if let early, await early.isOpen.value { return keepOpen(site, minutes: minutes, proof: proof) }
                // The time that the sheet needs to go away.
                run(.unblock(site), atLeast: .milliseconds(400)) { try await $0.unlock(site.id, minutes: minutes, proof: proof) }
            }
        case .remove(let site): perform { try await $0.remove(site.id, proof: proof) }
        case .uninstall:
            perform { try await $0.uninstall(proof: proof) }
        case .notHome: perform { try await $0.setNetwork(isHome: false, proof: proof) }
        }
    }
}

/// What the sheet shows. The id stays the same, so one sheet goes from the question to the challenge.
enum Panel: Identifiable, Equatable {
    case pick, way(ChallengeGoal), challenge(ChallengeGoal)
    var id: Int { 0 }
}

struct Studio: Identifiable, Equatable {
    let id = UUID()
    let goal: ChallengeGoal
    let kind: Journal.Entry.Kind
}

/// Why the person takes the challenge.
enum ChallengeGoal: Identifiable, Equatable {
    case unblock(Site), remove(Site), uninstall, notHome

    var site: Site {
        switch self {
        case .unblock(let site), .remove(let site): return site
        case .uninstall, .notHome: return Phrase.uninstallTarget
        }
    }

    var title: String {
        switch self {
        case .unblock(let site): return "Unblock \(site.name)"
        case .remove(let site): return "Remove \(site.name) from the list"
        case .uninstall: return "Remove Attention Guard"
        case .notHome: return "Make this network public"
        }
    }

    /// Goes before the sentence that the person must say.
    var instruction: String { "Say the words below out loud to " + title.prefix(1).lowercased() + title.dropFirst() }

    var id: String { title }
}
