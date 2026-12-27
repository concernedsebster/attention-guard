import AVFoundation
import Speech

/// Turns microphone audio into text. Audio never leaves the Mac.
public protocol Transcriber: AnyObject, Sendable {
    /// Loads the speech model. Optional: call it early, and `start` is faster.
    func prepare() async throws
    /// `hints` are words that it should expect. `onText` gets the full text so far, each time it changes.
    func start(hints: [String], onText: @escaping @Sendable (String) -> Void) async throws
    /// Call from one thread at a time.
    func append(_ buffer: AVAudioPCMBuffer)
    func stop() async
    /// Ends without a last result. Also for a transcriber that did not start.
    func cancel() async
}

public enum SpeechProblem: LocalizedError {
    case unavailable

    public var errorDescription: String? { "On-device speech recognition is not available on this Mac." }
}

public enum Transcribers {
    /// Picks the best on-device recognizer.
    public static func make() async throws -> Transcriber {
        if #available(macOS 26, *), let modern = await AnalyzerTranscriber() { return modern }
        return try await ClassicTranscriber()
    }

    /// False if `make` could show a question from macOS.
    public static var isAllowed: Bool {
        if #available(macOS 26, *) { return true }
        return SFSpeechRecognizer.authorizationStatus() == .authorized
    }
}

/// macOS 26 and later. The system downloads the language model once, then works offline.
@available(macOS 26, *)
final class AnalyzerTranscriber: Transcriber, @unchecked Sendable {
    private let module: DictationTranscriber
    private let analyzer: SpeechAnalyzer
    private let input: AsyncStream<AnalyzerInput>
    private let feed: AsyncStream<AnalyzerInput>.Continuation
    private var format: AVAudioFormat?
    private var converter: AVAudioConverter?
    private var reader: Task<Void, Never>?

    init?() async {
        guard let locale = await DictationTranscriber.supportedLocale(equivalentTo: Locale(identifier: "en-US")) else {
            return nil
        }
        module = DictationTranscriber(locale: locale, preset: .progressiveShortDictation)
        // The model stays for a moment, so "Try again" is fast.
        analyzer = SpeechAnalyzer(modules: [module], options: .init(priority: .userInitiated, modelRetention: .lingering))
        (input, feed) = AsyncStream.makeStream()
    }

    func prepare() async throws {
        guard format == nil else { return }
        if let request = try await AssetInventory.assetInstallationRequest(supporting: [module]) {
            try await request.downloadAndInstall()
        }
        guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [module]) else {
            throw SpeechProblem.unavailable
        }
        try await analyzer.prepareToAnalyze(in: format)
        self.format = format
    }

    func start(hints: [String], onText: @escaping @Sendable (String) -> Void) async throws {
        try await prepare()
        let context = AnalysisContext()
        context.contextualStrings[.general] = hints
        try await analyzer.setContext(context)

        reader = Task { [module] in
            var settled = ""
            do {
                for try await result in module.results {
                    let text = String(result.text.characters)
                    onText(settled + text)
                    if result.isFinal { settled += text + " " }
                }
            } catch {}
        }
        try await analyzer.start(inputSequence: input)
    }

    func append(_ buffer: AVAudioPCMBuffer) {
        guard let format else { return }
        if converter?.inputFormat != buffer.format { converter = AVAudioConverter(from: buffer.format, to: format) }
        guard let converter else { return }
        let ratio = format.sampleRate / buffer.format.sampleRate
        let capacity = AVAudioFrameCount(Double(buffer.frameLength) * ratio) + 64
        guard let output = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity) else { return }
        var used = false
        converter.convert(to: output, error: nil) { _, status in
            if used { status.pointee = .noDataNow; return nil }
            used = true
            status.pointee = .haveData
            return buffer
        }
        if output.frameLength > 0 { feed.yield(AnalyzerInput(buffer: output)) }
    }

    func stop() async {
        feed.finish()
        try? await analyzer.finalizeAndFinishThroughEndOfInput()
        await reader?.value
    }

    func cancel() async {
        feed.finish()
        await analyzer.cancelAndFinishNow()
        reader?.cancel()
    }
}

/// macOS 14 and 15. Uses the on-device model only, never Apple's servers.
final class ClassicTranscriber: Transcriber, @unchecked Sendable {
    private let recognizer: SFSpeechRecognizer
    private let request = SFSpeechAudioBufferRecognitionRequest()
    private var task: SFSpeechRecognitionTask?

    init() async throws {
        let allowed = await withCheckedContinuation { done in
            SFSpeechRecognizer.requestAuthorization { done.resume(returning: $0 == .authorized) }
        }
        guard allowed, let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US")),
              recognizer.isAvailable, recognizer.supportsOnDeviceRecognition else { throw SpeechProblem.unavailable }
        self.recognizer = recognizer
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = true
    }

    func prepare() async throws {}

    func start(hints: [String], onText: @escaping @Sendable (String) -> Void) async throws {
        request.contextualStrings = hints
        task = recognizer.recognitionTask(with: request) { result, _ in
            if let result { onText(result.bestTranscription.formattedString) }
        }
    }

    func append(_ buffer: AVAudioPCMBuffer) { request.append(buffer) }

    func stop() async {
        request.endAudio()
        task?.finish()
    }

    func cancel() async { task?.cancel() }
}
