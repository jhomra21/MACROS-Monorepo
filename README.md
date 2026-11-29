# Sharing badges and streaks, evidence (2026-11-28)

iPhone 17e simulator, UI fixtures (`MACROS_UI_FIXTURE=1`, Pro, sharing on, `MACROS_FIXTURE_BADGE_DAYS=30`). Branch `feature/sharing-badges`.

- `1-list.png`: Sharing list. Alex: 30-day badge, 34-day streak (today). Sam: 7-day badge, 12-day streak "as of Nov 26" (stale, never implies today).
- `2-person.png`: person screen Streak section (the Today card was still loading when captured).
- `3-settings.png`: Sharing settings, badge picker open (Highest earned, earned badges, None) above the "Show my streak" switch. The check mark is on 7-day because an earlier UI test on the same simulator chose it; the default is Highest earned.
- `4-share-card.png`: exported Story card with the 30-day badge in the top corner (default is None).

Not captured: the shared-person widget. It builds and its decoding is unit tested, but no widget screenshot was taken, and simulator previews would not prove the live timeline anyway.
