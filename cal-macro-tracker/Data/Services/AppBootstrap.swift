import Foundation
import OSLog
import SwiftData

@MainActor
enum AppBootstrap {
    private static let logger = Logger(subsystem: "juan-test.cal-macro-tracker", category: "AppBootstrap")

    struct Plan: Sendable {
        let shouldNormalizeGoals: Bool
        let shouldRepairReusableFoodSearchIndexes: Bool
    }

    static func bootstrapIfNeeded(in container: ModelContainer, seedManifestURL: URL? = nil) async throws {
        let planningContext = ModelContext(container)
        let plan = try makePlan(modelContext: planningContext)
        let writeContext = ModelContext(container)

        do {
            let manifest: CommonFoodSeedManifest
            if let seedManifestURL {
                manifest = try await CommonFoodSeedLoader.commonFoodSeedManifest(from: seedManifestURL)
            } else {
                manifest = try await CommonFoodSeedLoader.commonFoodSeedManifest()
            }

            if UserDefaults.standard.string(forKey: AppStorageKeys.commonFoodSeedVersion) != manifest.version {
                let commonFoodRecords = try await CommonFoodSeedLoader.commonFoodSeedRecords()
                // Reconciling thousands of seed rows runs on its own context off the main actor. A plain context in a
                // detached task is used because a @ModelActor was observed to execute on the main thread here.
                try await Task.detached(priority: .userInitiated) {
                    try CommonFoodSeedLoader.reconcile(modelContext: ModelContext(container), records: commonFoodRecords)
                }.value
                UserDefaults.standard.set(manifest.version, forKey: AppStorageKeys.commonFoodSeedVersion)
            }
        } catch {
            UserDefaults.standard.removeObject(forKey: AppStorageKeys.commonFoodSeedVersion)
            logger.error("Common food seed resources unavailable: \(error.localizedDescription, privacy: .public)")
        }

        if plan.shouldNormalizeGoals {
            try normalizeGoalsIfNeeded(modelContext: writeContext)
        }

        if plan.shouldRepairReusableFoodSearchIndexes {
            try repairReusableFoodSearchIndexesIfNeeded(modelContext: writeContext)
        }
    }

    static func repairSecondaryNutrientsIfNeeded(in container: ModelContainer) async throws {
        let planningContext = ModelContext(container)
        guard try SecondaryNutrientRepairService.requiresRepairPass(modelContext: planningContext) else { return }

        let commonFoodRecords = try await CommonFoodSeedLoader.commonFoodSeedRecords()
        let writeContext = ModelContext(container)
        try await SecondaryNutrientRepairService.repairIfNeeded(
            modelContext: writeContext,
            commonFoodRecords: commonFoodRecords
        )
    }

    static func bootstrapPreview(modelContext: ModelContext) throws {
        try CommonFoodSeedLoader.seedIfNeeded(modelContext: modelContext)
        try normalizeGoalsIfNeeded(modelContext: modelContext)
    }

    private static func makePlan(modelContext: ModelContext) throws -> Plan {
        Plan(
            shouldNormalizeGoals: try shouldNormalizeGoals(modelContext: modelContext),
            shouldRepairReusableFoodSearchIndexes: try shouldRepairReusableFoodSearchIndexes(modelContext: modelContext)
        )
    }

    private static func shouldNormalizeGoals(modelContext: ModelContext) throws -> Bool {
        try modelContext.fetchCount(FetchDescriptor<DailyGoals>()) != 1
    }

    private static func shouldRepairReusableFoodSearchIndexes(modelContext: ModelContext) throws -> Bool {
        try reusableFoodsNeedingSearchIndexRepair(modelContext: modelContext).isEmpty == false
    }

    private static func repairReusableFoodSearchIndexesIfNeeded(modelContext: ModelContext) throws {
        let foods = try reusableFoodsNeedingSearchIndexRepair(modelContext: modelContext)
        guard foods.isEmpty == false else { return }

        try PersistenceReporter.persist(modelContext: modelContext, operation: "Repair reusable food search indexes") {
            foods.forEach { food in
                food.updateSearchableText(updateTimestamp: false)
            }
        }
    }

    private static func reusableFoodsNeedingSearchIndexRepair(modelContext: ModelContext) throws -> [FoodItem] {
        let commonSource = FoodSource.common.rawValue
        let descriptor = FetchDescriptor<FoodItem>(predicate: #Predicate { $0.source != commonSource })
        return try modelContext.fetch(descriptor).filter(\.needsSearchableTextRepair)
    }
    private static func normalizeGoalsIfNeeded(modelContext: ModelContext) throws {
        guard try shouldNormalizeGoals(modelContext: modelContext) else { return }

        try PersistenceReporter.persist(modelContext: modelContext, operation: "Normalize daily goals") {
            try DailyGoalsRepository.normalizeGoalsRecordsIfNeeded(modelContext: modelContext)
        }
    }
}
