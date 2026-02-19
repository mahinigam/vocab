//
//  LibraryView.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  Mastered words library grouped by mastery level.
//

import SwiftUI
import SwiftData

struct LibraryView: View {

    @Query(sort: \VocabWord.text) private var allWords: [VocabWord]
    @State private var searchText = ""
    @State private var selectedCategory: WordCategory? = nil

    // MARK: - Filtered & Grouped

    private var filteredWords: [VocabWord] {
        allWords.filter { word in
            let matchesSearch = searchText.isEmpty ||
                word.text.localizedCaseInsensitiveContains(searchText) ||
                word.definition.localizedCaseInsensitiveContains(searchText)
            let matchesCategory = selectedCategory == nil || word.category == selectedCategory
            return matchesSearch && matchesCategory
        }
    }

    private var masteredWords: [VocabWord] {
        filteredWords.filter { $0.masteryLevel == .mastered }
    }

    private var familiarWords: [VocabWord] {
        filteredWords.filter { $0.masteryLevel == .familiar }
    }

    private var noviceWords: [VocabWord] {
        filteredWords.filter { $0.masteryLevel == .novice }
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            VocabTheme.ink.ignoresSafeArea()

            ScrollView {
                LazyVStack(spacing: 0) {
                    // Stats header
                    statsHeader

                    // Filter chips
                    filterChips
                        .padding(.bottom, 12)

                    // Sections
                    if !masteredWords.isEmpty {
                        sectionView(title: "Mastered", icon: "checkmark.circle.fill", color: VocabTheme.sage, words: masteredWords)
                    }

                    if !familiarWords.isEmpty {
                        sectionView(title: "Familiar", icon: "circle.lefthalf.filled", color: VocabTheme.amber, words: familiarWords)
                    }

                    if !noviceWords.isEmpty {
                        sectionView(title: "Novice", icon: "circle", color: VocabTheme.slate, words: noviceWords)
                    }

                    if filteredWords.isEmpty {
                        emptySearch
                    }
                }
                .padding(.horizontal, VocabTheme.gridSpacing)
            }
        }
        .searchable(text: $searchText, prompt: "Search words…")
    }

    // MARK: - Stats

    private var statsHeader: some View {
        HStack(spacing: 20) {
            statBubble(value: "\(allWords.count)", label: "Total")
            statBubble(value: "\(allWords.filter { $0.masteryLevel == .mastered }.count)", label: "Mastered")
            statBubble(value: String(format: "%.1f", averageEase), label: "Avg EF")
        }
        .padding(.vertical, 16)
    }

    private var averageEase: Double {
        guard !allWords.isEmpty else { return 2.5 }
        return allWords.reduce(0) { $0 + $1.easeFactor } / Double(allWords.count)
    }

    private func statBubble(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(VocabTheme.serifFont(size: 22))
                .foregroundStyle(VocabTheme.cream)
            Text(label)
                .font(VocabTheme.monoFont(size: 10))
                .foregroundStyle(VocabTheme.slate)
                .tracking(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.ultraThinMaterial)
        )
    }

    // MARK: - Filters

    private var filterChips: some View {
        HStack(spacing: 8) {
            filterChip(label: "All", isActive: selectedCategory == nil) {
                selectedCategory = nil
            }
            ForEach(WordCategory.allCases) { category in
                filterChip(label: category.label, isActive: selectedCategory == category) {
                    selectedCategory = category
                }
            }
            Spacer()
        }
        .padding(.top, 4)
    }

    private func filterChip(label: String, isActive: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(VocabTheme.monoFont(size: 12))
                .foregroundStyle(isActive ? VocabTheme.ink : VocabTheme.cream)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(isActive ? VocabTheme.cream : VocabTheme.slate.opacity(0.2))
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Section

    private func sectionView(title: String, icon: String, color: Color, words: [VocabWord]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .foregroundStyle(color)
                Text(title.uppercased())
                    .font(VocabTheme.monoFont(size: 11))
                    .foregroundStyle(color)
                    .tracking(2)
                Text("(\(words.count))")
                    .font(VocabTheme.monoFont(size: 11))
                    .foregroundStyle(VocabTheme.slate)
            }
            .padding(.top, 20)
            .padding(.bottom, 8)

            ForEach(words, id: \.id) { word in
                wordRow(word)
            }
        }
    }

    private func wordRow(_ word: VocabWord) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(word.text)
                    .font(VocabTheme.serifFont(size: 18, weight: .semibold))
                    .foregroundStyle(VocabTheme.cream)
                Text(word.definition)
                    .font(VocabTheme.bodyFont(size: 14))
                    .foregroundStyle(VocabTheme.slate)
                    .lineLimit(2)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Image(systemName: word.category.icon)
                    .font(.caption2)
                    .foregroundStyle(VocabTheme.accentColor(for: word.category))
                if word.interval > 0 {
                    Text("\(word.interval)d")
                        .font(VocabTheme.monoFont(size: 10))
                        .foregroundStyle(VocabTheme.slate)
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.ultraThinMaterial)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(word.text). \(word.definition). \(word.masteryLevel.rawValue) level.")
    }

    // MARK: - Empty

    private var emptySearch: some View {
        VStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.title)
                .foregroundStyle(VocabTheme.slate)
            Text("No words match your search")
                .font(VocabTheme.bodyFont())
                .foregroundStyle(VocabTheme.slate)
        }
        .padding(.top, 60)
    }
}
