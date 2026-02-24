//
//  CardView.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  Full-screen observatory word card — Liquid Glass design,
//  multi-phase reveal, etymology, pronunciation, and haptics.
//

import SwiftUI

struct CardView: View {

    let word: VocabWord
    @Binding var isRevealed: Bool

    // MARK: - State

    @State private var synonyms: [String] = []

    // MARK: - Body

    var body: some View {
        ZStack {
            // Glass card surface
            cardBackground

            // Content
            VStack(spacing: 0) {
                // Top badges
                HStack {
                    constellationBadge
                    Spacer()
                    masteryBadge
                }
                .padding(.horizontal, 24)
                .padding(.top, 28)
                .opacity(isRevealed ? 1 : 0)

                Spacer()

                // Main word content — centre-aligned for impact
                VStack(spacing: 16) {
                    Text(word.text)
                        .font(VocabTheme.serifFont(size: 38))
                        .foregroundStyle(VocabTheme.starlight)
                        .accessibilityAddTraits(.isHeader)

                    Text(word.definition)
                        .font(VocabTheme.bodyFont(size: 17))
                        .foregroundStyle(VocabTheme.starlight.opacity(0.85))
                        .multilineTextAlignment(.center)
                        .lineSpacing(5)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 24)

                    Text("\"\(word.example)\"")
                        .font(VocabTheme.bodyFont(size: 14, weight: .light))
                        .italic()
                        .foregroundStyle(VocabTheme.dust)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 20)
                }
                .blur(radius: isRevealed ? 0 : 20)
                .opacity(isRevealed ? 1 : 0.1)

                Spacer()

                // Bottom detail section
                if isRevealed {
                    bottomDetails
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }

            // Tap-to-reveal overlay
            if !isRevealed {
                revealOverlay
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .onTapGesture {
            if !isRevealed {
                withAnimation(.spring(response: 0.7, dampingFraction: 0.8)) {
                    isRevealed = true
                }
                HapticManager.shared.playRevealHaptic()
            }
        }
        .onLongPressGesture(minimumDuration: 0.3) {
            PronunciationManager.shared.pronounce(word.text)
        }
        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: isRevealed)
        .task {
            synonyms = SynonymProvider.synonyms(for: word.text)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityDescription)
        .accessibilityHint(isRevealed
            ? "Swipe up to archive, swipe down to replay. Long press to hear pronunciation."
            : "Tap to reveal this word.")
    }

    // MARK: - Card Background

    private var cardBackground: some View {
        ZStack {
            // Constellation-colored subtle gradient behind glass
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    LinearGradient(
                        stops: [
                            .init(color: VocabTheme.constellationColor(for: word.constellation).opacity(isRevealed ? 0.08 : 0.03), location: 0),
                            .init(color: VocabTheme.void.opacity(0.6), location: 0.4),
                            .init(color: VocabTheme.void.opacity(0.7), location: 1)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Liquid Glass effect
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(.ultraThinMaterial)
                .opacity(0.7)

            // Border glow
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            VocabTheme.constellationColor(for: word.constellation).opacity(isRevealed ? 0.4 : 0.1),
                            VocabTheme.starlight.opacity(0.08),
                            VocabTheme.constellationColor(for: word.constellation).opacity(isRevealed ? 0.2 : 0.05)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        }
        .shadow(color: VocabTheme.constellationColor(for: word.constellation).opacity(isRevealed ? 0.15 : 0.05), radius: 30, y: 10)
        .shadow(color: .black.opacity(0.4), radius: 20, y: 8)
    }

    // MARK: - Reveal Overlay

    private var revealOverlay: some View {
        VStack(spacing: 14) {
            Image(systemName: "hand.tap.fill")
                .font(.system(size: 32))
                .foregroundStyle(VocabTheme.starlight.opacity(0.4))
                .symbolEffect(.pulse, options: .repeating)

            Text("tap to develop")
                .font(VocabTheme.monoFont(size: 11))
                .foregroundStyle(VocabTheme.dust.opacity(0.5))
                .tracking(2)
        }
    }

    // MARK: - Badges

    private var constellationBadge: some View {
        HStack(spacing: 5) {
            Image(systemName: word.constellation.icon)
                .font(.caption2)
            Text(word.constellation.rawValue)
                .font(VocabTheme.monoFont(size: 10))
        }
        .foregroundStyle(VocabTheme.constellationColor(for: word.constellation))
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(VocabTheme.constellationColor(for: word.constellation).opacity(0.12))
        )
        .glassEffect(.regular, in: .capsule)
    }

    private var masteryBadge: some View {
        HStack(spacing: 4) {
            Image(systemName: word.masteryLevel.icon)
                .font(.caption2)
            Text(word.masteryLevel.rawValue)
                .font(VocabTheme.monoFont(size: 10))
        }
        .foregroundStyle(VocabTheme.masteryColor(for: word.masteryLevel))
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(VocabTheme.masteryColor(for: word.masteryLevel).opacity(0.12))
        )
        .glassEffect(.regular, in: .capsule)
    }

    // MARK: - Bottom Details

    private var bottomDetails: some View {
        VStack(spacing: 12) {
            // Etymology
            if !word.etymology.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "scroll")
                        .font(.caption2)
                    Text(word.etymology)
                        .font(VocabTheme.monoFont(size: 10))
                        .lineLimit(2)
                }
                .foregroundStyle(VocabTheme.corona.opacity(0.7))
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            // Synonyms
            if !synonyms.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("RELATED")
                        .font(VocabTheme.monoFont(size: 8))
                        .foregroundStyle(VocabTheme.nebula.opacity(0.7))
                        .tracking(2)

                    HStack(spacing: 5) {
                        ForEach(synonyms.prefix(4), id: \.self) { syn in
                            Text(syn)
                                .font(VocabTheme.bodyFont(size: 11, weight: .medium))
                                .foregroundStyle(VocabTheme.starlight.opacity(0.6))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(
                                    Capsule()
                                        .fill(VocabTheme.nebula.opacity(0.1))
                                )
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Divider().opacity(0.1)

            // Swipe hints
            HStack {
                Label("Replay", systemImage: "arrow.down")
                    .font(VocabTheme.monoFont(size: 9))
                    .foregroundStyle(VocabTheme.rose.opacity(0.5))
                Spacer()
                Text("hold to pronounce")
                    .font(VocabTheme.monoFont(size: 8))
                    .foregroundStyle(VocabTheme.dust.opacity(0.4))
                Spacer()
                Label("Archive", systemImage: "arrow.up")
                    .font(VocabTheme.monoFont(size: 9))
                    .foregroundStyle(VocabTheme.aurora.opacity(0.5))
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 28)
    }

    // MARK: - Accessibility

    private var accessibilityDescription: String {
        let status = isRevealed ? "Revealed" : "Hidden"
        return "\(status). \(word.text). \(word.definition). Mastery: \(word.masteryLevel.rawValue). Constellation: \(word.constellation.rawValue)."
    }
}
