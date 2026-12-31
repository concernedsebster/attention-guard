import GuardCore
import SwiftUI

/// The window for writing and coding. After the challenge, it asks for the time.
struct StudioView: View {
    let studio: Studio
    @Environment(AppModel.self) private var model
    @State private var proof: Proof?

    var body: some View {
        ZStack {
            switch studio.kind {
            case .writing: WriteView(goal: studio.goal, journal: model.journal, passed: prepare, done: accept)
            case .code: CodeView(goal: studio.goal, journal: model.journal, passed: prepare, done: accept)
            }
            if let proof {
                Color.paper.opacity(0.94).ignoresSafeArea()
                VStack(alignment: .leading, spacing: 16) {
                    Text("How long do you want to unblock \(studio.goal.site.name)?").font(.title2.bold())
                    TimeStep { model.finish(studio.goal, proof: proof, minutes: $0) } cancel: { model.studio = nil }
                }
                .padding(24)
                .frame(width: 480)
                .transition(.opacity)
            }
        }
        .background(Color.paper)
        .animation(.snappy, value: proof)
        .navigationTitle(studio.goal.title)
        .toolbarBackground(.hidden, for: .windowToolbar)
        .background(PaperWindow())
        .task { Coach.warmUp() }
        // The person closed the window. A newer studio keeps its place.
        .onDisappear { if model.studio?.id == studio.id { model.studio = nil } }
    }

    private func prepare(_ proof: Proof) { model.prepare(studio.goal, proof: proof, in: studio.id) }

    private func accept(_ proof: Proof) {
        if case .unblock = studio.goal { self.proof = proof } else { model.finish(studio.goal, proof: proof, minutes: 0) }
    }
}

/// What the coach says. It comes up from the bottom, on glass.
struct Remark: View {
    let title: String
    let text: String
    let isGood: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: isGood ? "checkmark.circle.fill" : "arrow.uturn.left.circle").font(.title3)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).fontWeight(.semibold)
                Text(text).foregroundStyle(.secondary).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

// MARK: Writing

struct WriteView: View {
    let goal: ChallengeGoal
    let journal: Journal
    /// Called at once when the challenge is passed, before the person goes on.
    let passed: (Proof) -> Void
    let done: (Proof) -> Void

    @State private var question: String
    @State private var text: String
    @State private var opinion: Coach.Opinion?
    @State private var isReading = false
    @State private var note: String?

    init(goal: ChallengeGoal, journal: Journal, passed: @escaping (Proof) -> Void, done: @escaping (Proof) -> Void) {
        self.goal = goal
        self.journal = journal
        self.passed = passed
        self.done = done
        let draft = journal.draft(.writing)
        _question = State(initialValue: draft?.challenge ?? journal.next(WritingPrompts.all, .writing))
        _text = State(initialValue: draft?.texts["post"] ?? "")
    }

    private var isAccepted: Bool { opinion?.isAccepted ?? false }
    private var length: Int { Post.length(of: text) }

