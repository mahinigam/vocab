//
//  VocabApp.swift
//  Vocab
//
//  Cinematic Vocabulary Journal — SSC 2026
//

import SwiftUI
import SwiftData

@main
struct VocabApp: App {

    /// SwiftData container for VocabWord.
    let modelContainer: ModelContainer

    init() {
        let schema = Schema([VocabWord.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            modelContainer = try ModelContainer(for: schema, configurations: [config])
        } catch {
            // Schema changed — delete old store and retry.
            print("[VocabApp] ⚠️ Schema mismatch, recreating store: \(error)")
            Self.deleteExistingStore()
            DataSeeder.resetSeedFlag()
            // Also reset onboarding so the user sees the new intro.
            UserDefaults.standard.set(false, forKey: "com.mahi.vocab.hasSeenOnboarding")

            do {
                modelContainer = try ModelContainer(for: schema, configurations: [config])
            } catch {
                fatalError("[VocabApp] Failed to create ModelContainer after reset: \(error)")
            }
        }

        // Seed data on first launch.
        let context = ModelContext(modelContainer)
        DataSeeder.seedIfNeeded(context: context)
    }

    var body: some Scene {
        WindowGroup {
            MainView()
        }
        .modelContainer(modelContainer)
    }

    // MARK: - Store Reset

    /// Delete old SwiftData store files when schema changes break migration.
    private static func deleteExistingStore() {
        guard let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return }
        let fm = FileManager.default
        let storeExtensions = ["store", "store-shm", "store-wal"]
        if let files = try? fm.contentsOfDirectory(at: appSupport, includingPropertiesForKeys: nil) {
            for file in files where storeExtensions.contains(where: { file.pathExtension == $0 }) {
                try? fm.removeItem(at: file)
                print("[VocabApp] 🗑️ Deleted stale store: \(file.lastPathComponent)")
            }
        }
    }
}
