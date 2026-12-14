@preconcurrency import AVFAudio
import Foundation

enum AudioInterruptionEvent: Sendable, Equatable {
    case began
    case endedShouldResume
    case endedShouldNotResume
    case routeChanged
}

final class AudioInterruptionHandler: Sendable {
    func events() -> AsyncStream<AudioInterruptionEvent> {
        AsyncStream { continuation in
            let center = NotificationCenter.default

            let interruptionObserver = center.addObserver(
                forName: AVAudioSession.interruptionNotification,
                object: nil,
                queue: nil
            ) { notification in
                guard let info = notification.userInfo,
                      let typeValue = info[AVAudioSessionInterruptionTypeKey] as? UInt,
                      let type = AVAudioSession.InterruptionType(rawValue: typeValue)
                else { return }

                switch type {
                case .began:
                    continuation.yield(.began)
                case .ended:
                    let optionsValue = info[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
                    let options = AVAudioSession.InterruptionOptions(rawValue: optionsValue)
                    continuation.yield(options.contains(.shouldResume) ? .endedShouldResume : .endedShouldNotResume)
                @unknown default:
                    break
                }
            }

            let routeObserver = center.addObserver(
                forName: AVAudioSession.routeChangeNotification,
                object: nil,
                queue: nil
            ) { _ in
                continuation.yield(.routeChanged)
            }

            continuation.onTermination = { _ in
                center.removeObserver(interruptionObserver)
                center.removeObserver(routeObserver)
            }
        }
    }
}
