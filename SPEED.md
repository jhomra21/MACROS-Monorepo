# Meals 1.6 speed comparison

Base: `0406f3f0` (1.5.1 build 79). New: `33a7aab6`. Same Mac, same simulator (iPhone 17e, iOS 27.0), optimised Debug build (`-O`, whole module), rounds in the order base, new, new, base, base, new (3 per side), measured on 2026-12-28.
Times are observed by UI tests and include test overhead, so compare the sides and don't read them as real-device latency. "Beyond spread" means the medians differ by more than the larger min-max range of the two sides.

## Worse than base

1. **Memory after 20 Add Food open/close: 51.1 MB base, 66.6 MB new (+15.6 MB).** New also opens the Meals tab each time (with 5 saved meals). One base round also read 64.9 MB without any Meals tab, so base itself varies by 14 MB and this is only just beyond spread.
2. **Saved-food search, last keystroke: 1.532 s base, 1.555 s new (+23 ms, +1.5%).**
3. **App size: about +1.2%.**

## Cause checks (new side only, temporary changes, reverted)

Memory after the Add Food cycles, one round per row unless stated (5 readings per round, identical within 0.1 MB):

| variant | MB |
|---|---|
| nothing seeded, Meals tab never opened (same steps and data as base), 2 rounds | 52.6, 50.2 |
| 5 saved meals, Meals tab never opened, 2 rounds | 50.4, 50.8 |
| 5 saved meals, Meals tab opened each time, 20 cycles (measured run), 3 rounds | 66.0, 66.8, 66.6 |
| same, 40 cycles | 68.6 |

So the extra memory comes with using the Meals tab, not with Add Food itself or with having saved meals. Doubling the cycles added about 2 MB, so it is mostly a one-time step (one round, so a slow leak is not ruled out). What inside the Meals tab holds the memory is not identified.

Search, head against head without `.searchPresentationToolbarBehavior(.avoidHidingContent)` (keeps the tabs and Add button visible while searching), 3 rounds each:

| variant | rounds (s) | median |
|---|---|---|
| head | 1.537, 1.531, 1.550 | 1.537 |
| head without the modifier | 1.527, 1.495, 1.522 | 1.522 |

Removing it saved about 15 ms, which points to that modifier for part of the difference. The evidence is weak: head itself read 1.555 in the earlier hold and 1.537 in this one, a swing as large as the effect.

## Existing flows (no onboarding, by instruction)

| measurement | unit | base rounds | base median [min-max] | new rounds | new median [min-max] | diff | beyond spread |
|---|---|---|---|---|---|---|---|
| FOCUS | s | 1.848, 1.801, 1.799 | 1.801 [1.799-1.848] | 1.814, 1.823, 1.814 | 1.814 [1.814-1.823] | +0.7% | no |
| TYPE | s | 0.474, 0.485, 0.468 | 0.474 [0.468-0.485] | 0.488, 0.467, 0.463 | 0.467 [0.463-0.488] | -1.5% | no |
| testAddFoodOpenToFirstRow | s | 2.352, 2.365, 2.362 | 2.362 [2.352-2.365] | 2.365, 2.332, 2.354 | 2.354 [2.332-2.365] | -0.3% | no |
| testColdLaunchFirstFrame | s | 2.843, 2.826, 2.825 | 2.826 [2.825-2.843] | 2.832, 2.823, 2.851 | 2.832 [2.823-2.851] | +0.2% | no |
| testLaunchToTodayPopulated | s | 8.009, 8.07, 8.083 | 8.07 [8.009-8.083] | 8.022, 8.079, 7.994 | 8.022 [7.994-8.079] | -0.6% | no |
| testOpenInsights | s | 3.427, 3.409, 3.407 | 3.409 [3.407-3.427] | 3.431, 3.412, 3.385 | 3.412 [3.385-3.431] | +0.1% | no |
| testSearchSavedFoodLastKeystroke | s | 1.535, 1.532, 1.529 | 1.532 [1.529-1.535] | 1.555, 1.555, 1.561 | 1.555 [1.555-1.561] | +1.5% | YES |
| testTodayScrollFullDay (Scroll_Deceleration) | s | 2.417, 2.417, 2.417 | 2.417 [2.417-2.417] | 2.417, 2.417, 2.417 | 2.417 [2.417-2.417] | -0.0% | no |
| testTodayScrollFullDay (Scroll_Dragging) | s | 0.1496, 0.134, 0.1497 | 0.1496 [0.134-0.1497] | 0.1498, 0.1336, 0.1497 | 0.1497 [0.1336-0.1498] | +0.1% | no |

## Photo card, meals, memory

CARD: result to card shown. EDITOR: card to expanded editor. LOG: Log Meal to camera closed, answering No to the oil question. MEALSn_TAB: Meals tab tap to first row. MEALSn_KEY: last letter of a meal search. n = saved meals, 4 foods each. Meals timings are new side only. Memory is in kB.

| measurement | unit | base rounds | base median [min-max] | new rounds | new median [min-max] | diff | beyond spread |
|---|---|---|---|---|---|---|---|
| CARD | s | 0.953, 0.959, 0.93 | 0.953 [0.93-0.959] | 0.972, 0.987, 0.968 | 0.972 [0.968-0.987] | +2.0% | no |
| EDITOR | s | 0.976, 0.97, 0.968 | 0.97 [0.968-0.976] | 0.961, 0.962, 0.973 | 0.962 [0.961-0.973] | -0.8% | no |
| LOG | s | 1.899, 1.872, 1.974 | 1.899 [1.872-1.974] | 1.825, 1.858, 1.828 | 1.828 [1.825-1.858] | -3.7% | no |
| MEALS50_KEY | s | - | - | 0.408, 0.426, 0.403 | 0.408 [0.403-0.426] | - | - |
| MEALS50_TAB | s | - | - | 1.893, 1.888, 1.894 | 1.893 [1.888-1.894] | - | - |
| MEALS5_KEY | s | - | - | 0.403, 0.429, 0.403 | 0.403 [0.403-0.429] | - | - |
| MEALS5_TAB | s | - | - | 1.902, 1.886, 1.882 | 1.886 [1.882-1.902] | - | - |
| testMemoryAfterAddFoodCycles (absolute) | kB | 6.493e+04, 5.083e+04, 5.106e+04 | 5.106e+04 [5.083e+04-6.493e+04] | 6.601e+04, 6.682e+04, 6.662e+04 | 6.662e+04 [6.601e+04-6.682e+04] | +30.5% | YES |
| testMemoryAfterLaunch (absolute) | kB | 4.488e+04, 4.521e+04, 4.462e+04 | 4.488e+04 [4.462e+04-4.521e+04] | 4.444e+04, 4.419e+04, 4.427e+04 | 4.427e+04 [4.419e+04-4.444e+04] | -1.4% | YES |

5 against 50 saved meals: tab 1.886 s against 1.893 s, search 0.403 s against 0.408 s. No growth beyond spread.

## Built .app size

| | base | new | diff |
|---|---|---|---|
| on disk, KB | 53,360 | 53,988 | +628 |
| bytes in files | 54,593,569 | 55,234,913 | +641,344 |
| executable bytes | 48,756,384 | 49,370,992 | +614,608 |

## Not measured

Hitch and frame times (requested, the tools returned none), onboarding, a real device, 120 Hz frame budgets.
