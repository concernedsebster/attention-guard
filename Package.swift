// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "AttentionGuard",
    platforms: [.macOS(.v14)],
    targets: [
        // Rules shared by the app and the root daemon. No UI, no privileges needed.
        .target(name: "GuardCore"),
        // On-device speech recognition.
        .target(name: "GuardSpeech"),
        // The root daemon that enforces the block.
        .executableTarget(name: "attention-guardd", dependencies: ["GuardCore"]),
        // The Dock app.
        .executableTarget(name: "AttentionGuard", dependencies: ["GuardCore", "GuardSpeech"]),
        // Developer tool: run an audio file through the speech check. Not shipped.
        .executableTarget(name: "speech-check", dependencies: ["GuardCore", "GuardSpeech"]),
        .testTarget(name: "GuardCoreTests", dependencies: ["GuardCore", "GuardSpeech"]),
    ]
)
