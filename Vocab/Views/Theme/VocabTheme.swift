//
//  VocabTheme.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  "Neo-Noir meets Wes Anderson" design system.
//

import SwiftUI

// MARK: - Design Tokens

enum VocabTheme {

    // MARK: Colors — Muted Pastel Palette

    /// Deep ink background.
    static let ink          = Color(red: 0.08, green: 0.07, blue: 0.10)
    /// Warm cream for primary text / card surfaces.
    static let cream        = Color(red: 0.96, green: 0.94, blue: 0.90)
    /// Dusty rose accent.
    static let rose         = Color(red: 0.80, green: 0.55, blue: 0.55)
    /// Sage green accent.
    static let sage         = Color(red: 0.55, green: 0.68, blue: 0.55)
    /// Muted slate for secondary text.
    static let slate        = Color(red: 0.55, green: 0.53, blue: 0.58)
    /// Warm amber for highlights / badges.
    static let amber        = Color(red: 0.85, green: 0.70, blue: 0.40)
    /// Soft lavender for tertiary accents.
    static let lavender     = Color(red: 0.68, green: 0.60, blue: 0.78)

    // MARK: Typography

    /// Primary serif heading — Georgia (system-installed, no custom font needed).
    static func serifFont(size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    /// Body sans-serif.
    static func bodyFont(size: CGFloat = 16, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    /// Monospaced accent (for stats / numbers).
    static func monoFont(size: CGFloat = 14) -> Font {
        .system(size: size, weight: .medium, design: .monospaced)
    }

    // MARK: Layout Constants

    static let cardCornerRadius: CGFloat = 20
    static let gridSpacing: CGFloat = 16
    static let cardPadding: CGFloat = 24
    static let cardShadowRadius: CGFloat = 12

    // MARK: Animations

    static let revealDuration: Double = 0.8
    static let swipeDuration: Double = 0.35
    static let springResponse: Double = 0.55
    static let springDamping: Double = 0.75

    // MARK: Materials

    /// Ultra-thin material for glass card surfaces.
    static let glassMaterial: Material = .ultraThinMaterial

    // MARK: - Color Helpers

    /// Returns the accent color for a word category.
    static func accentColor(for category: WordCategory) -> Color {
        switch category {
        case .classic: return rose
        case .modern:  return sage
        }
    }

    /// Returns the color for a mastery level badge.
    static func masteryColor(for level: VocabWord.MasteryLevel) -> Color {
        switch level {
        case .novice:   return slate
        case .familiar: return amber
        case .mastered: return sage
        }
    }

    // MARK: - Common View Modifiers

    /// Glass card background with ultra-thin blur.
    static var glassBackground: some View {
        RoundedRectangle(cornerRadius: cardCornerRadius, style: .continuous)
            .fill(.ultraThinMaterial)
            .shadow(color: .black.opacity(0.25), radius: cardShadowRadius, y: 6)
    }
}

// MARK: - Reusable View Modifiers

struct CardSurfaceModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(VocabTheme.cardPadding)
            .background(
                RoundedRectangle(cornerRadius: VocabTheme.cardCornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .shadow(color: .black.opacity(0.2), radius: VocabTheme.cardShadowRadius, y: 6)
            )
    }
}

extension View {
    /// Apply the standard glass-card treatment.
    func cardSurface() -> some View {
        modifier(CardSurfaceModifier())
    }
}
