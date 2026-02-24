//
//  HapticManager.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  Custom haptic patterns for card interactions.
//

import Foundation
#if canImport(CoreHaptics)
import CoreHaptics
#endif

@MainActor
final class HapticManager {

    static let shared = HapticManager()

    #if canImport(CoreHaptics)
    private var engine: CHHapticEngine?
    #endif

    private init() {
        prepareEngine()
    }

    private func prepareEngine() {
        #if canImport(CoreHaptics)
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            engine = try CHHapticEngine()
            engine?.resetHandler = { [weak self] in
                try? self?.engine?.start()
            }
            try engine?.start()
        } catch {
            print("[HapticManager] ⚠️ Could not start haptic engine: \(error)")
        }
        #endif
    }

    // MARK: - Card Reveal Pattern

    /// A developing-photograph feel: gentle build → peak → soft fade.
    func playRevealHaptic() {
        #if canImport(CoreHaptics)
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }

        var events: [CHHapticEvent] = []

        // Phase 1: Soft grain appearing (light transients)
        for i in 0..<4 {
            let time = Double(i) * 0.12
            let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.2 + Float(i) * 0.05)
            let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3)
            events.append(CHHapticEvent(eventType: .hapticTransient, parameters: [intensity, sharpness], relativeTime: time))
        }

        // Phase 2: Image forming (continuous, medium)
        let formIntensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.5)
        let formSharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.4)
        events.append(CHHapticEvent(eventType: .hapticContinuous, parameters: [formIntensity, formSharpness], relativeTime: 0.5, duration: 0.3))

        // Phase 3: Final clarity (single satisfying tap)
        let peakIntensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.8)
        let peakSharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.6)
        events.append(CHHapticEvent(eventType: .hapticTransient, parameters: [peakIntensity, peakSharpness], relativeTime: 0.85))

        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine?.makePlayer(with: pattern)
            try player?.start(atTime: CHHapticTimeImmediate)
        } catch {
            print("[HapticManager] ⚠️ Reveal haptic error: \(error)")
        }
        #endif
    }

    // MARK: - Archive Swipe (Mastered — ascending feel)

    func playArchiveHaptic() {
        #if canImport(CoreHaptics)
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }

        var events: [CHHapticEvent] = []
        for i in 0..<3 {
            let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.4 + Float(i) * 0.2)
            let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5 + Float(i) * 0.15)
            events.append(CHHapticEvent(eventType: .hapticTransient, parameters: [intensity, sharpness], relativeTime: Double(i) * 0.08))
        }

        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine?.makePlayer(with: pattern)
            try player?.start(atTime: CHHapticTimeImmediate)
        } catch {
            print("[HapticManager] ⚠️ Archive haptic error: \(error)")
        }
        #endif
    }

    // MARK: - Replay Swipe (Struggle — descending feel)

    func playReplayHaptic() {
        #if canImport(CoreHaptics)
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }

        var events: [CHHapticEvent] = []
        let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6)
        let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3)
        events.append(CHHapticEvent(eventType: .hapticContinuous, parameters: [intensity, sharpness], relativeTime: 0, duration: 0.15))

        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine?.makePlayer(with: pattern)
            try player?.start(atTime: CHHapticTimeImmediate)
        } catch {
            print("[HapticManager] ⚠️ Replay haptic error: \(error)")
        }
        #endif
    }

    // MARK: - Star Tap (constellation map)

    func playStarTapHaptic() {
        #if canImport(CoreHaptics)
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }

        let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.4)
        let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.7)
        let event = CHHapticEvent(eventType: .hapticTransient, parameters: [intensity, sharpness], relativeTime: 0)

        do {
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine?.makePlayer(with: pattern)
            try player?.start(atTime: CHHapticTimeImmediate)
        } catch {
            print("[HapticManager] ⚠️ Star tap haptic error: \(error)")
        }
        #endif
    }
}
