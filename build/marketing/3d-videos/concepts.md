# MACROS 3D short-form videos

## Round 6 (current): 15-second lesson videos

Supersedes every round below. Rule for every video: at most 15 s. Seconds 0-1 a hook headline naming a problem. The middle is one lesson shown with 3D food in a dark studio (one object lit at a time, labels beside it). Only the last 2.5-3.5 s is the MACROS end card with a short call to action. No app UI and no phone before the end card; video 3 alone shows the bezel, inside its end card. Headlines are on screen at least 1.8 s, at most 8 words per card; text stays in x 140-930, y 200-1480.

| Video | Composition | Length | Hook (0.0-2.3 s) | Lesson | End card (starts) | CTA |
| --- | --- | --- | --- | --- | --- | --- |
| 1 Same 200 calories | `Marketing3D1` | 14.5 s (435 frames) | "200 calories. Not the same." | three foods (strawberries, rice, peanut butter) drawn in proportion to their volume, 200 kcal each, labelled 2.7 / 5.0 / 7.3 s; line at 10.1 s "Same calories. Very different amounts." | 12.0 s | "Know what you eat." |
| 2 Starbucks breakfast | `Marketing3D2` | 14.5 s (435 frames) | "The best Starbucks breakfast for protein" | five menu items drop in worst to best at 2.5 / 4.0 / 5.5 / 7.0 / 8.5 s with a g protein per 100 kcal counter; winner glows 9.5 s; line at 9.8 s "Egg bites: most protein per calorie." | 12.0 s | "Track your order in MACROS." |
| 3 Protein bar rule | `Marketing3D3` | 14.9 s (447 frames) | "Is your protein bar actually high protein?" | a generic protein bar (plain wrapper) splits into protein / carbs / fat slabs sized by kcal (2.7 s), 20 g per 200 kcal = 10.0 g per 100 kcal (7.0 s), 10 g per 100 kcal gauge, bar meets it (9.0 s) | 11.0 s, real scan clip in the bezel from 11.4 s | "Scan it in MACROS." |

Round 6b: scenes scaled to fill y 260-1450, no floor rings or halos (highlight by lift, scale, label border and colour), counters never show intermediate values (values pop in whole), video 3 end card starts at 11.4 s with a 960 px bezel and the clip already on the live camera view. Avocado was dropped from video 1.

Starbucks names are text only: no logos, no cup, no store artwork. All food models are generic and procedural.

### Numbers and sources

Everything is in `tools/media/trailer/src/lesson-data.ts`, which carries the same source comment. Nothing is estimated.

**Video 1: USDA FoodData Central** (SR Legacy, per 100 g, read from the FDC API on 2026-11-25). Grams = 200 / kcal per 100 g x 100; protein = protein per 100 g x grams / 100.

