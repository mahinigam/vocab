//
//  SettingsView.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  Demo Mode toggle, Apple Intelligence status, and stats for SSC judges.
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
                    aiStatusSection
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

    // MARK: - Apple Intelligence Status

    private var aiStatusSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("APPLE INTELLIGENCE", systemImage: "apple.intelligence")
                .font(VocabTheme.monoFont(size: 10))
                .foregroundStyle(VocabTheme.corona)
                .tracking(2)

            let availability = WordGenerator.shared.checkAvailability()

            switch availability {
            case .available:
                aiAvailableView
            case .appleIntelligenceNotEnabled:
                aiNotEnabledView
            case .modelNotReady:
                aiNotReadyView
            case .deviceNotEligible:
                aiNotEligibleView
            }

            // Show AI-generated word count
            let aiGeneratedCount = allWords.count - seedWordCount
            if aiGeneratedCount > 0 {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.caption2)
                    Text("\(aiGeneratedCount) words discovered by AI")
                        .font(VocabTheme.monoFont(size: 11))
                }
                .foregroundStyle(VocabTheme.aurora)
            }
        }
        .padding(VocabTheme.cardPadding)
        .background(
            RoundedRectangle(cornerRadius: VocabTheme.cardCornerRadius, style: .continuous)
                .fill(.ultraThinMaterial)
        )
    }

    /// Approximate seed count from Words.json
    private var seedWordCount: Int { 20 }

    private var aiAvailableView: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(VocabTheme.aurora)
            VStack(alignment: .leading, spacing: 2) {
                Text("Active — Unlimited Vocabulary")
                    .font(VocabTheme.bodyFont(size: 14, weight: .semibold))
                    .foregroundStyle(VocabTheme.starlight)
                Text("New words are generated on-device as you learn.")
                    .font(VocabTheme.bodyFont(size: 12))
                    .foregroundStyle(VocabTheme.dust)
            }
        }
    }

    private var aiNotEnabledView: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(VocabTheme.ember)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Apple Intelligence Not Enabled")
                        .font(VocabTheme.bodyFont(size: 14, weight: .semibold))
                        .foregroundStyle(VocabTheme.starlight)
                    Text("Enable Apple Intelligence to unlock unlimited word discovery with on-device AI.")
                        .font(VocabTheme.bodyFont(size: 12))
                        .foregroundStyle(VocabTheme.dust)
                }
            }

            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } label: {
                HStack {
                    Image(systemName: "gear")
                    Text("Open Settings")
                }
                .font(VocabTheme.bodyFont(size: 13, weight: .semibold))
                .foregroundStyle(VocabTheme.void)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(VocabTheme.ember, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    private var aiNotReadyView: some View {
        HStack(spacing: 8) {
            ProgressView()
                .controlSize(.small)
            VStack(alignment: .leading, spacing: 2) {
                Text("Model Downloading…")
                    .font(VocabTheme.bodyFont(size: 14, weight: .semibold))
                    .foregroundStyle(VocabTheme.starlight)
                Text("Apple Intelligence is preparing. This happens in the background.")
                    .font(VocabTheme.bodyFont(size: 12))
                    .foregroundStyle(VocabTheme.dust)
            }
        }
    }

    private var aiNotEligibleView: some View {
        HStack(spacing: 8) {
            Image(systemName: "info.circle.fill")
                .foregroundStyle(VocabTheme.dust)
            VStack(alignment: .leading, spacing: 2) {
                Text("Using Curated Word Set")
                    .font(VocabTheme.bodyFont(size: 14, weight: .semibold))
                    .foregroundStyle(VocabTheme.starlight)
                Text("AI word generation requires iPhone 15 Pro or later.")
                    .font(VocabTheme.bodyFont(size: 12))
                    .foregroundStyle(VocabTheme.dust)
            }
        }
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
            Text("This will reset all words to Novice and clear your Observatory. You can then experience the full Darkroom review loop from the beginning.")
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
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label): \(value)")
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
                        .foregroundStyle(mastered == count && count > 0 ? VocabTheme.aurora : VocabTheme.dust)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(c.rawValue) Constellation: \(c.subtitle). \(mastered) out of \(count) words mastered.")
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
            Text("Powered by Apple Intelligence")
                .font(VocabTheme.monoFont(size: 10))
                .foregroundStyle(VocabTheme.corona.opacity(0.7))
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
            word.lastReviewed = nil
            word.interval = 0
            word.accumulatedDwellTime = 0
        }
        try? modelContext.save()
        withAnimation { demoResetComplete = true }

        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            withAnimation { demoResetComplete = false }
        }
    }
}
