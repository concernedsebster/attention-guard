import AVFoundation
import GuardCore
import GuardSpeech
import SwiftUI

/// Step 1: say the sentence, or type a reason. Step 2, for an unblock only: choose the time.
struct ChallengeView: View {
    let goal: ChallengeGoal
    @Environment(AppModel.self) private var model
    @State private var capture: Capture
    @State private var proof: Proof?
    @State private var isTyping = false

    /// `capture` can already be warm.
    init(goal: ChallengeGoal, capture: Capture) {
        self.goal = goal
        _capture = State(initialValue: capture)
    }

    var body: some View {
        Group {
            if proof == nil && !isTyping {
                SpeakStep(goal: goal, capture: capture) { isTyping = true } cancel: { model.panel = nil }
            } else {
                VStack(alignment: .leading, spacing: 16) {
                    Text(proof == nil ? goal.title : "How long do you want to unblock \(goal.site.name)?")
                        .font(.title2.bold())
                        .fixedSize(horizontal: false, vertical: true)
                    if let proof {
                        TimeStep { model.finish(goal, proof: proof, minutes: $0) } cancel: { model.panel = nil }
                    } else {
                        TypeStep(notice: notice, action: goal.finalAction) { accept(Proof(method: .typed, text: $0)) } cancel: { model.panel = nil }
                    }
                }
                .padding(24)
            }
        }
        .frame(width: 480)
        .background(Color.paper)
        .task { await capture.begin(goal.site) }
        .onDisappear { capture.close() }
        // "initial" matters: the camera can fail before the first update.
        .onChange(of: capture.state, initial: true) { _, state in
            switch state {
            case .passed(let text): accept(Proof(method: .spoken, text: text))
            case .unavailable: isTyping = true
            default: break
            }
        }
        .onChange(of: isTyping) { _, typing in if typing { capture.close() } }
    }

    private var notice: String? {
        if case .unavailable(let reason) = capture.state { return reason }
        return nil
    }

    private func accept(_ proof: Proof) {
        if case .unblock = goal { self.proof = proof } else { model.finish(goal, proof: proof, minutes: 0) }
    }
}

extension ChallengeGoal {
    var finalAction: String {
        switch self {
        case .unblock: return "Continue"
        case .remove: return "Remove from the list"
        case .uninstall: return "Remove Attention Guard"
        }
    }
}

/// The whole camera picture is at the top. Nothing covers the face.
struct SpeakStep: View {
    let goal: ChallengeGoal
    let capture: Capture
    let type: () -> Void
    let cancel: () -> Void
    @State private var isSlow = false

