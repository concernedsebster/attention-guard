#if DEBUG
import GuardCore
import SwiftUI

/// Developer checks. Set AG_CHECK to a folder (or "none"): the app draws every screen into it,
/// with AG_TEST_ROOT set drives the test daemon through one full cycle, prints the results and quits.
@MainActor
enum DebugTools {
    /// Where the content of the main window was, after each change.
    static var contentFrames: [CGRect] = []

    static let model: AppModel = {
        let model = AppModel()
        // Drawing screens must not talk to an installed daemon.
        model.isFrozen = !["none", nil].contains(ProcessInfo.processInfo.environment["AG_CHECK"])
        return model
    }()

    static func runIfAsked() {
        guard let folder = ProcessInfo.processInfo.environment["AG_CHECK"] else { return }
        Task {
            if folder != "none" { await draw(into: folder) }
            if ProcessInfo.processInfo.environment["AG_TEST_ROOT"] != nil {
                if ProcessInfo.processInfo.environment["AG_TOUCH"] != nil { await touch() } else { await cycle() }
            }
            exit(0)
        }
    }

    /// Shows every screen in the real window, so title bar, sheets and glass are the ones people see.
    private static func draw(into folder: String) async {
        let linkedin = SiteCatalog.site(id: "linkedin")!
        let entries = SiteCatalog.defaultIDs.compactMap(SiteCatalog.site)
        let blocked = GuardStatus(version: Guard.version, entries: entries.map { .init(site: $0, secondsLeft: nil) }, fault: nil, secondsSaved: 45_300)
        let open = GuardStatus(version: Guard.version, entries: entries.map {
            .init(site: $0, secondsLeft: $0.id == "x" ? 1450 : nil, secondsTotal: $0.id == "x" ? 1800 : nil)
        }, fault: nil, secondsSaved: 45_300)
        let two = GuardStatus(version: Guard.version, entries: entries.map {
            .init(site: $0, secondsLeft: ["x": 1450, "linkedin": 312][$0.id], secondsTotal: ["x": 1800, "linkedin": 900][$0.id])
        }, fault: nil, secondsSaved: 45_300)
        let screens: [(name: String, phase: AppModel.Phase, camera: String?)] = [
            ("setup", .setup, nil), ("repair", .repair, nil), ("blocked", .ready(blocked), nil), ("open", .ready(open), nil), ("two", .ready(two), nil),
            ("new", .ready(GuardStatus(version: Guard.version, entries: blocked.entries, fault: nil, secondsSaved: 130)), nil),
            ("pick", .ready(blocked), nil), ("swipe", .ready(open), nil), ("pull", .ready(blocked), nil),
            ("speak", .ready(blocked), "idle"), ("almost", .ready(blocked), "almost"), ("quiet", .ready(blocked), "quiet"), ("missed", .ready(blocked), "missed"),
            ("type", .ready(blocked), "off"), ("time", .ready(blocked), "passed"),
        ]
        try? await Task.sleep(for: .seconds(1))
        guard let window = NSApp.windows.first(where: { $0.isVisible && $0.title == "Attention Guard" }) else { return print("FAIL no window") }
        model.isFrozen = true
        lookActive()
        let only = ProcessInfo.processInfo.environment["AG_SCREENS"]?.split(separator: ",").map(String.init)
        for (name, phase, camera) in screens where only?.contains(name) ?? true {
            for dark in [false, true] {
                NSApp.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
                setenv("AG_CAMERA", camera ?? "idle", 1)
                model.phase = phase
                model.panel = name == "pick" ? .pick : camera == nil ? nil : .challenge(.unblock(linkedin))
                if name == "pull" { model.swipe.drag("substack", by: -48) }
                if name == "swipe" {
                    model.swipe.drag("substack", by: -RowSwipe.width)
                }
                NSApp.activate()
                try? await Task.sleep(for: .milliseconds(1500))
                capture(window.attachedSheet ?? window, to: "\(folder)/\(name)-\(dark ? "dark" : "light").png")
                model.swipe.close()
                if model.panel != nil {
                    model.panel = nil
                    try? await Task.sleep(for: .milliseconds(500))
                }
            }
        }
        model.isFrozen = false
    }

