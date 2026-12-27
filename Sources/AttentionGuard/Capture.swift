import AVFoundation
import GuardCore
import GuardSpeech
import Observation
import OSLog
import Vision

/// The live loudness. It is separate from Capture because it changes about 30 times each second.
@MainActor @Observable
final class VoiceMeter {
    private(set) var level = VoiceGate.floor
    /// The loudest level of the last second, so the color of the meter does not flicker.
    private(set) var recentPeak = VoiceGate.floor
    private(set) var loudest = VoiceGate.floor
    private var peakTime = ContinuousClock.now

    enum Loudness { case quiet, almost, enough }

    var loudness: Loudness {
        if recentPeak >= VoiceGate.minimum { return .enough }
        return recentPeak >= VoiceGate.minimum - 10 ? .almost : .quiet
    }

    /// The bar goes up at once and comes down slowly enough to see.
    func update(_ new: Float) {
        level = max(new, level - 3)
        loudest = max(loudest, new)
        if new >= recentPeak || ContinuousClock.now - peakTime > .seconds(1) {
            recentPeak = new
            peakTime = .now
        }
    }

    func restart() { loudest = VoiceGate.floor }
}

/// Runs the camera and microphone for one challenge. Nothing is recorded to disk.
/// `warmUp` starts the slow parts early, while the person still chooses a site.
@MainActor @Observable
final class Capture {
    enum State: Equatable {
        case preparing, listening
        case missed(String)
        case passed(String)
        /// Camera, microphone or speech is missing. The person types a reason instead.
        case unavailable(String)
    }

    private(set) var state: State = .preparing
    private(set) var heard = ""
    private(set) var faceInView = false
    /// For the screen: nil until the camera runs. One missed check does not change it, so it does not flicker.
    private(set) var showsFace: Bool?
    /// True after a miss, and also when the person stops in the middle of the sentence.
    private(set) var canRetry = false
    let session = AVCaptureSession()
    let meter = VoiceMeter()

    private var site = Phrase.uninstallTarget
    private var starting: Task<String?, Never>?
    /// Ready to use, but it did not start.
    private var spare: Task<Transcriber, Error>?
    private let log = Logger(subsystem: Guard.appID, category: "challenge")
    private let sampler = Sampler()
    private var transcriber: Transcriber?
    private var timeout: Task<Void, Never>?
    private var faceChecks = 0
    private var faceHits = 0
    private var facesMissed = 0
    /// Counts the attempts. Late text from an earlier attempt is ignored.
    private var round = 0
    private var pause: Task<Void, Never>?
    private var isClosed = false

    static let seconds = 15
    static let notFull = "That was not the full sentence."
    static let tooQuiet = "Too quiet. Speak up until the bar passes the mark."

    /// Starts the camera, the microphone and the speech model. It does nothing if macOS would ask a question first.
    func warmUp() {
        #if DEBUG
        let environment = ProcessInfo.processInfo.environment
        if environment["AG_CAMERA"] != nil || environment["AG_CHECK"] != nil { return }
        #endif
        guard AVCaptureDevice.authorizationStatus(for: .video) == .authorized,
              AVCaptureDevice.authorizationStatus(for: .audio) == .authorized else { return }
        prepareSpeech()
        startCamera()
    }

    private func prepareSpeech() {
        guard spare == nil, Transcribers.isAllowed else { return }
        spare = Task.detached(priority: .userInitiated) {
            let transcriber = try await Transcribers.make()
            try await transcriber.prepare()
            return transcriber
        }
    }

    /// The task returns the reason if the camera cannot start.
    @discardableResult private func startCamera() -> Task<String?, Never> {
        if let starting { return starting }
        sampler.onLevel = { [weak self] level in Task { @MainActor in self?.meter.update(level) } }
        sampler.onFace = { [weak self] seen in Task { @MainActor in self?.noteFace(seen) } }
        let camera = CameraStart(session: session, sampler: sampler), log = log
        let task = Task.detached(priority: .userInitiated) {
            let begin = ContinuousClock.now
            let problem = camera.run()
            log.notice("Camera start took \((ContinuousClock.now - begin).description, privacy: .public)")
            return problem
        }
        starting = task
        return task
    }

