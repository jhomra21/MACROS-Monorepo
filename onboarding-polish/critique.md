# Onboarding polish: critique (before any code change)

Worktree head 331c5a9c. Evidence of the current state: `before/` (light, dark, AX5 on iPhone 17; contact sheets `before-*.jpg`).
Tags: AD = apple-design, ED = emil-design-eng, IM = impeccable (critique/polish), BI = better-interface, BL = better-layout, BT = better-typography, BA = better-accessibility, CH = choreograph, RA = review-animations, LS = fix-layout-shift, BU = break-ui, UN = unslop, LG = swiftui-liquid-glass, VR = swiftui-view-refactor, HIG = Apple HIG Onboarding, NATIVE = AGENTS rule (no restyling of system controls).

## Cross-page (scaffold)

| # | Issue | Evidence | Rule |
|---|---|---|---|
| X1 | Title position jumps. Question pages put the title at y=156 under the dots. Sounds, Reminders and Widget put a 44 pt icon above the title and push it to y=175 to 205, depending on subtitle length. | before-light-b | BL (align to shared edges), AD craft ("nothing is random"), HIG (consistent structure) |
| X2 | Horizontal inset is 16 pt but the pinned Continue button is inset 20 pt. Card edges and button edges do not line up. | every page | BL (pick alignment edges and stick to them) |
| X3 | Content is top-packed with a 300+ pt dead gap above Continue. Cards are 38 pt tall, so three options look like a footnote above an empty screen. Title block and options are not one group. | 02, 03, 05, 07 | BL (group with space), IM (hierarchy), parent item a |
| X4 | Progress dots are 8 pt, the inactive ones are secondary at 30 percent (about 1.4:1 on the grouped background), there are 6 or 7 of them, and they sit in the body so they scroll away and cost 36 pt of height. They only cover the question pages, so Sounds, Reminders and Widget have no progress at all. Each page owns its own dots, so nothing animates between pages. | 02 to 07, 09 to 11 | BA (not color alone, contrast), BL, CH (one persistent element, not per-page copies), ED (purpose), parent items d and f |
| X5 | Title is centered, cards are leading-aligned. Two alignment axes on one page. | 02, 07 | BL |
| X6 | Continue enabling is an instant opacity flip (0.65 to 1). | 02 to 02b | ED / RA (prevent jarring change), parent item e |
| X7 | Option cards give no haptic, the border appears instantly, and there is no press state. Selection is color (border) only. | 02b, 03, 07 | ED (buttons must feel responsive), AD (feedback on touch-down), BA (not color alone), parent item e |
| X8 | Dark mode: cards (secondarySystemGroupedBackground on black) hold up and the border stays 3:1, so no fix needed. The sounds and reminders icons are the only blue blobs. | before-dark | BI (parity) |
| X9 | AX5: Continue and titles are fine, but see per-page items (hyphenation in pace, clipped welcome footnote, calories field). | before-ax5-* | BA (survive text resize), BT |

## Welcome (01)

| # | Issue | Rule |
|---|---|---|
| W1 | "MACROS" is largeTitle (34 pt). Next to a 190 pt ring it reads as a caption, not a brand. | IM (hierarchy), BT (scale by role) |
| W2 | Tagline is title3 in `.secondary` on a dark mesh: about 60 percent white. Footnote is 13 pt `.secondary`: about 4:1 at best and it floats on mesh color. | BA (contrast), BT |
| W3 | Footnote "No account. Your data stays on your phone." is 8 words under a 4 word tagline. It is the only reassurance on the page, so keep it, but cut it and make it legible. | UN (filler), HIG (be concise) |
| W4 | Ring size scales UP with Dynamic Type (ScaledMetric 190, cap 220). At AX5 the ring takes most of the screen and the footnote ends up behind the Continue bar. | BA (reflow), BU, parent item h |
| W5 | Entrance: the ring fills over 1.1 s and everything else is already on screen. No sequence, no stagger. | CH, ED (rare moments may delight), parent item j |

## Goal (02)

| # | Issue | Rule |
|---|---|---|
| G1 | X1 to X7 apply. | |
| G2 | "I know my numbers" is a default-size blue link that floats under the cards and is not tied to the group. It is a legitimate escape hatch (manual path), so keep it, but give it its own quiet row with a 44 pt target. | BL (hit area), HIG |
| G3 | Continue is disabled until a choice is made, with no visual hint other than 0.65 opacity. Acceptable, but animate it (X6). | ED |

## Pace (03)

| # | Issue | Rule |
|---|---|---|
| P1 | Trailing "0.55 lb/week" is 13 pt secondary at the card edge. It looks like a footnote and is inconsistent with the Activity cards, which put detail as a subtitle. | BL (consistency), BT |
| P2 | At AX5 the trailing label takes half the card, so the titles break mid-word ("Stead-y", "Recom-mend-ed") and the third card is clipped. This is a real bug. | BA, BT (wrapping), BU |
| P3 | Values stay exact (0.55 / 1.1 / 1.65 lb per week, converted from 0.25 / 0.5 / 0.75 kg). Owner has not decided on rounding. | parent item g |