    /// Draws windows as active while the person uses another app.
    private static func lookActive() {
        let yes: @convention(block) (AnyObject) -> Bool = { _ in true }
        for name in ["isKeyWindow", "isMainWindow", "hasKeyAppearance", "hasMainAppearance", "_hasActiveAppearance", "_hasActiveControls"] {
            guard let method = class_getInstanceMethod(NSWindow.self, NSSelectorFromString(name)) else { continue }
            method_setImplementation(method, imp_implementationWithBlock(yes))
        }
        if let method = class_getInstanceMethod(NSApplication.self, #selector(getter: NSApplication.isActive)) {
            method_setImplementation(method, imp_implementationWithBlock(yes))
        }
        NotificationCenter.default.post(name: NSApplication.didBecomeActiveNotification, object: NSApp)
        for window in NSApp.windows {
            NotificationCenter.default.post(name: NSWindow.didBecomeKeyNotification, object: window)
            NotificationCenter.default.post(name: NSWindow.didBecomeMainNotification, object: window)
        }
    }

    /// Glass is drawn by the window server, so a view cannot draw it into a bitmap. An app may capture its own windows.
    private static func capture(_ window: NSWindow, to path: String) {
        guard let image = picture(of: window) else { return print("FAIL capture", path) }
        try? NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }

    private static func picture(of window: NSWindow) -> CGImage? { picture(of: UInt32(window.windowNumber), area: .null) }

    private nonisolated static func picture(of window: UInt32, area: CGRect) -> CGImage? {
        typealias Function = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage"),
              let image = unsafeBitCast(symbol, to: Function.self)(area, 1 << 3, window, 1 << 0)?.takeRetainedValue()
        else { return nil }
        return image
    }

