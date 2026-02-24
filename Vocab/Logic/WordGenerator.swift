//
//  WordGenerator.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  On-device word generation using Apple Foundation Models.
//  Generates unlimited vocabulary with definitions, examples, and etymologies.
//

import Foundation
import SwiftData
import NaturalLanguage
import FoundationModels

// MARK: - Generable Output Schema

/// Structured output for a single AI-generated word.
/// The @Generable macro constrains the model to produce valid, typed data.
@Generable
struct GeneratedWordData {

    @Guide(description: "A single uncommon but real English word suitable for vocabulary learning. Must be a real, dictionary-recognized word. Do not invent words.")
    var word: String

    @Guide(description: "A clear, concise definition in one to two sentences. Written for a learner, not a dictionary.")
    var definition: String

    @Guide(description: "A natural example sentence using the word in proper context.")
    var example: String

    @Guide(description: """
        Etymology in the format: 'Language · root (meaning)'. \
        Use only verified linguistic roots from Latin, Greek, French, German, Old English, Arabic, Japanese, Sanskrit, or other real languages. \
        For compound roots use '+' separator, e.g. 'Greek · petra (stone) + ichōr (blood of the gods)'. \
        If the word is a modern coinage, write 'Modern coinage · coined by [author/source] ([year] if known)'. \
        If you are not confident about the etymology, return an empty string.
        """)
    var etymology: String

    @Guide(description: "The thematic constellation this word belongs to. Must be exactly one of: Vellichor, Petrichor, Eloquence, Reverie, Sophia, Arcanum")
    var constellation: String
}

/// Batch output: a list of generated words.
@Generable
struct GeneratedWordBatch {
    @Guide(description: "A list of generated vocabulary words. Each must be unique and not duplicated.")
    var words: [GeneratedWordData]
}

// MARK: - Availability

/// The current state of on-device AI word generation.
enum WordGeneratorAvailability {
    case available
    case appleIntelligenceNotEnabled
    case modelNotReady
    case deviceNotEligible
}

// MARK: - Word Generator

@MainActor
final class WordGenerator {

    static let shared = WordGenerator()
    private init() {}

    /// Check if Foundation Models are available on this device.
    func checkAvailability() -> WordGeneratorAvailability {
        let availability = SystemLanguageModel.default.availability
        switch availability {
        case .available:
            return .available
        case .unavailable(let reason):
            switch reason {
            case .appleIntelligenceNotEnabled:
                return .appleIntelligenceNotEnabled
            case .modelNotReady:
                return .modelNotReady
            case .deviceNotEligible:
                return .deviceNotEligible
            @unknown default:
                return .deviceNotEligible
            }
        @unknown default:
            return .deviceNotEligible
        }
    }

    /// Generate new vocabulary words using the on-device language model.
    /// - Parameters:
    ///   - count: Number of words to generate (default 5).
    ///   - existingWords: Words already in the database, to avoid duplicates.
    ///   - context: SwiftData model context for saving generated words.
    /// - Returns: Array of newly created VocabWord objects, or empty if generation fails.
    func generateWords(
        count: Int = 5,
        existingWords: [String],
        context: ModelContext
    ) async -> [VocabWord] {
        guard checkAvailability() == .available else { return [] }

        let exclusionList = existingWords.prefix(200).joined(separator: ", ")
        let constellationNames = Constellation.allCases.map(\.rawValue).joined(separator: ", ")

        let session = LanguageModelSession(
            instructions: """
                You are a vocabulary curator for a cinematic vocabulary journal app called "The Word Observatory". \
                Your task is to discover beautiful, uncommon, and enriching English words that expand a learner's vocabulary.

                RULES:
                - Only suggest REAL English words found in established dictionaries.
                - Prefer words that are evocative, beautiful-sounding, or carry deep meaning.
                - Include words from diverse origins: Latin, Greek, French, German, Arabic, Japanese, Sanskrit, etc.
                - Avoid very common words (e.g. "happy", "run", "big").
                - Avoid highly technical jargon or slang.
                - Each word must have an accurate etymology. If you are unsure of the etymology, leave the etymology field empty rather than guessing.

                ETYMOLOGY FORMAT EXAMPLES:
                - "Latin · mel (honey) + fluere (to flow)"
                - "Greek · ephēmeros — epi (upon) + hēmera (day)"
                - "French · rêverie — from rêver (to dream)"
                - "Japanese · 侘寂 — wabi (rustic) + sabi (patina of age)"
                - "Arabic · sukūn (stillness, tranquility)"
                - "Modern coinage · coined by John Koenig (2012)"

                CONSTELLATION CATEGORIES (assign each word to exactly one):
                - Vellichor: Untranslatable emotions, longing, nostalgia, complex feelings
                - Petrichor: Sensory experiences, nature, weather, textures, light
                - Eloquence: Language, expression, rhetoric, sound, communication
                - Reverie: States of mind, dreaming, consciousness, tranquility
                - Sophia: Philosophy, wisdom, ethics, abstract thought, existence
                - Arcanum: Science, discovery, mystery, knowledge, cosmos
                """
        )

        do {
            let prompt = """
                Generate exactly \(count) unique vocabulary words for learning. \
                Do NOT include any of these words which the user already knows: [\(exclusionList)]. \
                Spread them across these constellations: \(constellationNames).
                """

            let response = try await session.respond(
                to: prompt,
                generating: GeneratedWordBatch.self
            )

            let batch = response.content
            var newWords: [VocabWord] = []

            for item in batch.words.prefix(count) {
                // Skip duplicates
                let trimmedWord = item.word.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmedWord.isEmpty,
                      !existingWords.contains(where: { $0.lowercased() == trimmedWord.lowercased() })
                else { continue }

                let constellation = Constellation.from(name: item.constellation)
                let position = Self.computeEmbeddingPosition(for: trimmedWord)

                let vocabWord = VocabWord(
                    text: trimmedWord.capitalized,
                    definition: item.definition,
                    example: item.example,
                    etymology: item.etymology,
                    constellation: constellation,
                    embeddingX: position.x,
                    embeddingY: position.y
                )

                context.insert(vocabWord)
                newWords.append(vocabWord)
            }

            if !newWords.isEmpty {
                try? context.save()
            }

            return newWords
        } catch {
            print("[WordGenerator] ⚠️ Generation failed: \(error)")
            return []
        }
    }

    // MARK: - Embedding Position

    /// Compute a 2-D position for a single word using NLEmbedding.
    /// Returns a normalized (0…1) coordinate relative to the embedding space.
    nonisolated static func computeEmbeddingPosition(for word: String) -> (x: Double, y: Double) {
        guard let embedding = NLEmbedding.wordEmbedding(for: .english),
              let vector = embedding.vector(for: word.lowercased()),
              vector.count >= 2
        else {
            // Fallback: random jittered position
            return (
                x: Double.random(in: 0.15...0.85),
                y: Double.random(in: 0.15...0.85)
            )
        }

        // Use first two principal-ish components, normalized with tanh to (0…1)
        // This gives a reasonable 2D spread without needing full PCA over all words.
        let rawX = vector[0]
        let rawY = vector[1]

        // Tanh squash to roughly -1…1, then normalize to 0…1
        let x = (tanh(rawX * 3.0) + 1.0) / 2.0
        let y = (tanh(rawY * 3.0) + 1.0) / 2.0

        // Add tiny jitter to prevent overlaps
        let jx = Double.random(in: -0.02...0.02)
        let jy = Double.random(in: -0.02...0.02)

        return (
            x: max(0.05, min(0.95, x + jx)),
            y: max(0.05, min(0.95, y + jy))
        )
    }
}
