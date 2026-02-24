//
//  PronunciationManager.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  On-device word pronunciation using AVSpeechSynthesizer.
//

import Foundation
import AVFoundation

@MainActor
final class PronunciationManager {

    static let shared = PronunciationManager()

    private let synthesizer = AVSpeechSynthesizer()

    private init() {}

    /// Speak the given word aloud using on-device voice synthesis.
    /// Uses a slower rate and British English voice for a refined feel.
    func pronounce(_ word: String) {
        guard !synthesizer.isSpeaking else { return }

        let utterance = AVSpeechUtterance(string: word)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.75
        utterance.pitchMultiplier = 1.0
        utterance.volume = 0.8

        // Prefer a premium British English voice for that cinematic quality.
        if let voice = AVSpeechSynthesisVoice(language: "en-GB") {
            utterance.voice = voice
        }

        synthesizer.speak(utterance)
    }

    /// Stop any ongoing pronunciation.
    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }
}
