# Sharing badges and streaks, evidence (2026-11-28)

Source branch `feature/sharing-badges`, commit `d842d19c`. Captures use the iPhone 17e simulator and isolated UI fixtures (`MACROS_UI_FIXTURE=1`, Pro, sharing on, `MACROS_FIXTURE_BADGE_DAYS=30`).

- `1-list.png`: Sharing list. Alex: 30-day badge, 34-day streak (today). Sam: 7-day badge, 12-day streak "as of Nov 26" (stale, never implies today).
- `2-person.png`: person screen Streak section (the Today card was still loading when captured).
- `3-settings.png`: Sharing settings, badge picker open (Highest earned, earned badges, None) above the "Show my streak" switch. The check mark is on 7-day because an earlier UI test on the same simulator chose it; the default is Highest earned.
- `4-share-card.png`: exported Story card with the 30-day badge in the top corner (default is None).
- `5-person-today.png`: loaded person screen, captured after Today macros appeared (Protein 132 g, Carbs 176 g, Fat 58 g), with the 30-day badge and 34-day streak. 900 px wide.

Validation: full UI suite 34/34, sharing-recognition follow-up 4/4, unit suite 365/365, and changed Convex paths Oxlint clean. App, widget extension, and XCTest bundle were recursively scanned after build; none contains Markdown.

Not captured: small/medium shared-person widget screenshots. SimulatorKit is missing from this Xcode installation, so Home Screen interaction and accessibility inspection are unavailable. Widget preview content is not evidence of a live timeline. Raw logs and test results remain in the ignored `build/evidence/2026-11-28-sharing-badges-verify/` directory of the verification worktree.
