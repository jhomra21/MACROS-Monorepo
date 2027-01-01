import XCTest

@testable import cal_macro_tracker

/// Failure list: build/evidence/2026-12-31-add-food-bugs/failure-modes.md (S).
@MainActor
final class AddFoodSearchScrollTrackingTests: XCTestCase {
    private var tracking = AddFoodSearchScrollTracking()
    private var offset: CGFloat = 0
    private var height: CGFloat = 4_000
    private var isCompact = false
    private var changes = 0

    override func setUp() async throws {
        tracking = AddFoodSearchScrollTracking()
        tracking.isUserScrolling = true
        (offset, height, isCompact, changes) = (0, 4_000, false, 0)
        move(by: 0)
    }

    /// One geometry callback: the finger's movement plus a layout correction, which grows the content and shifts the offset alike.
    private func move(by travel: CGFloat, correction: CGFloat = 0) {
        offset += travel + correction
        height += correction
        let next = tracking.isCompact(at: AddFoodScrollPosition(offset: offset, contentHeight: height), wasCompact: isCompact)
        if next != isCompact { changes += 1 }
        isCompact = next
    }

    private func scrollDown() {
        for _ in 0..<100 { move(by: 30) }
        XCTAssertTrue(isCompact)
        changes = 0
    }

    func testUpwardScrollExpandsOnceDespiteLayoutCorrections() {
        scrollDown()
        for step in 0..<200 { move(by: -5, correction: step.isMultiple(of: 12) ? 30.33 : 0) }
        XCTAssertFalse(isCompact)
        XCTAssertEqual(changes, 1)
    }

    func testACorrectionLargerThanAnyThresholdIsNotTravel() {
        scrollDown()
        for _ in 0..<60 { move(by: -5) }
        XCTAssertFalse(isCompact)
        move(by: -5, correction: 500)
        XCTAssertFalse(isCompact)
        for _ in 0..<3 { move(by: 10) }
        XCTAssertTrue(isCompact)
        move(by: 0, correction: -500)
        XCTAssertTrue(isCompact)
    }

    func testJitterDoesNotShrinkButDeliberateDownwardTravelDoes() {
        scrollDown()
        for _ in 0..<60 { move(by: -5) }
        for _ in 0..<20 {
            move(by: 6)
            move(by: -7)
        }
        XCTAssertFalse(isCompact)
        for _ in 0..<5 { move(by: 6) }
        XCTAssertTrue(isCompact)
    }

    func testExpandsAfterSustainedUpwardTravelOnly() {
        scrollDown()
        for _ in 0..<19 { move(by: -10) }
        XCTAssertTrue(isCompact)
        move(by: -10)
        XCTAssertFalse(isCompact)
    }

    func testAlwaysExpandedAtTheTop() {
        for _ in 0..<4 { move(by: 10) }
        XCTAssertTrue(isCompact)
        for _ in 0..<4 { move(by: -10) }
        XCTAssertFalse(isCompact)
    }

    func testOffsetChangesWithoutTheUserAreNotTravel() {
        scrollDown()
        for _ in 0..<60 { move(by: -5) }
        tracking.isUserScrolling = false
        move(by: 400)
        XCTAssertFalse(isCompact)
        tracking.isUserScrolling = true
        move(by: 5)
        XCTAssertFalse(isCompact)
    }
}
