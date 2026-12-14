@preconcurrency import AVFAudio
import XCTest
@testable import VoiceLex

/// Synthetic-buffer tests for the energy VAD (PR #2 retrospective review, P2: none of the
/// configured thresholds had coverage, and `minimumUtteranceMilliseconds` wasn't implemented
/// at all). Most buffers are 50ms Float32 16kHz mono; an explicit Int16 regression test
/// matches the format SpeechAnalyzer negotiates on physical devices.
final class VoiceActivityDetectorTests: XCTestCase {
    private let configuration = VoiceActivityConfiguration.auto // start 150ms, end 750ms, min 250ms, max 7000ms

    private func makeBuffer(voiced: Bool, milliseconds: Double = 50) -> AVAudioPCMBuffer {
        makeBuffer(amplitude: voiced ? 0.5 : 0, milliseconds: milliseconds)
    }

    private func makeBuffer(amplitude: Float, milliseconds: Double = 50) -> AVAudioPCMBuffer {
        let format = AVAudioFormat(standardFormatWithSampleRate: 16000, channels: 1)!
        let frames = AVAudioFrameCount(16000 * milliseconds / 1000)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buffer.frameLength = frames
        let samples = buffer.floatChannelData![0]
        for i in 0..<Int(frames) {
            samples[i] = amplitude
        }
        return buffer
    }

    private func makeInt16Buffer(amplitude: Float, milliseconds: Double = 50) -> AVAudioPCMBuffer {
        let format = AVAudioFormat(
            commonFormat: .pcmFormatInt16,
            sampleRate: 16000,
            channels: 1,
            interleaved: false
        )!
        let frames = AVAudioFrameCount(16000 * milliseconds / 1000)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buffer.frameLength = frames
        let samples = buffer.int16ChannelData![0]
        let sample = Int16(Float(Int16.max) * amplitude)
        for i in 0..<Int(frames) {
            samples[i] = sample
        }
        return buffer
    }

    /// Feeds a sequence of (voiced, ms) chunks and returns every non-nil event in order.
    private func run(_ chunks: [(voiced: Bool, ms: Double)]) async -> [VoiceActivityDetector.Event] {
        let detector = VoiceActivityDetector(configuration: configuration)
        var events: [VoiceActivityDetector.Event] = []
        for chunk in chunks {
            if let event = await detector.process(makeBuffer(voiced: chunk.voiced, milliseconds: chunk.ms)) {
                events.append(event)
            }
        }
        return events
    }

    func testVoicedAudioShorterThanStartThresholdNeverStarts() async {
        // 100ms voiced < 150ms start threshold, then silence.
        let events = await run([(true, 50), (true, 50), (false, 50), (false, 50)])
        XCTAssertTrue(events.isEmpty)
    }

    func testSpeechStartsOnceStartThresholdIsReached() async {
        let events = await run([(true, 50), (true, 50), (true, 50)])
        XCTAssertEqual(events, [.speechStarted])
    }

    func testInt16SamplesAreNormalizedAndCanStartSpeech() async {
        let detector = VoiceActivityDetector(configuration: configuration)
        var events: [VoiceActivityDetector.Event] = []

        // Raw Int16 values for 0.001 are much larger than the 0.005 threshold, so this
        // first sequence proves the detector normalizes integer PCM instead of comparing raw
        // sample magnitudes.
        for _ in 0..<3 {
            if let event = await detector.process(makeInt16Buffer(amplitude: 0.001)) {
                events.append(event)
            }
        }
        XCTAssertTrue(events.isEmpty)

        for _ in 0..<3 {
            if let event = await detector.process(makeInt16Buffer(amplitude: 0.5)) {
                events.append(event)
            }
        }

        XCTAssertEqual(events, [.speechStarted])
    }

    func testSubMinimumBurstIsDiscardedNotEnded() async {
        // 200ms voiced (past the 150ms start threshold, under the 250ms minimum),
        // then 750ms of silence to trip end-of-silence.
        var chunks: [(Bool, Double)] = [(true, 50), (true, 50), (true, 50), (true, 50)]
        chunks += Array(repeating: (false, 50), count: 15)
        let events = await run(chunks)
        XCTAssertEqual(events, [.speechStarted, .speechDiscarded])
    }

    func testUtteranceMeetingMinimumEndsNormally() async {
        // 500ms voiced ≥ 250ms minimum, then 750ms silence.
        var chunks: [(Bool, Double)] = Array(repeating: (true, 50), count: 10)
        chunks += Array(repeating: (false, 50), count: 15)
        let events = await run(chunks)
        XCTAssertEqual(events, [.speechStarted, .speechEnded])
    }

    func testDeviceMeasuredNormalSpeechStartsAndEndsAgainstAmbientFloor() async {
        let detector = VoiceActivityDetector(configuration: configuration)
        var events: [VoiceActivityDetector.Event] = []
        let amplitudes = Array(repeating: Float(0.0007), count: 5)
            + Array(repeating: Float(0.0068), count: 10)
            + Array(repeating: Float(0.0007), count: 15)

        for amplitude in amplitudes {
            if let event = await detector.process(makeBuffer(amplitude: amplitude)) {
                events.append(event)
            }
        }

        XCTAssertEqual(events, [.speechStarted, .speechEnded])
    }