## About you, Height, Weight (04, 05, 06)

| # | Issue | Rule |
|---|---|---|
| A1 | Segmented controls and wheel pickers are system controls. Leave them alone. | NATIVE |
| A2 | Wheel + unit label (`years old`, `cm`, `lb`) are fine. The unit text is secondary and 17 pt: OK. | BT |
| A3 | "For your calorie estimate" is a useful why-we-ask line (HIG: explain why). Keep, but it is the only page with a subtitle, which makes the title position differ by 26 pt from the next page unless the scaffold reserves nothing for it. Title is at the top so it does not move, but the content start does. Accept: content starts after the title block. | BL |

## Activity (07)

| # | Issue | Rule |
|---|---|---|
| T1 | Five cards of different height (one has no subtitle). Fine functionally. "Mostly sitting" has no detail, the others do, so the rhythm is ragged. | BL |
| T2 | Same X3, X6, X7. | |

## Reveal (08)

| # | Issue | Rule |
|---|---|---|
| R1 | Two stacked blue links ("Balanced · Change" and "Adjust") sit between the macros and the footnote. Two text-only controls with the same weight and color, one a menu and one a push, are indistinguishable by role. | IM (one primary action), BI (grouping), parent item c |
| R2 | Macro row: value (20 pt bold) and label (15 pt secondary) are close in size, and the label is low contrast on the mesh. Numbers should lead. | BT, BA |
| R3 | Footnote "An estimate, not medical advice." is 13 pt secondary on the dark mesh: low contrast. Keep the words (health disclaimer), raise contrast. | BA |
| R4 | Count-up and ring take 1.6 s and nothing else sequences. | CH, ED |
| R5 | Macro balance Menu is a system control. Keep the Menu and its picker as they are, only change its label content. | NATIVE |
| R6 | At AX5 the macros fall below the fold: acceptable because the page scrolls. The ring is ScaledMetric and grows. | BA, parent item h |

## Sounds (09)

| # | Issue | Rule |
|---|---|---|
| S1 | Old scaffold: 44 pt icon, centered title, 2 line subtitle, toggle card with its own title and subtitle, then a footnote. Five text blocks for one switch. | IM (distill), UN, parent item d |
| S2 | Subtitle "A soft sound when you reach a streak or earn a badge. That's the only time." is 17 words. Card subtitle "Off unless you turn it on." repeats what the switch shows. Footnote "You can change this anytime in Settings." repeats the reminders page. | UN (filler), HIG (concise) |
| S3 | Title is at a different y than the question pages (X1). No progress (X4). | |

## Reminders (10)

| # | Issue | Rule |
|---|---|---|
| M1 | Same old scaffold (X1, X4). Title "Stay on track" says nothing about the page. | UN (say what it does), BL |
| M2 | Subtitle is 15 words ("A gentle nudge to log your day. Change it anytime in Settings."). Row subtitle "Remind me to log food" repeats the row title. Footnote "iOS asks for permission only if a reminder is on." adds a third explanation. | UN, parent item d |
| M3 | Pro row subtitle "Breakfast, lunch, dinner, evening check-in" and, for Pro users, "Up to three reminders total, including your daily reminder." are long. | UN |
| M4 | Toggling the daily reminder inserts the time row with no animation (layout jump). | LS, ED |
| M5 | Behavior to preserve: permission request logic, Pro gating, paywall sheet, Not now. | parent |

## Widget guide (11)

| # | Issue | Rule |
|---|---|---|
| H1 | Four steps plus a "Tap the widget to log food" paragraph of 33 words. The page does not fit without scrolling at default size on iPhone 17e. | IM (distill), UN, parent item d |
| H2 | Title "Add the MACROS Widget" wraps to three lines at AX5 and sits at a different y (X1). | BT |
| H3 | Behavior to preserve: hasSeenHomeScreenGuide set on appear, Not now, Continue. The Settings sheet (AddWidgetGuideSheet) keeps its own content. | parent |

## Finish (12)

| # | Issue | Rule |
|---|---|---|
| F1 | Confetti starts at appear while the rings are still closing, so the payoff and the burst do not line up. | CH (cause then effect), ED |
| F2 | Ring close is 1.2 s plus 0.2 s delay. Slow for a page whose only job is Start. | ED, RA |
| F3 | Subtitle "Log your first food." is title3 `.secondary` on the mesh: low contrast (see W2). | BA |

## Manual path (m1, m2)

| # | Issue | Rule |
|---|---|---|
| N1 | Calories: the 56 pt field is centered under a left-aligned title after the scaffold change, so keep it centered as a numeric display. With the keyboard open at AX5, the `kcal` label is covered by the Continue bar. | BU, BA |
| N2 | Macros: card rows are fine. At AX5 they stack vertically and run below the fold: OK, scrollable. | |

## Motion summary

