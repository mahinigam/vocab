//
//  MainView.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  Adaptive root layout — NavigationSplitView on iPad/Mac, TabView on iPhone.
//

import SwiftUI

struct MainView: View {

    @Environment(\.horizontalSizeClass) private var sizeClass

    /// Currently selected sidebar item.
    @State private var selectedTab: Tab = .daily

    enum Tab: String, CaseIterable, Identifiable {
        case daily    = "Daily Study"
        case library  = "Library"
        case settings = "Settings"

        var id: String { rawValue }

        var icon: String {
            switch self {
            case .daily:    return "rectangle.stack.fill"
            case .library:  return "books.vertical.fill"
            case .settings: return "gearshape.fill"
            }
        }
    }

    // MARK: - Body

    var body: some View {
        Group {
            if sizeClass == .compact {
                compactLayout
            } else {
                regularLayout
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - iPad / Mac — NavigationSplitView

    private var regularLayout: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 220, ideal: 260)
        } detail: {
            detailView
        }
    }

    private var sidebar: some View {
        ZStack {
            VocabTheme.ink.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                // Brand
                VStack(alignment: .leading, spacing: 4) {
                    Text("vocab")
                        .font(VocabTheme.serifFont(size: 28))
                        .foregroundStyle(VocabTheme.cream)
                    Text("Cinematic Journal")
                        .font(VocabTheme.monoFont(size: 11))
                        .foregroundStyle(VocabTheme.slate)
                        .tracking(1.5)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 24)

                // Nav items
                ForEach(Tab.allCases) { tab in
                    sidebarButton(tab)
                }

                Spacer()
            }
        }
    }

    private func sidebarButton(_ tab: Tab) -> some View {
        Button {
            selectedTab = tab
        } label: {
            HStack(spacing: 12) {
                Image(systemName: tab.icon)
                    .font(.body)
                    .frame(width: 24)
                Text(tab.rawValue)
                    .font(VocabTheme.bodyFont(size: 15, weight: .medium))
            }
            .foregroundStyle(selectedTab == tab ? VocabTheme.cream : VocabTheme.slate)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 12)
            .padding(.horizontal, 20)
            .background(
                selectedTab == tab
                    ? RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(VocabTheme.cream.opacity(0.08))
                    : nil
            )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var detailView: some View {
        switch selectedTab {
        case .daily:
            DeckView()
        case .library:
            LibraryView()
                .navigationTitle("Library")
        case .settings:
            SettingsView()
                .navigationTitle("Settings")
        }
    }

    // MARK: - iPhone — TabView

    private var compactLayout: some View {
        TabView(selection: $selectedTab) {
            ForEach(Tab.allCases) { tab in
                tabContent(for: tab)
                    .tabItem {
                        Image(systemName: tab.icon)
                        Text(tab.rawValue)
                    }
                    .tag(tab)
            }
        }
        .tint(VocabTheme.cream)
    }

    @ViewBuilder
    private func tabContent(for tab: Tab) -> some View {
        NavigationStack {
            switch tab {
            case .daily:
                DeckView()
                    .navigationTitle("Today")
                #if os(iOS)
                    .navigationBarTitleDisplayMode(.inline)
                #endif
            case .library:
                LibraryView()
                    .navigationTitle("Library")
                #if os(iOS)
                    .navigationBarTitleDisplayMode(.inline)
                #endif
            case .settings:
                SettingsView()
                    .navigationTitle("Settings")
                #if os(iOS)
                    .navigationBarTitleDisplayMode(.inline)
                #endif
            }
        }
    }
}
