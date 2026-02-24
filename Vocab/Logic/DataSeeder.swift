//
//  DataSeeder.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  First-launch JSON → SwiftData seeding with NLEmbedding 2-D projection.
//

import Foundation
import SwiftData
import NaturalLanguage

struct DataSeeder {

    // MARK: - JSON DTO

    private struct WordDTO: Decodable {
        let text: String
        let definition: String
        let example: String
        let etymology: String
        let constellation: Constellation
    }

    // MARK: - Seed

    /// Seed the database on first launch. Idempotent via UserDefaults flag.
    static func seedIfNeeded(context: ModelContext) {
        let key = "com.mahi.vocab.hasSeededData.v3"
        guard !UserDefaults.standard.bool(forKey: key) else { return }

        guard let url = Bundle.main.url(forResource: "Words", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let words = try? JSONDecoder().decode([WordDTO].self, from: data)
        else {
            print("[DataSeeder] ⚠️ Words.json not found or malformed.")
            return
        }

        for dto in words {
            let pos = WordGenerator.computeEmbeddingPosition(for: dto.text)
            let word = VocabWord(
                text: dto.text,
                definition: dto.definition,
                example: dto.example,
                etymology: dto.etymology,
                constellation: dto.constellation,
                embeddingX: pos.x,
                embeddingY: pos.y
            )
            context.insert(word)
        }

        // Persist immediately so the flag and data are in sync.
        try? context.save()
        UserDefaults.standard.set(true, forKey: key)
        print("[DataSeeder] ✅ Seeded \(words.count) words with embeddings.")
    }

    /// Reset the seed flag (used by Demo Mode).
    static func resetSeedFlag() {
        UserDefaults.standard.set(false, forKey: "com.mahi.vocab.hasSeededData.v3")
    }
}
