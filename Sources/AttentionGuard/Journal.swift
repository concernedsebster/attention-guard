import Foundation
import Observation

/// Everything that the person wrote and built, as Markdown files that any app can open.
@MainActor @Observable
final class Journal {
    struct Entry: Identifiable, Equatable, Hashable {
        enum Kind: String { case writing, code }
        let id: URL
        let kind: Kind
        let title: String
        let date: Date
        let body: String
    }

    private(set) var entries: [Entry] = []
    /// The lessons of the Python course that are done.
    private(set) var finished: Set<String> = []
    let folder: URL
    private var drafts: URL { folder.appendingPathComponent("Drafts", isDirectory: true) }

    init(folder: URL? = nil) {
        var place = folder ?? URL.applicationSupportDirectory.appendingPathComponent("Attention Guard/Journal", isDirectory: true)
        #if DEBUG
        // Checks must not touch the real journal.
        if folder == nil, let test = ProcessInfo.processInfo.environment["AG_JOURNAL"] { place = URL(fileURLWithPath: test, isDirectory: true) }
        #endif
        self.folder = place
        load()
    }

    private var progress: URL { folder.appendingPathComponent("progress.json") }

    /// The next step of the course. The person cannot skip one. After the last lesson, any lesson can come again.
    var lesson: Lesson {
        Lesson.all.first { !finished.contains($0.id) } ?? Lesson.all.first { $0.id == draft(.code)?.challenge } ?? Lesson.all.randomElement()!
    }

    func finish(_ lesson: Lesson) throws {
        finished.insert(lesson.id)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        try JSONEncoder().encode(finished.sorted()).write(to: progress, options: .atomic)
    }

    func load() {
        finished = (try? Data(contentsOf: progress)).flatMap { try? JSONDecoder().decode(Set<String>.self, from: $0) } ?? []
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        entries = files.filter { $0.pathExtension == "md" }.compactMap(Self.read).sorted { $0.date > $1.date }
    }

    @discardableResult
    func save(_ kind: Entry.Kind, title: String, body: String, date: Date = Date()) throws -> URL {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let day = date.formatted(.iso8601.year().month().day())
        let words = title.lowercased().split { !$0.isLetter && !$0.isNumber }.prefix(8).joined(separator: "-")
        var file = folder.appendingPathComponent("\(day) \(words).md"), number = 2
        while FileManager.default.fileExists(atPath: file.path) {
            file = folder.appendingPathComponent("\(day) \(words) \(number).md")
            number += 1
        }
        let text = "---\nkind: \(kind.rawValue)\ntitle: \(title)\ndate: \(date.formatted(.iso8601))\n---\n\n\(body)\n"
        try Data(text.utf8).write(to: file, options: .atomic)
        load()
        return file
    }

    /// For the remark of the model, which comes after the entry is saved.
    func add(_ words: String, to file: URL) throws {
        let text = try String(contentsOf: file, encoding: .utf8)
        try Data((text + "\n" + words + "\n").utf8).write(to: file, options: .atomic)
        load()
    }

    private static func read(_ file: URL) -> Entry? {
        guard let text = try? String(contentsOf: file, encoding: .utf8), text.hasPrefix("---\n"),
              let end = text.range(of: "\n---\n") else { return nil }
        var values: [String: String] = [:]
        for line in text[..<end.lowerBound].split(separator: "\n").dropFirst() {
            guard let colon = line.range(of: ": ") else { continue }
            values[String(line[..<colon.lowerBound])] = String(line[colon.upperBound...])
        }
        guard let kind = values["kind"].flatMap(Entry.Kind.init), let title = values["title"],
              let date = values["date"].flatMap({ try? Date($0, strategy: .iso8601) }) else { return nil }
        return Entry(id: file, kind: kind, title: title, date: date, body: text[end.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines))
    }

    // MARK: Drafts. One for each kind of challenge, so a closed window loses nothing.

    struct Draft: Codable, Equatable {
        /// The question, or the id of the lesson.
        let challenge: String
        var texts: [String: String]
    }

    func draft(_ kind: Entry.Kind) -> Draft? {
        (try? Data(contentsOf: drafts.appendingPathComponent(kind.rawValue + ".json"))).flatMap { try? JSONDecoder().decode(Draft.self, from: $0) }
    }

    /// Nil removes the draft.
    func keep(_ draft: Draft?, as kind: Entry.Kind) {
        let file = drafts.appendingPathComponent(kind.rawValue + ".json")
        guard let draft else { return (try? FileManager.default.removeItem(at: file)) ?? () }
        try? FileManager.default.createDirectory(at: drafts, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        try? JSONEncoder().encode(draft).write(to: file, options: .atomic)
    }

    /// One that is not in the journal yet, if there is one. `except` is the one on the screen.
    func next(_ titles: [String], _ kind: Entry.Kind, except: String? = nil) -> String {
        let done = Set(entries.filter { $0.kind == kind }.map(\.title))
        let others = titles.filter { $0 != except }
        return others.filter { !done.contains($0) }.randomElement() ?? others.randomElement() ?? titles[0]
    }
}
