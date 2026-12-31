import Foundation

public enum Guard {
    public static let version = "1.5.0"
    public static let appID = "app.attentionguard.AttentionGuard"
    public static let daemonLabel = "app.attentionguard.daemon"
    public static let daemonPath = "/Library/PrivilegedHelperTools/app.attentionguard.daemon"
    public static let daemonPlistPath = "/Library/LaunchDaemons/app.attentionguard.daemon.plist"
    public static let supportPath = "/Library/Application Support/Attention Guard"
    public static let maxUnlockMinutes = 60
    public static let minUnlockMinutes = 1
    public static let minPostLength = 800
    public static let minCodeLength = 20
}
