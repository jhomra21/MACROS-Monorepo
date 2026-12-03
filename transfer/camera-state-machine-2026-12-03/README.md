# Camera state machine evidence, 2026-12-03

Branch `fix/camera-state-machine` (from release/1.3 at bedab6ad): 96ea4336.

- `camera-state-machine.md`: state inventory, diagram, failure list F1 to F26 with outcome.
- Unit: 408 tests, 1 unrelated StoreKit failure in the full run (`testIntroEligibilityAfterPriorSubscription`), passes alone (24/24).
- UI: CameraStateMachine 6/6 (twice in a row), MealPhoto and FoodImages pass; `CameraDetailsPerformanceUITests.testFocusTypeAndScrollInExpandedDetails` fails the same way on bedab6ad.
- Raw output, xcresult bundles and the screen recording stay in the ignored `build/evidence/2026-12-03-camera-state-machine/` of the worktree.

Screenshots: `camera-hint.png` (camera open), `failure-after-shutter.png`, `packaged-back-shutter.png`.
