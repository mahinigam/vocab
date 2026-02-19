//
//  DeckView.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  "The Daily 5" — ZStack card deck with swipe gestures, haptics, and dwell-time tracking.
//

import SwiftUI
import SwiftData

struct DeckView: View {

    @Environment(\.modelContext) private var modelContext

    /// The 5 words for today's session.
    @State private var dailyWords: [VocabWord] = []

    /// Track which card index is currently active.
    @State private var currentIndex: Int = 0

    /// Reveal state for the current card.
    @State private var isRevealed: Bool = false

    /// Gesture drag offset.
    @State private var dragOffset: CGSize = .zero

    /// Session complete flag.
    @State private var sessionComplete: Bool = false

    /// Dwell-time tracker for the active card.
    @State private var timeTracker = TimeTracker()

    // MARK: - Body

    var body: some View {
        ZStack {
            // Background
            VocabTheme.ink.ignoresSafeArea()

            if sessionComplete {
                completionView
            } else if dailyWords.isEmpty {
                emptyStateView
            } else {
                deckContent
            }
        }
        .onAppear(perform: loadDailyWords)
    }

    // MARK: - Deck Content

    private var deckContent: some View {
        VStack(spacing: 24) {
            // Header
            headerView

            // Card stack
            ZStack {
                ForEach(Array(dailyWords.enumerated().reversed()), id: \.element.id) { index, word in
                    if index >= currentIndex {
                        CardView(word: word, isRevealed: isRevealedBinding(for: index))
                            .zIndex(Double(dailyWords.count - index))
                            .offset(
                                x: index == currentIndex ? dragOffset.width : 0,
                                y: index == currentIndex ? dragOffset.height : CGFloat(index - currentIndex) * -8
                            )
                            .scaleEffect(
                                index == currentIndex ? 1.0 : 1.0 - CGFloat(index - currentIndex) * 0.04,
                                anchor: .bottom
                            )
                            .opacity(index == currentIndex ? 1.0 : 0.7)
                            .rotationEffect(
                                .degrees(index == currentIndex ? Double(dragOffset.width) / 25 : 0)
                            )
                            .gesture(index == currentIndex ? swipeGesture : nil)
                            .animation(
                                .spring(response: VocabTheme.springResponse, dampingFraction: VocabTheme.springDamping),
                                value: dragOffset
                            )
                    }
                }
            }
            .padding(.horizontal, VocabTheme.gridSpacing)

            // Progress dots
            progressDots
        }
    }

    // MARK: - Header

    private var headerView: some View {
        VStack(spacing: 4) {
            Text("TODAY'S FIVE")
                .font(VocabTheme.monoFont(size: 12))
                .foregroundStyle(VocabTheme.slate)
                .tracking(3)

            Text("The Daily Reveal")
                .font(VocabTheme.serifFont(size: 28))
                .foregroundStyle(VocabTheme.cream)
        }
        .padding(.top, 8)
    }

    // MARK: - Progress

    private var progressDots: some View {
        HStack(spacing: 8) {
            ForEach(0..<dailyWords.count, id: \.self) { i in
                Circle()
                    .fill(i < currentIndex ? VocabTheme.sage : (i == currentIndex ? VocabTheme.cream : VocabTheme.slate.opacity(0.4)))
                    .frame(width: 8, height: 8)
                    .animation(.easeInOut, value: currentIndex)
            }
        }
        .padding(.bottom, 16)
    }

    // MARK: - Completion

    private var completionView: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 64))
                .foregroundStyle(VocabTheme.sage)

            Text("Session Complete")
                .font(VocabTheme.serifFont(size: 32))
                .foregroundStyle(VocabTheme.cream)

            Text("You've reviewed all five words.\nCome back tomorrow for more.")
                .font(VocabTheme.bodyFont(size: 16))
                .foregroundStyle(VocabTheme.slate)
                .multilineTextAlignment(.center)

            Spacer()

            // Replay button
            Button {
                resetSession()
            } label: {
                HStack {
                    Image(systemName: "arrow.counterclockwise")
                    Text("Replay Session")
                }
                .font(VocabTheme.bodyFont(size: 16, weight: .semibold))
                .foregroundStyle(VocabTheme.ink)
                .padding(.horizontal, 28)
                .padding(.vertical, 14)
                .background(VocabTheme.cream, in: Capsule())
            }
            .padding(.bottom, 32)
        }
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "tray")
                .font(.system(size: 48))
                .foregroundStyle(VocabTheme.slate)
            Text("No words due today")
                .font(VocabTheme.serifFont(size: 24))
                .foregroundStyle(VocabTheme.cream)
            Text("All caught up! Check back tomorrow.")
                .font(VocabTheme.bodyFont())
                .foregroundStyle(VocabTheme.slate)
        }
    }

    // MARK: - Swipe Gesture

    private var swipeGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                // Only allow vertical swipes
                dragOffset = CGSize(width: value.translation.width * 0.3, height: value.translation.height)
            }
            .onEnded { value in
                let threshold: CGFloat = 120

                if value.translation.height < -threshold {
                    // Swipe UP → Archive (Mastered)
                    archiveCurrentCard()
                } else if value.translation.height > threshold {
                    // Swipe DOWN → Replay (Struggle)
                    replayCurrentCard()
                } else {
                    // Snap back
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        dragOffset = .zero
                    }
                }
            }
    }

    // MARK: - Actions

    private func archiveCurrentCard() {
        guard currentIndex < dailyWords.count else { return }
        let dwell = timeTracker.stop()
        SpacedRepetitionManager.archive(word: dailyWords[currentIndex], dwellTime: dwell)

        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            dragOffset = CGSize(width: 0, height: -600)
        }

        advanceCard()
    }

    private func replayCurrentCard() {
        guard currentIndex < dailyWords.count else { return }
        let dwell = timeTracker.stop()
        SpacedRepetitionManager.replay(word: dailyWords[currentIndex], dwellTime: dwell)

        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            dragOffset = CGSize(width: 0, height: 600)
        }

        advanceCard()
    }

    private func advanceCard() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            dragOffset = .zero
            isRevealed = false
            timeTracker.reset()
            currentIndex += 1

            if currentIndex >= dailyWords.count {
                withAnimation { sessionComplete = true }
            }
        }
    }

    // MARK: - Data

    private func loadDailyWords() {
        dailyWords = SpacedRepetitionManager.fetchDailyWords(from: modelContext)
        currentIndex = 0
        sessionComplete = false
        timeTracker.reset()
    }

    private func resetSession() {
        sessionComplete = false
        currentIndex = 0
        isRevealed = false
        timeTracker.reset()
        loadDailyWords()
    }

    // MARK: - Helpers

    private func isRevealedBinding(for index: Int) -> Binding<Bool> {
        Binding(
            get: { index == currentIndex && isRevealed },
            set: { newValue in
                if index == currentIndex {
                    isRevealed = newValue
                    if newValue {
                        timeTracker.start()
                    }
                }
            }
        )
    }
}