    /// Shows the camera and listens for the sentence of this site.
    func begin(_ site: Site) async {
        self.site = site
        #if DEBUG
        // Check the screens without using the camera: AG_CAMERA=off types a reason, AG_CAMERA=idle, almost or quiet waits, AG_CAMERA=missed or passed ends.
        switch ProcessInfo.processInfo.environment["AG_CAMERA"] {
        case "off": return fail("This Mac has no camera that works right now.")
        case "idle": state = .listening; heard = "I'm being naughty"; showsFace = true; meter.update(-27); return
        case "almost": state = .listening; heard = "I'm being"; showsFace = true; canRetry = true; meter.update(-43); return
        case "quiet": state = .listening; showsFace = false; meter.update(-58); return
        case "passed": state = .passed(Phrase.text(for: site)); return
        case "missed": heard = "I want LinkedIn"; showsFace = true; canRetry = true; state = .missed(Self.notFull); meter.update(-49); return
        default: break
        }
        #endif
        let begin = ContinuousClock.now
        guard await AVCaptureDevice.requestAccess(for: .video) else {
            return fail("Camera access is off for Attention Guard. You can turn it on in System Settings > Privacy & Security.")
        }
        guard await AVCaptureDevice.requestAccess(for: .audio) else {
            return fail("Microphone access is off for Attention Guard. You can turn it on in System Settings > Privacy & Security.")
        }
        prepareSpeech()
        sampler.isActive = true
        if let problem = await startCamera().value { return fail(problem) }
        // The person can close the window while the camera starts.
        if isClosed { return close() }
        await listen()
        log.notice("Ready to listen \((ContinuousClock.now - begin).description, privacy: .public) after the choice")
    }

    func listen() async {
        stopListening()
        round += 1
        let round = round
        canRetry = false
        heard = ""
        faceChecks = 0
        faceHits = 0
        meter.restart()
        state = .preparing
        do {
            let hints = [Phrase.text(for: site), site.name]
            let transcriber = try await takeTranscriber()
            guard !isClosed else { return await transcriber.cancel() }
            try await transcriber.start(hints: hints) { [weak self] text in Task { @MainActor in self?.noteText(text, round: round) } }
            guard !isClosed else { return await transcriber.stop() }
            self.transcriber = transcriber
            sampler.sink = transcriber
        } catch {
            return fail("Speech recognition is not available on this Mac right now.")
        }
        state = .listening
        timeout = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.seconds))
            guard !Task.isCancelled else { return }
            self?.miss()
        }
    }

    private func takeTranscriber() async throws -> Transcriber {
        if let ready = spare {
            spare = nil
            if let transcriber = try? await ready.value { return transcriber }
        }
        return try await Transcribers.make()
    }

    func close() {
        isClosed = true
        sampler.isActive = false
        stopListening()
        if let unused = spare {
            spare = nil
            Task { try? await unused.value.cancel() }
        }
        guard starting != nil else { return }
        let camera = CameraStart(session: session, sampler: sampler), starting = starting
        // Never stop a camera that is still starting.
        Task.detached {
            _ = await starting?.value
            camera.session.stopRunning()
        }
    }

    private func noteText(_ text: String, round: Int) {
        guard state == .listening, round == self.round else { return }
        heard = text
        canRetry = false
        pause?.cancel()
        evaluate()
        guard state == .listening, !text.isEmpty else { return }
        pause = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.5))
            if !Task.isCancelled { self?.canRetry = true }
        }
    }

    private func noteFace(_ seen: Bool) {
        faceInView = seen
        facesMissed = seen ? 0 : facesMissed + 1
        if seen || facesMissed >= 2 { showsFace = seen }
        guard state == .listening else { return }
        faceChecks += 1
        if seen { faceHits += 1 }
        evaluate()
    }

    private func evaluate() {
        guard Phrase.matches(heard, site: site), faceInView, faceHits * 2 >= faceChecks else { return }
        stopListening()
        state = .passed(heard)
        close()
    }

    private func miss() {
        guard state == .listening else { return }
        stopListening()
        canRetry = true
        if Phrase.matches(heard, site: site) {
            state = .missed("Your face was not in view. Look at the camera while you speak.")
        } else if heard.isEmpty {
            state = .missed(meter.loudest < VoiceGate.minimum ? Self.tooQuiet : "No words came through. Say the full sentence.")
        } else {
            state = .missed(Self.notFull)
        }
    }

    private func stopListening() {
        timeout?.cancel()
        pause?.cancel()
        sampler.sink = nil
        if let transcriber { Task { await transcriber.stop() } }
        transcriber = nil
    }

    private func fail(_ reason: String) {
        state = .unavailable(reason)
        close()
    }
}

/// Connects and starts the camera. It is slow, so it does not run on the main thread.
/// AVCaptureSession is safe to use like this, but is not marked Sendable.
private struct CameraStart: @unchecked Sendable {
    let session: AVCaptureSession
    let sampler: Sampler

