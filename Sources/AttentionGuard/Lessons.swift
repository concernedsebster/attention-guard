import Foundation

/// One step of the Python course: first an idea with examples, then a challenge that uses it.
struct Lesson: Identifiable, Equatable {
    enum Block: Equatable {
        /// Text with `code` in it.
        case text(String)
        /// An example, and what it prints.
        case code(String, prints: String)
    }

    struct Check: Equatable {
        let goal: String
        /// The body of a Python function that returns True. The helpers are in `PythonRunner.harness`.
        let test: String
        /// Points at the problem without the answer.
        let nudge: String
    }

    let id: String
    let chapter: String
    let title: String
    let idea: [Block]
    let brief: String
    let starter: String
    let solution: String
    let checks: [Check]
    /// From a small push to almost the answer.
    let hints: [String]

    var number: Int { (Self.all.firstIndex { $0.id == id } ?? 0) + 1 }
    static func == (a: Self, b: Self) -> Bool { a.id == b.id }

    /// The order matters. Each lesson uses only what the lessons before it explained.
    static let all = Course.firstSteps + Course.realPrograms + Course.engineering + Course.backend + Course.databases + Course.security
        + Course.fastapi + Course.reliability + Course.ai + Course.projects
}

/// The chapters are plain text, in the files `Course01…` to `Course10…`:
///
///     === id | Title
///     --- text        paragraphs, with an empty line between them
///     --- code        an example, and after it `--- prints` with its exact output
///     --- task, --- start, --- answer
///     --- check Goal  the test, and a last line `> ` with the nudge
///     --- hint        from a small push to almost the answer
///
/// Never change an id: the progress of the person is stored under it.
enum Course {
    static func chapter(_ name: String, _ source: String) -> [Lesson] {
        ("\n" + source).components(separatedBy: "\n=== ").dropFirst().map { lesson($0, in: name) }
    }

    private static func lesson(_ source: String, in chapter: String) -> Lesson {
        var sections = ("\n" + source).components(separatedBy: "\n--- ")
        let head = sections.removeFirst().trimmingCharacters(in: .newlines).components(separatedBy: " | ")
        var idea: [Lesson.Block] = [], checks: [Lesson.Check] = [], hints: [String] = [], parts: [String: String] = [:], example = ""
        for section in sections {
            let line = section.prefix { $0 != "\n" }, kind = line.prefix { $0 != " " }
            let body = section.dropFirst(line.count).trimmingCharacters(in: .newlines)
            switch kind {
            case "text": idea += body.components(separatedBy: "\n\n").map { .text($0) }
            case "code": example = body
            case "prints": idea.append(.code(example, prints: body))
            case "check":
                let lines = body.components(separatedBy: "\n")
                checks.append(.init(goal: String(line.dropFirst(6)), test: lines.dropLast().joined(separator: "\n"), nudge: String(lines.last!.dropFirst(2))))
            case "hint": hints.append(body)
            default: parts[String(kind)] = body
            }
        }
        return Lesson(id: head[0], chapter: chapter, title: head[1], idea: idea, brief: parts["task"]!, starter: parts["start"]! + "\n",
                      solution: parts["answer"]! + "\n", checks: checks, hints: hints)
    }
}
