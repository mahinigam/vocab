//
//  VocabTheme.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  "The Word Observatory" — celestial design system.
//

import SwiftUI

// MARK: - Design Tokens

enum VocabTheme {

    // MARK: Colors — Observatory Palette

    /// Deep navy-black void.
    static let void         = Color(red: 0.04, green: 0.055, blue: 0.10)
    /// Warm starlight for primary text and bright stars.
    static let starlight    = Color(red: 0.94, green: 0.93, blue: 0.90)
    /// Deep nebula purple for accents and constellation lines.
    static let nebula       = Color(red: 0.42, green: 0.36, blue: 0.55)
    /// Aurora green for mastered state and positive actions.
    static let aurora       = Color(red: 0.30, green: 0.69, blue: 0.49)
    /// Warm ember for familiar state and highlights.
    static let ember        = Color(red: 0.83, green: 0.52, blue: 0.35)
    /// Muted dust for secondary text and dim elements.
    static let dust         = Color(red: 0.42, green: 0.43, blue: 0.46)
    /// Warm corona gold for badges and highlights.
    static let corona       = Color(red: 0.79, green: 0.66, blue: 0.30)
    /// Soft rose for struggle/replay accent.
    static let rose         = Color(red: 0.69, green: 0.44, blue: 0.44)

    // MARK: Typography

    /// Primary serif heading — cinematic gravitas.
    static func serifFont(size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    /// Body sans-serif.
    static func bodyFont(size: CGFloat = 16, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    /// Monospaced accent (stats / labels / etymology).
    static func monoFont(size: CGFloat = 14) -> Font {
        .system(size: size, weight: .medium, design: .monospaced)
    }

    // MARK: Layout Constants

    static let cardCornerRadius: CGFloat = 22
    static let gridSpacing: CGFloat = 16
    static let cardPadding: CGFloat = 24
    static let cardShadowRadius: CGFloat = 14

    // MARK: Animations

    static let revealDuration: Double = 0.85
    static let swipeDuration: Double = 0.35
    static let springResponse: Double = 0.55
    static let springDamping: Double = 0.75

    // MARK: Star Map Constants

    static let starMinSize: CGFloat = 3
    static let starMaxSize: CGFloat = 10
    static let starGlowRadius: CGFloat = 12

    // MARK: - Color Helpers

    /// Accent colour for a constellation cluster.
    static func constellationColor(for constellation: Constellation) -> Color {
        switch constellation {
        case .vellichor:  return rose
        case .petrichor:  return Color(red: 0.45, green: 0.70, blue: 0.78)  // soft teal
        case .eloquence:  return corona
        case .reverie:    return nebula
        case .sophia:     return Color(red: 0.65, green: 0.55, blue: 0.82)  // soft violet
        case .arcanum:    return Color(red: 0.40, green: 0.72, blue: 0.65)  // sage green
        }
    }

    /// Colour for a mastery level badge / star brightness.
    static func masteryColor(for level: VocabWord.MasteryLevel) -> Color {
        switch level {
        case .novice:   return dust
        case .familiar: return ember
        case .mastered: return aurora
        }
    }

    /// Star opacity based on mastery (for constellation map).
    static func starOpacity(for level: VocabWord.MasteryLevel) -> Double {
        switch level {
        case .novice:   return 0.35
        case .familiar: return 0.7
        case .mastered: return 1.0
        }
    }

    /// Star size based on mastery (for constellation map).
    static func starSize(for level: VocabWord.MasteryLevel) -> CGFloat {
        switch level {
        case .novice:   return starMinSize
        case .familiar: return 6
        case .mastered: return starMaxSize
        }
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
                    .shadow(color: .black.opacity(0.3), radius: VocabTheme.cardShadowRadius, y: 6)
            )
    }
}

extension View {
    /// Apply the standard glass-card treatment.
    func cardSurface() -> some View {
        modifier(CardSurfaceModifier())
    }
}
