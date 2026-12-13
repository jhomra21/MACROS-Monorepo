import SwiftUI

/// Change food for a chain item: its generic parts first, then the full food search.
struct MealPhotoAlternatesList<Search: View>: View {
    @Environment(\.dismiss) private var dismiss

    let alternates: [FoodDraft]
    let onChoose: (FoodDraft) -> Void
    @ViewBuilder let search: () -> Search

    var body: some View {
        List {
            Section("Parts of this item") {
                ForEach(alternates) { draft in
                    Button(draft.name) {
                        onChoose(draft)
                        dismiss()
                    }
                    .foregroundStyle(.primary)
                }
            }
            Section {
                NavigationLink("Search all foods") { search() }
            }
        }
        .navigationTitle("Change food")
        .navigationBarTitleDisplayMode(.inline)
    }
}
