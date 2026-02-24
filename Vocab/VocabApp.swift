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
        // Data version — bump this when stored enum values change (e.g. constellation rename).
        let dataVersionKey = "com.mahi.vocab.dataVersion"
        let currentDataVersion = 3  // v3 = Sophia/Arcanum constellations
        if UserDefaults.standard.integer(forKey: dataVersionKey) < currentDataVersion {
            print("[VocabApp] ⬆️ Data version changed → resetting store for v\(currentDataVersion)")
            Self.deleteExistingStore()
            DataSeeder.resetSeedFlag()
            UserDefaults.standard.set(false, forKey: "com.mahi.vocab.hasSeenOnboarding")
            UserDefaults.standard.set(currentDataVersion, forKey: dataVersionKey)
        }

        let schema = Schema([VocabWord.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            modelContainer = try ModelContainer(for: schema, configurations: [config])
        } catch {
            print("[VocabApp] ⚠️ Schema mismatch, recreating store: \(error)")
            Self.deleteExistingStore()
            DataSeeder.resetSeedFlag()
            UserDefaults.standard.set(false, forKey: "com.mahi.vocab.hasSeenOnboarding")

            do {
                modelContainer = try ModelContainer(for: schema, configurations: [config])
            } catch {
                fatalError("[VocabApp] Failed to create ModelContainer after reset: \(error)")
            }
        }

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
