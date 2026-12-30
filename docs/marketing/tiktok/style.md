# Carousel style (owner, 2026-12-14)

This page overrides any older rule in README.md, playbook.md, formats.md or hooks.md that conflicts with it. The hook rules in hooks.md (2-second test, M1 to M5, app on slide 3) still apply in full.

## Why

All 43 posts from Nov 13 to Dec 14 stalled at 47 to 589 views with 0 or 1 saves. The topics were proven but the look was not: text-only covers, small product cards, thin one-item slides, and a question as the ask. The winners we copy (160K to 1.6M views, accounts of 1.3K to 15K followers) all share the rules below. Review: `build/evidence/2026-12-14-tiktok-review/report.md`. Reference set: `build/evidence/2026-12-14-tiktok-rebuild/` (posts A to N).

## Owner rules that always apply

These came from the owner at different times. Never drop one when this page is rewritten.

- **Brand logos (Dec 6, restated Dec 15):** wherever a slide names a store, restaurant chain or packaged-food brand (cover, problem slide, item cards, swap labels, recap rows), show that brand's logo with it. If the logo is the brand name written out (a wordmark such as SUBWAY or Popeyes), show only the logo in place of the word. If it is a symbol (Target bullseye, Starbucks siren, McDonald's arches), put it right next to the name at text height. Current official logo, unmodified, from the brand's own site or its Wikimedia Commons file, recorded in sources.md under "Logos". Generic foods get no logo.
- **MACROS row on slide 3 and the last slide (Dec 30):** every slideshow shows the same row at the bottom of both slides: the MACROS app icon, "MACROS" over "Track your macros free", and Apple's unmodified "Download on the App Store" badge on the right. It is 801 x 78 px at x 120 and ends at y 1460 or higher up. Artwork: `icon-ios.png` and `web/public/download-on-the-app-store.svg`. Make room by tightening empty gaps or making the phone smaller, never by shrinking text.
- **App on slide 3** and every cover passes the 2-second test in [hooks.md](hooks.md).
- Real photos, never 3D renders. No Free, Pro, price or upsell UI. No em dashes. No competitor app names.
- **Bio link (Dec 30):** the bio always shows plain `macrosios.com`. Never suggest `/tt` or any other path there. The website recognizes visits opened inside TikTok by the browser; visits typed into Safari cannot be told apart.
- **We made the app (Dec 21):** never write discovery lines such as "I found an app" or "I just found this", on any slide, caption or video, and no customer-voice app lines such as "Now I scan the label". Say "Here's an app that can do X for you".

## Formats in use

Photo carousels only, in five structures:

| Structure | formats.md ID | Model posts |
| --- | --- | --- |
| Fast-food order cheat sheet: one chain per slide, 2 to 3 exact orders | F5 | @themenuscore, @carly.turpen, @jakes.healthyeats |
| Swaps: usual order to better order at the same place, 2 to 3 per slide | F3 | @crystal_d |
| Store finds: one product per slide, large | F4 | @cole.weisz, @marc.trsi |
| Snacks under X calories: one product per slide | F4 | @whyluciex |
| Meal prep for the week: grocery-run cover, one recipe card per meal (dish, kcal and protein, ingredients with grams), 5 to 8 meals (owner, 2026-12-17) | F8 | @jalalsamfit, @success.mealprep |

Paused until a carousel version of them beats the account median: guess videos (F2), serving-size explainers (F7), single-food reveals, and all 14 s cut-out videos. "Same calories" pairs (F1) and hidden calories (F6) may run as carousels in the layouts above.

## Every post

