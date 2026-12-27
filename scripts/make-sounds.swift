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

// Unlock: a light click, and then the shackle springs up with a small bright ring.
try render([
    Hit(time: 0, tones: [(420, 0.012, 0.5), (1900, 0.006, 0.4)], noise: 0.9, noiseFade: 0.004),
    Hit(time: 0.055, tones: [(260, 0.022, 0.6), (1480, 0.045, 0.35), (2960, 0.06, 0.22), (4700, 0.035, 0.1)], noise: 0.8, noiseFade: 0.006),
], seconds: 0.35, to: "scripts/sounds/unlock.wav")

// Lock: the shackle slides in, and then a deep, firm click.
try render([
    Hit(time: 0, tones: [(900, 0.006, 0.25)], noise: 0.45, noiseFade: 0.008),
    Hit(time: 0.07, tones: [(150, 0.035, 0.9), (330, 0.022, 0.6), (1250, 0.012, 0.35), (2300, 0.01, 0.15)], noise: 1, noiseFade: 0.005),
], seconds: 0.3, to: "scripts/sounds/lock.wav")
