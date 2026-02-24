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
        let key = "com.mahi.vocab.hasSeededData.v2"
        guard !UserDefaults.standard.bool(forKey: key) else { return }

        guard let url = Bundle.main.url(forResource: "Words", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let words = try? JSONDecoder().decode([WordDTO].self, from: data)
        else {
            print("[DataSeeder] ⚠️ Words.json not found or malformed.")
            return
        }

        // Compute 2-D constellation positions from word embeddings.
        let positions = Self.computeEmbeddingPositions(for: words.map(\.text))

        for (i, dto) in words.enumerated() {
            let pos = positions[i]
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
        UserDefaults.standard.set(false, forKey: "com.mahi.vocab.hasSeededData.v2")
    }

    // MARK: - Embedding Projection

    /// Project word embedding vectors to 2-D (0…1) using a simple PCA-like approach.
    /// Falls back to jittered constellation-based layout if embeddings are unavailable.
    private static func computeEmbeddingPositions(for words: [String]) -> [(x: Double, y: Double)] {
        guard let embedding = NLEmbedding.wordEmbedding(for: .english) else {
            return fallbackPositions(count: words.count)
        }

        // Extract raw vectors
        var vectors: [[Double]] = []
        for word in words {
            if let vec = embedding.vector(for: word.lowercased()) {
                vectors.append(vec)
            } else {
                // Use a zero vector for unknown words — they'll cluster at centre
                vectors.append(Array(repeating: 0, count: embedding.dimension))
            }
        }

        guard let dim = vectors.first?.count, dim >= 2 else {
            return fallbackPositions(count: words.count)
        }

        // Simple PCA: project onto the two axes with greatest variance.
        // Step 1: Compute mean
        var mean = Array(repeating: 0.0, count: dim)
        for v in vectors { for j in 0..<dim { mean[j] += v[j] } }
        for j in 0..<dim { mean[j] /= Double(vectors.count) }

        // Step 2: Centre
        var centred = vectors
        for i in 0..<centred.count {
            for j in 0..<dim { centred[i][j] -= mean[j] }
        }

        // Step 3: Compute variance per axis, pick top-2
        var variance = Array(repeating: 0.0, count: dim)
        for v in centred { for j in 0..<dim { variance[j] += v[j] * v[j] } }
        let topAxes = variance.enumerated()
            .sorted { $0.element > $1.element }
            .prefix(2)
            .map(\.offset)

        let ax = topAxes.count >= 1 ? topAxes[0] : 0
        let ay = topAxes.count >= 2 ? topAxes[1] : 1

        // Step 4: Extract 2-D projections
        var rawX = centred.map { $0[ax] }
        var rawY = centred.map { $0[ay] }

        // Step 5: Normalise to 0…1
        let minX = rawX.min() ?? 0, maxX = rawX.max() ?? 1
        let minY = rawY.min() ?? 0, maxY = rawY.max() ?? 1
        let rangeX = maxX - minX, rangeY = maxY - minY

        for i in 0..<rawX.count {
            rawX[i] = rangeX > 0 ? (rawX[i] - minX) / rangeX : 0.5
            rawY[i] = rangeY > 0 ? (rawY[i] - minY) / rangeY : 0.5
        }

        // Add small jitter to avoid overlapping stars
        var rng = SystemRandomNumberGenerator()
        return zip(rawX, rawY).map { (x, y) in
            let jx = Double.random(in: -0.02...0.02, using: &rng)
            let jy = Double.random(in: -0.02...0.02, using: &rng)
            return (x: max(0.02, min(0.98, x + jx)),
                    y: max(0.02, min(0.98, y + jy)))
        }
    }

    /// Deterministic fallback when NLEmbedding is unavailable (e.g. Simulator).
    private static func fallbackPositions(count: Int) -> [(x: Double, y: Double)] {
        // Arrange in a grid with jitter
        let cols = Int(ceil(sqrt(Double(count))))
        return (0..<count).map { i in
            let col = Double(i % cols) / Double(cols)
            let row = Double(i / cols) / Double(max(1, count / cols))
            let jx = Double(((i * 7 + 3) % 13)) / 130.0
            let jy = Double(((i * 11 + 5) % 17)) / 170.0
            return (x: max(0.05, min(0.95, col + jx)),
                    y: max(0.05, min(0.95, row + jy)))
        }
    }
}