    var body: some View {
        VStack(spacing: 0) {
            Text(question)
                .font(.system(size: 34, weight: .bold))
                .tracking(-0.6)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: ProseEditor.Page.measure, alignment: .leading)
                .contentTransition(.opacity)
                .padding(.horizontal, 32)
                .padding(.top, 36)
                .padding(.bottom, 20)
            ZStack(alignment: .top) {
                if text.isEmpty {
                    Text("Start with the first thing that comes to mind.")
                        .font(.system(size: 19))
                        .foregroundStyle(.tertiary)
                        .frame(maxWidth: ProseEditor.Page.measure, alignment: .leading)
                        .padding(.horizontal, 32)
                        .padding(.top, 8)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                ProseEditor(text: $text, isEditable: !isReading && !isAccepted) { say("Pasting is off. These are your own words.") }
            }
            VStack(spacing: 12) {
                if let opinion {
                    Remark(title: opinion.isAccepted ? "Good. It is in your journal." : "Not there yet", text: opinion.feedback, isGood: opinion.isAccepted)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                bar
            }
            .frame(maxWidth: ProseEditor.Page.measure + 48)
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
            .padding(.top, 8)
        }
        .frame(minWidth: 620, maxWidth: .infinity, minHeight: 520, maxHeight: .infinity)
        .animation(.snappy, value: opinion)
        // Saves the draft shortly after the last key.
        .task(id: text) {
            try? await Task.sleep(for: .milliseconds(400))
            if !Task.isCancelled { keep() }
        }
        .onDisappear(perform: keep)
    }

    private var bar: some View {
        HStack(spacing: 12) {
            Ring(share: Double(length) / Double(Guard.minPostLength))
            Text(note ?? status)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .contentTransition(.numericText())
                .animation(.snappy, value: length)
                .lineLimit(1)
            Spacer()
            if !isAccepted {
                Button("Another question") {
                    question = journal.next(WritingPrompts.all, .writing, except: question)
                    opinion = nil
                }
                .glassButton().controlSize(.large).disabled(isReading)
            }
            Button(action: main) {
                if isReading { ProgressView().controlSize(.small).frame(width: 60) } else { Text(isAccepted ? goal.finalAction : "Done") }
            }
            .mainButton()
            .keyboardShortcut(.return, modifiers: .command)
            .disabled(isReading || Post.problem(with: text) != nil)
            .help("Command-Return")
        }
        .padding(.leading, 16)
        .padding(.trailing, 8)
        .frame(height: 52)
        .glassSurface(Capsule())
    }

    private var status: String {
        if isReading { return "Reading your answer" }
        switch Post.problem(with: text) {
        case .tooShort(let remaining): return "\(remaining) characters to go"
        case .notRealSentences: return "Use real sentences. Too many words repeat."
        case nil: return "\(text.split(whereSeparator: \.isWhitespace).count) words"
        }
    }

    private func main() {
        if isAccepted { return done(Proof(method: .written, text: text)) }
        opinion = nil
        isReading = true
        Task {
            let answer = await Coach.read(text, about: question)
            isReading = false
            if answer.isAccepted {
                passed(Proof(method: .written, text: text))
                do { try journal.save(.writing, title: question, body: text) } catch {
                    return say("The post could not be saved: \(error.localizedDescription)")
                }
                journal.keep(nil, as: .writing)
            }
            opinion = answer
        }
    }

    private func keep() {
        guard !isAccepted else { return }
        journal.keep(text.isEmpty ? nil : .init(challenge: question, texts: ["post": text]), as: .writing)
    }

    private func say(_ words: String) {
        note = words
        Task {
            try? await Task.sleep(for: .seconds(3))
            if note == words { note = nil }
        }
    }
}

/// Fills up as the text gets long enough.
struct Ring: View {
    let share: Double

    var body: some View {
        ZStack {
            Circle().stroke(.primary.opacity(0.13), lineWidth: 3)
            Circle().trim(from: 0, to: min(1, share))
                .stroke(Color.ink, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
            if share >= 1 { Image(systemName: "checkmark").font(.system(size: 9, weight: .bold)).transition(.scale) }
        }
        .frame(width: 22, height: 22)
        .animation(.snappy, value: share)
        .accessibilityHidden(true)
    }
}

// MARK: Code

/// One step of the Python course: first the lesson, then the challenge.
struct CodeView: View {
    let goal: ChallengeGoal
    let journal: Journal
    /// Called at once when the challenge is passed, before the person goes on.
    let passed: (Proof) -> Void
    let done: (Proof) -> Void

    @State private var lesson: Lesson
    @State private var code: String
    @State private var isReading: Bool

    init(goal: ChallengeGoal, journal: Journal, passed: @escaping (Proof) -> Void, done: @escaping (Proof) -> Void) {
        self.goal = goal
        self.journal = journal
        self.passed = passed
        self.done = done
        let lesson = journal.lesson, draft = journal.draft(.code)
        let kept = draft?.challenge == lesson.id ? draft?.texts["code"] : nil
        _lesson = State(initialValue: lesson)
        _code = State(initialValue: kept ?? lesson.starter)
        // Somebody who already started does not need to read it first.
        _isReading = State(initialValue: kept == nil)
    }

