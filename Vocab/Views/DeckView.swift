//
//  DeckView.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  "The Darkroom" — full-screen immersive card deck over starfield.
//  Now powered by Foundation Models for unlimited word discovery.
//

import SwiftUI
import SwiftData

struct DeckView: View {

    @Environment(\.modelContext) private var modelContext
    @Query private var allWords: [VocabWord]

    @State private var dailyWords: [VocabWord] = []
    @State private var currentIndex: Int = 0
    @State private var isRevealed: Bool = false
    @State private var dragOffset: CGSize = .zero
    @State private var sessionComplete: Bool = false
    @State private var timeTracker = TimeTracker()
    @State private var isGenerating: Bool = false

    // MARK: - Body

    var body: some View {
        ZStack {
            StarfieldBackground()

            if isGenerating {
                generatingView
            } else if sessionComplete {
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
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("THE DARKROOM")
                        .font(VocabTheme.monoFont(size: 9))
                        .foregroundStyle(VocabTheme.dust.opacity(0.5))
                        .tracking(3)
                    Text("Today's Reveal")
                        .font(VocabTheme.serifFont(size: 18))
                        .foregroundStyle(VocabTheme.starlight)
                }
                Spacer()
                progressIndicator
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 8)

            ZStack {
                if dragOffset.height < -30 { archiveGlow }
                if dragOffset.height > 30  { replayGlow }

                ForEach(Array(dailyWords.enumerated().reversed()), id: \.element.id) { index, word in
                    if index >= currentIndex && index < currentIndex + 3 {
                        let offset = index - currentIndex
                        CardView(word: word, isRevealed: isRevealedBinding(for: index))
                            .padding(.horizontal, 12 + CGFloat(offset) * 4)
                            .padding(.vertical, 4 + CGFloat(offset) * 3)
                            .zIndex(Double(dailyWords.count - index))
                            .offset(
                                x: offset == 0 ? dragOffset.width * 0.3 : 0,
                                y: offset == 0 ? dragOffset.height : CGFloat(offset) * -8
                            )
                            .scaleEffect(
                                offset == 0 ? 1.0 : 1.0 - CGFloat(offset) * 0.03,
                                anchor: .bottom
                            )
                            .opacity(offset == 0 ? 1.0 : max(0, 0.6 - Double(offset) * 0.2))
                            .rotationEffect(
                                .degrees(offset == 0 ? Double(dragOffset.width) / 30 : 0)
                            )
                            .gesture(offset == 0 ? swipeGesture : nil)
                            .animation(
                                .spring(response: VocabTheme.springResponse, dampingFraction: VocabTheme.springDamping),
                                value: dragOffset
                            )
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.bottom, 6)
        }
    }

    // MARK: - Generating View

    private var generatingView: some View {
        VStack(spacing: 20) {
            ProgressView()
                .controlSize(.large)
                .tint(VocabTheme.starlight)

            VStack(spacing: 6) {
                Text("Discovering Words")
                    .font(VocabTheme.serifFont(size: 22))
                    .foregroundStyle(VocabTheme.starlight)
                Text("Apple Intelligence is finding new vocabulary for you…")
                    .font(VocabTheme.bodyFont(size: 14))
                    .foregroundStyle(VocabTheme.dust)
                    .multilineTextAlignment(.center)
            }
        }
    }

    // MARK: - Glow Effects

    private var archiveGlow: some View {
        VStack {
            RoundedRectangle(cornerRadius: 40)
                .fill(VocabTheme.aurora.opacity(min(0.4, Double(-dragOffset.height) / 400)))
                .blur(radius: 50)
                .frame(height: 200)
            Spacer()
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private var replayGlow: some View {
        VStack {
            Spacer()
            RoundedRectangle(cornerRadius: 40)
                .fill(VocabTheme.rose.opacity(min(0.4, Double(dragOffset.height) / 400)))
                .blur(radius: 50)
                .frame(height: 200)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    // MARK: - Progress

    private var progressIndicator: some View {
        HStack(spacing: 6) {
            ForEach(0..<dailyWords.count, id: \.self) { i in
                Capsule()
                    .fill(i < currentIndex ? VocabTheme.aurora : (i == currentIndex ? VocabTheme.starlight : VocabTheme.dust.opacity(0.25)))
                    .frame(width: i == currentIndex ? 20 : 7, height: 5)
                    .animation(.spring(response: 0.3), value: currentIndex)
            }
        }
    }

    // MARK: - Completion

    private var completionView: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "sparkles")
                .font(.system(size: 60))
                .foregroundStyle(
                    LinearGradient(colors: [VocabTheme.aurora, VocabTheme.corona], startPoint: .topLeading, endPoint: .bottomTrailing)
                )
                .symbolEffect(.variableColor.iterative.reversing, options: .repeating)

            VStack(spacing: 8) {
                Text("Session Complete")
                    .font(VocabTheme.serifFont(size: 30))
                    .foregroundStyle(VocabTheme.starlight)

                Text("New stars illuminated\nin your observatory.")
                    .font(VocabTheme.bodyFont(size: 16))
                    .foregroundStyle(VocabTheme.dust)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Session Complete. New stars illuminated in your observatory.")

            Spacer()

            Button {
                resetSession()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.counterclockwise")
                    Text("Replay Session")
                }
                .font(VocabTheme.bodyFont(size: 15, weight: .semibold))
                .foregroundStyle(VocabTheme.void)
                .padding(.horizontal, 32)
                .padding(.vertical, 14)
                .background(VocabTheme.starlight, in: Capsule())
            }
            .glassEffect(.regular, in: .capsule)
            .padding(.bottom, 40)
        }
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "moon.zzz")
                .font(.system(size: 48))
                .foregroundStyle(VocabTheme.dust)
            Text("No words due today")
                .font(VocabTheme.serifFont(size: 22))
                .foregroundStyle(VocabTheme.starlight)
            Text("All caught up — your stars are resting.")
                .font(VocabTheme.bodyFont(size: 14))
                .foregroundStyle(VocabTheme.dust)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("No words due today. All caught up — your stars are resting.")
    }

    // MARK: - Swipe Gesture

    private var swipeGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                dragOffset = CGSize(width: value.translation.width * 0.3, height: value.translation.height)
            }
            .onEnded { value in
                let threshold: CGFloat = 120
                if value.translation.height < -threshold {
                    archiveCurrentCard()
                } else if value.translation.height > threshold {
                    replayCurrentCard()
                } else {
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
        HapticManager.shared.playArchiveHaptic()

        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            dragOffset = CGSize(width: 0, height: -600)
        }
        advanceCard()
    }

    private func replayCurrentCard() {
        guard currentIndex < dailyWords.count else { return }
        let dwell = timeTracker.stop()
        SpacedRepetitionManager.replay(word: dailyWords[currentIndex], dwellTime: dwell)
        HapticManager.shared.playReplayHaptic()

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

    private func loadDailyWords() {
        var words = SpacedRepetitionManager.fetchDailyWords(from: modelContext)

        if words.count < 5 {
            let existingTexts = allWords.map(\.text)
            let needed = 5 - words.count

            if WordGenerator.shared.checkAvailability() == .available {
                isGenerating = true
                Task {
                    let generated = await WordGenerator.shared.generateWords(
                        count: needed,
                        existingWords: existingTexts,
                        context: modelContext
                    )
                    words.append(contentsOf: generated)
                    dailyWords = words
                    currentIndex = 0
                    sessionComplete = false
                    timeTracker.reset()
                    isGenerating = false
                }
                return
            }
        }

        dailyWords = words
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

    private func isRevealedBinding(for index: Int) -> Binding<Bool> {
        Binding(
            get: { index == currentIndex && isRevealed },
            set: { newValue in
                if index == currentIndex {
                    isRevealed = newValue
                    if newValue { timeTracker.start() }
                }
            }
        )
    }
}
