//
//  VocabWord.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  The Word Observatory — core vocabulary model.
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
    var etymology: String
    var constellation: Constellation

    // MARK: - Constellation Map Position (cached 2-D projection)

    /// X coordinate on the observatory star-map (0…1 normalised).
    var embeddingX: Double

    /// Y coordinate on the observatory star-map (0…1 normalised).
    var embeddingY: Double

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
    enum MasteryLevel: String, CaseIterable {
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
        etymology: String = "",
        constellation: Constellation,
        embeddingX: Double = 0,
        embeddingY: Double = 0,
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
        self.etymology = etymology
        self.constellation = constellation
        self.embeddingX = embeddingX
        self.embeddingY = embeddingY
        self.easeFactor = easeFactor
        self.interval = interval
        self.lastReviewed = lastReviewed
        self.nextReviewDate = nextReviewDate
        self.accumulatedDwellTime = accumulatedDwellTime
    }
}