    var body: some View {
        ZStack {
            if isReading {
                LessonPage(lesson: lesson, finished: journal.finished) { isReading = false }.transition(.opacity)
            } else {
                ChallengePage(goal: goal, lesson: lesson, journal: journal, code: $code, read: { isReading = true }, solved: passed, done: done).transition(.opacity)
            }
        }
        .animation(.snappy, value: isReading)
        .frame(minWidth: 1040, maxWidth: .infinity, minHeight: 600, maxHeight: .infinity)
    }
}

/// The idea with examples, on a calm page.
struct LessonPage: View {
    let lesson: Lesson
    let finished: Set<String>
    let start: () -> Void
    @State private var showsPath = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("\(lesson.chapter), lesson \(lesson.number) of \(Lesson.all.count)").foregroundStyle(.secondary)
                        Text(lesson.title).font(.system(size: 34, weight: .bold)).tracking(-0.6)
                    }
                    .padding(.bottom, 4)
                    ForEach(Array(lesson.idea.enumerated()), id: \.offset) { _, block in
                        switch block {
                        case .text(let text): Prose(text).font(.system(size: 17)).lineSpacing(6)
                        case .code(let code, let prints): Example(code: code, prints: prints)
                        }
                    }
                }
                .frame(maxWidth: ProseEditor.Page.measure, alignment: .leading)
                .padding(.horizontal, 32)
                .padding(.vertical, 36)
                .frame(maxWidth: .infinity)
            }
            HStack(spacing: 12) {
                Ring(share: Double(finished.count) / Double(Lesson.all.count))
                Text("\(finished.count) of \(Lesson.all.count) done").foregroundStyle(.secondary).monospacedDigit()
                Spacer()
                Button("All lessons") { showsPath = true }
                    .glassButton().controlSize(.large)
                    .popover(isPresented: $showsPath, arrowEdge: .top) { CoursePath(current: lesson, finished: finished) }
                Button("Start the challenge", action: start).mainButton().keyboardShortcut(.return, modifiers: .command).help("Command-Return")
            }
            .padding(.leading, 16)
            .padding(.trailing, 8)
            .frame(height: 52)
            .glassSurface(Capsule())
            .frame(maxWidth: ProseEditor.Page.measure + 48)
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
            .padding(.top, 8)
        }
    }
}