    var body: some View {
        VStack(spacing: 0) {
            CameraPreview(session: capture.session)
                // 16:9. A fixed size, because a sheet can offer less height and the picture would shrink.
                .frame(width: 480, height: 270)
                .background(backdrop)
                .overlay(alignment: .top) { controls }
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(goal.instruction).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    sentence
                        .font(.title.bold())
                        .fixedSize(horizontal: false, vertical: true)
                        .animation(.easeOut(duration: 0.25), value: capture.heard)
                }
                VoiceMeterView(meter: capture.meter)
                VStack(alignment: .leading, spacing: 4) {
                    Text(capture.heard)
                        .font(.title3)
                        .lineLimit(2)
                        // Of a long text, the newest words stay in view.
                        .truncationMode(.head)
                        .contentTransition(.opacity)
                        .animation(.easeOut(duration: 0.2), value: capture.heard)
                    if let status { Text(status).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
                }
                // The space is always there, so the buttons do not move while words arrive.
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .topLeading)
                HStack {
                    Button("Type a reason instead", action: type).glassButton().controlSize(.large)
                    Spacer()
                    Button("Try again") { Task { await capture.listen() } }
                        .mainButton()
                        .keyboardShortcut(.defaultAction)
                        .disabled(!capture.canRetry)
                }
            }
            .padding(24)
        }
        .task {
            try? await Task.sleep(for: .seconds(2))
            isSlow = true
        }
    }

    private var controls: some View {
        HStack {
            Button(action: cancel) { Image(systemName: "xmark").frame(width: 36, height: 36).contentShape(Circle()) }
                .buttonStyle(.plain)
                .glassSurface(Circle(), tint: shade)
                .keyboardShortcut(.cancelAction)
                .accessibilityLabel("Cancel")
                .help("Cancel")
            Spacer()
            if let seen = capture.showsFace {
                Label(seen ? "Face in view" : "No face in view", systemImage: seen ? "checkmark" : "exclamationmark.triangle.fill")
                    .fontWeight(.medium)
                    .contentTransition(.symbolEffect(.replace))
                    .padding(.horizontal, 14)
                    .frame(height: 36)
                    .glassSurface(Capsule(), tint: (seen ? Color.green : .red).opacity(0.55))
                    .animation(.snappy, value: seen)
                    .transition(.opacity)
            }
        }
        .animation(.snappy, value: capture.showsFace == nil)
        // White on dark glass stays readable over any picture.
        .foregroundStyle(.white)
        .environment(\.colorScheme, .dark)
        .padding(14)
    }

    private var backdrop: AnyShapeStyle {
        #if DEBUG
        // A picture without a camera, to see how the glass looks.
        if ProcessInfo.processInfo.environment["AG_CAMERA"] != nil {
            return AnyShapeStyle(LinearGradient(colors: [.brown, .white, .teal, .black], startPoint: .topLeading, endPoint: .bottomTrailing))
        }
        #endif
        return AnyShapeStyle(.black)
    }

    private var shade: Color { .black.opacity(0.6) }

    /// Words turn from dim to full color as the guard hears the sentence.
    private var sentence: Text {
        let words = "“\(Phrase.text(for: goal.site)).”".split(separator: " ")
        let heard = Int((Double(words.count) * Phrase.progress(capture.heard, site: goal.site) + 0.001).rounded(.down))
        return Text(words.prefix(heard).joined(separator: " ") + (heard > 0 ? " " : ""))
            + Text(words.dropFirst(heard).joined(separator: " ")).foregroundStyle(.secondary)
    }

    private var status: String? {
        switch capture.state {
        case .preparing: return isSlow ? "Starting the camera and speech recognition. The first time can take a minute." : nil
        case .listening, .passed: return nil
        case .missed(let reason), .unavailable(let reason): return reason
        }
    }
}

/// Shows the voice level live, with a mark at the level that the person must reach.
/// Red is much too quiet, yellow is almost there, green is loud enough.
struct VoiceMeterView: View {
    let meter: VoiceMeter
    @Environment(\.colorScheme) private var scheme

    private static let top: Float = -14
    private static func position(_ level: Float) -> Double {
        Double(min(1, max(0, (level - VoiceGate.floor) / (top - VoiceGate.floor))))
    }

    private var color: Color {
        switch meter.loudness {
        case .quiet: return .red
        // Plain yellow is hard to see on white.
        case .almost: return scheme == .dark ? .yellow : Color(red: 0.95, green: 0.68, blue: 0)
        case .enough: return .green
        }
    }

    private var spoken: String {
        switch meter.loudness {
        case .quiet: return "Too quiet"
        case .almost: return "Almost loud enough"
        case .enough: return "Loud enough"
        }
    }

