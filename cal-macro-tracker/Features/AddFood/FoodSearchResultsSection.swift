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
                    .foregroundStyle(.secondary)
            } else {
                if session.query == query {
                    ForEach(session.results) { result in
                        Button {
                            onSelect(result)
                        } label: {
                            RemoteFoodRow(result: result)
                        }
                        .buttonStyle(.plain)
                        .environment(\.defaultMinListRowHeight, 0)
                        .listRowInsets(
                            EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16)
                        )
                    }
                }
                if session.isLoading {
                    HStack {
                        ProgressView()
                        Text("Searching…")
                            .foregroundStyle(.secondary)
                    }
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
                    Button("Load more", action: session.loadMore)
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
                .foregroundStyle(.secondary)
            Text(detail)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        if retry {
            Button("Try again", action: session.retry)
        }
        if let onEnterManually {
            Button {
                onEnterManually(query)
            } label: {
                Label("Enter manually", systemImage: "square.and.pencil")
            }
            .accessibilityIdentifier("search-enter-manually")
        }
        if let onScanInstead {
            Button(action: onScanInstead) {
                Label("Scan instead", systemImage: "camera.viewfinder")
            }
            .accessibilityIdentifier("search-scan-instead")
        }
    }
}