1. **Cover:** a real photo filling the frame (food spread, the brand's own product shot, or the store) with a headline of 10 words or less that passes the 2-second test in [hooks.md](hooks.md) (audience + tension + specific promise, one mechanism M1 to M5) and names a number or limit. Never text on a flat background. No other brand visible.
2. **Items:** photos fill most of the slide. Every item shows calories and protein, large and in the same format (`460 cal | 38 g protein`). The photo must match the text (2 tacos means 2 tacos; per-unit numbers need a single-unit photo).
3. **Density:** slides worth saving. Cheat sheets carry 2 to 3 orders or swaps per slide. Swaps must be like for like, and any "save up to N" on the cover comes from a fair swap.
4. **Slide order (owner, 2026-12-14 evening):** cover, problem, app, value slides, recap. This follows the bookmarked @julscales slideshow rules (people drop off after slide 3, so the app goes there) and the 1,633-video app study (bring the app in as the fix someone showed you, ask only at the end). The owner chose on 2026-12-30 to show the name and badge on slide 3 too.
   - **Slide 2, problem:** a real photo and one line of 10 words or less with a true number from the post's own items (for example "A Pop-Tart breakfast is 370 calories and 4 g protein"). It must state a problem (the usual heavy order, a hidden cost), never just list a good plate's numbers.
   - **Slide 3, app:** one real MACROS screenshot in Apple's unmodified bezel and a line of 10 words or less in the form "Here's an app that [does X] for you" ("Here's an app that reads your plate from a photo"). Under the phone, the MACROS row (see the owner rules above). No app name in the headline.
   - **Last slide, recap:** every item with its numbers on one slide, then "Save this for your next <trip/order>." and, under it, the MACROS row (see the owner rules above). Never "Made with MACROS": we did not make the food. No other sell. Compare profile views and downloads on 2027-01-11 and drop the row from both slides if neither improved.
   - **App feature:** rotate features and match the post: Meal Photo for restaurant posts, barcode or label scan for store finds and snacks, Today rings for swaps, Log Again for breakfast and habit posts, widgets for staying on track, Insights or History for weekly posts, goal setup once in a while. Never the same feature on back-to-back posts. Never manual search. A Meal Photo or scan slide is captured for its own post: the camera reads one of that post's items (the chain's own image or the product's label) and the result shows that item with the post's number. Never reuse one capture across posts. Real captures live in `origin/transfer/delight-1.4-shots:captures/`.
5. **Caption:** line 1 is the search title, then 1 to 2 plain sentences, 4 to 5 hashtags including #MACROSapp, and the last line "Save this for your next <trip/order>." No question as the ask, no cute subtitles, no em dashes.
6. **Sources:** every number from the chain's nutrition page or PDF or the product's Nutrition Facts (retailer page), recorded in sources.md with its basis. Images: the brand's or retailer's own pages first, then delivery apps, Google Images or other image sites (owner-approved 2026-12-14, repeated 2026-12-28). Use the in-app browser to search for food photos, open the source page and download from there; record the image URL and source page in sources.md. Never another TikTok creator's photos.
7. 1080 x 1920 PNG. Content inside x 120 to 929 and y 220 to 1460, vertically centered; TikTok's like rail covers x 930 and right from y 900, and the caption covers y 1480 and down.
8. **Value slide design (owner, 2026-12-15):** use the shared template (`build/evidence/2026-12-15-tiktok-v5/tpl5.py`, with `build5.py`) and run `verify5.py`, which must print ALL PASS before scheduling. Product images are trimmed to their visible content so each fills its tile; counts ("2 tacos") draw overlapping copies; recaps never shrink text (names 38 px, calories 40, protein 32) and split into (1/2), (2/2) when long. Every product sits in an identical rounded tile (#F5F5F7, equal padding). One number style everywhere: calories #D6450A, protein #1971C2, same sizes on every slide and the recap. White background on all value slides. Names on one line where possible, two at most, with equal space reserved so rows align; logos at one consistent height. Swaps: one per row (usual, arrow, swap), at most two per slide, one chip per swap in the form "-130 cal, +8 g protein" (green when calories drop or stay, grey when they rise). Never leave half the slide empty or let products run under the rail.

## Cadence

Three carousels a day at 08:00, 12:00 and 18:30 CT. No videos until a carousel post clears 1,000 views at 72 h.

**Meal prep (owner, 2026-12-17):** meal prep slideshows get high views and keep showing up in the owner's feed, so F8 runs at least 3 times a week, always including Sunday 08:00 (prep day). Rotate the store (Aldi, Walmart, Costco, Trader Joe's, Target) and the angle (high protein, under 500 calories, budget per meal, 5 ingredients). The app slide (slide 3) shows a saved meal: the meal built in MACROS from its ingredients, or that meal logged in one tap on Today, captured for this post's own meal. Every other style rule applies.

## Trend watch (owner, 2026-12-17)

Catch viral formats early instead of only copying ones that already peaked.

- **Every daily run:** in the scorer output, compare each structure's median views over the last 7 days with its last 30 days, and the account's 7-day median with its 30-day median. A structure whose 7-day median is 1.5x its 30-day median, or a single post at 2x the 7-day account median within 48 h, is rising: schedule more of it in the next open slots. A structure below 0.5x of its 30-day median for two weeks is falling: cut its share.
- **Weekly (Monday run):** TikTok search in the T3 preview browser for the niche terms (meal prep, high protein, calorie deficit, fast food order, grocery haul, what I eat in a day, plus the competitors.md searches). Look for carousels posted in the last 7 to 14 days from accounts under 50K followers that already have far more likes than the account usually gets (10x the account's typical post, or 20K+ likes). Record each in competitors.md under a dated "Rising" list with link, date, likes, saves and structure. A structure seen rising from 2 or more unrelated accounts gets a trial post within 3 days, even before it reaches the 100K bar for formats.md.
- **Monthly (first run of the month):** a month-over-month table in log.md: posts, median views, best post, and each structure's share and median, so slow shifts are visible. Retire or promote structures from it.
