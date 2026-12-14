import Foundation

struct SpeechRecognitionResult: Sendable, Equatable {
    var text: String
    var alternatives: [String]
    var isFinal: Bool
}