/// Text with `code` and **strong** words in it.
struct Prose: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text((try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(text))
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// A piece of code, and what it prints.
struct Example: View {
    let code: String
    let prints: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(Highlighter.colored(code)).lineSpacing(5).padding(16).frame(maxWidth: .infinity, alignment: .leading)
            Divider()
            VStack(alignment: .leading, spacing: 6) {
                Text("Prints").font(.callout).foregroundStyle(.secondary)
                Text(prints).font(.system(size: 13, design: .monospaced)).lineSpacing(4)
            }
            .padding(16)
        }
        .fixedSize(horizontal: false, vertical: true)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// The whole way, so the person sees what comes. Later lessons open one after the other.
struct CoursePath: View {
    let current: Lesson
    let finished: Set<String>

    private var chapters: [String] { Lesson.all.map(\.chapter).reduce(into: []) { if $0.last != $1 { $0.append($1) } } }

    var body: some View {
        ScrollViewReader { scroll in
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(chapters, id: \.self) { chapter in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(chapter).font(.headline)
                            Spacer()
                            let lessons = Lesson.all.filter { $0.chapter == chapter }
                            Text("\(lessons.filter { finished.contains($0.id) }.count) of \(lessons.count)").font(.callout).foregroundStyle(.secondary).monospacedDigit()
                        }
                        ForEach(Lesson.all.filter { $0.chapter == chapter }) { lesson in
                            let isDone = finished.contains(lesson.id)
                            HStack(spacing: 10) {
                                Image(systemName: isDone ? "checkmark.circle.fill" : lesson == current ? "circle.inset.filled" : "circle").frame(width: 18)
                                Text(lesson.title).fontWeight(lesson == current ? .semibold : .regular)
                            }
                            .foregroundStyle(isDone || lesson == current ? .primary : .secondary)
                            .id(lesson.id)
                            .accessibilityElement(children: .combine)
                            .accessibilityValue(isDone ? "Done" : lesson == current ? "Now" : "Later")
                        }
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .onAppear { scroll.scrollTo(current.id, anchor: .center) }
        }
        .frame(width: 300, height: 480)
    }
}

struct ChallengePage: View {
    let goal: ChallengeGoal
    let lesson: Lesson
    let journal: Journal
    @Binding var code: String
    let read: () -> Void
    let solved: (Proof) -> Void
    let done: (Proof) -> Void

    @State private var result = PythonRunner.Result()
    @State private var expected = PythonRunner.Result()
    @State private var passed: [Bool]?
    @State private var review: String?
    @State private var isChecking = false
    /// The last code that ran in the background. If the person checks this code, the answer is already here.
    @State private var known: (code: String, result: PythonRunner.Result)?
    /// The model starts to read as soon as the code works, also before the person checks it.
    @State private var remark: (code: String, words: Task<String?, Never>)?
    @State private var hintsShown = 0
    @State private var showsGoal = false
    /// After the person solved it, one good answer to compare with.
    @State private var showsAnswer = false
    @State private var note: String?

    private var isSolved: Bool { passed?.allSatisfy { $0 } ?? false }

    var body: some View {
        HStack(spacing: 0) {
            task.frame(width: 330)
            Divider()
            editor.frame(minWidth: 400, maxWidth: .infinity)
            Divider()
            output.frame(minWidth: 280, idealWidth: 340, maxWidth: 400)
        }
        // Runs the code shortly after the last key.
        .task(id: code) {
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled, known?.code != code else { return }
            keep()
            let new = await PythonRunner.run(code, checks: lesson.checks.map(\.test))
            guard !Task.isCancelled else { return }
            learn(new, for: code)
        }
        .task { expected = await PythonRunner.run(lesson.solution) }
        .onDisappear(perform: keep)
    }

    // MARK: Left: what to build

    /// A long task is easier to work through with one sentence on each line.
    private var sentences: [String] {
        guard lesson.brief.count > 260 else { return [lesson.brief] }
        return lesson.brief.replacing(#/\. (?=[A-Z])/#, with: ".\n").components(separatedBy: "\n")
    }

    /// Shows calls, names with a line in them, and texts in quotes as code, so they stand out from the sentence.
    private func marked(_ brief: String) -> AttributedString {
        var text = AttributedString(brief)
        let code = #/\{[^{}]*(\{[^{}]*\}[^{}]*)*\}|[A-Za-z_.]+\([^()]*\)|"[^"]*"|\b[A-Za-z]+_[A-Za-z_]+\b/#
        for match in brief.matches(of: code) {
            if let range = Range(match.range, in: text) { text[range].font = .system(size: 12.5, design: .monospaced).weight(.medium) }
        }
        return text
    }

    private var task: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Challenge \(lesson.number)").font(.callout).foregroundStyle(.secondary)
                            Text(lesson.title).font(.title.bold()).fixedSize(horizontal: false, vertical: true)
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(Array(sentences.enumerated()), id: \.offset) { Text(marked($1)).lineSpacing(5) }
                            }
                            .textSelection(.enabled).fixedSize(horizontal: false, vertical: true).padding(.top, 2)
                        }
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(Array(lesson.checks.enumerated()), id: \.offset) { index, check in
                                goalRow(check, state: passed.map { $0[index] } ?? (isMet(index) ? true : nil))
                            }
                        }
                        ForEach(0..<hintsShown, id: \.self) { index in
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Hint \(index + 1)").font(.callout).fontWeight(.semibold)
                                Prose(lesson.hints[index]).foregroundStyle(.secondary)
                            }
                            .transition(.opacity)
                        }
                        if let review { Remark(title: isSolved ? "It works" : "Not there yet", text: review, isGood: isSolved) }
                        Color.clear.frame(height: 1).id("end")
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollBounceBehavior(.basedOnSize)
                .onChange(of: hintsShown) { withAnimation { scroll.scrollTo("end", anchor: .bottom) } }
                .onChange(of: review) { withAnimation { scroll.scrollTo("end", anchor: .bottom) } }
            }
            HStack {
                if isSolved {
                    Button(showsAnswer ? "Show my code" : "Compare with our answer") { showsAnswer.toggle() }
                } else {
                    Button(hintsShown == 0 ? "Show a hint" : hintsShown < lesson.hints.count ? "Next hint" : "No more hints") {
                        withAnimation(.snappy) { hintsShown += 1 }
                    }
                    .disabled(hintsShown >= lesson.hints.count)
                    Spacer()
                    Button("Lesson", action: read).disabled(isChecking).help("Read the lesson again")
                }
            }
            .glassButton()
            .controlSize(.large)
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
            .padding(.top, 8)
        }
    }

    private func goalRow(_ check: Lesson.Check, state: Bool?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: state == nil ? "circle" : state == true ? "checkmark.circle.fill" : "xmark.circle")
                .foregroundStyle(state == nil ? Color.secondary : state == true ? Color.good : Color.bad)
                .contentTransition(.symbolEffect(.replace))
            Text(verbatim: check.goal).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(state == nil ? "Not checked" : state == true ? "Passed" : "Not passed")
    }

    // MARK: Middle: the editor

    private var editor: some View {
        VStack(spacing: 0) {
            HStack {
                Text(showsAnswer ? "Our answer" : "main.py").fontWeight(.semibold)
                Spacer()
                if let note { Text(note).font(.callout).foregroundStyle(.secondary).lineLimit(1) }
            }
            .padding(.horizontal, 20)
            .frame(height: 44)
            CodeEditor(text: Binding(get: { showsAnswer ? lesson.solution : code }, set: change), isEditable: !isChecking && !isSolved) {
                say("Pasting is off. Type it, and it stays with you.")
            }
            .id("\(isSolved) \(showsAnswer)")
            HStack {
                Button("Start over") { code = lesson.starter; forget() }.glassButton().controlSize(.large).disabled(isChecking || isSolved)
                Spacer()
                Button(action: main) {
                    if isChecking { ProgressView().controlSize(.small).frame(width: 90) } else { Text(isSolved ? goal.finalAction : "Check my code") }
                }
                .mainButton()
                .keyboardShortcut(.return, modifiers: .command)
                .disabled(isChecking)
                .help("Command-Return")
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
            .padding(.top, 8)
        }
    }

    // MARK: Right: what the code prints

    private var output: some View {
        let shown = showsGoal ? expected : result
        return VStack(spacing: 0) {
            HStack {
                Picker("Output", selection: $showsGoal) {
                    Text("Your output").tag(false)
                    Text("Goal").tag(true)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                Spacer()
            }
            .padding(.horizontal, 16)
            .frame(height: 44)
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if !shown.output.isEmpty { Text(verbatim: shown.output.trimmingCharacters(in: .newlines)).textSelection(.enabled) }
                    if let error = shown.error { Text(verbatim: error).foregroundStyle(Color.bad).textSelection(.enabled) }
                    if shown.output.isEmpty && shown.error == nil {
                        Text(showsGoal ? "This one prints nothing. The checks call your functions." : "Your code prints nothing yet. Use print to look at a value.")
                            .font(.body).foregroundStyle(.secondary)
                    }
                }
                .font(.system(size: 13, design: .monospaced))
                .lineSpacing(4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            }
        }
    }

    // MARK: Actions

    private func change(to text: String) {
        guard !showsAnswer, code != text else { return }
        code = text
        // The marks belong to the code that was checked.
        forget()
    }

    private func forget() {
        passed = nil
        review = nil
    }

    /// A goal turns green while the person types. It turns red only after they ask for a check.
    private func isMet(_ index: Int) -> Bool {
        guard let checks = known?.result.checks, checks.indices.contains(index) else { return false }
        return checks[index].passed
    }

    private func isRight(_ result: PythonRunner.Result) -> Bool {
        result.checks.count == lesson.checks.count && result.checks.allSatisfy(\.passed)
    }

    private func learn(_ new: PythonRunner.Result, for code: String) {
        withAnimation(.snappy) { known = (code, new) }
        result = new
        guard isRight(new), remark?.code != code else { return }
        remark?.words.cancel()
        remark = (code, Task { await Coach.remark(lesson, code: code) })
    }

    private func main() {
        if isSolved { return done(Proof(method: .coded, text: code)) }
        showsGoal = false
        if let known, known.code == code { return judge(known.result) }
        isChecking = true
        forget()
        Task {
            let code = code
            let answer = await PythonRunner.run(code, checks: lesson.checks.map(\.test))
            isChecking = false
            learn(answer, for: code)
            judge(answer)
        }
    }

    private func judge(_ answer: PythonRunner.Result) {
        // Without an answer, for example after an endless loop, no check passed.
        let results = answer.checks.count == lesson.checks.count ? answer.checks.map(\.passed) : lesson.checks.map { _ in false }
        let words = Coach.review(lesson, answer)
        withAnimation(.snappy) { (passed, review) = (results, words) }
        guard isRight(answer) else { return }
        solved(Proof(method: .coded, text: code))
        do {
            let body = "\(lesson.brief)\n\n```python\n\(code.trimmingCharacters(in: .newlines))\n```\n\n\(words)"
            let file = try journal.save(.code, title: "Python \(lesson.number): \(lesson.title)", body: body)
            try journal.finish(lesson)
            journal.keep(nil, as: .code)
            // The person can go on at once. The remark comes when it is ready, and also goes into the journal.
            Task {
                guard let more = await remark?.words.value else { return }
                withAnimation(.snappy) { review = words + "\n\n" + more }
                try? journal.add(more, to: file)
            }
        } catch { say("The code could not be saved: \(error.localizedDescription)") }
    }

    private func keep() {
        guard !isSolved else { return }
        journal.keep(code == lesson.starter ? nil : .init(challenge: lesson.id, texts: ["code": code]), as: .code)
    }

    private func say(_ words: String) {
        note = words
        Task {
            try? await Task.sleep(for: .seconds(3))
            if note == words { note = nil }
        }
    }
}
