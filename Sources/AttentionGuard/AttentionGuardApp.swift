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
                Button("Remove Attention Guard…") { model.panel = .challenge(.uninstall) }
                    .disabled(!model.isReady)
            }
            CommandGroup(replacing: .newItem) {}
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    #if DEBUG
    func applicationDidFinishLaunching(_ notification: Notification) { DebugTools.runIfAsked() }
    #endif

    // The daemon does the blocking, so the app can close.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
