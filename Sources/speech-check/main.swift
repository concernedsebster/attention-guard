// Usage: speech-check <site-id> <audio-file> [loudness]
// Runs a recording through the same voice gate, recognizer and phrase check as the app.
// "loudness" first sets the average level of the recording, in decibels below full scale.
import AVFoundation
import GuardCore
import GuardSpeech

final class Box: @unchecked Sendable { var text = "" }

let arguments = CommandLine.arguments
guard arguments.count >= 3, let site = SiteCatalog.site(id: arguments[1]) else {
    print("Usage: speech-check <site-id> <audio-file> [loudness]")
    exit(2)
}
let file = try AVAudioFile(forReading: URL(fileURLWithPath: arguments[2]))
let sound = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length))!
try file.read(into: sound)
let samples = UnsafeMutableBufferPointer(start: sound.floatChannelData![0], count: Int(sound.frameLength))
if arguments.count > 3, let wanted = Float(arguments[3]) {
    // Average only the parts with sound, so pauses do not change the result.
    let voiced = samples.filter { abs($0) > 0.003 }
    let level = 10 * log10(voiced.reduce(0) { $0 + $1 * $1 } / Float(max(voiced.count, 1)))
    let gain = pow(10, (wanted - level) / 20)
    for index in samples.indices { samples[index] *= gain }
}

let clock = ContinuousClock(), begin = clock.now
let transcriber = try await Transcribers.make()
// AG_WARM=0 leaves the preparation out, to compare the time.
if ProcessInfo.processInfo.environment["AG_WARM"] != "0" { try await transcriber.prepare() }
let prepared = clock.now
let box = Box()
try await transcriber.start(hints: [Phrase.text(for: site), site.name]) { box.text = $0 }
let started = clock.now
let gate = VoiceGate()
var peak = VoiceGate.floor
let step = 512
// Half a second of silence at the end empties the gate.
for start in stride(from: 0, to: samples.count + Int(file.processingFormat.sampleRate / 2), by: step) {
    let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(step))!
    buffer.frameLength = AVAudioFrameCount(step)
    for frame in 0..<step { buffer.floatChannelData![0][frame] = start + frame < samples.count ? samples[start + frame] : 0 }
    for ready in gate.process(buffer) { transcriber.append(ready) }
    peak = max(peak, gate.level)
}
await transcriber.stop()
let passed = Phrase.matches(box.text, site: site)
print(passed ? "PASS" : "FAIL", site.id, "| peak \(Int(peak)) dB | prepare \((prepared - begin).formatted(.units(allowed: [.milliseconds]))), start \((started - prepared).formatted(.units(allowed: [.milliseconds]))) |", box.text)
exit(passed ? 0 : 1)
