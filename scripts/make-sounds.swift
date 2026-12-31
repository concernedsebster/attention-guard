// Makes the sounds of the lock: swift scripts/make-sounds.swift
import AVFoundation

let rate = 48_000.0

/// One metal part that is hit: tones that fade out, and a short burst of noise.
struct Hit {
    let time: Double, tones: [(pitch: Double, fade: Double, level: Double)], noise: Double, noiseFade: Double
}

func render(_ hits: [Hit], seconds: Double, to path: String) throws {
    var random = SystemRandomNumberGenerator()
    var samples = [Double](repeating: 0, count: Int(seconds * rate))
    for hit in hits {
        var soft = 0.0
        for index in Int(hit.time * rate)..<samples.count {
            let t = Double(index) / rate - hit.time
            let attack = min(1, t / 0.0006)
            for tone in hit.tones { samples[index] += attack * tone.level * exp(-t / tone.fade) * sin(2 * .pi * tone.pitch * t) }
            soft += 0.45 * (Double.random(in: -1...1, using: &random) - soft)
            samples[index] += attack * hit.noise * exp(-t / hit.noiseFade) * soft
        }
    }
    let peak = samples.map(abs).max() ?? 1
    let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1)!
    let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count))!
    buffer.frameLength = buffer.frameCapacity
    for (index, sample) in samples.enumerated() {
        let end = min(1, Double(samples.count - index) / (0.02 * rate))
        buffer.floatChannelData![0][index] = Float(sample / peak * 0.5 * end)
    }
    let settings: [String: Any] = [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: rate, AVNumberOfChannelsKey: 1, AVLinearPCMBitDepthKey: 16]
    try AVAudioFile(forWriting: URL(fileURLWithPath: path), settings: settings).write(from: buffer)
}

// Both sounds start with the same note. The second note tells them apart: up is open, down is closed.
let start = Hit(time: 0, tones: [(660, 0.026, 0.6), (1980, 0.008, 0.25)], noise: 0.6, noiseFade: 0.004)

// Unlock: the shackle springs up with a small bright ring, an octave above the first note.
try render([
    start,
    Hit(time: 0.075, tones: [(1320, 0.06, 0.8), (2640, 0.045, 0.22), (3960, 0.03, 0.08)], noise: 0.45, noiseFade: 0.004),
], seconds: 0.4, to: "scripts/sounds/unlock.wav")

// Lock: a deep, firm click, more than an octave below the first note.
try render([
    start,
    Hit(time: 0.075, tones: [(165, 0.04, 0.9), (330, 0.028, 0.6), (990, 0.01, 0.2)], noise: 0.9, noiseFade: 0.005),
], seconds: 0.32, to: "scripts/sounds/lock.wav")
