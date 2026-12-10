# Glass ring centerline seam (build 60 vs fix)

Cause: `glassEffect` on the stroked band outline (`ArcBand`) shades inward from both edges, and the two shadings meet at the band's centerline, giving a two-tone line with a soft step. Fix: glass on the filled disc, cut to the band by a mask. Tints unchanged.

Captures: iPhone 17e simulator, 1170 x 2532, fixture Today (1310 of 2200 kcal) and `MACROS_FIXTURE_OVER_GOAL=1` (2510), dark and light, build 60 (origin/main b89537f9) vs fix (6622f337).

`seam-profile.py` samples luminance along radial lines (3 track rays and 3 filled rays per band, bilinear, 1 px steps) and reports the largest adjacent-pixel jump inside the band, excluding the outer 2 px edges, and the same inside the middle 40-60% of the band where the seam sits.

| Capture | Build 60 centre-zone max jump | Fixed centre-zone max jump | Build 60 whole-band max | Fixed whole-band max |
| --- | --- | --- | --- | --- |
| Today, dark | 6.1 | 0.8 | 14.9 | 13.0 |
| Today, light | 2.8 | 0.7 | 9.0 | 9.5 |
| Over 100%, dark | 8.7 | 0.9 | 15.4 | 17.2 |
| Over 100%, light | 3.5 | 0.6 | 9.4 | 10.1 |

Whole-band maxima sit at 0.93-0.95 of the band (the inner-edge rim, 2-4 px from the edge) and are unchanged by the fix. The seam is a soft step (for example fat track, dark: 81 78 72 across 2 px at the centerline in build 60; 68 to 86 smoothly in the fix), so the centre-zone figure is the one that shows it.

Files: `glass-rings-seam-sheet.png` (Build 60 | Fixed, Today and over-100%, dark and light), `glass-rings-seam-zoom.png` (6x dark crop, build 60 top, fixed bottom).
