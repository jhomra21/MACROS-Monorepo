# Serving-size calculator browser evidence

Captured on macOS from the built site served by `bun run dev:worker`.

| Image | View |
| --- | --- |
| `tool-390-light.png` | Tool, 390 px wide, light appearance |
| `tool-1440-dark.png` | Tool, 1440 px wide, dark appearance |
| `post-top-390.png` | Serving-size post and embedded compact calculator at 390 px |
| `no-js-390.png` | Tool's initial server-rendered answer with Chromium JavaScript disabled |

Browser checks on `/tools/serving-size-calculator/` covered:

- `300.5` calories per serving produced `901.5` whole-package calories.
- `1.5` servings eaten produced `450.75` calories and `10.5 g` protein.
- Changing container servings updates the default whole-package portion until the user edits servings eaten.
- Decimal macro values, empty required values, zero calories, negative values, and values above the limit.
- At 320 px, the document remained 320 px wide with no horizontal overflow.
- Axe reported 0 violations on the calculator page.
- With JavaScript disabled, the HTML still displayed `3 × 300 = 900 calories` and `3 servings × 7 g protein = 21 g`.

Raw captures and command output remain in ignored `build/evidence/2026-12-02-serving-calculator/`.
