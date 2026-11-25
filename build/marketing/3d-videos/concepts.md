# MACROS 3D short-form videos: round 2 beat sheets

Round 2 replaces the single static headline with 5 headline beats per video. Headlines are Inter bold at 112 px, centred in x 90-910 and y 170-470, at most six words, and change at each beat. The phone uses sharp app screenshots (no blur), a rounded titanium frame, glass reflection and a Dynamic Island. The rings are three concentric thick tori on light tracks with round caps (protein #007AFF, carbs #FF9F0A, fat #EF4F87), sitting on a white icon-style tile. The backdrop is a curved orange studio cove with soft contact shadows and a faint floor reflection. Camera moves are keyframed through a smooth spline (no snaps). All videos: 15 s story + 2.5 s end card crossfaded in over the last 0.5 s of the story (17.5 s total).

## Round 4 changes (supersede the tables below where they differ)

- **One set of rings in video 1.** The external ring tile is gone. The phone's Today screen is a live canvas texture: the screenshot with the ring block and the four numbers (kcal and the three macro grams) redrawn on top (`src/three-screen.tsx`). Each food lands on the head of its own ring; the arc fills on landing. Videos 2 and 3 have no ring tile either: the phone stands in the scene from the start and the foods fly into its own rings (video 3's phone steps forward for the end beat). No video ever shows two ring sets.
- **Screen:** unlit MeshBasicMaterial, no tone mapping, SRGB, max anisotropy, trilinear mipmaps, glass highlight cut to a faint left-edge strip.
- **Foods:** procedural noise displacement and bump, grill-marked chicken, clumped rice grains, branching broccoli with dark tips, avocado half with flesh gradient and glossy pit, fried egg.
- **Pacing:** one food per second, flights 1.1-1.2 s, headlines hold at least 1.5 s. Video 1 = 17.5 s story (20 s total): 0.5-3.5 Where does lunch go?, 3.5-6 Search it. Log it. (Add Food screen), 6-9 Three rings fill. (chicken 6.5, rice 7.5, avocado 8.5, egg 9.5, broccoli 10.5), 9-12 Bite by bite., 12-14.5 Your whole day., 14.5-16.9 One glance. Video 2 = 19 s story (21.5 s total), video 3 = 18 s story (20.5 s total).
- Video 2's phone shows the Today dashboard throughout (diary at the end); video 3 reads "Every bite has a color."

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

## Video 3: Plate to rings (plate-to-rings) — round 3

Centrepiece: each food flies into its own macro ring, one at a time, on the beat. The plate is now dark charcoal ceramic, the rice is creamy-golden and grainy, the avocado is deeper green with a dark pit, and a real key light throws shadows (ACES tone mapping at lower exposure, dim ambient).

| Beat | Seconds | Headline | Action |
| --- | --- | --- | --- |
| 1 hook | 0.2-2.5 | Which part is protein? | Plate with chicken, rice, broccoli, avocado drops in and bounces. |
| 2 | 2.5-5.0 | Every bite has a colour. | Each food lights up in its macro colour on a beat (3.0 chicken blue, 3.5 rice orange, 4.0 broccoli orange, 4.5 avocado pink): a coloured halo on the plate and a glow. The rings tile rises, empty. |
| 3 | 5.0-9.0 | Watch it split. | One food per second flies on an arc into its ring (chicken 5.0, rice 6.0, broccoli 7.0, avocado 8.0); a ripple on landing and the ring fills. |
| 4 round two | 9.0-12.9 | Next plate. | The empty plate shrinks away, a second plate pops in (egg, rice, broccoli, avocado). Same mechanic at half the spacing (10.5, 11.0, 11.5, 12.0). Rings fill further. |
| 5 | 12.9-14.6 | Your day, logged. | Plate sinks away, the tile slides left, the phone flies in beside it. |

Rings outside the phone are flat and matte (unlit, exact #007AFF / #FF9F0A / #EF4F87 on a light grey track, round caps), like the app icon. Same lighting and rings in video 1; its phone and tile no longer clip the left edge in "Your whole day."

Headlines: Inter bold 120 px, centred on x = 540 in a 760 px column (x 160-920, clear of the right 15 %), top at y 170.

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
