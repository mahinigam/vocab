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
    case paradigm    = "Paradigm"        // Systems & patterns
    case inference   = "Inference"       // Intelligence & thought

    var id: String { rawValue }

    /// Short description of what this cluster represents.
    var subtitle: String {
        switch self {
        case .vellichor:  return "Untranslatable Emotions"
        case .petrichor:  return "Sensory & Nature"
        case .eloquence:  return "Language & Expression"
        case .reverie:    return "States of Mind"
        case .paradigm:   return "Systems & Patterns"
        case .inference:  return "Intelligence & Thought"
        }
    }

    /// SF Symbol shown on the card badge and map label.
    var icon: String {
        switch self {
        case .vellichor:  return "heart.text.clipboard"
        case .petrichor:  return "cloud.rain"
        case .eloquence:  return "text.quote"
        case .reverie:    return "moon.stars"
        case .paradigm:   return "cube.transparent"
        case .inference:  return "brain.head.profile"
        }
    }
}
