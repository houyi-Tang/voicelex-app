@preconcurrency import AVFAudio
import Foundation

/// Thread-safe, single-consumption storage for `AVAudioConverter`'s sendable input block.
nonisolated final class AudioConverterInputProvider: @unchecked Sendable {
    private let lock = NSLock()
    private var buffer: AVAudioPCMBuffer?

    init(buffer: AVAudioPCMBuffer) {
        self.buffer = buffer
    }

    func takeBuffer() -> AVAudioPCMBuffer? {
        lock.withLock {
            defer { buffer = nil }
            return buffer
        }
    }
}
