# Meals 1.6 final speed check

Base: `33a7aab6`. New: `24ea0afd` (the final code commit: permission sheet, camera order fix, 1.6 build 80). Same Mac, same simulator (iPhone 17e), optimised Debug build (`-O`, whole module), one round per side on a quiet Mac (base, then new), measured 2026-12-29. Each value is the median of 5 samples in the round, with the lowest and highest sample.
Times are observed by UI tests and include test overhead, so compare the sides and don't read them as real-device latency. "Dec 28 spread" is the larger min-max range of round medians in the Dec 28 tables; a number counted as worse only if it was slower or larger by more than that.

| measurement | unit | base | new | diff | Dec 28 spread | worse |
|---|---|---|---|---|---|---|
| Cold launch, first frame | s | 2.853 [2.802-2.925] | 2.852 [2.818-2.881] | -0.001 | 0.028 | no |
| Launch to filled Today | s | 8.105 [7.976-8.222] | 8.106 [8.021-8.231] | +0.001 | 0.085 | no |
| Photo result to card | s | 0.972 [0.963-1.299] | 0.970 [0.945-0.987] | -0.002 | 0.029 | no |
| Card to editor | s | 0.971 [0.965-0.995] | 0.973 [0.946-1.004] | +0.002 | 0.012 | no |
| Log Meal to camera closed | s | 1.874 [1.818-1.925] | 1.860 [1.781-2.060] | -0.014 | 0.102 | no |
| Memory after launch | MB | 43.68 | 43.58 | -0.10 | 0.59 | no |

No number needed 3 rounds. Meals tab memory and search were not measured again (accepted for 1.6).

## Built .app size

| | base | new | diff |
|---|---|---|---|
| on disk, KB | 53,936 | 54,184 | +248 (+0.46%) |
| bytes in files | 55,182,577 | 55,437,399 | +254,822 |
| executable bytes | 49,323,776 | 49,573,344 | +249,568 |

Size is from the optimised Debug simulator build, not an App Store build. The growth is the permission sheet, the Settings switch and the camera change.

## Not measured

Hitch and frame times, onboarding, a real device, a Release build.
