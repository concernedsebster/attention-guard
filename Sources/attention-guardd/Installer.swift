import Foundation
import Security
import GuardCore

enum Installer {
    static func install(app: String, sites: [String], isHome: Bool?) throws {
        guard geteuid() == 0 else { throw SystemFailure("Installation needs an administrator.") }
        let files = FileManager.default
        let rootOnly: [FileAttributeKey: Any] = [.posixPermissions: 0o755, .ownerAccountID: 0, .groupOwnerAccountID: 0]
        try files.createDirectory(atPath: Guard.supportPath, withIntermediateDirectories: true, attributes: rootOnly)
        try files.setAttributes(rootOnly, ofItemAtPath: Guard.supportPath)

        // Check and install a private copy. Other programs can change the app in Applications between the two steps.
        let stage = Guard.supportPath + "/install"
        try? files.removeItem(atPath: stage)
        try files.createDirectory(atPath: stage, withIntermediateDirectories: false,
                                  attributes: [.posixPermissions: 0o700, .ownerAccountID: 0, .groupOwnerAccountID: 0])
        defer { try? files.removeItem(atPath: stage) }
        let copy = stage + "/Attention Guard.app"
        try files.copyItem(atPath: app, toPath: copy)
        let requirement = try requirement(forAppAt: copy)
        let program = try Data(contentsOf: URL(fileURLWithPath: copy + "/Contents/MacOS/attention-guardd"))

        run("/bin/launchctl", ["bootout", "system/" + Guard.daemonLabel])

        try files.createDirectory(atPath: "/Library/PrivilegedHelperTools", withIntermediateDirectories: true, attributes: rootOnly)
        try requirement.write(toFile: Locations.current().requirement, atomically: true, encoding: .utf8)

        // Add to the current list. A reinstall must not be a way to clear it.
        let system = LiveSystem(locations: .current(), queue: .main)
        var ids = system.loadSiteIDs()
        for site in sites.compactMap(SiteCatalog.resolve) where !ids.contains(site.id) { ids.append(site.id) }
        try system.saveSiteIDs(ids)

        // Only for a network without an answer. A reinstall must not be a way to change "home".
        let routers = system.currentRouters()
        var networks = system.loadNetworks()
        if let isHome, Place(routers: routers, known: networks) == .new {
            for router in routers where networks[router] == nil { networks[router] = isHome }
            try system.saveNetworks(networks)
        }

        let backup = Guard.supportPath + "/hosts.original"
        if !files.fileExists(atPath: backup) { try? files.copyItem(atPath: "/private/etc/hosts", toPath: backup) }

        try program.write(to: URL(fileURLWithPath: Guard.daemonPath), options: .atomic)
        try files.setAttributes(rootOnly, ofItemAtPath: Guard.daemonPath)

        let plist: [String: Any] = [
            "Label": Guard.daemonLabel,
            "ProgramArguments": [Guard.daemonPath, "run"],
            "MachServices": [Guard.daemonLabel: true],
            "RunAtLoad": true,
            "KeepAlive": true,
            "ProcessType": "Background",
            "AssociatedBundleIdentifiers": [Guard.appID],
        ]
        try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
            .write(to: URL(fileURLWithPath: Guard.daemonPlistPath), options: .atomic)
        try files.setAttributes([.posixPermissions: 0o644, .ownerAccountID: 0, .groupOwnerAccountID: 0],
                                ofItemAtPath: Guard.daemonPlistPath)

        run("/bin/launchctl", ["enable", "system/" + Guard.daemonLabel])
        // bootout can need a moment to finish.
        for attempt in 1...10 {
            let start = run("/bin/launchctl", ["bootstrap", "system", Guard.daemonPlistPath])
            if start.code == 0 { return }
            if attempt == 10 { throw SystemFailure("The guard did not start: \(start.output)") }
            usleep(300_000)
        }
    }

    /// Removes the files, then asks launchd to stop this process.
    static func removeFiles() {
        for path in [Guard.daemonPlistPath, Guard.supportPath, Guard.daemonPath] {
            try? FileManager.default.removeItem(atPath: path)
        }
    }

    /// The daemon talks only to the app that installed it. A Developer ID build is matched by team,
    /// so updates keep working. A build without one is matched by its exact code hash.
    static func requirement(forAppAt path: String) throws -> String {
        var code: SecStaticCode?
        var details: CFDictionary?
        guard SecStaticCodeCreateWithPath(URL(fileURLWithPath: path) as CFURL, [], &code) == errSecSuccess, let code,
              SecStaticCodeCheckValidity(code, SecCSFlags(rawValue: kSecCSCheckNestedCode | kSecCSStrictValidate), nil) == errSecSuccess,
              SecCodeCopySigningInformation(code, SecCSFlags(rawValue: kSecCSSigningInformation), &details) == errSecSuccess,
              let info = details as? [String: Any], info[kSecCodeInfoIdentifier as String] as? String == Guard.appID,
              let hash = info[kSecCodeInfoUnique as String] as? Data else {
            throw SystemFailure("This copy of Attention Guard is damaged. Download it again.")
        }
        if let team = info[kSecCodeInfoTeamIdentifier as String] as? String {
            return "anchor apple generic and identifier \"\(Guard.appID)\" and certificate leaf[subject.OU] = \"\(team)\""
        }
        return "cdhash H\"\(hash.map { String(format: "%02x", $0) }.joined())\""
    }
}
