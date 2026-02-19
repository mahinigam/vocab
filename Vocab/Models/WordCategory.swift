//
//  WordCategory.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//

import Foundation

/// The era-based classification for each vocabulary word.
enum WordCategory: String, Codable, CaseIterable, Identifiable {
    case classic = "Classic"
    case modern  = "Modern"

    var id: String { rawValue }

    /// A short descriptor shown on the card badge.
    var label: String { rawValue }

    /// SF Symbol for visual flair.
    var icon: String {
        switch self {
        case .classic: return "book.closed.fill"
        case .modern:  return "cpu"
        }
    }
}
