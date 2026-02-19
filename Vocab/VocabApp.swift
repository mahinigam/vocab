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
        do {
            let schema = Schema([VocabWord.self])
            let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            modelContainer = try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("[VocabApp] Failed to create ModelContainer: \(error)")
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
}