    /// Returns the reason if it fails.
    func run() -> String? {
        guard let camera = AVCaptureDevice.default(for: .video), let cameraInput = try? AVCaptureDeviceInput(device: camera),
              session.canAddInput(cameraInput) else { return "This Mac has no camera that works right now." }
        guard let microphone = AVCaptureDevice.default(for: .audio),
              let microphoneInput = try? AVCaptureDeviceInput(device: microphone) else {
            return "This Mac has no microphone that works right now."
        }
        session.beginConfiguration()
        // This format is 16:9, the same shape as the preview, so the preview shows the whole picture.
        if session.canSetSessionPreset(.hd1280x720) { session.sessionPreset = .hd1280x720 }
        session.addInput(cameraInput)
        guard session.canAddInput(microphoneInput), session.canAddOutput(sampler.audio), session.canAddOutput(sampler.video) else {
            session.commitConfiguration()
            return "The camera and microphone could not start."
        }
        session.addInput(microphoneInput)
        session.addOutput(sampler.audio)
        session.addOutput(sampler.video)
        // The camera's own color format. Without this, macOS converts every picture to RGB.
        let native = kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
        if sampler.video.availableVideoPixelFormatTypes.contains(native) {
            sampler.video.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: native]
        }
        session.commitConfiguration()
        // Center Stage keeps the face in the middle, on cameras that have it.
        if camera.activeFormat.isCenterStageSupported {
            AVCaptureDevice.centerStageControlMode = .cooperative
            AVCaptureDevice.isCenterStageEnabled = true
        }
        session.startRunning()
        return session.isRunning ? nil : "The camera and microphone could not start."
    }
}

/// Receives camera frames and sound on background queues.
private final class Sampler: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate,
    AVCaptureAudioDataOutputSampleBufferDelegate, @unchecked Sendable {
    let audio = AVCaptureAudioDataOutput()
    let video = AVCaptureVideoDataOutput()
    var onFace: (@Sendable (Bool) -> Void)?
    var onLevel: (@Sendable (Float) -> Void)?

    private let audioQueue = DispatchQueue(label: "attention-guard.audio")
    private let videoQueue = DispatchQueue(label: "attention-guard.video")
    private var lastFaceCheck = CMTime.zero
    private var currentSink: Transcriber?
    private let activeLock = NSLock()
    private var active = false
    private let gate = VoiceGate()
    private var lastLevel = CMTime.zero
    private var loudest = VoiceGate.floor

    var sink: Transcriber? {
        get { audioQueue.sync { currentSink } }
        set { audioQueue.sync { currentSink = newValue } }
    }

    /// False while the camera only warms up. Pictures and sound are then thrown away at once.
    var isActive: Bool {
        get { activeLock.withLock { active } }
        set { activeLock.withLock { active = newValue } }
    }

    override init() {
        super.init()
        audio.audioSettings = [
            AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 48_000, AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 32, AVLinearPCMIsFloatKey: true,
            AVLinearPCMIsBigEndianKey: false, AVLinearPCMIsNonInterleaved: false,
        ]
        audio.setSampleBufferDelegate(self, queue: audioQueue)
        video.alwaysDiscardsLateVideoFrames = true
        video.setSampleBufferDelegate(self, queue: videoQueue)
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sample: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard isActive else { return }
        if output === audio { hear(sample) } else { look(sample) }
    }

    private func hear(_ sample: CMSampleBuffer) {
        guard let description = CMSampleBufferGetFormatDescription(sample) else { return }
        let format = AVAudioFormat(cmAudioFormatDescription: description)
        let frames = CMSampleBufferGetNumSamples(sample)
        guard frames > 0, let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(frames)) else { return }
        buffer.frameLength = AVAudioFrameCount(frames)
        let status = CMSampleBufferCopyPCMDataIntoAudioBufferList(
            sample, at: 0, frameCount: Int32(frames), into: buffer.mutableAudioBufferList)
        guard status == noErr else { return }
        let ready = gate.process(buffer)
        if let currentSink { ready.forEach(currentSink.append) }

        // The screen shows at most 30 levels each second.
        loudest = max(loudest, gate.level)
        let time = CMSampleBufferGetPresentationTimeStamp(sample)
        guard (time - lastLevel).seconds >= 1.0 / 30 else { return }
        lastLevel = time
        onLevel?(loudest)
        loudest = VoiceGate.floor
    }

    private func look(_ sample: CMSampleBuffer) {
        // Four checks each second are enough and keep the Mac cool.
        let time = CMSampleBufferGetPresentationTimeStamp(sample)
        guard (time - lastFaceCheck).seconds >= 0.25, let image = CMSampleBufferGetImageBuffer(sample) else { return }
        lastFaceCheck = time
        let request = VNDetectFaceRectanglesRequest()
        try? VNImageRequestHandler(cvPixelBuffer: image).perform([request])
        // Ignore faces far in the background, such as a photo on the wall.
        onFace?((request.results ?? []).contains { $0.boundingBox.height > 0.15 })
    }
}