| Food | FDC | kcal / 100 g | protein / 100 g | Shown for 200 kcal |
| --- | --- | --- | --- | --- |
| Strawberries, raw | [167762](https://fdc.nal.usda.gov/food-details/167762/nutrients) | 32 | 0.67 g | 625 g, 4.2 g protein |
| Rice, white, long-grain, regular, enriched, cooked | [168878](https://fdc.nal.usda.gov/food-details/168878/nutrients) | 130 | 2.69 g | 154 g, 4.1 g protein |
| Peanut butter, smooth style, without salt | [172470](https://fdc.nal.usda.gov/food-details/172470/nutrients) | 598 | 22.2 g | 33 g (33.4 g exact, 197 kcal as shown), 7.4 g protein |

**Video 2: starbucks.com** product nutrition pages (US menu, fetched 2026-11-25), URL pattern `https://www.starbucks.com/menu/product/<id>/single/nutrition`. Protein per 100 kcal = protein / kcal x 100, shown to one decimal.

| Item (official name) | Product id | kcal | protein | g protein / 100 kcal |
| --- | --- | --- | --- | --- |
| Butter Croissant | [1033](https://www.starbucks.com/menu/product/1033/single/nutrition) | 250 | 5 g | 2.0 |
| Sausage, Cheddar & Egg Sandwich | [367](https://www.starbucks.com/menu/product/367/single/nutrition) | 480 | 18 g | 3.8 (3.75) |
| Bacon, Gouda & Egg Sandwich | [369](https://www.starbucks.com/menu/product/369/single/nutrition) | 360 | 18 g | 5.0 |
| Spinach, Feta & Egg White Wrap | [371](https://www.starbucks.com/menu/product/371/single/nutrition) | 290 | 20 g | 6.9 (6.90) |
| Egg White & Roasted Red Pepper Egg Bites | [2122117](https://www.starbucks.com/menu/product/2122117/single/nutrition) | 170 | 12 g | 7.1 (7.06) |

"Most protein per calorie" was checked against the 23 food items on `https://www.starbucks.com/menu/food/breakfast` (sandwiches, wraps, egg bites, bakes, oatmeal, overnight oats, bagels, croissant, pull-apart, spreads, Ellenos yogurts). The runner-up is the Turkey Bacon, Cheddar & Egg White Sandwich (260 kcal, 17 g: 6.5). Menus change by region and over time; the numbers are the US menu on the fetch date.

**Video 3: generic protein bar** (3D wrapper has no name) with the values logged in the scan recording: 200 kcal, 20 g protein, 20 g carbs, 7 g fat. Calories by source use the Atwater factors 4 / 4 / 9 kcal per gram: protein 80, carbs 80, fat 63 kcal. These add to 223 because label values are rounded; the video says so. Protein density: 20 g / 200 kcal = 10.0 g per 100 kcal, which meets the rule of thumb. "10 g protein per 100 kcal or more = high protein" is a rule of thumb from the brief, labelled "Rule of thumb, not a label claim" on screen. It is not a regulatory definition and has no USDA or FDA source. No headline, card or caption names the brand shown in the clip.

**Ending clip (video 3):** the owner's real scan recording, `scan-ui/owner-bar-scan.mp4` on `origin/transfer/scan-ui-2026-11-25` (4.0 s, 496 x 1078, a protein bar logged at 200 kcal, P 20 / C 20 / F 7). It plays from 0.0 s to 3.5 s inside Apple's unmodified bezel, never cropped (it has no "Scan it." label), and is copied to the git-ignored `public/screens/scan/`.

---
# Earlier rounds (superseded): round 2 beat sheets

Round 2 replaces the single static headline with 5 headline beats per video. Headlines are Inter bold at 112 px, centred in x 90-910 and y 170-470, at most six words, and change at each beat. The phone uses sharp app screenshots (no blur), a rounded titanium frame, glass reflection and a Dynamic Island. The rings are three concentric thick tori on light tracks with round caps (protein #007AFF, carbs #FF9F0A, fat #EF4F87), sitting on a white icon-style tile. The backdrop is a curved orange studio cove with soft contact shadows and a faint floor reflection. Camera moves are keyframed through a smooth spline (no snaps). All videos: 15 s story + 2.5 s end card crossfaded in over the last 0.5 s of the story (17.5 s total).

## Round 4 changes (supersede the tables below where they differ)

- **One set of rings in video 1.** The external ring tile is gone. The phone's Today screen is a live canvas texture: the screenshot with the ring block and the four numbers (kcal and the three macro grams) redrawn on top (`src/three-screen.tsx`). Each food lands on the head of its own ring; the arc fills on landing. Videos 2 and 3 have no ring tile either: the phone stands in the scene from the start and the foods fly into its own rings (video 3's phone steps forward for the end beat). No video ever shows two ring sets.
- **Screen:** unlit MeshBasicMaterial, no tone mapping, SRGB, max anisotropy, trilinear mipmaps, glass highlight cut to a faint left-edge strip.
- **Foods:** procedural noise displacement and bump, grill-marked chicken, clumped rice grains, branching broccoli with dark tips, avocado half with flesh gradient and glossy pit, fried egg.
- **Pacing:** one food per second, flights 1.1-1.2 s, headlines hold at least 1.5 s. Video 1 = 17.5 s story (20 s total): 0.5-3.5 Where does lunch go?, 3.5-6 Search it. Log it. (Add Food screen), 6-9 Three rings fill. (chicken 6.5, rice 7.5, avocado 8.5, egg 9.5, broccoli 10.5), 9-12 Bite by bite., 12-14.5 Your whole day., 14.5-16.9 One glance. Video 2 = 19 s story (21.5 s total), video 3 = 18 s story (20.5 s total).
- Video 2's phone shows the Today dashboard throughout (diary at the end); 

## Video 1: Food catch (food-catch)

| Beat | Seconds | Headline | Camera | Action |
| --- | --- | --- | --- | --- |
| 1 hook | 0-3 | Where does lunch go? | Low wide, slow push forward | The dark phone flies in rotating 1.5 turns and settles with a spring. Screen wakes to the Today screen. |
| 2 | 3-6.5 | Search it. Log it. | Orbit left 20 degrees | Chicken, rice, broccoli and avocado drop one by one above the phone, then dip into the screen with a flash. Screen cross-fades to Add Food. |
| 3 | 6.5-9.5 | Three rings fill. | Orbit right, rise | The icon tile with the three rings rises out of the phone and the rings fill empty to full in sequence. |
| 4 | 9.5-12.5 | Your whole day. | Push-in on the rings | Slow rotation of the rings tile, protein then carbs then fat pulse. |
| 5 | 12.5-15 | One glance. | Pull back and up | Phone and rings sit side by side, camera drifts back and fades into the end card. |

## Video 2: A day in three meals (day-in-three-meals) — round 3, replaces "Label flip"

The label flip was deleted (the label read as pixelated and blurry). Story: **beginning** (empty rings), **turn** (one ring is short), **payoff** (every ring closes). The phone stands next to the rings tile; a small plate slides in per meal, each food lights up in its macro colour and flies into its ring. No numbers on screen except what the app screenshot itself shows; no health claims.

| Beat | Seconds | Headline | Action |
| --- | --- | --- | --- |
| 1 beginning | 0.2-2.5 | Morning. Rings empty. | Phone and the rings tile fly in. Rings are empty tracks. |
| 2 | 2.5-4.5 | Breakfast. | Plate with egg and avocado. Egg (blue halo) flies into the protein ring at 3.5, avocado (pink halo) into the fat ring at 4.0. Rings fill a little. |
| 3 | 4.5-7.0 | Lunch. | Chicken, rice, broccoli, avocado fly out on 0.5 s beats (5.5, 6.0, 6.5, 7.0). Carbs and fat get close to full. |
| 4 turn | 7.0-9.2 | Evening. One ring short. | Plate gone, camera pushes toward the tile. Carbs and fat are nearly closed; the blue protein ring is clearly behind and pings twice. |
| 5 | 9.2-12.4 | Dinner. | New plate: broccoli (10.5) closes carbs, avocado (11.0) closes fat, chicken (11.5) flies last into the protein ring. |
| 6 payoff | 12.4-14.6 | Closed. Every ring. | The last ring closes at about 13.4 with a pulse and a burst of dots in the ring colours; the phone screen switches to the diary. Pull back into the end card. |

Ring totals per ring add to exactly 1 (protein 0.15 + 0.25 + 0.6, carbs 0.5 + 0.3 + 0.2, fat 0.4 + 0.45 + 0.15).

## Video 3: Scan it (scan-bar) — round 4, replaces "Plate to rings"

Over-the-shoulder shot. A bland matte-gray procedural person (shoulder, sleeved upper arm, bare forearm, a hand gripping the phone; no face) holds the same 3D phone. A procedural protein bar with an invented brand, **PEAK BAR** (flat navy wrapper, sun-yellow band, crimped foil ends, white barcode label on the top face), lies on the floor in front. The phone is built from the app's look: the real scan recording (`scan.mp4`) is not on this machine and the 720p demo cannot be cropped cleanly, so the viewfinder and result sheet are drawn live on a canvas texture (`src/three-scan-screen.tsx`) and the Today screen underneath uses the live ring overlay. Only one ring set ever shows. 17 s story + 2.5 s end card = 19.5 s.

| Beat | Seconds | Headline | Action |
| --- | --- | --- | --- |
| 1 hook | 0.5-3.5 | Scan it. | Bar pops in; the phone rises into the hand and shows Today. |
| 2 | 3.5-6.5 | Aim at the barcode. | Phone lifts toward the bar; the screen fades to a camera viewfinder; a reticle roams and a scan line sweeps. |
| 3 | 6.5-9.5 | Beep. Got it. | Reticle snaps onto the barcode and turns green at 7.0 with a ring pulse and short flash; the result sheet rises at 7.6: PEAK BAR, 1 bar, **20 g protein** as the only large number (carbs, fat and kcal small and dim); Log is tapped at 9.4 and reads Logged. |
| 4 | 9.5-13.0 | Rings move. | Sheet fades to Today; the phone comes to face the camera, camera pushes in; the phone's rings fill. |
| 5 payoff | 13.0-16.4 | Logged. | Hold on the filled rings; fades into the end card. |

## Timing and sound (TikTok research, 2026-11-25)

All beat cuts and key actions sit on a 0.5 s grid (120 BPM), so a typical upbeat track lines up. No music is embedded; the owner adds it in the TikTok app. Suggested Commercial Music Library "TikTok Viral" tracks: Video 1 "Ok I Like It" (Milky Chance); Video 2 "How You Like Me Now" (The Heavy) for the whip-in and peel; Video 3 "Sunset Lover" (Petit Biscuit) or "Drift" (Bonobo) for the calmer colour split. "Dance Monkey" and "FREAKED OUT" (0:14) also fit a 15 s cut. Hook framing follows the account's best performers (comparison and reveal): Video 2 asks "Is this the whole bag?" and Video 3 asks "Which part is protein?", each revealing one thing at a time with no arithmetic. Hashtag ideas from the same research: #healthyroutine, #healthhacks, #summerbodyloading.

## Shared rules

- No arithmetic, operators or per-kg language. At most one plain number is a focus at a time: the label row or the app screen.
- Key content stays in the upper two thirds, out of the right 15% and bottom 20%.
- Only procedural geometry and the repo's own screenshots and label image. No audio apart from the silent track.
- Contrast: near-black #0A0A0C on orange fields (`bun run contrast`).

---

# Round 1 (superseded)

# MACROS 3D short-form video concepts

All three are vertical 9:16, 30 fps, 1080 × 1920 drafts. The stories are designed for 15–17.5 seconds before a 2.5-second MACROS end card, for total runtimes of 17.5–20 seconds. Use large 2D type in the upper portion of the frame; keep the lower CTA and right-side action column clear. There is no on-screen arithmetic. If a label or app screen shows a number, show only one at a time and only as a direct read from that source. The app does the math.

The phone is procedural geometry, not a downloaded model. Its screen uses a blurred crop of the existing MACROS demo recording, composited with the 3D scene. The app remains recognizable, but the demo's multiple nutrition values are not legible. Lighting, shadows, perspective, and camera movement make the product shot dimensional while the headline remains a crisp 2D overlay.

## 1. The phone catches the falling foods

**Runtime:** 20 s total: 17.5 s story + 2.5 s end card.

**Hook (first 0.7 s):** A phone swings into frame in close-up as a bright orange background snaps into view. Overlay: **“Your day, in one glance.”**

The phone rotates through a controlled shallow orbit. Three sculpted macro-color rings turn into place behind it. Simple food forms drop in one by one, hit soft invisible surfaces, and settle beside the phone. The screen cycles through blurred footage from the real app demo recording. The phone returns toward its opening angle for a loop-friendly pause before the brand close.

**Edit beats:** 0–1 s hook; 1–5 s first drop and the app demo texture; 5–9 s two more satisfying drops as the rings settle; 9–13 s phone orbit over the blurred diary recording; 13–17.5 s return toward the opening pose and hold; 17.5–20 s MACROS end card.

**Finding used:** The November 16 slideshow audit found strong store-finds formats repeatedly lead with real food/product held in hand and large, minimal overlays; it also cautions against making app demos the whole post. This concept borrows the tangible product-in-hand hook and motion, then lets real app footage show the useful workflow. The November 6 research recommends hooks in the first second and product proof at the useful moment. Three distinct food impacts provide pattern interrupts and satisfying motion. Returning toward the opening camera pose supports loopability.

**Captions and safety:** Upper safe zone, one short headline, no text in the right-side button column or bottom controls area. The phone and all food remain in the central 70% of width. Do not show targets, changing totals, or implied recommended quantities.

## 2. The label flips into the phone

**Runtime:** 17.5 s total: 15 s story + 2.5 s end card.

**Hook (first 0.7 s):** A large, generic, unbranded nutrition-label card whips edge-on toward camera, then stops just short. Overlay: **“Read the serving first.”**

The card has generic headings and blank rules, with no nutrition values. A warm orange rim light catches it as it flips. The phone screen uses a blurred crop from the real MACROS demo recording, so none of its multiple values is legible. The card and phone rotate in turn as the demo footage changes beneath it. The label card then aligns with the phone's screen plane for a clean match-cut before the end card.

**Edit beats:** 0–1 s hook; 1–4 s card flips to reveal blank label rules; 4–8 s phone rotates into view with the blurred app demo; 8–12 s phone and label card turn in alternating directions; 12–15 s card/phone alignment as a match-cut; 15–17.5 s MACROS end card.

**Finding used:** The November 6 audit recommends package/label as the subject and a concrete, fixable mistake rather than abstract pain. FDA-backed label guidance in the research says serving size is a reference amount, not a recommended meal amount. The November 16 TikTok format study observed product held to camera and minimal text with big readable focal points. A fast edge-on whip, two flips, and the screen transformation serve as pattern interrupts and satisfying object motion; matching the card plane to the phone screen gives a loopable visual seam.

**Captions and safety:** Keep the headline upper-center, separate from the label plane. The demo footage is blurred so no number is legible. The 3D label carries headings and blank rules only, not nutrition math.

## 3. The plate becomes three rings

**Runtime:** 20 s total: 17.5 s story + 2.5 s end card.

**Hook (first 0.6 s):** A real-looking stylized plate drops onto a glossy orange tabletop with a soft bounce. Overlay: **“One plate. Your food log.”**

Abstract food pieces lift from the plate and separate into three streams of rounded blocks colored protein blue, carbs orange, and fat pink. The blocks travel toward three 3D ring-shaped arcs beside a procedural phone. A shallow camera orbit reveals the depth and shadows. The phone shows a blurred crop of the real app demo; the food blocks settle beside the colored arcs without implying a portion or goal. In the closing beat, the pieces travel back toward the plate as it fades down, leaving a clean transition to the brand close.

**Edit beats:** 0–1 s plate drop; 1–4 s pieces appear on the plate; 4–8.5 s three color-coded streams launch toward the ring arcs; 8.5–12 s camera orbit reveals the phone and blurred app demo; 12–15 s color arcs settle; 15–17.5 s blocks return toward the plate and the plate fades; 17.5–20 s MACROS end card.

**Finding used:** The November 16 study found practical, food-centered formats outperforming standalone app-demo slides in its sample, with minimal text and a real food focal point; this concept begins with food and shows product proof only once it clarifies the action. The November 6 analysis calls for a concrete, useful action and visual hook. The plate drop, separated streams, three distinct ring assemblies, and reverse-collapse provide pattern interrupts, satisfying motion, and a matched loop.

**Captions and safety:** Labels are words only: “Protein”, “Carbs”, “Fat”, each in the established brand colors. Keep all text in the upper 2/3, left of the right-side UI column; leave the lower CTA area free. No quantities, targets, equations, calorie values, or health promises appear.

## Shared production rules

- Use `COLORS.protein`, `COLORS.carbs`, and `COLORS.fat`, with the established orange background family.
- Set text in 2D overlays with high contrast against a solid or lightly shaded backing; check at full-size phone dimensions and at 4.5:1 contrast for normal text.
- Keep story text within x=120–860 and y=170–1180; leave the right-side button column, bottom caption region, and the final end-card composition clear.
- The app handles nutrition calculations. No operators, equations, per-kilogram language, or invented values. The demo recording is blurred so its multiple source values are not legible.
- Use only the existing end card at the end, shortened to 2.5 seconds for these drafts. No music or other audio is required.
- The findings are format observations and hypotheses, not promises of views or conversion. The research itself reports small and biased samples.
