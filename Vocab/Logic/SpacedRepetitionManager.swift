//
//  SpacedRepetitionManager.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  Implicit SM-2 variant: dwell-time → quality score → interval/ease update.
//

import Foundation
import SwiftData

struct SpacedRepetitionManager {

    // MARK: - Dwell-Time → Quality Mapping

    /// Maps how long the user lingered on a card to an SM-2 quality score.
    /// - < 5 s  → 5 (Easy — hardly paused)
    /// - 5–15 s → 3 (Medium — studied it)
    /// - > 15 s → 1 (Struggle — needed time)
    static func quality(for dwellTime: TimeInterval) -> Int {
        // Cap dwell time to 60s max to prevent AFK penalty
        let clampedDwell = min(dwellTime, 60.0)
        
        switch clampedDwell {
        case ..<5:    return 5
        case 5...15:  return 3
        default:      return 1
        }
    }

    // MARK: - Core SM-2 Update

    /// Process a review and mutate the word's spaced-repetition state in place.
    static func processReview(word: VocabWord, dwellTime: TimeInterval) {
        let q = quality(for: dwellTime)

        // Accumulate total study time
        word.accumulatedDwellTime += dwellTime
        word.lastReviewed = .now

        // --- Ease Factor update (SM-2 formula) ---
        // EF' = EF + (0.1 − (5 − q) × (0.08 + (5 − q) × 0.02))
        let rawEF = word.easeFactor + (0.1 - Double(5 - q) * (0.08 + Double(5 - q) * 0.02))
        word.easeFactor = max(1.3, rawEF)   // floor at 1.3

        // --- Interval update ---
        if q < 3 {
            // Failed / struggle → reset interval
            word.interval = 0
        } else {
            switch word.interval {
            case 0:
                word.interval = 1
            case 1:
                word.interval = 6
            default:
                word.interval = Int(Double(word.interval) * word.easeFactor)
            }
        }

        // --- Schedule next review ---
        word.nextReviewDate = Calendar.current.date(
            byAdding: .day,
            value: max(1, word.interval),
            to: .now
        ) ?? .now
    }

    // MARK: - Manual Override

    /// Force-archive (Mastered): user swiped up. Treat as quality 5.
    static func archive(word: VocabWord, dwellTime: TimeInterval) {
        processReview(word: word, dwellTime: max(dwellTime, 0.5))
        // Bump interval further to push it out
        if word.interval < 7 { word.interval = 7 }
        word.nextReviewDate = Calendar.current.date(
            byAdding: .day, value: word.interval, to: .now
        ) ?? .now
    }

    /// Force-replay (Struggle): user swiped down. Treat as quality 1.
    static func replay(word: VocabWord, dwellTime: TimeInterval) {
        word.accumulatedDwellTime += dwellTime
        word.lastReviewed = .now
        word.interval = 0
        word.easeFactor = max(1.3, word.easeFactor - 0.2)
        word.nextReviewDate = .now   // show again immediately
    }

    // MARK: - Daily Fetch

    /// Fetch up to 5 words due for review today, prioritizing overdue items.
    static func fetchDailyWords(from context: ModelContext) -> [VocabWord] {
        let now = Date.now
        let predicate = #Predicate<VocabWord> { word in
            word.nextReviewDate <= now
        }
        var descriptor = FetchDescriptor<VocabWord>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.nextReviewDate, order: .forward)]
        )
        descriptor.fetchLimit = 5

        return (try? context.fetch(descriptor)) ?? []
    }

    /// Fetch *all* words due (for Demo Mode reset verification, etc.).
    static func fetchAllDueWords(from context: ModelContext) -> [VocabWord] {
        let now = Date.now
        let predicate = #Predicate<VocabWord> { word in
            word.nextReviewDate <= now
        }
        let descriptor = FetchDescriptor<VocabWord>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.nextReviewDate, order: .forward)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }
}
