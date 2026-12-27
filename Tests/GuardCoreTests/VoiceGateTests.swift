import AVFoundation
import XCTest
@testable import GuardSpeech

final class VoiceGateTests: XCTestCase {
    let format = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 1)!

    /// Feeds one second pieces and returns the loudest sample that came out of each.
    func run(_ gate: VoiceGate, amplitude: Float, frequency: Float = 200, seconds: Double) -> [Float] {
        (0..<Int(seconds * 100)).flatMap { step -> [Float] in
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 480)!
            buffer.frameLength = 480
            for frame in 0..<480 {
                buffer.floatChannelData![0][frame] = amplitude * sin(2 * .pi * frequency * Float(step * 480 + frame) / 48_000)
            }
            return gate.process(buffer).map { out in (0..<480).map { abs(out.floatChannelData![0][$0]) }.max()! }
        }
    }

    func testQuietSoundBecomesSilence() {
        let gate = VoiceGate()
        XCTAssertEqual(run(gate, amplitude: 0.005, seconds: 1).max(), 0)
        XCTAssertLessThan(gate.level, VoiceGate.minimum)
    }

    func testClearSoundPassesWithItsStart() {
        let gate = VoiceGate()
        _ = run(gate, amplitude: 0.005, seconds: 1)
        let out = run(gate, amplitude: 0.1, seconds: 1)
        XCTAssertGreaterThan(gate.level, VoiceGate.minimum)
        XCTAssertEqual(out[0], 0.005, accuracy: 0.0001, "sound from just before the gate opened")
        XCTAssertEqual(out.last!, 0.1, accuracy: 0.001)
    }

    func testGateCloses() {
        let gate = VoiceGate()
        _ = run(gate, amplitude: 0.1, seconds: 1)
        XCTAssertEqual(run(gate, amplitude: 0.005, seconds: 2).last, 0)
    }

    func testHissCountsLessThanVoice() {
        let voice = VoiceGate(), hiss = VoiceGate()
        _ = run(voice, amplitude: 0.05, seconds: 0.5)
        _ = run(hiss, amplitude: 0.05, frequency: 5000, seconds: 0.5)
        XCTAssertGreaterThan(voice.level - hiss.level, 15)
    }
}
