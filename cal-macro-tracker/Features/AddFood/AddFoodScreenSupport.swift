import SwiftUI

struct AddFoodScrollPosition: Equatable {
    let offset: CGFloat
    let contentHeight: CGFloat
}

/// Decides when the Camera button shrinks or expands from how far the user has scrolled in one direction.
final class AddFoodSearchScrollTracking {
    private static let topOffset: CGFloat = 2
    private static let compactMinimumOffset: CGFloat = 12
    private static let downwardTravelToCompact: CGFloat = 24
    private static let upwardTravelToExpand: CGFloat = 192

    var isUserScrolling = false
    private var last: AddFoodScrollPosition?
    /// Distance toward the other state since the last turn: down (positive) while expanded, up (negative) while compact.
    private var travel: CGFloat = 0

    func reset() {
        last = nil
        travel = 0
    }

    func isCompact(at position: AddFoodScrollPosition, wasCompact: Bool) -> Bool {
        defer { last = position }
        guard position.offset > Self.topOffset else {
            travel = 0
            return false
        }
        // List replaces a row's estimated height with its real one as the row appears. That moves the offset and the content
        // height together, in either direction, without the user scrolling that way.
        guard isUserScrolling, let last, last.contentHeight == position.contentHeight else { return wasCompact }

        let moved = travel + position.offset - last.offset
        travel = wasCompact ? min(0, moved) : max(0, moved)
        let changes =
            wasCompact
            ? travel <= -Self.upwardTravelToExpand
            : travel >= Self.downwardTravelToCompact && position.offset > Self.compactMinimumOffset
        guard changes else { return wasCompact }
        travel = 0
        return !wasCompact
    }
}
