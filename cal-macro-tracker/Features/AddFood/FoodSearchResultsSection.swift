import SwiftUI

struct FoodSearchResultsSection: View {
    let session: FoodSearchSession
    let query: String
    /// Offered after a dead end. The meal food picker has no manual or scan route, so it leaves these nil.
    var onEnterManually: ((String) -> Void)?
    var onScanInstead: (() -> Void)?
    let onSelect: (RemoteSearchResult) -> Void

    private var isAnswered: Bool { session.answeredQuery == query }
    /// Rows, "No results found." or a failure, possibly for an earlier query. It stays on screen until the next one.
    private var hasOutcome: Bool { session.answeredQuery != nil || session.didFail }
    private var isLoadingNextPage: Bool { session.isLoading && session.nextCursor != nil }
    private var isReplacingOutcome: Bool {
        query.count >= FoodSearchClient.minimumQueryLength && hasOutcome && session.isLoading && !isLoadingNextPage
    }

    var body: some View {
        Section {
            if query.count < FoodSearchClient.minimumQueryLength {
                Text("Type 3 or more characters to search online.")
                    .searchMessageRow()
            } else {
                ForEach(session.results) { result in
                    Button {
                        if isAnswered { onSelect(result) }
                    } label: {
                        SearchFoodRow(remote: result)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("food-row-\(result.name)")
                    .respondsToUser(isAnswered)
                    .environment(\.defaultMinListRowHeight, 0)
                    .listRowInsets(
                        EdgeInsets(
                            top: 0, leading: SearchFoodSpacing.contentMargin, bottom: 0,
                            trailing: SearchFoodSpacing.contentMargin)
                    )
                }
                if session.answeredQuery != nil && session.results.isEmpty {
                    deadEnd(
                        message: "No results found.",
                        detail: "Try another spelling, or add it yourself.",
                        retry: false
                    )
                }
                if !hasOutcome || isLoadingNextPage {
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
                }
                if session.nextCursor != nil && !session.didFail {
                    SearchActionButton(action: session.loadMore) { Text("Load more") }
                        .disabled(session.isLoading)
                }
            }
        } header: {
            Text("Search Results")
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .trailing) {
                    if isReplacingOutcome {
                        ProgressView()
                            .controlSize(.small)
                            .accessibilityLabel("Searching…")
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
