//
//  SettingsView.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  Demo Mode toggle + stats for SSC judges.
//

import SwiftUI
import SwiftData

struct SettingsView: View {

    @Environment(\.modelContext) private var modelContext
    @Query private var allWords: [VocabWord]

    @State private var showDemoResetAlert = false
    @State private var demoResetComplete = false

    // MARK: - Body

    var body: some View {
        ZStack {
            StarfieldBackground()

            ScrollView {
                VStack(spacing: 24) {
                    headerSection
                    demoModeSection
                    statsSection
                    constellationBreakdown
                    aboutSection
                }
                .padding(VocabTheme.gridSpacing)
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(spacing: 8) {
            Image(systemName: "gearshape.fill")
                .font(.system(size: 36))
                .foregroundStyle(VocabTheme.dust)
            Text("Settings")
                .font(VocabTheme.serifFont(size: 26))
                .foregroundStyle(VocabTheme.starlight)
        }
        .padding(.top, 8)
    }

    // MARK: - Demo Mode

    private var demoModeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("DEMO MODE", systemImage: "play.rectangle.fill")
                .font(VocabTheme.monoFont(size: 10))
                .foregroundStyle(VocabTheme.corona)
                .tracking(2)

            Text("Resets all review dates to now so you can immediately experience the full Darkroom reveal and interaction loop.")
                .font(VocabTheme.bodyFont(size: 13))
                .foregroundStyle(VocabTheme.dust)

            Button {
                showDemoResetAlert = true
            } label: {
                HStack {
                    Image(systemName: "arrow.counterclockwise.circle.fill")
                    Text("Reset for Demo")
                }
                .font(VocabTheme.bodyFont(size: 14, weight: .semibold))
                .foregroundStyle(VocabTheme.void)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(VocabTheme.corona, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)

            if demoResetComplete {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                    Text("All words reset — go to the Darkroom!")
                }
                .font(VocabTheme.monoFont(size: 11))
                .foregroundStyle(VocabTheme.aurora)
                .transition(.opacity)
            }
        }
        .padding(VocabTheme.cardPadding)
        .background(
            RoundedRectangle(cornerRadius: VocabTheme.cardCornerRadius, style: .continuous)
                .fill(.ultraThinMaterial)
        )
        .alert("Reset for Demo?", isPresented: $showDemoResetAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                performDemoReset()
            }
        } message: {
            Text("This will set all words as due for review now. Your mastery progress will be preserved.")
        }
    }

    // MARK: - Stats

    private var statsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("STATISTICS", systemImage: "chart.bar.fill")
                .font(VocabTheme.monoFont(size: 10))
                .foregroundStyle(VocabTheme.nebula)
                .tracking(2)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                statCard("Total Words", value: "\(allWords.count)", icon: "textformat.abc")
                statCard("Mastered", value: "\(allWords.filter { $0.masteryLevel == .mastered }.count)", icon: "checkmark.seal.fill")
                statCard("Avg Ease", value: String(format: "%.2f", averageEase), icon: "brain.head.profile")
                statCard("Study Time", value: formattedTotalTime, icon: "clock.fill")
            }
        }
        .padding(VocabTheme.cardPadding)
        .background(
            RoundedRectangle(cornerRadius: VocabTheme.cardCornerRadius, style: .continuous)
                .fill(.ultraThinMaterial)
        )
    }

    private var averageEase: Double {
        guard !allWords.isEmpty else { return 2.5 }
        return allWords.reduce(0) { $0 + $1.easeFactor } / Double(allWords.count)
    }

    private var formattedTotalTime: String {
        let total = allWords.reduce(0) { $0 + $1.accumulatedDwellTime }
        let minutes = Int(total) / 60
        let seconds = Int(total) % 60
        return "\(minutes)m \(seconds)s"
    }

    private func statCard(_ label: String, value: String, icon: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(VocabTheme.nebula)
            Text(value)
                .font(VocabTheme.serifFont(size: 18))
                .foregroundStyle(VocabTheme.starlight)
            Text(label)
                .font(VocabTheme.monoFont(size: 9))
                .foregroundStyle(VocabTheme.dust)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(VocabTheme.void.opacity(0.5))
        )
    }

    // MARK: - Constellation Breakdown

    private var constellationBreakdown: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("CONSTELLATIONS", systemImage: "star.leadinghalf.filled")
                .font(VocabTheme.monoFont(size: 10))
                .foregroundStyle(VocabTheme.ember)
                .tracking(2)

            ForEach(Constellation.allCases) { c in
                let count = allWords.filter { $0.constellation == c }.count
                let mastered = allWords.filter { $0.constellation == c && $0.masteryLevel == .mastered }.count
                HStack {
                    Image(systemName: c.icon)
                        .font(.caption)
                        .foregroundStyle(VocabTheme.constellationColor(for: c))
                        .frame(width: 20)
                    Text(c.rawValue)
                        .font(VocabTheme.bodyFont(size: 13, weight: .medium))
                        .foregroundStyle(VocabTheme.starlight)
                    Text(c.subtitle)
                        .font(VocabTheme.monoFont(size: 9))
                        .foregroundStyle(VocabTheme.dust)
                    Spacer()
                    Text("\(mastered)/\(count)")
                        .font(VocabTheme.monoFont(size: 11))
                        .foregroundStyle(mastered == count ? VocabTheme.aurora : VocabTheme.dust)
                }
            }
        }
        .padding(VocabTheme.cardPadding)
        .background(
            RoundedRectangle(cornerRadius: VocabTheme.cardCornerRadius, style: .continuous)
                .fill(.ultraThinMaterial)
        )
    }

    // MARK: - About

    private var aboutSection: some View {
        VStack(spacing: 8) {
            Text("vocab")
                .font(VocabTheme.serifFont(size: 20))
                .foregroundStyle(VocabTheme.starlight)
            Text("The Word Observatory")
                .font(VocabTheme.bodyFont(size: 14))
                .foregroundStyle(VocabTheme.dust)
            Text("Swift Student Challenge 2026")
                .font(VocabTheme.monoFont(size: 10))
                .foregroundStyle(VocabTheme.dust.opacity(0.6))
            Text("by Mahi Nigam")
                .font(VocabTheme.monoFont(size: 10))
                .foregroundStyle(VocabTheme.nebula.opacity(0.7))
        }
        .padding(.top, 8)
        .padding(.bottom, 32)
    }

    // MARK: - Demo Reset

    private func performDemoReset() {
        for word in allWords {
            word.nextReviewDate = .now
        }
        try? modelContext.save()
        withAnimation { demoResetComplete = true }

        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            withAnimation { demoResetComplete = false }
        }
    }
}