    func testModerateNoiseMidWordEnergyDropsDoNotDiscardUtterance() async {
        let detector = VoiceActivityDetector(configuration: configuration)
        var events: [VoiceActivityDetector.Event] = []
        let midWordAmplitudes: [Float] = [
            0.002526, 0.002307, 0.006, 0.006,
            0.002526, 0.002307, 0.0055,
            0.002526, 0.006,
            0.002307, 0.002526, 0.005,
            0.002307, 0.006, 0.006
        ]
        let amplitudes = Array(repeating: Float(0.002262), count: 5)
            + Array(repeating: Float(0.016628), count: 3)
            + midWordAmplitudes
            + Array(repeating: Float(0.002262), count: 15)

        for amplitude in amplitudes {
            if let event = await detector.process(makeInt16Buffer(amplitude: amplitude)) {
                events.append(event)
            }
        }

        XCTAssertEqual(events, [.speechStarted, .speechEnded])
    }

    func testNoisyTailAboveOldRelativeThresholdStillEndsUtterance() async {
        let detector = VoiceActivityDetector(configuration: configuration)
        var events: [VoiceActivityDetector.Event] = []
        let amplitudes = Array(repeating: Float(0.000972), count: 5)
            + Array(repeating: Float(0.016833), count: 10)
            + Array(repeating: Float(0.004), count: 15)

        for amplitude in amplitudes {
            if let event = await detector.process(makeBuffer(amplitude: amplitude)) {
                events.append(event)
            }
        }

        XCTAssertEqual(events, [.speechStarted, .speechEnded])
    }

    func testBriefNoiseSpikesDoNotEraseTrailingSilence() async {
        let detector = VoiceActivityDetector(configuration: configuration)
        var events: [VoiceActivityDetector.Event] = []
        let noisyTail = Array(repeating: Float(0.003), count: 5)
            + [Float(0.006)]
            + Array(repeating: Float(0.003), count: 5)
            + [Float(0.006)]
            + Array(repeating: Float(0.003), count: 5)
        let amplitudes = Array(repeating: Float(0.0007), count: 5)
            + Array(repeating: Float(0.012), count: 10)
            + noisyTail

        for amplitude in amplitudes {
            if let event = await detector.process(makeBuffer(amplitude: amplitude)) {
                events.append(event)
            }
        }

        XCTAssertEqual(events, [.speechStarted, .speechEnded])
    }

    func testRelativeDropEndsSpeechEvenWhenEnergyStaysAboveOnsetThreshold() async {
        let detector = VoiceActivityDetector(configuration: configuration)
        var events: [VoiceActivityDetector.Event] = []
        let amplitudes = Array(repeating: Float(0.004), count: 5)
            + Array(repeating: Float(0.02), count: 10)
            + Array(repeating: Float(0.006), count: 15)

        for amplitude in amplitudes {
            if let event = await detector.process(makeBuffer(amplitude: amplitude)) {
                events.append(event)
            }
        }

        XCTAssertEqual(events, [.speechStarted, .speechEnded])
    }

    func testSofterSpeechAboveAdaptiveThresholdDoesNotEndUtterance() async {
        let detector = VoiceActivityDetector(configuration: configuration)
        var events: [VoiceActivityDetector.Event] = []
        let amplitudes = Array(repeating: Float(0.0007), count: 5)
            + Array(repeating: Float(0.01), count: 10)
            + Array(repeating: Float(0.005), count: 20)

        for amplitude in amplitudes {
            if let event = await detector.process(makeBuffer(amplitude: amplitude)) {
                events.append(event)
            }
        }

        XCTAssertEqual(events, [.speechStarted])
    }

    func testSilenceShorterThanEndThresholdDoesNotEndUtterance() async {
        // 500ms voiced, 700ms silence (< 750ms), then the configured 100ms of sustained
        // resumed speech: the end candidate is abandoned and this remains one utterance.
        var chunks: [(Bool, Double)] = Array(repeating: (true, 50), count: 10)
        chunks += Array(repeating: (false, 50), count: 14)
        chunks += [(true, 50), (true, 50)]
        let events = await run(chunks)
        XCTAssertEqual(events, [.speechStarted])
    }

    func testMaxDurationForcesEnd() async {
        // Continuous voiced audio up to exactly the 7000ms cap: start fires at buffer 3
        // (150ms), so the cap lands on buffer 140 (150 + 137×50 = 7000). Feeding more voiced
        // buffers after that would legitimately begin a new utterance — the detector resets.
        let chunks: [(Bool, Double)] = Array(repeating: (true, 50), count: 140)
        let events = await run(chunks)
        XCTAssertEqual(events, [.speechStarted, .maxDurationReached])
    }
}
