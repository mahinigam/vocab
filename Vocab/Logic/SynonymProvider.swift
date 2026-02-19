//
//  SynonymProvider.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  Offline "Smart Synonyms" using Apple's NaturalLanguage framework.
//

import Foundation
import NaturalLanguage

struct SynonymProvider {

    /// Returns up to `count` semantically similar words using on-device word embeddings.
    /// Fully offline — no network calls.
    static func synonyms(for word: String, count: Int = 5) -> [String] {
        guard let embedding = NLEmbedding.wordEmbedding(for: .english) else {
            return []
        }

        var results: [String] = []
        embedding.enumerateNeighbors(for: word.lowercased(), maximumCount: count) { neighbor, _ in
            results.append(neighbor.capitalized)
            return true   // continue enumerating
        }
        return results
    }
}
