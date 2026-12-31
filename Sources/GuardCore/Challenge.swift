import Foundation

/// What the person did to earn an unlock. The daemon checks this again.
public struct Proof: Codable, Equatable, Sendable {
    public enum Method: String, Codable, Sendable { case spoken, written, coded }
    public let method: Method
    /// The words, the post, or the code.
    public let text: String

    public init(method: Method, text: String) {
        self.method = method
        self.text = text
    }

    /// The daemon runs as root, so it never runs the code of the person. The app does that, without any privileges.
    public func isValid(for site: Site, at place: Place) -> Bool {
        switch method {
        case .spoken: return place.allowsVoice && Phrase.matches(text, site: site)
        case .written: return Post.problem(with: text) == nil
        case .coded: return text.filter { !$0.isWhitespace }.count >= Guard.minCodeLength
        }
    }

    /// Used when the action is "remove Attention Guard" and not one site.
    public func isValidForUninstall(at place: Place) -> Bool { isValid(for: Phrase.uninstallTarget, at: place) }
}

public enum Phrase {
    public static let uninstallTarget = Site(
        id: "everything", name: "everything", hosts: [], aliases: ["every thing", "anything"])

    static let core = ["i", "am", "being", "naughty", "and", "i", "want", "to", "use"]
    /// How a speech recognizer may write "naughty".
    static let soundsLikeNaughty: Set = ["knotty", "notty", "nutty"]

    public static func text(for site: Site) -> String {
        "I'm being naughty, and I want to use \(site.name)"
    }

    static func tokens(_ text: String) -> [String] {
        text.lowercased()
            .replacingOccurrences(of: "’", with: "'")
            .replacingOccurrences(of: "i'm", with: "i am")
            .replacingOccurrences(of: "wanna", with: "want to")
            .split { !$0.isLetter && !$0.isNumber }
            .map { soundsLikeNaughty.contains(String($0)) ? "naughty" : String($0) }
    }

    /// Which words of the phrase have been heard so far, in order. Drives the live highlight.
    public static func progress(_ heard: String, site: Site) -> Double {
        let score = Double(commonLength(core, tokens(heard))) / Double(core.count)
        return min(1, score * 0.9 + (saysName(of: site, in: heard) ? 0.1 : 0))
    }

    /// Speech recognition is never exact, so up to 2 of the 9 words may be missing.
    /// "naughty" and the site name must be there.
    public static func matches(_ heard: String, site: Site) -> Bool {
        let words = tokens(heard)
        guard words.contains("naughty") else { return false }
        guard commonLength(core, words) >= core.count - 2 else { return false }
        return saysName(of: site, in: heard)
    }

    static func saysName(of site: Site, in heard: String) -> Bool {
        // The name comes after "use", so look only there. This stops "x" from matching by accident.
        let words = tokens(heard)
        guard let use = words.lastIndex(where: { ["use", "used", "using"].contains($0) })
                ?? words.lastIndex(of: "to") else { return false }
        let tail = Array(words[use...].dropFirst())
        if site.isCustom && site.id != uninstallTarget.id {
            // Recognizers cannot spell arbitrary domains. Any word in the name's place is enough.
            return !tail.isEmpty
        }
        let joined = tail.joined()
        return ([site.name] + site.aliases).contains { name in
            let target = tokens(name).joined()
            return target.count <= 4 ? tail.contains(target) || joined == target : joined.contains(target)
        }
    }

    /// Length of the longest common subsequence.
    static func commonLength(_ a: [String], _ b: [String]) -> Int {
        var row = [Int](repeating: 0, count: b.count + 1)
        for x in a {
            var diagonal = 0
            for (j, y) in b.enumerated() {
                let above = row[j + 1]
                row[j + 1] = x == y ? diagonal + 1 : max(above, row[j])
                diagonal = above
            }
        }
        return row[b.count]
    }
}

/// The rules for a written answer that need no language model.
public enum Post {
    public enum Problem: Equatable, Sendable {
        case tooShort(remaining: Int)
        case notRealSentences
    }

    /// Runs of spaces count as one, so padding with spaces does not help.
    public static func length(of text: String) -> Int {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ").count
    }

    public static func problem(with text: String) -> Problem? {
        let length = length(of: text)
        guard length >= Guard.minPostLength else {
            return .tooShort(remaining: Guard.minPostLength - length)
        }
        let words = Phrase.tokens(text)
        // 800 characters of normal English is about 145 words, and about 85 different ones.
        guard Set(words).count >= 45, words.allSatisfy({ $0.count <= 40 }) else { return .notRealSentences }
        return nil
    }
}
