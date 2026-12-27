import Foundation

/// Edits only the marked section of /etc/hosts. All other lines stay as they are.
public enum HostsFile {
    static let begin = "# BEGIN ATTENTION GUARD (managed, changes here are reverted)"
    static let end = "# END ATTENTION GUARD"

    static func section(for hosts: [String]) -> [String] {
        guard !hosts.isEmpty else { return [] }
        return [begin] + hosts.flatMap { ["0.0.0.0\t\($0)", "::\t\($0)"] } + [end]
    }

    public static func removingSection(from contents: String) -> String {
        var kept: [String] = []
        var inside = false
        for line in contents.components(separatedBy: "\n") {
            if line == begin { inside = true; continue }
            if inside {
                if line == end { inside = false; continue }
                // If the end marker is gone, stop at the first line that is not ours.
                if line.hasPrefix("0.0.0.0\t") || line.hasPrefix("::\t") { continue }
                inside = false
            }
            if line == end { continue }
            kept.append(line)
        }
        return kept.joined(separator: "\n")
    }

    /// The section goes first, because the first match for a name wins.
    public static func applying(hosts: [String], to contents: String) -> String {
        let rest = removingSection(from: contents)
        let section = section(for: hosts)
        return section.isEmpty ? rest : section.joined(separator: "\n") + "\n" + rest
    }
}
