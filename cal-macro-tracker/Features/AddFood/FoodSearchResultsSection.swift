import SwiftUI

struct FoodSearchResultsSection: View {
    let session: FoodSearchSession
    let query: String
    /// Offered after a dead end. The meal food picker has no manual or scan route, so it leaves these nil.
    var onEnterManually: ((String) -> Void)?
    var onScanInstead: (() -> Void)?
    let onSelect: (RemoteSearchResult) -> Void

    var body: some View {
        Section("Search Results") {
            if query.count < FoodSearchClient.minimumQueryLength {
                Text("Type 3 or more characters to search online.")
                    .searchMessageRow()
            } else {
                if session.query == query {
                    ForEach(session.results) { result in
                        Button {
                            onSelect(result)
                        } label: {
                            SearchFoodRow(remote: result)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("food-row-\(result.name)")
                        .environment(\.defaultMinListRowHeight, 0)
                        .listRowInsets(
                            EdgeInsets(
                                top: 0, leading: SearchFoodSpacing.contentMargin, bottom: 0,
                                trailing: SearchFoodSpacing.contentMargin)
                        )
                    }
                }
                if session.isLoading {
                    HStack {
                        ProgressView()
                        Text("Searching…")
                    }
                    .searchMessageRow()
                } else if session.didFail {
                    deadEnd(
                        message: "Can't reach online search right now.",
                        detail: "You can still add it yourself.",
                        retry: true
                    )
                } else if session.query == query && session.hasSearched && session.results.isEmpty {
                    deadEnd(
                        message: "No results found.",
                        detail: "Try another spelling, or add it yourself.",
                        retry: false
                    )
                }
                if session.nextCursor != nil && !session.didFail {
                    SearchActionButton(action: session.loadMore) { Text("Load more") }
                        .disabled(session.isLoading)
                }
            }
        }
    }

    /// A search that ends with nothing keeps going: type the food in, or scan it.
    @ViewBuilder
    private func deadEnd(message: String, detail: String, retry: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(message)
                .font(.subheadline)
            Text(detail)
                .font(.footnote)
        }
        .foregroundStyle(.secondary)
        .searchMessageRow()
        if retry {
            SearchActionButton(action: session.retry) { Text("Try again") }
        }
        if let onEnterManually {
            SearchActionButton {
                onEnterManually(query)
            } label: {
                Label("Enter manually", systemImage: "square.and.pencil")
            }
            .accessibilityIdentifier("search-enter-manually")
        }
        if let onScanInstead {
            SearchActionButton(action: onScanInstead) {
                Label("Scan instead", systemImage: "camera.viewfinder")
            }
            .accessibilityIdentifier("search-scan-instead")
        }
    }
}
