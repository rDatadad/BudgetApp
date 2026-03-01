import SwiftUI
import SwiftData

@main
struct BudgetAppApp: App {

    let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(
                for: Category.self,
                     Transaction.self,
                     BudgetLimit.self,
                     AppSettings.self
            )
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .modelContainer(container)
                .onAppear {
                    seedDefaultDataIfNeeded()
                }
        }
    }

    // MARK: - Seed Default Data

    /// Seeds the 8 default categories and a default AppSettings record on first launch.
    /// Guarded by `hasSeededDefaultData` so it only runs once per install.
    private func seedDefaultDataIfNeeded() {
        let context = container.mainContext

        // Fetch or create settings
        let settingsFetch = FetchDescriptor<AppSettings>()
        let existingSettings = (try? context.fetch(settingsFetch)) ?? []

        if let settings = existingSettings.first {
            guard !settings.hasSeededDefaultData else { return }

            // Seed categories
            let defaults = Category.makeDefaults()
            defaults.forEach { context.insert($0) }

            // Seed a few sample transactions for a better first-run experience
            let sampleTransactions = Transaction.makeSamples(categories: defaults)
            sampleTransactions.forEach { context.insert($0) }

            settings.hasSeededDefaultData = true
        } else {
            // First ever launch — create settings and seed everything
            let settings = AppSettings()
            context.insert(settings)

            let defaults = Category.makeDefaults()
            defaults.forEach { context.insert($0) }

            let sampleTransactions = Transaction.makeSamples(categories: defaults)
            sampleTransactions.forEach { context.insert($0) }

            settings.hasSeededDefaultData = true
        }

        try? context.save()
    }
}
