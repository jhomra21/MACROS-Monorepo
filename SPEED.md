# "Reading photo" speed check (2026-12-29)

Base `c323acc8` (current main, branch point) vs `819d95b3`. Simulator, optimised Debug build, one quiet run per side, 5 samples each. Median [min-max].

| | base | new |
|---|---|---|
| Photo result to card (s) | 0.965 [0.926-1.340] | 0.972 [0.930-0.981] |
| Card to editor (s) | 0.978 [0.946-0.987] | 0.970 [0.941-0.985] |
| Log to camera closed (s) | 1.849 [1.814-1.918] | 1.850 [1.791-2.088] |
| Memory after launch (kB) | 44,370.5 [44,370.5-44,452.4] | 43,829.8 [43,829.8-43,879.0] |
| App size on disk (KB) | 54,136 | 54,208 (+72) |
| Executable (bytes) | 49,525,808 | 49,597,024 (+71,216) |

Nothing is worse beyond the Dec 28 spread (0.029 s for photo to card, about 590 kB for memory), so no extra rounds. The one slow Log sample (2.088 s) did not move the median.
An earlier round on `ba8fe6b3` (before the card width fix): photo to card 0.975 vs 0.990 s, memory 44,583.5 vs 44,599.9 kB.
Not measured: a real device.

## Combined code with the 1.6 What's New card (`c6d2139f` vs `c323acc8`)

One quiet run per side, 5 samples each. Median [min-max].

| | base | new |
|---|---|---|
| Photo result to card (s) | 0.981 [0.944-1.284] | 0.970 [0.940-1.000] |
| Card to editor (s) | 0.968 [0.938-0.989] | 0.972 [0.939-1.004] |
| Log to camera closed (s) | 1.868 [1.784-1.951] | 1.874 [1.802-2.037] |
| Memory after launch (kB) | 44,272.2 [44,272.2-44,321.4] | 44,124.8 [44,124.8-44,124.8] |
| App size on disk (KB) | 54,136 | 54,224 (+88) |
| Executable (bytes) | 49,525,808 | 49,613,424 (+87,616) |
