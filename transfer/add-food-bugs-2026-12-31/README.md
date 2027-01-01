# Add Food bugs, 2026-12-31: review files

Temporary branch, never to be merged. Fix branch: `fix/add-food-scroll-and-flash`. Base: `f2e1a287` (1.6.1 build 82).

- `before-*` is the base, `after-*` is the final code. All recordings are the iPhone 17 simulator with fixture data.
- `p3-comparison.txt`: every value of the final performance series. `p3-frame-statistics.txt`: frame times and the timing of the first drag.
- `t8*.log`: build check, unit run that stopped on a compile error in one test, new UI checks. `t9*.log`: existing UI tests. `t12*.log`: full unit suite and new UI checks on the final code.
- `*-baseui.log`: two added guard tests on the base. They pass there too, so they do not demonstrate the bugs.
- In the logs the home folder is written as `~`. Nothing else was changed. Build logs are not included.
