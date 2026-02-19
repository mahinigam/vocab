//
//  TimeTracker.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  Lightweight dwell-time tracker using Date intervals (no Timer polling).
//

import Foundation
import Observation

@Observable
final class TimeTracker {

    // MARK: - State

    private(set) var isTracking = false
    private var startDate: Date?
    private var accumulated: TimeInterval = 0

    /// The current elapsed time (live while tracking, frozen when stopped).
    var elapsed: TimeInterval {
        guard let start = startDate else { return accumulated }
        return accumulated + Date.now.timeIntervalSince(start)
    }

    // MARK: - Controls

    /// Begin tracking dwell time.
    func start() {
        guard !isTracking else { return }
        startDate = .now
        isTracking = true
    }

    /// Stop tracking and return the total dwell time.
    @discardableResult
    func stop() -> TimeInterval {
        guard isTracking, let start = startDate else { return accumulated }
        accumulated += Date.now.timeIntervalSince(start)
        startDate = nil
        isTracking = false
        return accumulated
    }

    /// Reset everything for the next word.
    func reset() {
        startDate = nil
        accumulated = 0
        isTracking = false
    }
}
