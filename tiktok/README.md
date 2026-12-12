# TikTok posts, Dec 11-24

Each folder holds the files to upload, `caption.txt` (paste as is) and `sources.md` (every number with its official source). Carousels have each slide as PNG and JPEG; TikTok photo posts take the JPEGs. Contact sheets I checked are in `review/`. Times are CST.

| Slot | Folder | Format | Post |
| --- | --- | --- | --- |
| Fri Dec 11, 12:00 PM | `2026-12-11-1200` | P2 chain carousel | Order with me at Panera for 40g of protein (slideshow, Panera search, 8 slides) |
| Fri Dec 11, 6:30 PM | `2026-12-11-1830` | P1 label video | Nobody told me this about a tub of ice cream. Tub label, 2.5 servings, real label scan (14.9 s) |
| Sat Dec 12, 11:00 AM | `2026-12-12-1100` | T2 same calories | Same calories, way more food. Snack pairs (slideshow, popcorn search, 8 slides) |
| Sat Dec 12, 5:00 PM | `2026-12-12-1700` | T1 guess video | Which has more calories? Bagel or glazed donut (14.9 s) |
| Sun Dec 13, 9:00 AM | `2026-12-13-0900` | Store finds | The lazy way to hit your protein at Aldi (slideshow, yogurt label scan, 8 slides) |
| Sun Dec 13, 6:30 PM | `2026-12-13-1830` | APP outcome video | Want cookies and still lose weight? (14.9 s) |
| Mon Dec 14, 12:00 PM | `2026-12-14-1200` | P2 chain carousel | Order with me at Dunkin' for 30g of protein (slideshow, Dunkin' search, 8 slides) |
| Mon Dec 14, 6:30 PM | `2026-12-14-1830` | P1 label video | Guess how much pasta is a serving. Box label, 2 oz dry, real label scan (14.9 s) |
| Tue Dec 15, 12:00 PM | `2026-12-15-1200` | T2 costs more | Which holiday favorite costs you more calories? (slideshow, cranberry sauce label scan, 8 slides) |
| Tue Dec 15, 6:30 PM | `2026-12-15-1830` | T1 guess video | Which has more calories? Muffin or pizza slice (camera reads the muffin photo, 14.9 s) |
| Wed Dec 16, 12:00 PM | `2026-12-16-1200` | P2 chain carousel | Order with me at Popeyes for 47g of protein (slideshow, camera reads Popeyes fries photo, 8 slides) |
| Wed Dec 16, 6:30 PM | `2026-12-16-1830` | APP outcome video | Want fast food and still hit your protein? (14.9 s) |
| Thu Dec 17, 12:00 PM | `2026-12-17-1200` | Store finds | The lazy way to hit your protein at Costco (slideshow, Kirkland yogurt label scan, 8 slides) |
| Thu Dec 17, 6:30 PM | `2026-12-17-1830` | F8 meals for the week | 7 high protein meals from a single grocery run (slideshow, 7 recipe cards, Chicken rice bowl log on slide 3, 9 slides) |
| Fri Dec 18, 12:00 PM | `2026-12-18-1200` | P2 chain carousel | Order with me at Five Guys for 39g of protein (slideshow, Five Guys search, 8 slides) |
| Fri Dec 18, 6:30 PM | `2026-12-18-1830` | T1 guess video | Which has more calories? Almonds or a boiled egg (camera reads an almond bag barcode, 14.9 s) |
| Sat Dec 19, 11:00 AM | `2026-12-19-1100` | P2 chain carousel | How do you build a high-protein Chipotle bowl? (slideshow, Chipotle chicken entry, 8 slides) |
| Sat Dec 19, 5:00 PM | `2026-12-19-1700` | F1 same calories video | Counting calories? One slice of pizza or all of this? (camera reads 3 labels, 14.9 s) |
| Sun Dec 20, 9:00 AM | `2026-12-20-0900` | Store finds | If you're stuck at a gas station, grab this (slideshow, Greek yogurt label scan, 8 slides) |
| Sun Dec 20, 6:30 PM | `2026-12-20-1830` | Label myth video | Is cooking spray really zero calories? (camera reads an olive oil photo, 14.9 s) |
| Mon Dec 21, 12:00 PM | `2026-12-21-1200` | T2 costs more | Which holiday drink costs you more calories? Dunkin' edition (slideshow, camera reads Dunkin' hot chocolate photo, 8 slides) |
| Mon Dec 21, 6:30 PM | `2026-12-21-1830` | F4 store finds video | On a deficit this Christmas? 4 treats under 150 calories (camera reads 4 labels, 14.9 s) |
| Tue Dec 22, 12:00 PM | `2026-12-22-1200` | T2 same calories | Same calories. Which keeps you fuller? (slideshow, Greek yogurt label scan, 8 slides) |
| Tue Dec 22, 6:30 PM | `2026-12-22-1830` | Guess video | Which has more protein? Chipotle chicken or steak (14.9 s) |
| Wed Dec 23, 12:00 PM | `2026-12-23-1200` | P2 chain carousel | Order with me at Domino's for 24g of protein (slideshow, Domino's search, 8 slides) |
| Wed Dec 23, 6:30 PM | `2026-12-23-1830` | F2 more than these video | Counting calories? Is one slice of pumpkin pie more than these? (camera reads 5 labels, 14.9 s) |
| Thu Dec 24, 12:00 PM | `2026-12-24-1200` | F1 same calories carousel | Counting calories at Christmas? Same calories, way more food. (slideshow, pumpkin pie label scan, 7 slides) |
| Thu Dec 24, 6:30 PM | `2026-12-24-1830` | Guess video | Which has more protein? Turkey or stuffing (14.9 s) |

Changes from the research calendar, to avoid repeating Dec 3-10 chains and foods: Panera replaces Chick-fil-A, Aldi replaces Walmart, Dunkin' and Popeyes replace McDonald's and Taco Bell. Gas station snacks moved to Dec 20 morning and Costco to Dec 17. Planned label videos for share-size candy, cereal and Kirkland yogurt were dropped: the app's label scan read 0 calories on those Open Food Facts photos, or the photos disagreed on servings, so they could not show a real, correct scan. The Dec 11 video was re-rendered on Dec 14 to add the Open Food Facts photo credit under its product and label photos. The Dec 24 video was re-cut so its app clip ends on Today at 1393.4 before the recording leaves the app; the phone never shows the Home Screen.

Source code: branch `media/tiktok-dec3-10`, `tools/media/trailer` (`bun run render:carousels`, `bun run render:tiktok-videos`).
