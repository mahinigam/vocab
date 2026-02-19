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
            VocabTheme.ink.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    headerSection

                    // Demo Mode
                    demoModeSection

                    // Stats
                    statsSection

                    // About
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
                .font(.system(size: 40))
                .foregroundStyle(VocabTheme.slate)
            Text("Settings")
                .font(VocabTheme.serifFont(size: 28))
                .foregroundStyle(VocabTheme.cream)
        }
        .padding(.top, 8)
    }

    // MARK: - Demo Mode (SSC Critical)

    private var demoModeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("DEMO MODE", systemImage: "play.rectangle.fill")
                .font(VocabTheme.monoFont(size: 11))
                .foregroundStyle(VocabTheme.amber)
                .tracking(2)

            Text("Resets all review dates to now so you can immediately experience the full Daily 5 reveal and interaction loop.")
                .font(VocabTheme.bodyFont(size: 14))
                .foregroundStyle(VocabTheme.slate)

            Button {
                showDemoResetAlert = true
            } label: {
                HStack {
                    Image(systemName: "arrow.counterclockwise.circle.fill")
                    Text("Reset for Demo")
                }
                .font(VocabTheme.bodyFont(size: 15, weight: .semibold))
                .foregroundStyle(VocabTheme.ink)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(VocabTheme.amber, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)

            if demoResetComplete {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                    Text("All words reset — go to Daily Study!")
                }
                .font(VocabTheme.monoFont(size: 12))
                .foregroundStyle(VocabTheme.sage)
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
                .font(VocabTheme.monoFont(size: 11))
                .foregroundStyle(VocabTheme.lavender)
                .tracking(2)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                statCard("Total Words", value: "\(allWords.count)", icon: "textformat.abc")
                statCard("Mastered", value: "\(allWords.filter { $0.masteryLevel == .mastered }.count)", icon: "checkmark.seal.fill")
                statCard("Avg Ease Factor", value: String(format: "%.2f", averageEase), icon: "brain.head.profile")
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
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(VocabTheme.lavender)
            Text(value)
                .font(VocabTheme.serifFont(size: 20))
                .foregroundStyle(VocabTheme.cream)
            Text(label)
                .font(VocabTheme.monoFont(size: 10))
                .foregroundStyle(VocabTheme.slate)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(VocabTheme.ink.opacity(0.5))
        )
    }

    // MARK: - About

    private var aboutSection: some View {
        VStack(spacing: 8) {
            Text("vocab")
                .font(VocabTheme.serifFont(size: 20))
                .foregroundStyle(VocabTheme.cream)
            Text("Cinematic Vocabulary Journal")
                .font(VocabTheme.bodyFont(size: 14))
                .foregroundStyle(VocabTheme.slate)
            Text("Swift Student Challenge 2026")
                .font(VocabTheme.monoFont(size: 11))
                .foregroundStyle(VocabTheme.slate.opacity(0.6))
            Text("by Mahi Nigam")
                .font(VocabTheme.monoFont(size: 11))
                .foregroundStyle(VocabTheme.rose.opacity(0.7))
        }
        .padding(.top, 8)
        .padding(.bottom, 32)
    }

    // MARK: - Demo Reset Logic

    private func performDemoReset() {
        for word in allWords {
            word.nextReviewDate = .now
        }
        try? modelContext.save()
        withAnimation { demoResetComplete = true }

        // Auto-dismiss success message after 3s
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            withAnimation { demoResetComplete = false }
        }
    }
}
