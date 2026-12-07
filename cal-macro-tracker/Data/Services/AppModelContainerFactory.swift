import Foundation
import SwiftData

enum AppModelContainerFactory {
    static func makePersistentContainer() throws -> ModelContainer {
        try SharedModelContainerFactory.makePersistentContainer()
    }

    static func makePreviewContainer() throws -> ModelContainer {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(
            for: DailyGoals.self,
            BodyProfile.self,
            FoodItem.self,
            Meal.self,
            MealComponent.self,
            LoggedMealComponentSnapshot.self,
            LogEntry.self,
            WeightEntry.self,
            configurations: configuration
        )
        try AppBootstrap.bootstrapPreview(modelContext: container.mainContext)
        return container
    }
}