| # | Issue | Rule |
|---|---|---|
| Mo1 | Page to page uses the native NavigationStack push: keep. | NATIVE, AD |
| Mo2 | Hero entrance has no choreography (W5, R4, F1). Plan: ring fill 0.45 s, title at 0.18 s, tagline at 0.26 s, footnote and button at 0.34 s, each 0.28 s ease-out with a 10 pt rise, ends about 0.6 s. Reduce Motion: 0.2 s fades only, no rise, no delay. | CH (lead, support, decoration), ED (ease-out, under 300 ms per element), RA |
| Mo3 | Confetti only on the finish page, and only after the rings land. | parent item j |

## Copy changes planned (all without em dashes)

| Page | Before | After |
|---|---|---|
| Welcome footnote | No account. Your data stays on your phone. | Private. No account needed. |
| Pace row | Steady / 0.55 lb/week at the trailing edge | Steady, with 0.55 lb/week as the subtitle |
| Reveal links | Balanced · Change, Adjust | One menu: Balanced (chevron); Adjust moves to the top-right of the bar |
| Sounds | Celebration sounds / A soft sound when you reach a streak or earn a badge. That's the only time. / Play celebration sounds / Off unless you turn it on. / You can change this anytime in Settings. | Celebration sounds / A soft sound for streaks and badges. / Play sounds |
| Reminders | Stay on track / A gentle nudge to log your day. Change it anytime in Settings. / Daily reminder, Remind me to log food / More reminders, Breakfast, lunch, dinner, evening check-in / Up to three reminders total, including your daily reminder. / iOS asks for permission only if a reminder is on. | Reminders / A nudge to log your day. / Daily reminder / More reminders, Meals and an evening check-in / Up to three in total. / (removed) |
| Widget | Add the MACROS Widget / See today's rings without opening the app. / 4 steps / Tap the widget to log food + 33 words | Add the widget / Today's rings on your Home Screen. / 3 steps: Touch and hold your Home Screen. Tap Edit, then Add Widget. Choose MACROS. |

## Not changed, on purpose

- Wheel pickers, segmented controls, toggles, the macro balance Menu, the keyboard toolbar, the system push transition: system controls (NATIVE).
- Pace values stay exact (parent item g).
- Settings screens, goal math, persistence, the Today tutorial.


## Resolution (after the changes, commits dc756b56, f23f324d, d0c023d6, f3aab3cf, 380550bd)

| Items | Result |
|---|---|
| X1, X3, X5 | Fixed. One scaffold (OnboardingPage): leading title block at the same y on every page, controls grouped under it. Cards are 72 pt with a 20 pt title. The remaining empty space sits between the group and Continue, which is the HIG pattern for a pinned action. |
| X2 | Fixed. Paged flow inset is 20 pt, equal to the pinned bar. |
| X4, f | Fixed. One 96 x 6 pt bar in the navigation bar, owned by the stack, animates its fill between pages (0.35 s smooth, 0.15 s fade under Reduce Motion), covers sounds, reminders and widget, hidden on the hero pages. Track is 25 percent secondary, fill is the accent. VoiceOver says "Step x of n". |
| X6, X7, e | Fixed. selection haptic on pick, 0.3 s spring border, checkmark, 0.98 press scale, Continue fades 0.2 s when it enables. |
| X8, i | Checked in dark: parity holds. Hero pages stay dark with white status text in light mode. |
| X9, h | Fixed: card titles capped at AX1 so "Recommended" does not break, reminder "Time" label stays on one line, hero rings shrink to 65 percent at AX sizes. Pages scroll, nothing clips behind Continue. Reveal macros and the widget steps sit below the fold at AX5 and scroll. |
| W1 to W3 | Fixed. 52 pt heavy rounded wordmark, tagline and privacy line at 72 percent white, privacy line cut to "Private. No account needed." |
| W4, W5, R4, F1, F2, Mo2, j | Fixed. Rings 0.45 s, title 0.18 s, tagline 0.26 s, footer and button 0.34 s, each 0.28 s ease-out with a 10 pt rise, done by about 0.6 s. Reduce Motion: 0.2 s fades, no delay, no rise. Confetti starts only after the finish rings land. |
| G2 | Fixed. "I know my numbers" has a 44 pt row. |
| P1, P2, g | Fixed. Rate is now the card subtitle, same pattern as Activity. Values stay exact. |
| A1, R5 | Untouched system controls. The macro balance Menu keeps its picker and is only relabeled. |
| R1 to R3, c | Fixed. One menu ("Balanced" with a chevron) replaces two links, Adjust moved to the navigation bar, macro numbers are title2, supporting text is 72 percent white. |
| S1 to S3, M1 to M3, H1 to H3, d | Fixed. Same scaffold, copy cut as in the table above. Behavior is unchanged: permission flow, Pro gating, paywall sheet, Not now, hasSeenHomeScreenGuide. The Settings widget sheet keeps its own content. |
| M4 | Fixed. The daily time row fades in (0.25 s), none under Reduce Motion. |
| N1 | Calories page is a leading title with the field below. At AX5 kcal sits under the number and the field stays above the Continue bar. |
| T1, A3 | Left as is. Ragged detail lines are content, not layout. |
| Mo1 | Kept the native push. |

Verification: FirstRunUITests 8 of 8, TodayMomentsUITests 17 of 17 on iPhone 17 (iOS 27.0), swift-format lint clean. The known flake did not occur.