    var body: some View {
        Canvas { context, size in
            let count = 48
            let gap = size.width / Double(count)
            let lit = Int((Self.position(meter.level) * Double(count)).rounded())
            let mark = Int((Self.position(VoiceGate.minimum) * Double(count)).rounded())
            for index in 0..<count {
                let isMark = index == mark
                let height = isMark ? size.height : size.height * 0.62
                let bar = CGRect(x: Double(index) * gap + gap * 0.22, y: (size.height - height) / 2, width: gap * 0.56, height: height)
                let fill: Color = index < lit ? color : .primary.opacity(isMark ? 1 : 0.13)
                context.fill(Path(roundedRect: bar, cornerRadius: gap * 0.28), with: .color(fill))
            }
        }
        .frame(height: 34)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .glassSurface(Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Voice level")
        .accessibilityValue(spoken)
    }
}

struct TypeStep: View {
    let notice: String?
    let action: String
    let done: (String) -> Void
    let cancel: () -> Void
    @State private var text = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let notice { Text(notice).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
            Text("Explain what you will do there, in at least \(Guard.minReasonLength) characters. Pasting is off.")
                .fixedSize(horizontal: false, vertical: true)
            ReasonEditor(text: $text)
                .frame(height: 170)
                .background(.primary.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            Text(status).font(.callout).monospacedDigit().foregroundStyle(.secondary)
            HStack {
                Button("Cancel", action: cancel).glassButton().controlSize(.large).keyboardShortcut(.cancelAction)
                Spacer()
                Button(action) { done(text) }
                    .mainButton()
                    .keyboardShortcut(.defaultAction)
                    .disabled(Reason.problem(with: text) != nil)
            }
            .padding(.top, 4)
        }
    }

    private var status: String {
        switch Reason.problem(with: text) {
        case .tooShort(let remaining): return "\(remaining) characters to go"
        case .notRealSentences: return "Use real sentences. Too many words repeat."
        case nil: return "Your reason is long enough. It is not saved."
        }
    }
}

struct TimeStep: View {
    let done: (Int) -> Void
    let cancel: () -> Void
    @State private var minutes = 15.0

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("\(Int(minutes)) minutes")
                .font(.system(size: 44, weight: .semibold))
                .monospacedDigit()
                .contentTransition(.numericText(value: minutes))
                .animation(.snappy, value: minutes)
            Slider(value: $minutes, in: 5...Double(Guard.maxUnlockMinutes), step: 5) { Text("Minutes") }
                minimumValueLabel: { Text("5") } maximumValueLabel: { Text("60") }
                .labelsHidden()
                .tint(.primary)
            HStack {
                Button("Cancel", action: cancel).glassButton().controlSize(.large).keyboardShortcut(.cancelAction)
                Spacer()
                Button("Unblock for \(Int(minutes)) minutes") { done(Int(minutes)) }
                    .mainButton()
                    .keyboardShortcut(.defaultAction)
            }
            .padding(.top, 4)
        }
    }
}

struct CameraPreview: NSViewRepresentable {
    let session: AVCaptureSession

    func makeNSView(context: Context) -> NSView {
        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.videoGravity = .resizeAspectFill
        let view = NSView()
        view.layer = layer
        view.wantsLayer = true
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {}
}

/// A text box that refuses paste, drops and predicted text.
struct ReasonEditor: NSViewRepresentable {
    @Binding var text: String

    final class Editor: NSTextView {
        override func paste(_ sender: Any?) { NSSound.beep() }
        override func pasteAsPlainText(_ sender: Any?) { NSSound.beep() }
        override func pasteAsRichText(_ sender: Any?) { NSSound.beep() }
        override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool { false }
        override func readSelection(from pasteboard: NSPasteboard, type: NSPasteboard.PasteboardType) -> Bool { false }
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: ReasonEditor
        init(_ parent: ReasonEditor) { self.parent = parent }
        func textDidChange(_ notification: Notification) {
            parent.text = (notification.object as? NSTextView)?.string ?? ""
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSScrollView {
        let editor = Editor(frame: .zero)
        editor.delegate = context.coordinator
        editor.isRichText = false
        editor.font = .systemFont(ofSize: 14)
        editor.textContainerInset = NSSize(width: 8, height: 10)
        editor.autoresizingMask = [.width]
        editor.isVerticallyResizable = true
        editor.inlinePredictionType = .no
        editor.setAccessibilityLabel("Your reason")
        editor.drawsBackground = false
        editor.insertionPointColor = .labelColor
        let scroll = NSScrollView()
        scroll.drawsBackground = false
        scroll.documentView = editor
        scroll.hasVerticalScroller = true
        DispatchQueue.main.async { editor.window?.makeFirstResponder(editor) }
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) { context.coordinator.parent = self }
}
