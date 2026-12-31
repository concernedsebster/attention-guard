import GuardCore
import SwiftUI

@main
struct AttentionGuardApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    #if DEBUG
    @State private var model = DebugTools.model
    #else
    @State private var model = AppModel()
    #endif

    var body: some Scene {
        Window("Attention Guard", id: "main") {
            RootView()
                .environment(model)
                .onAppear { model.restartWatch() }
                // The window was hidden, so its numbers can be old.
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didChangeOcclusionStateNotification)) { _ in
                    if NSApp.occlusionState.contains(.visible) { model.restartWatch() }
                }
        }
        .windowResizability(.contentSize)
        .commands {
            CommandGroup(after: .appInfo) {
                Button("Remove Attention Guard…") { model.panel = .way(.uninstall) }
                    .disabled(!model.isReady)
                if model.place == .home {
                    Button("This Network Is Not My Home…") { model.panel = .way(.notHome) }
                } else {
                    Button("This Network Is My Home") { model.setNetwork(isHome: true) }.disabled(!model.isReady || model.place == .offline)
                }
            }
            CommandGroup(replacing: .newItem) {}
        }

        Window("Challenge", id: "studio") {
            if let studio = model.studio { StudioView(studio: studio).id(studio.id).environment(model) }
        }
        .defaultSize(width: 1240, height: 760)
        .windowResizability(.contentMinSize)
        // Only a choice in the main window opens it.
        .commandsRemoved()

        Window("Journal", id: "journal") { JournalView().environment(model) }
            .defaultSize(width: 920, height: 640)
            .windowResizability(.contentMinSize)
            .keyboardShortcut("j", modifiers: .command)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    #if DEBUG
    func applicationDidFinishLaunching(_ notification: Notification) { DebugTools.runIfAsked() }
    #endif

    // The daemon does the blocking, so the app can close.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
