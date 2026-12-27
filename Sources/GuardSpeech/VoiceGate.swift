import AVFoundation

/// Measures how loud a voice is and lets only clear speech through to the recognizer.
/// Quiet parts become silence, so a whisper is never heard. Use it from one thread at a time.
public final class VoiceGate {
    /// The level that opens the gate, in decibels below the loudest sound the microphone can record.
    public static let minimum: Float = -38
    /// The lowest level that is shown.
    public static let floor: Float = -70
    /// Words have soft parts and short pauses, so the gate stays open for a moment.
    static let holdSeconds = 0.6
    /// The start of a word is softer than its middle, so sound from just before the gate opened passes too.
    static let leadSeconds = 0.25
    /// Whispering has almost no sound in this range, and speaking has most of its sound there.
    static let band: ClosedRange<Double> = 100...1000

    public private(set) var level = VoiceGate.floor

    private var waiting: [(buffer: AVAudioPCMBuffer, passes: Bool)] = []
    private var waitingFrames = 0
    private var holdFrames = 0
    private var power: Float = 0
    private var low: Float = 0, bandA: Float = 0, bandB: Float = 0

    public init() {}

    /// Takes one buffer and returns the buffers that are ready, a quarter of a second later.
    /// Works on 32-bit float audio and reads the first channel.
    public func process(_ buffer: AVAudioPCMBuffer) -> [AVAudioPCMBuffer] {
        guard let channels = buffer.floatChannelData, buffer.frameLength > 0 else { return [buffer] }
        let rate = Float(buffer.format.sampleRate)
        let highPass = 1 - exp(-2 * Float.pi * Float(Self.band.lowerBound) / rate)
        let lowPass = 1 - exp(-2 * Float.pi * Float(Self.band.upperBound) / rate)
        let average = 1 - exp(-1 / (0.05 * rate))
        let frames = Int(buffer.frameLength), stride = buffer.stride
        var loudest: Float = 0
        for frame in 0..<frames {
            let sample = channels[0][frame * stride]
            low += highPass * (sample - low)
            bandA += lowPass * (sample - low - bandA)
            bandB += lowPass * (bandA - bandB)
            power += average * (bandB * bandB - power)
            loudest = max(loudest, power)
        }
        level = max(Self.floor, 10 * log10(max(loudest, 1e-12)))

        if level >= Self.minimum {
            holdFrames = Int(Self.holdSeconds * Double(rate))
            for index in waiting.indices { waiting[index].passes = true }
        }
        waiting.append((buffer, holdFrames > 0))
        waitingFrames += frames
        holdFrames = max(0, holdFrames - frames)

        var ready: [AVAudioPCMBuffer] = []
        while let first = waiting.first, waitingFrames - Int(first.buffer.frameLength) >= Int(Self.leadSeconds * Double(rate)) {
            waiting.removeFirst()
            waitingFrames -= Int(first.buffer.frameLength)
            ready.append(first.passes ? first.buffer : Self.silence(like: first.buffer))
        }
        return ready
    }

    private static func silence(like buffer: AVAudioPCMBuffer) -> AVAudioPCMBuffer {
        guard let silent = AVAudioPCMBuffer(pcmFormat: buffer.format, frameCapacity: buffer.frameLength) else { return buffer }
        silent.frameLength = buffer.frameLength
        for part in UnsafeMutableAudioBufferListPointer(silent.mutableAudioBufferList) {
            if let data = part.mData { memset(data, 0, Int(part.mDataByteSize)) }
        }
        return silent
    }
}