    /// Uses the window with clicks, a mouse drag and trackpad events, against the test daemon. AG_TOUCH is a folder for pictures.
    private static func touch() async {
        let folder = ProcessInfo.processInfo.environment["AG_TOUCH"] ?? ""
        setenv("AG_CAMERA", "idle", 1)
        let check = { (name: String, passed: Bool) in print(passed ? "PASS" : "FAIL", name) }
        let wait = { (milliseconds: Int) async in _ = try? await Task.sleep(for: .milliseconds(milliseconds)) }
        await wait(2500)
        guard let window = NSApp.windows.first(where: { $0.isVisible && $0.title == "Attention Guard" }) else { return print("FAIL no window") }
        lookActive()
        check("test daemon answers", model.entries.count == 5)

        // Points count from the top left of the window.
        func mouse(_ type: NSEvent.EventType, _ x: CGFloat, _ y: CGFloat, in target: NSWindow) {
            let point = NSPoint(x: x, y: target.frame.height - y)
            guard let event = NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                                 windowNumber: target.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1) else { return }
            target.sendEvent(event)
        }
        func click(_ x: CGFloat, _ y: CGFloat, in target: NSWindow) async {
            mouse(.leftMouseDown, x, y, in: target)
            await wait(60)
            mouse(.leftMouseUp, x, y, in: target)
            await wait(400)
        }
        func drag(from start: CGFloat, to end: CGFloat, y: CGFloat) async {
            mouse(.leftMouseDown, start, y, in: window)
            for step in 1...10 {
                await wait(16)
                mouse(.leftMouseDragged, start + (end - start) * CGFloat(step) / 10, y, in: window)
            }
            mouse(.leftMouseUp, end, y, in: window)
            await wait(400)
        }
        func scroll(_ x: Int32, _ y: Int32, _ phase: NSEvent.Phase) -> Bool {
            guard let event = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: y, wheel2: x, wheel3: 0) else { return false }
            event.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
            // The system numbers: began 1, changed 2, ended 4.
            event.setIntegerValueField(.scrollWheelEventScrollPhase, value: phase == .began ? 1 : phase == .changed ? 2 : 4)
            return NSEvent(cgEvent: event).map(model.swipe.takes) ?? false
        }

        let substack: CGFloat = 423
        await drag(from: 300, to: 280, y: substack)
        check("a short drag goes back", model.swipe.offset(of: "substack") == 0)
        await drag(from: 300, to: 210, y: substack)
        check("a drag shows Remove", model.swipe.offset(of: "substack") == -RowSwipe.width)
        capture(window, to: folder + "/touch-drag.png")
        await click(394, substack, in: window)
        check("Remove asks for the challenge", model.panel == .challenge(.remove(SiteCatalog.site(id: "substack")!)))
        check("the site is still on the list", model.entries.contains { $0.id == "substack" })
        model.panel = nil
        await wait(700)

        model.swipe.point(at: "x", isInside: true)
        _ = scroll(0, 0, .began)
        let isTaken = scroll(0, -12, .changed)
        check("scrolling up and down stays with the list", !isTaken && model.swipe.offset(of: "x") == 0)
        _ = scroll(0, 0, .ended)
        let sign: Int32 = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: 0, wheel2: 1, wheel3: 0)
            .flatMap(NSEvent.init(cgEvent:))?.isDirectionInvertedFromDevice == true ? -1 : 1
        _ = scroll(0, 0, .began)
        for _ in 0..<6 { _ = scroll(sign * 12, 1, .changed) }
        _ = scroll(0, 0, .ended)
        check("a two-finger swipe left shows Remove", model.swipe.offset(of: "x") == -RowSwipe.width)
        _ = scroll(0, 0, .began)
        for _ in 0..<6 { _ = scroll(-sign * 12, 1, .changed) }
        _ = scroll(0, 0, .ended)
        check("a swipe right hides it", model.swipe.offset(of: "x") == 0)

        mouse(.leftMouseDown, 230, 106, in: window)
        mouse(.leftMouseUp, 230, 106, in: window)
        await wait(100)
        check("a click opens the lock", model.isLockOpen)
        capture(window, to: folder + "/touch-lock.png")
        await wait(300)
        check("the question comes within half a second", model.panel == .pick)
        await wait(900)
        if let sheet = window.attachedSheet { await click(200, 90, in: sheet) }
        check("a choice starts the challenge", model.panel == .challenge(.unblock(SiteCatalog.site(id: "linkedin")!)))
        await wait(600)
        if let sheet = window.attachedSheet { capture(sheet, to: folder + "/touch-challenge.png") }
        check("the lock is closed again behind the sheet", !model.isLockOpen)
        model.panel = nil
        await wait(700)

        // Unblock two sites and block them again. Run the test daemon with AG_TEST_SLOW=5 to check that nothing waits.
        var heights: Set<CGFloat> = []
        func settle(_ name: String, within limit: Double, picture: String) async {
            let start = Date()
            heights.insert(window.frame.height)
            check(name + ": shows the change at once", model.change != nil && !model.isLockOpen)
            await wait(200)
            heights.insert(window.frame.height)
            while model.change != nil, Date().timeIntervalSince(start) < 20 { await wait(10) }
            let seconds = Date().timeIntervalSince(start)
            check(name + String(format: ": done in %.2f s", seconds), seconds < limit)
            check(name + ": the large lock jumps open only for an unblock", model.isLockOpen == name.hasPrefix("unblock"))
            await wait(1100)
            check(name + ": the large lock is closed and ready", !model.isLockOpen)
            capture(window, to: folder + "/touch-\(picture).png")
        }
        func unblock(_ id: String) {
            let site = SiteCatalog.site(id: id)!
            model.finish(.unblock(site), proof: Proof(method: .spoken, text: Phrase.text(for: site)), minutes: 15)
        }
        unblock("linkedin")
        await settle("unblock LinkedIn", within: 1, picture: "one")
        check("LinkedIn is open", model.openEntries.map(\.id) == ["linkedin"])
        check("the window kept its size during the change", heights.count == 1)
        heights = []
        unblock("x")
        await settle("unblock X", within: 1, picture: "both")
        check("two sites are open", model.openEntries.count == 2)
        check("the window does not shrink first", heights.count == 1)
        model.relock(SiteCatalog.site(id: "linkedin")!)
        await settle("block LinkedIn", within: 1, picture: "left")
        check("X stays open", model.openEntries.map(\.id) == ["x"])
        // The button, not the function: "Block now" next to the countdown.
        mouse(.leftMouseDown, 230, 315, in: window)
        await wait(40)
        mouse(.leftMouseUp, 230, 315, in: window)
        await wait(30)
        await settle("block X", within: 1, picture: "none")
        check("everything is blocked", model.openEntries.isEmpty)

        // While the window changes its size, the content can be smaller than the window. Then the window itself is visible.
        for id in ["linkedin", "x"] {
            unblock(id)
            while model.change != nil { await wait(10) }
            await wait(800)
        }
        let rest = contentFrames.last?.minY ?? 0
        var gap: CGFloat = 0
        for id in ["linkedin", "x"] {
            model.relock(SiteCatalog.site(id: id)!)
            for _ in 0..<150 {
                if let frame = contentFrames.last { gap = max(gap, frame.minY - rest, window.frame.height - frame.maxY) }
                await wait(10)
            }
        }
        let isPaper = { (color: NSColor?) in color?.usingColorSpace(.deviceRGB)?.brightnessComponent == NSColor(Color.paper).usingColorSpace(.deviceRGB)?.brightnessComponent }
        check("a gap of \(Int(gap)) points shows the color of the content", isPaper(window.backgroundColor))

        await click(100, 570, in: window)
        let editor = window.firstResponder as? NSTextView
        check("Add a website shows a field", editor != nil)
        capture(window, to: folder + "/touch-add.png")
        editor?.insertText("Reddit", replacementRange: NSRange(location: NSNotFound, length: 0))
        await wait(200)
        editor?.insertNewline(nil)
        await wait(1500)
        check("Reddit is on the list", model.entries.last?.id == "reddit")
        capture(window, to: folder + "/touch-added.png")
    }

    private static func cycle() async {
        let client = GuardClient()
        let root = ProcessInfo.processInfo.environment["AG_TEST_ROOT"] ?? ""
        let hosts = { (try? String(contentsOfFile: root + "/hosts", encoding: .utf8)) ?? "" }
        let check = { (name: String, passed: Bool) in print(passed ? "PASS" : "FAIL", name) }
        let good = Proof(method: .spoken, text: "I'm being naughty and I want to use X")
        let fails = { (action: () async throws -> Void) async -> Bool in
            do { try await action(); return false } catch { return true }
        }

        check("status", await client.status()?.entries.count == 5)
        check("saved time is reported", await client.status()?.secondsSaved != nil)
        check("short reason is refused", await fails { try await client.unlock("x", minutes: 5, proof: Proof(method: .typed, text: "pls")) })
        check("61 minutes is refused", await fails { try await client.unlock("x", minutes: 61, proof: good) })
        try? await client.unlock("x", minutes: 1, proof: good)
        check("unlock opens the site", !hosts().contains("\tx.com\n") && hosts().contains("\twww.linkedin.com\n"))
        check("countdown runs", (1...60).contains(await client.status()?.entries.first { $0.id == "x" }?.secondsLeft ?? 0))
        try? await Task.sleep(for: .seconds(63))
        check("site is blocked again after the time ends", hosts().contains("\tx.com\n"))
        try? await client.unlock("x", minutes: 60, proof: good)
        try? await client.relock("x")
        check("block now", hosts().contains("\tx.com\n"))
        // Four ways to break the block: write into the file, put another file in its place, delete it, write and lock it.
        for (name, attack) in [
            ("write", { try? Data("127.0.0.1\tlocalhost\n".utf8).write(to: URL(fileURLWithPath: root + "/hosts")) }),
            ("replace", { try? Data("127.0.0.1\tlocalhost\n".utf8).write(to: URL(fileURLWithPath: root + "/hosts"), options: .atomic) }),
            ("delete", { try? FileManager.default.removeItem(atPath: root + "/hosts") }),
            ("lock", {
                try? Data("127.0.0.1\tlocalhost\n".utf8).write(to: URL(fileURLWithPath: root + "/hosts"))
                chflags(root + "/hosts", UInt32(UF_IMMUTABLE))
            }),
        ] as [(String, () -> Void)] {
            let good = hosts()
            attack()
            try? await Task.sleep(for: .milliseconds(1200))
            check("repairs the hosts file after \(name)", hosts().contains("\tx.com\n"))
            try? Data(good.utf8).write(to: URL(fileURLWithPath: root + "/hosts"))
            try? await Task.sleep(for: .milliseconds(600))
        }
        try? await client.add(["news.ycombinator.com"])
        check("custom site", hosts().contains("\tnews.ycombinator.com\n"))
        check("injection is refused", await fails { try await client.add(["a.com\n1.2.3.4 b.com"]) })
        try? await client.remove("x", proof: good)
        check("remove", !hosts().contains("\tx.com\n"))
        check("uninstall needs its own sentence", await fails { try await client.uninstall(proof: good) })
        try? await client.uninstall(proof: Proof(method: .spoken, text: "I'm being naughty and I want to use everything"))
        check("uninstall restores the hosts file", hosts() == (try? String(contentsOfFile: root + "/hosts.before", encoding: .utf8)))
    }
}
#endif
