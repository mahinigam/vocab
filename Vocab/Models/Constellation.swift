//
//  Constellation.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  Semantic word clusters visualised as stellar constellations.
//

import Foundation

/// Thematic grouping for vocabulary words.
/// Each constellation becomes a cluster on the Observatory star-map.
enum Constellation: String, Codable, CaseIterable, Identifiable {
    case vellichor   = "Vellichor"       // Untranslatable emotions
    case petrichor   = "Petrichor"       // Sensory & nature
    case eloquence   = "Eloquence"       // Language & expression
    case reverie     = "Reverie"         // States of mind
    case sophia      = "Sophia"          // Philosophy & wisdom
    case arcanum     = "Arcanum"         // Science & discovery

    var id: String { rawValue }

    /// Short description of what this cluster represents.
    var subtitle: String {
        switch self {
        case .vellichor:  return "Untranslatable Emotions"
        case .petrichor:  return "Sensory & Nature"
        case .eloquence:  return "Language & Expression"
        case .reverie:    return "States of Mind"
        case .sophia:     return "Philosophy & Wisdom"
        case .arcanum:    return "Science & Discovery"
        }
    }

    /// SF Symbol shown on the card badge and map label.
    var icon: String {
        switch self {
        case .vellichor:  return "heart.text.clipboard"
        case .petrichor:  return "cloud.rain"
        case .eloquence:  return "text.quote"
        case .reverie:    return "moon.stars"
        case .sophia:     return "lightbulb.max"
        case .arcanum:    return "atom"
        }
    }

    /// Map a raw string from AI generation to a Constellation, with fallback.
    static func from(name: String) -> Constellation {
        allCases.first { $0.rawValue.lowercased() == name.lowercased() } ?? .reverie
    }
}
