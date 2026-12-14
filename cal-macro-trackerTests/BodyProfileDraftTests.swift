import SwiftData
import XCTest
@testable import cal_macro_tracker

final class BodyProfileDraftTests: XCTestCase {
    func testLosePacesMapToNegativeOffsetsInsideCalculatorRange() {
        var draft = BodyProfileDraft()
        draft.goalDirection = .lose

        for (pace, offset) in [(0.25, -250.0), (0.5, -500.0), (0.75, -750.0)] {
            draft.weeklyRate = pace
            XCTAssertEqual(draft.offset, offset)
        }
    }

    func testGainPacesStayWithinOffsetCeilingAndRoundTrip() {
        var draft = BodyProfileDraft()
        draft.goalDirection = .gain

        for (pace, offset) in [(0.25, 250.0), (0.5, 500.0)] {
            draft.weeklyRate = pace
            XCTAssertEqual(draft.offset, offset)

            let restored = BodyProfileDraft(profile: draft.makeProfile(preset: .balanced))
            XCTAssertEqual(restored.goalDirection, .gain)
            XCTAssertEqual(restored.weeklyRate, pace)
            XCTAssertEqual(restored.offset, offset)
        }
    }

    func testWeeklyPaceLabelsAreRoundedInKilogramsAndPounds() {
        func labels(_ direction: GoalDirection, _ unit: WeightUnit) -> [String] {
            direction.weeklyRates(for: unit).map { BodyProfileFormScreen.rateLabel($0, unit: unit) }
        }
        XCTAssertEqual(labels(.lose, .kilograms), ["0.25 kg/week", "0.5 kg/week", "0.75 kg/week"])
        XCTAssertEqual(labels(.lose, .pounds), ["0.5 lb/week", "1 lb/week", "1.5 lb/week"])
        XCTAssertEqual(labels(.gain, .pounds), ["0.5 lb/week", "1 lb/week"])
    }

    func testPoundPaceOffsetMatchesTheRoundedPoundLabel() {
        var draft = BodyProfileDraft(weightUnit: .pounds)
        draft.goalDirection = .lose
        draft.weeklyRate = GoalDirection.lose.weeklyRates(for: .pounds)[1]
        XCTAssertEqual(draft.weeklyRate, 0.453_592, accuracy: 0.000_001)
        XCTAssertEqual(draft.offset, -453.6, accuracy: 0.01)
    }

    func testPoundPacesRoundTripThroughSavedOffsetAndStayCapped() {
        for direction in [GoalDirection.lose, .gain] {
            for pace in direction.weeklyRates(for: .pounds) {
                var draft = BodyProfileDraft(weightUnit: .pounds)
                draft.goalDirection = direction
                draft.weeklyRate = pace
                XCTAssertLessThanOrEqual(abs(draft.offset), direction == .gain ? 500 : 750)

                let restored = BodyProfileDraft(profile: draft.makeProfile(preset: .balanced), weightUnit: .pounds)
                XCTAssertEqual(restored.weeklyRate, pace)
                XCTAssertEqual(restored.offset, draft.offset)
            }
        }
    }

    func testSwitchingToPoundsSnapsRecommendedPaceToOnePound() {
        var draft = BodyProfileDraft()
        draft.goalDirection = .lose
        draft.changeWeightUnit(to: .pounds)
        XCTAssertEqual(draft.weeklyRate, WeightUnit.pounds.fromDisplay(1))
        draft.changeWeightUnit(to: .kilograms)
        XCTAssertEqual(draft.weeklyRate, 0.5)
    }

    func testSavedLoseProfileRestoresDirectionPaceAndOffset() {
        var draft = BodyProfileDraft()
        draft.goalDirection = .lose
        draft.weeklyRate = 0.75

        let restored = BodyProfileDraft(profile: draft.makeProfile(preset: .higherFat))

        XCTAssertEqual(restored.goalDirection, .lose)
        XCTAssertEqual(restored.weeklyRate, 0.75)
        XCTAssertEqual(restored.offset, -750)
    }

    func testEveryLosePaceAndSupportedGainPaceIsAcceptedByCalculator() throws {
        var draft = BodyProfileDraft()
        for direction in [GoalDirection.lose, .gain] {
            draft.goalDirection = direction
            for pace in WeightUnit.allCases.flatMap({ direction.weeklyRates(for: $0) }) {
                draft.weeklyRate = pace
                XCTAssertNoThrow(try GoalCalculator.targetCalories(tdee: 2_000, offset: draft.offset, sex: .female))
            }
        }
    }

