import Foundation

nonisolated struct VoiceActivityConfiguration: Sendable {
    var preRollMilliseconds: Int
    var speechStartMilliseconds: Int
    var endSilenceMilliseconds: Int
    var minimumUtteranceMilliseconds: Int
    var maximumUtteranceMilliseconds: Int
    /// Absolute normalized RMS floor used only to detect the start of speech.
    var speechOnsetEnergyThreshold: Float
    /// Fraction of the gap between the ambient floor and recent speech energy below which
    /// audio counts toward end-of-speech silence.
    var endSpeechEnergyDropRatio: Float
    /// Absolute normalized RMS floor for end detection. This prevents a low relative ratio
    /// from following steady room noise below the level calibrated for speech onset.
    var endSpeechEnergyFloor: Float
    /// Sustained above-threshold audio required to abandon an in-progress end candidate.
    /// Shorter spikes are treated as room noise instead of erasing accumulated silence.
    var endSpeechResumeMilliseconds: Int
    /// EMA weights for adapting the ambient floor while idle and recent speech while active.
    var ambientEnergySmoothingFactor: Float
    var speechEnergySmoothingFactor: Float

    static let auto = VoiceActivityConfiguration(
        preRollMilliseconds: 250,
        speechStartMilliseconds: 150,
        endSilenceMilliseconds: 750,
        minimumUtteranceMilliseconds: 250,
        maximumUtteranceMilliseconds: 7000,
        speechOnsetEnergyThreshold: 0.005,
        endSpeechEnergyDropRatio: 0.15,
        endSpeechEnergyFloor: 0.005,
        endSpeechResumeMilliseconds: 100,
        ambientEnergySmoothingFactor: 0.1,
        speechEnergySmoothingFactor: 0.2
    )
}
