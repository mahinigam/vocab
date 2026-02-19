//
//  VocabWord.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//

import Foundation
import SwiftData

/// The core vocabulary word persisted with SwiftData.
@Model
final class VocabWord {

    // MARK: - Identity

    @Attribute(.unique)
    var id: UUID

    // MARK: - Content

    var text: String
    var definition: String
    var example: String
    var category: WordCategory

    // MARK: - Spaced Repetition State

    /// SM-2 ease factor — starts at 2.5 and adjusts with each review.
    var easeFactor: Double

    /// Current review interval in days. 0 = brand-new word.
    var interval: Int

    /// When the user last interacted with this word.
    var lastReviewed: Date?

    /// The next scheduled review date.
    var nextReviewDate: Date

    /// Total accumulated time the user has spent looking at this word (seconds).
    var accumulatedDwellTime: Double

    // MARK: - Derived

    /// Human-readable mastery tier based on interval progress.
    enum MasteryLevel: String {
        case novice    = "Novice"
        case familiar  = "Familiar"
        case mastered  = "Mastered"

        var icon: String {
            switch self {
            case .novice:   return "circle"
            case .familiar: return "circle.lefthalf.filled"
            case .mastered: return "checkmark.circle.fill"
            }
        }
    }

    var masteryLevel: MasteryLevel {
        switch interval {
        case 0...1:   return .novice
        case 2...6:   return .familiar
        default:      return .mastered
        }
    }

    // MARK: - Init

    init(
        id: UUID = UUID(),
        text: String,
        definition: String,
        example: String,
        category: WordCategory,
        easeFactor: Double = 2.5,
        interval: Int = 0,
        lastReviewed: Date? = nil,
        nextReviewDate: Date = .now,
        accumulatedDwellTime: Double = 0
    ) {
        self.id = id
        self.text = text
        self.definition = definition
        self.example = example
        self.category = category
        self.easeFactor = easeFactor
        self.interval = interval
        self.lastReviewed = lastReviewed
        self.nextReviewDate = nextReviewDate
        self.accumulatedDwellTime = accumulatedDwellTime
    }
}
