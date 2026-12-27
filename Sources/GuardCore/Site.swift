import Foundation

public struct Site: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let name: String
    /// Every host name to block. The hosts file has no wildcards, so each one is listed.
    public let hosts: [String]
    /// Other ways a speech recognizer may write the name.
    public let aliases: [String]

    public init(id: String, name: String, hosts: [String], aliases: [String] = []) {
        self.id = id
        self.name = name
        self.hosts = hosts
        self.aliases = aliases
    }

    public var isCustom: Bool { SiteCatalog.site(id: id) == nil }
}

public enum SiteCatalog {
    /// `accounts.youtube.com` is left out on purpose: Google sign-in needs it.
    /// `t.co` is left out on purpose: it is the link shortener in many emails.
    public static let all: [Site] = [
        Site(id: "linkedin", name: "LinkedIn",
             hosts: ["linkedin.com", "www.linkedin.com", "m.linkedin.com", "touch.www.linkedin.com",
                     "api.linkedin.com", "lnkd.in", "www.lnkd.in"],
             aliases: ["linked in", "link din", "linkdin"]),
        Site(id: "x", name: "X",
             hosts: ["x.com", "www.x.com", "mobile.x.com", "api.x.com", "pro.x.com",
                     "twitter.com", "www.twitter.com", "mobile.twitter.com", "m.twitter.com",
                     "api.twitter.com", "tweetdeck.twitter.com"],
             aliases: ["ex", "eggs", "x com", "twitter"]),
        Site(id: "substack", name: "Substack",
             hosts: ["substack.com", "www.substack.com"],
             aliases: ["sub stack", "subs stack", "sub stock"]),
        Site(id: "facebook", name: "Facebook",
             hosts: ["facebook.com", "www.facebook.com", "m.facebook.com", "web.facebook.com",
                     "mbasic.facebook.com", "touch.facebook.com", "fb.com", "www.fb.com", "m.fb.com",
                     "fb.watch", "www.fb.watch"],
             aliases: ["face book"]),
        Site(id: "youtube", name: "YouTube",
             hosts: ["youtube.com", "www.youtube.com", "m.youtube.com", "tv.youtube.com",
                     "youtu.be", "www.youtu.be", "youtubei.googleapis.com",
                     "youtube-nocookie.com", "www.youtube-nocookie.com"],
             aliases: ["you tube", "u tube", "utube"]),
        Site(id: "instagram", name: "Instagram",
             hosts: ["instagram.com", "www.instagram.com", "m.instagram.com", "i.instagram.com"],
             aliases: ["insta gram", "insta"]),
        Site(id: "threads", name: "Threads",
             hosts: ["threads.com", "www.threads.com", "threads.net", "www.threads.net"],
             aliases: ["thread"]),
        Site(id: "tiktok", name: "TikTok",
             hosts: ["tiktok.com", "www.tiktok.com", "m.tiktok.com", "vm.tiktok.com"],
             aliases: ["tik tok", "tick tock", "tic tac"]),
        Site(id: "reddit", name: "Reddit",
             hosts: ["reddit.com", "www.reddit.com", "old.reddit.com", "new.reddit.com",
                     "sh.reddit.com", "m.reddit.com", "oauth.reddit.com", "gql.reddit.com", "redd.it"],
             aliases: ["read it", "red it", "readit"]),
    ]

    /// The sites that are switched on in a new setup.
    public static let defaultIDs = ["linkedin", "x", "substack", "facebook", "youtube"]

    public static func site(id: String) -> Site? { all.first { $0.id == id } }

    /// Turns a catalog id or typed address into a site. Returns nil if it is not a safe, blockable host name.
    public static func resolve(_ input: String) -> Site? {
        // People type "Reddit" as often as "reddit.com".
        if let known = site(id: input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()) { return known }
        guard let host = HostName.clean(input) else { return nil }
        if let owner = all.first(where: { $0.hosts.contains(host) }) { return owner }
        let bare = host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
        guard HostName.isValid(bare), !HostName.isProtected(bare) else { return nil }
        return Site(id: bare, name: bare, hosts: [bare, "www." + bare])
    }
}

/// The answer to a typed address, before it goes on the list.
public enum AddressCheck: Equatable, Sendable {
    case site(Site)
    case problem(String)

    public init(_ input: String, listed: [String]) {
        if let site = SiteCatalog.resolve(input) {
            self = listed.contains(site.id) ? .problem("\(site.name) is already on the list.") : .site(site)
        } else if HostName.clean(input) != nil {
            self = .problem("This website must stay open. Your Mac needs it.")
        } else {
            self = .problem("Type a full address, such as example.com.")
        }
    }
}

public enum HostName {
    /// Accepts "https://www.Example.com/feed" and returns "www.example.com".
    public static func clean(_ input: String) -> String? {
        var text = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let scheme = text.range(of: "://") { text = String(text[scheme.upperBound...]) }
        if let end = text.firstIndex(where: { "/?#:".contains($0) }) { text = String(text[..<end]) }
        while text.hasSuffix(".") { text.removeLast() }
        return isValid(text) ? text : nil
    }

    /// Strict check. The daemon writes host names into system files as root,
    /// so only plain ASCII letters, digits, hyphens and dots may pass.
    public static func isValid(_ host: String) -> Bool {
        guard host.utf8.count <= 249 else { return false }
        let labels = host.split(separator: ".", omittingEmptySubsequences: false)
        guard labels.count >= 2, let last = labels.last, last.count >= 2,
              last.utf8.contains(where: { (97...122).contains($0) }) else { return false }
        return labels.allSatisfy { label in
            !label.isEmpty && label.utf8.count <= 63 && label.first != "-" && label.last != "-"
                && label.utf8.allSatisfy { (97...122).contains($0) || (48...57).contains($0) || $0 == 45 }
        }
    }

    /// Blocking these would break the Mac itself, or the way back to this app.
    public static func isProtected(_ host: String) -> Bool {
        let roots = ["apple.com", "icloud.com", "localhost.localdomain", "attentionguard.app", "quireapp.fyi"]
        return roots.contains { host == $0 || host.hasSuffix("." + $0) } || host.hasSuffix(".local")
    }
}
