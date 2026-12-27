import AppKit

/// The short sounds of the lock. scripts/make-sounds.swift makes the files.
@MainActor
enum Sounds {
    static let lock = Sound("lock")
    static let unlock = Sound("unlock")

    @MainActor
    final class Sound {
        private let sound: NSSound?

        init(_ name: String) {
            sound = Bundle.main.url(forResource: name, withExtension: "wav").flatMap { NSSound(contentsOf: $0, byReference: false) }
        }

        func play() {
            #if DEBUG
            // Checks run without sound.
            if ProcessInfo.processInfo.environment["AG_CHECK"] != nil { return }
            #endif
            sound?.stop()
            sound?.play()
        }
    }
}
