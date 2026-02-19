//
//  CardView.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  Polaroid-style word card with "development" blur-reveal animation.
//

import SwiftUI

struct CardView: View {

    let word: VocabWord
    @Binding var isRevealed: Bool

    // MARK: - Synonyms (lazy-loaded once)

    @State private var synonyms: [String] = []

    // MARK: - Animation Phase

    /// Two-phase animator: hidden (blurred) → revealed (clear).
    enum RevealPhase: CaseIterable {
        case hidden, revealed
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            // Card surface
            RoundedRectangle(cornerRadius: VocabTheme.cardCornerRadius, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: VocabTheme.cardCornerRadius, style: .continuous)
                        .stroke(VocabTheme.accentColor(for: word.category).opacity(0.4), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.25), radius: VocabTheme.cardShadowRadius, y: 6)

            // Content
            VStack(alignment: .leading, spacing: 16) {
                // Top row: category badge + mastery
                HStack {
                    categoryBadge
                    Spacer()
                    masteryBadge
                }

                Spacer()

                // Word
                Text(word.text)
                    .font(VocabTheme.serifFont(size: 36))
                    .foregroundStyle(VocabTheme.cream)
                    .accessibilityAddTraits(.isHeader)

                // Definition
                Text(word.definition)
                    .font(VocabTheme.bodyFont(size: 17, weight: .regular))
                    .foregroundStyle(VocabTheme.cream.opacity(0.85))
                    .lineSpacing(4)

                // Example
                Text("\"\(word.example)\"")
                    .font(VocabTheme.bodyFont(size: 15, weight: .light))
                    .italic()
                    .foregroundStyle(VocabTheme.slate)
                    .lineSpacing(3)
                    .padding(.top, 4)

                // Synonyms
                if !synonyms.isEmpty {
                    synonymsRow
                }

                Spacer()

                // Swipe hints
                if isRevealed {
                    swipeHints
                }
            }
            .padding(VocabTheme.cardPadding)
            // Polaroid Development: blur → clear
            .blur(radius: isRevealed ? 0 : 20)
            .opacity(isRevealed ? 1 : 0.3)
            .animation(.easeOut(duration: VocabTheme.revealDuration), value: isRevealed)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .aspectRatio(0.65, contentMode: .fit)
        .onTapGesture {
            if !isRevealed {
                isRevealed = true
            }
        }
        .task {
            synonyms = SynonymProvider.synonyms(for: word.text);
        }
        // MARK: Accessibility
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityDescription)
        .accessibilityHint(isRevealed ? "Swipe up to archive, swipe down to replay." : "Tap to reveal this word.")
    }

    // MARK: - Sub-views

    private var categoryBadge: some View {
        HStack(spacing: 4) {
            Image(systemName: word.category.icon)
                .font(.caption)
            Text(word.category.label)
                .font(VocabTheme.monoFont(size: 12))
        }
        .foregroundStyle(VocabTheme.accentColor(for: word.category))
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            Capsule()
                .fill(VocabTheme.accentColor(for: word.category).opacity(0.15))
        )
    }

    private var masteryBadge: some View {
        HStack(spacing: 4) {
            Image(systemName: word.masteryLevel.icon)
                .font(.caption)
            Text(word.masteryLevel.rawValue)
                .font(VocabTheme.monoFont(size: 12))
        }
        .foregroundStyle(VocabTheme.masteryColor(for: word.masteryLevel))
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            Capsule()
                .fill(VocabTheme.masteryColor(for: word.masteryLevel).opacity(0.15))
        )
    }

    private var synonymsRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("SMART SYNONYMS")
                .font(VocabTheme.monoFont(size: 10))
                .foregroundStyle(VocabTheme.lavender)
                .tracking(1.5)

            HStack(spacing: 8) {
                ForEach(synonyms.prefix(4), id: \.self) { syn in
                    Text(syn)
                        .font(VocabTheme.bodyFont(size: 13, weight: .medium))
                        .foregroundStyle(VocabTheme.cream.opacity(0.7))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(VocabTheme.lavender.opacity(0.12))
                        )
                }
            }
        }
    }

    private var swipeHints: some View {
        HStack {
            Label("Replay", systemImage: "arrow.down")
                .font(VocabTheme.monoFont(size: 11))
                .foregroundStyle(VocabTheme.rose.opacity(0.6))
            Spacer()
            Label("Archive", systemImage: "arrow.up")
                .font(VocabTheme.monoFont(size: 11))
                .foregroundStyle(VocabTheme.sage.opacity(0.6))
        }
    }

    // MARK: - Accessibility

    private var accessibilityDescription: String {
        let status = isRevealed ? "Revealed" : "Hidden"
        return "\(status). \(word.text). \(word.definition). Mastery level: \(word.masteryLevel.rawValue). Category: \(word.category.label)."
    }
}
