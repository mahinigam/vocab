//
//  LibraryView.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  The Archive — searchable word collection grouped by constellation.
//

import SwiftUI
import SwiftData

struct LibraryView: View {

    @Query(sort: \VocabWord.text) private var allWords: [VocabWord]
    @State private var searchText = ""
    @State private var selectedConstellation: Constellation? = nil
    @State private var groupByMastery: Bool = false

    // MARK: - Filtered

    private var filteredWords: [VocabWord] {
        allWords.filter { word in
            let matchesSearch = searchText.isEmpty ||
                word.text.localizedCaseInsensitiveContains(searchText) ||
                word.definition.localizedCaseInsensitiveContains(searchText)
            let matchesConstellation = selectedConstellation == nil || word.constellation == selectedConstellation
            return matchesSearch && matchesConstellation
        }
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            StarfieldBackground()

            ScrollView {
                LazyVStack(spacing: 0) {
                    statsHeader
                    filterChips
                        .padding(.bottom, 8)
                    groupToggle
                        .padding(.bottom, 8)

                    if groupByMastery {
                        masteryGroupedContent
                    } else {
                        constellationGroupedContent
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
        HStack(spacing: 14) {
            statBubble(value: "\(allWords.count)", label: "Total")
            statBubble(value: "\(allWords.filter { $0.masteryLevel == .mastered }.count)", label: "Mastered")
            statBubble(value: String(format: "%.1f", averageEase), label: "Avg EF")
        }
        .padding(.vertical, 14)
    }

    private var averageEase: Double {
        guard !allWords.isEmpty else { return 2.5 }
        return allWords.reduce(0) { $0 + $1.easeFactor } / Double(allWords.count)
    }

    private func statBubble(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(VocabTheme.serifFont(size: 20))
                .foregroundStyle(VocabTheme.starlight)
            Text(label)
                .font(VocabTheme.monoFont(size: 9))
                .foregroundStyle(VocabTheme.dust)
                .tracking(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.ultraThinMaterial)
        )
        .glassEffect(.regular, in: .rect(cornerRadius: 14))
    }

    // MARK: - Filters

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                filterChip(label: "All", isActive: selectedConstellation == nil) {
                    selectedConstellation = nil
                }
                ForEach(Constellation.allCases) { c in
                    filterChip(label: c.rawValue, isActive: selectedConstellation == c) {
                        selectedConstellation = c
                    }
                }
            }
            .padding(.top, 4)
        }
    }

    private func filterChip(label: String, isActive: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(VocabTheme.monoFont(size: 11))
                .foregroundStyle(isActive ? VocabTheme.void : VocabTheme.starlight)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(isActive ? VocabTheme.starlight : VocabTheme.dust.opacity(0.2))
                )
                .glassEffect(.regular, in: .capsule)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Group Toggle

    private var groupToggle: some View {
        HStack {
            Spacer()
            Button {
                withAnimation { groupByMastery.toggle() }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: groupByMastery ? "trophy" : "star.leadinghalf.filled")
                        .font(.caption2)
                    Text(groupByMastery ? "By Mastery" : "By Constellation")
                        .font(VocabTheme.monoFont(size: 10))
                }
                .foregroundStyle(VocabTheme.dust)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().stroke(VocabTheme.dust.opacity(0.3), lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Constellation Grouped

    private var constellationGroupedContent: some View {
        ForEach(Constellation.allCases) { constellation in
            let words = filteredWords.filter { $0.constellation == constellation }
            if !words.isEmpty {
                sectionView(
                    title: constellation.rawValue,
                    subtitle: constellation.subtitle,
                    icon: constellation.icon,
                    color: VocabTheme.constellationColor(for: constellation),
                    words: words
                )
            }
        }
    }

    // MARK: - Mastery Grouped

    private var masteryGroupedContent: some View {
        Group {
            let mastered = filteredWords.filter { $0.masteryLevel == .mastered }
            let familiar = filteredWords.filter { $0.masteryLevel == .familiar }
            let novice = filteredWords.filter { $0.masteryLevel == .novice }

            if !mastered.isEmpty {
                sectionView(title: "Mastered", subtitle: nil, icon: "checkmark.circle.fill", color: VocabTheme.aurora, words: mastered)
            }
            if !familiar.isEmpty {
                sectionView(title: "Familiar", subtitle: nil, icon: "circle.lefthalf.filled", color: VocabTheme.ember, words: familiar)
            }
            if !novice.isEmpty {
                sectionView(title: "Novice", subtitle: nil, icon: "circle", color: VocabTheme.dust, words: novice)
            }
        }
    }

    // MARK: - Section

    private func sectionView(title: String, subtitle: String?, icon: String, color: Color, words: [VocabWord]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Image(systemName: icon)
                        .foregroundStyle(color)
                    Text(title.uppercased())
                        .font(VocabTheme.monoFont(size: 10))
                        .foregroundStyle(color)
                        .tracking(2)
                    Text("(\(words.count))")
                        .font(VocabTheme.monoFont(size: 10))
                        .foregroundStyle(VocabTheme.dust)
                }
                if let sub = subtitle {
                    Text(sub)
                        .font(VocabTheme.monoFont(size: 9))
                        .foregroundStyle(VocabTheme.dust.opacity(0.6))
                }
            }
            .padding(.top, 18)
            .padding(.bottom, 6)

            ForEach(words, id: \.id) { word in
                wordRow(word)
            }
        }
    }

    private func wordRow(_ word: VocabWord) -> some View {
        HStack {
            // Mastery dot
            Circle()
                .fill(VocabTheme.masteryColor(for: word.masteryLevel))
                .frame(width: 6, height: 6)

            VStack(alignment: .leading, spacing: 3) {
                Text(word.text)
                    .font(VocabTheme.serifFont(size: 16, weight: .semibold))
                    .foregroundStyle(VocabTheme.starlight)
                Text(word.definition)
                    .font(VocabTheme.bodyFont(size: 13))
                    .foregroundStyle(VocabTheme.dust)
                    .lineLimit(2)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Image(systemName: word.constellation.icon)
                    .font(.caption2)
                    .foregroundStyle(VocabTheme.constellationColor(for: word.constellation))
                if word.interval > 0 {
                    Text("\(word.interval)d")
                        .font(VocabTheme.monoFont(size: 9))
                        .foregroundStyle(VocabTheme.dust)
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.ultraThinMaterial)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(word.text). \(word.definition). \(word.masteryLevel.rawValue) level. \(word.constellation.rawValue) constellation.")
    }

    // MARK: - Empty

    private var emptySearch: some View {
        VStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.title)
                .foregroundStyle(VocabTheme.dust)
            Text("No words match your search")
                .font(VocabTheme.bodyFont())
                .foregroundStyle(VocabTheme.dust)
        }
        .padding(.top, 60)
    }
}
