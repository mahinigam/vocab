//
//  MainView.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//  Root layout — native iOS 26 Liquid Glass tab bar, adaptive iPad sidebar, onboarding.
//

import SwiftUI

struct MainView: View {

    @Environment(\.horizontalSizeClass) private var sizeClass

    @State private var selectedTab: Tab = .darkroom
    @State private var hasSeenOnboarding: Bool = UserDefaults.standard.bool(forKey: "com.mahi.vocab.hasSeenOnboarding")

    enum Tab: String, CaseIterable, Identifiable {
        case darkroom     = "Darkroom"
        case observatory  = "Observatory"
        case archive      = "Archive"
        case settings     = "Settings"

        var id: String { rawValue }

        var icon: String {
            switch self {
            case .darkroom:    return "rectangle.stack.fill"
            case .observatory: return "sparkles"
            case .archive:     return "books.vertical.fill"
            case .settings:    return "gearshape.fill"
            }
        }
    }

    var body: some View {
        ZStack {
            if !hasSeenOnboarding {
                onboardingView
                    .transition(.opacity)
            } else {
                mainContent
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Main Content

    @ViewBuilder
    private var mainContent: some View {
        if sizeClass == .compact {
            compactLayout
        } else {
            regularLayout
        }
    }

    // MARK: - iPhone — Native TabView (iOS 26 auto-applies Liquid Glass)

    private var compactLayout: some View {
        TabView(selection: $selectedTab) {
            ForEach(Tab.allCases) { tab in
                tabContent(for: tab)
                    .tabItem {
                        Label(tab.rawValue, systemImage: tab.icon)
                    }
                    .tag(tab)
            }
        }
    }

    @ViewBuilder
    private func tabContent(for tab: Tab) -> some View {
        switch tab {
        case .darkroom:
            DeckView()
        case .observatory:
            WordGalaxyView()
        case .archive:
            NavigationStack {
                LibraryView()
                    .navigationTitle("Archive")
                    #if os(iOS)
                    .navigationBarTitleDisplayMode(.large)
                    #endif
            }
        case .settings:
            NavigationStack {
                SettingsView()
                    .navigationTitle("Settings")
                    #if os(iOS)
                    .navigationBarTitleDisplayMode(.large)
                    #endif
            }
        }
    }

    // MARK: - iPad — NavigationSplitView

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
            VocabTheme.void.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("vocab")
                        .font(VocabTheme.serifFont(size: 26))
                        .foregroundStyle(VocabTheme.starlight)
                    Text("The Word Observatory")
                        .font(VocabTheme.monoFont(size: 10))
                        .foregroundStyle(VocabTheme.dust)
                        .tracking(1.5)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 24)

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
                    .font(VocabTheme.bodyFont(size: 14, weight: .medium))
            }
            .foregroundStyle(selectedTab == tab ? VocabTheme.starlight : VocabTheme.dust)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 11)
            .padding(.horizontal, 20)
            .background(
                selectedTab == tab
                    ? RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(VocabTheme.starlight.opacity(0.08))
                    : nil
            )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var detailView: some View {
        switch selectedTab {
        case .darkroom:
            DeckView()
        case .observatory:
            WordGalaxyView()
        case .archive:
            LibraryView()
                .navigationTitle("Archive")
        case .settings:
            SettingsView()
                .navigationTitle("Settings")
        }
    }

    // MARK: - Onboarding

    private var onboardingView: some View {
        ZStack {
            StarfieldBackground()

            VStack(spacing: 28) {
                Spacer()

                // Animated sparkle
                Image(systemName: "sparkles")
                    .font(.system(size: 60))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [VocabTheme.starlight, VocabTheme.corona],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .symbolEffect(.variableColor.iterative.reversing, options: .repeating)

                VStack(spacing: 10) {
                    Text("vocab")
                        .font(VocabTheme.serifFont(size: 48))
                        .foregroundStyle(VocabTheme.starlight)

                    Text("The Word Observatory")
                        .font(VocabTheme.monoFont(size: 13))
                        .foregroundStyle(VocabTheme.dust)
                        .tracking(3)
                }

                Text("Discover words you've always felt but never had names for.")
                    .font(VocabTheme.serifFont(size: 20))
                    .foregroundStyle(VocabTheme.starlight)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .padding(.bottom, 12)

                VStack(alignment: .leading, spacing: 20) {
                    onboardingFeature(icon: "rectangle.stack.fill", title: "The Darkroom", desc: "Swipe up to master a concept. Swipe down to review it again.")
                    onboardingFeature(icon: "sparkles", title: "The Observatory", desc: "Watch your mastered words form constellations in a living galaxy.")
                    onboardingFeature(icon: "apple.intelligence", title: "Infinite Growth", desc: "Apple Intelligence generates new AI words as you master the old ones.")
                }
                .padding(.horizontal, 40)

                Spacer()
                Spacer()

                Button {
                    withAnimation(.easeInOut(duration: 0.6)) {
                        hasSeenOnboarding = true
                        UserDefaults.standard.set(true, forKey: "com.mahi.vocab.hasSeenOnboarding")
                    }
                } label: {
                    HStack(spacing: 8) {
                        Text("Begin")
                            .font(VocabTheme.bodyFont(size: 17, weight: .semibold))
                        Image(systemName: "arrow.right")
                    }
                    .foregroundStyle(VocabTheme.void)
                    .padding(.horizontal, 44)
                    .padding(.vertical, 16)
                    .background(VocabTheme.starlight, in: Capsule())
                }
                .glassEffect(.regular, in: .capsule)
                .padding(.bottom, 56)
            }
        }
    }

    private func onboardingFeature(icon: String, title: String, desc: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(VocabTheme.aurora)
                .frame(width: 30)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(VocabTheme.bodyFont(size: 16, weight: .bold))
                    .foregroundStyle(VocabTheme.starlight)
                Text(desc)
                    .font(VocabTheme.bodyFont(size: 14))
                    .foregroundStyle(VocabTheme.dust)
                    .lineSpacing(2)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(desc)")
    }
}
