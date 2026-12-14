@preconcurrency import AVFAudio
import Foundation
import os

/// Simple energy-based (RMS) voice activity detector. Pure and stateful-but-isolated,
/// so it's cheap to unit test once a test target exists (no device/audio hardware needed —
/// feed it synthetic AVAudioPCMBuffers).
actor VoiceActivityDetector {
    enum Event: Sendable, Equatable {
        case speechStarted
        case speechEnded
        /// End-of-silence was reached but the voiced portion was shorter than
        /// `minimumUtteranceMilliseconds` — a noise burst, not a word. The caller should
        /// abandon the utterance instead of finalizing it (PRD §6.3 "最短语音: 250 ms";
        /// PR #2 retrospective review, P2).
        case speechDiscarded
        case maxDurationReached
    }

    private let configuration: VoiceActivityConfiguration
    private var voicedMilliseconds: Double = 0
    private var silentMilliseconds: Double = 0
    private var resumedSpeechMilliseconds: Double = 0
    private var utteranceMilliseconds: Double = 0
    private var isSpeaking = false
    private var pendingSpeechPeakEnergy: Float = 0
    private var ambientEnergy: Float?
    private var utteranceAmbientEnergy: Float = 0
    private var speechReferenceEnergy: Float = 0
    private var didLogUnreadableFormat = false

    init(configuration: VoiceActivityConfiguration) {
        self.configuration = configuration
    }

    func reset() {
        resetUtterance()
        ambientEnergy = nil
    }

    private func resetUtterance() {
        voicedMilliseconds = 0
        silentMilliseconds = 0
        resumedSpeechMilliseconds = 0
        utteranceMilliseconds = 0
        isSpeaking = false
        pendingSpeechPeakEnergy = 0
        utteranceAmbientEnergy = 0
        speechReferenceEnergy = 0
    }

    func process(_ buffer: AVAudioPCMBuffer) -> Event? {
        let durationMilliseconds = 1000.0 * Double(buffer.frameLength) / buffer.format.sampleRate
        guard let energy = Self.rmsEnergy(of: buffer) else {
            if !didLogUnreadableFormat {
                AppLogger.audio.error(
                    "VAD cannot read PCM format: \(String(describing: buffer.format), privacy: .public)"
                )
                didLogUnreadableFormat = true
            }
            return nil
        }
        didLogUnreadableFormat = false
        let wasSpeaking = isSpeaking
        let decisionThreshold = wasSpeaking
            ? adaptiveEndEnergyThreshold
            : configuration.speechOnsetEnergyThreshold
        let ambientAtDecision = ambientEnergy ?? 0
        let speechReferenceAtDecision = speechReferenceEnergy
        let event: Event?

        if wasSpeaking {
            event = processWhileSpeaking(durationMilliseconds: durationMilliseconds, energy: energy)
        } else {
            event = processWhileSilent(durationMilliseconds: durationMilliseconds, energy: energy)
        }

        if let event {
            AppLogger.audio.info(
                "VAD event \(event.logName, privacy: .public); RMS \(energy, privacy: .public); mode \(wasSpeaking ? "end" : "onset", privacy: .public); threshold \(decisionThreshold, privacy: .public); ambient \(ambientAtDecision, privacy: .public); speech reference \(speechReferenceAtDecision, privacy: .public)"
            )
        }
        return event
    }

    private var adaptiveEndEnergyThreshold: Float {
        let ratio = min(max(configuration.endSpeechEnergyDropRatio, 0), 1)
        let speechAboveAmbient = max(0, speechReferenceEnergy - utteranceAmbientEnergy)
        let relativeThreshold = utteranceAmbientEnergy + speechAboveAmbient * ratio
        return max(configuration.endSpeechEnergyFloor, relativeThreshold)
    }

    private func processWhileSpeaking(durationMilliseconds: Double, energy: Float) -> Event? {
        utteranceMilliseconds += durationMilliseconds
        let endThreshold = adaptiveEndEnergyThreshold

        if energy >= endThreshold {
            if silentMilliseconds == 0 {
                updateSpeechReference(with: energy)
            } else {
                resumedSpeechMilliseconds += durationMilliseconds
                let requiredResumeMilliseconds = Double(
                    max(0, configuration.endSpeechResumeMilliseconds)
                )
                if resumedSpeechMilliseconds >= requiredResumeMilliseconds {
                    AppLogger.audio.debug(
                        "VAD end candidate reset after \(self.silentMilliseconds, privacy: .public) ms; sustained speech \(self.resumedSpeechMilliseconds, privacy: .public) ms; RMS \(energy, privacy: .public); threshold \(endThreshold, privacy: .public)"
                    )
                    silentMilliseconds = 0
                    resumedSpeechMilliseconds = 0
                    updateSpeechReference(with: energy)
                }
            }
        } else {
            resumedSpeechMilliseconds = 0
            if silentMilliseconds == 0 {
                AppLogger.audio.debug(
                    "VAD end candidate started; RMS \(energy, privacy: .public); threshold \(endThreshold, privacy: .public); ambient \(self.utteranceAmbientEnergy, privacy: .public); speech reference \(self.speechReferenceEnergy, privacy: .public)"
                )
            }
            silentMilliseconds += durationMilliseconds
            if silentMilliseconds >= Double(configuration.endSilenceMilliseconds) {
                // The trailing silence is part of utteranceMilliseconds, so subtract it back
                // out — the minimum applies to the voiced portion, not voiced + 750ms of tail.
                let voicedPortionMilliseconds = utteranceMilliseconds - silentMilliseconds
                resetUtterance()
                return voicedPortionMilliseconds >= Double(configuration.minimumUtteranceMilliseconds)
                    ? .speechEnded
                    : .speechDiscarded
            }
        }

        if utteranceMilliseconds >= Double(configuration.maximumUtteranceMilliseconds) {
            resetUtterance()
            return .maxDurationReached
        }

        return nil
    }

    private func updateSpeechReference(with energy: Float) {
        speechReferenceEnergy = smoothed(
            current: speechReferenceEnergy,
            sample: energy,
            factor: configuration.speechEnergySmoothingFactor
        )
    }

    private func processWhileSilent(durationMilliseconds: Double, energy: Float) -> Event? {
        guard energy >= configuration.speechOnsetEnergyThreshold else {
            voicedMilliseconds = 0
            pendingSpeechPeakEnergy = 0
            ambientEnergy = smoothed(
                current: ambientEnergy,
                sample: energy,
                factor: configuration.ambientEnergySmoothingFactor
            )
            return nil
        }

        pendingSpeechPeakEnergy = max(pendingSpeechPeakEnergy, energy)
        voicedMilliseconds += durationMilliseconds
        guard voicedMilliseconds >= Double(configuration.speechStartMilliseconds) else {
            return nil
        }

        isSpeaking = true
        utteranceMilliseconds = voicedMilliseconds
        utteranceAmbientEnergy = min(
            ambientEnergy ?? 0,
            configuration.speechOnsetEnergyThreshold
        )
        speechReferenceEnergy = max(
            pendingSpeechPeakEnergy,
            configuration.speechOnsetEnergyThreshold
        )
        voicedMilliseconds = 0
        silentMilliseconds = 0
        pendingSpeechPeakEnergy = 0
        return .speechStarted
    }

    private func smoothed(current: Float?, sample: Float, factor: Float) -> Float {
        guard let current else { return sample }
        let clampedFactor = min(max(factor, 0), 1)
        return current + clampedFactor * (sample - current)
    }

    private func smoothed(current: Float, sample: Float, factor: Float) -> Float {
        smoothed(current: Optional(current), sample: sample, factor: factor)
    }

    /// Returns normalized RMS energy for every PCM common format `AVAudioConverter` can
    /// negotiate with SpeechAnalyzer. Integer samples are scaled to the same range as
    /// floating-point PCM so one VAD threshold works across device-specific target formats.
    private static func rmsEnergy(of buffer: AVAudioPCMBuffer) -> Float? {
        let frameLength = Int(buffer.frameLength)
        guard frameLength > 0 else { return 0 }

        let channelCount = Int(buffer.format.channelCount)
        guard channelCount > 0 else { return nil }
        let stride = buffer.stride

        switch buffer.format.commonFormat {
        case .pcmFormatFloat32:
            guard let channelData = buffer.floatChannelData else { return nil }
            return rootMeanSquare(
                frameLength: frameLength,
                channelCount: channelCount
            ) { channel, frame in
                Double(channelData[channel][frame * stride])
            }

        case .pcmFormatFloat64:
            return float64RootMeanSquare(of: buffer)

        case .pcmFormatInt16:
            guard let channelData = buffer.int16ChannelData else { return nil }
            let scale = Double(Int16.max)
            return rootMeanSquare(
                frameLength: frameLength,
                channelCount: channelCount
            ) { channel, frame in
                Double(channelData[channel][frame * stride]) / scale
            }

        case .pcmFormatInt32:
            guard let channelData = buffer.int32ChannelData else { return nil }
            let scale = Double(Int32.max)
            return rootMeanSquare(
                frameLength: frameLength,
                channelCount: channelCount
            ) { channel, frame in
                Double(channelData[channel][frame * stride]) / scale
            }

        case .otherFormat:
            return nil

        @unknown default:
            return nil
        }
    }

    private static func float64RootMeanSquare(of buffer: AVAudioPCMBuffer) -> Float? {
        let mutableBufferList = UnsafeMutablePointer(mutating: buffer.audioBufferList)
        let audioBuffers = UnsafeMutableAudioBufferListPointer(mutableBufferList)
        var sumOfSquares = 0.0
        var sampleCount = 0

        for audioBuffer in audioBuffers {
            guard let data = audioBuffer.mData else { continue }
            let count = Int(audioBuffer.mDataByteSize) / MemoryLayout<Double>.stride
            let samples = data.assumingMemoryBound(to: Double.self)
            for index in 0..<count {
                let sample = samples[index]
                sumOfSquares += sample * sample
            }
            sampleCount += count
        }

        guard sampleCount > 0 else { return nil }
        return Float((sumOfSquares / Double(sampleCount)).squareRoot())
    }

    private static func rootMeanSquare(
        frameLength: Int,
        channelCount: Int,
        sampleAt: (_ channel: Int, _ frame: Int) -> Double
    ) -> Float {
        var sumOfSquares = 0.0
        for channel in 0..<channelCount {
            for frame in 0..<frameLength {
                let sample = sampleAt(channel, frame)
                sumOfSquares += sample * sample
            }
        }

        let sampleCount = Double(frameLength * channelCount)
        return Float((sumOfSquares / sampleCount).squareRoot())
    }
}

private extension VoiceActivityDetector.Event {
    nonisolated var logName: String {
        switch self {
        case .speechStarted: "speechStarted"
        case .speechEnded: "speechEnded"
        case .speechDiscarded: "speechDiscarded"
        case .maxDurationReached: "maxDurationReached"
        }
    }
}