    func testNumericFieldsParseThroughNumericTextIncludingFractionalInches() throws {
        var draft = BodyProfileDraft()
        draft.ageText = "34.0"
        draft.setHeightText("172")
        draft.setWeightText("70.5")

        XCTAssertEqual(draft.age, 34)
        XCTAssertEqual(draft.heightCm, 172)
        XCTAssertEqual(draft.weightKg, 70.5)

        draft.ageText = "34.5"
        draft.setWeightText("heavy")
        XCTAssertNil(draft.age)
        XCTAssertNil(draft.weightKg)

        draft.changeUnitSystem(to: .imperial)
        draft.setHeightText("5")
        draft.setHeightInchesText("7.5")
        XCTAssertEqual(try XCTUnwrap(draft.heightCm), try GoalCalculator.cm(fromFeet: 5, inches: 7.5), accuracy: 0.000_1)
    }

    func testUnitToggleKeepsCanonicalMetricValuesAndRoundsOnlyForDisplay() {
        var draft = BodyProfileDraft()
        draft.setHeightText("170.4")
        draft.setWeightText("70.04")

        draft.changeUnitSystem(to: .imperial)
        XCTAssertEqual(draft.heightText, "5")
        XCTAssertEqual(draft.heightInchesText, "7")
        XCTAssertEqual(draft.weightText, "70")

        draft.changeUnitSystem(to: .metric)
        draft.changeUnitSystem(to: .imperial)
        draft.changeUnitSystem(to: .metric)

        XCTAssertEqual(draft.heightCm, 170.4)
        XCTAssertEqual(draft.weightKg, 70.04)
        XCTAssertEqual(draft.heightText, "170")
        XCTAssertEqual(draft.weightText, "70")
    }

    func testImperialInputStoresFullPrecisionMetricValues() throws {
        var draft = BodyProfileDraft()
        draft.changeUnitSystem(to: .imperial)
        draft.changeWeightUnit(to: .pounds)
        draft.setHeightText("5")
        draft.setHeightInchesText("7.25")
        draft.setWeightText("154.5")

        XCTAssertEqual(try XCTUnwrap(draft.heightCm), (5 * 12 + 7.25) * 2.54, accuracy: 1e-9)
        XCTAssertEqual(try XCTUnwrap(draft.weightKg), 154.5 * 0.45359237, accuracy: 1e-9)
    }

    func testWeightUnitIsIndependentOfHeightAndKeepsCanonicalWeight() throws {
        var draft = BodyProfileDraft()
        draft.setWeightText("81.6466266")
        draft.changeUnitSystem(to: .imperial)
        XCTAssertEqual(draft.weightKg, 81.6466266)
        draft.changeWeightUnit(to: .pounds)
        XCTAssertEqual(draft.weightText, "180")
        draft.changeWeightUnit(to: .kilograms)
        XCTAssertEqual(draft.unitSystem, .imperial)
        XCTAssertEqual(try XCTUnwrap(draft.weightKg), 81.6466266, accuracy: 1e-9)
    }

    @MainActor
    func testManualSaveUpdatesSingleActiveBodyProfileAndKeepsPreset() throws {
        let container = try ModelContainer(
            for: BodyProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
        let repository = BodyProfileRepository(modelContext: container.mainContext)
        var draft = BodyProfileDraft()
        draft.ageText = "34"
        draft.setHeightText("172")
        draft.setWeightText("70")
        draft.goalDirection = .lose

        try repository.save(draft.makeProfile(preset: .highProtein), operation: "Save body profile")
        try repository.save(draft.makeProfile(preset: .higherFat), operation: "Save body profile")

        let profiles = try container.mainContext.fetch(FetchDescriptor<BodyProfile>())
        XCTAssertEqual(profiles.count, 1)
        XCTAssertEqual(profiles.first?.macroPreset, .higherFat)
        XCTAssertEqual(profiles.first?.heightCm, 172)
        XCTAssertEqual(profiles.first?.weightKg, 70)
        XCTAssertEqual(profiles.first?.goalCalorieOffset, -500)
    }
}
