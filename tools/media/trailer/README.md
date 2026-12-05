# MACROS launch trailer

This Remotion project renders the 29-second vertical MACROS trailer in one bold style: full-screen ring-colour fields, near-black 150 px headlines revealed word by word, small counters taken from the footage, and every app shot inside Apple's unmodified iPhone 18 Pro Max bezel at one fixed size and place. No push-ins, no bezel-free crops. Plan: `docs/plans/active/launch-trailer.md`. Evidence: `docs/evidence/trailer/`.

One launched end card. Props: `safeZones`.

## Studio and render

Run from `tools/media/trailer/`. Renders go to `build/marketing/trailer/` at the repo root.

```sh
bun install --frozen-lockfile
bun run studio                    # Remotion Studio; set props in the sidebar
bun run render all                # app-store.mp4, review.mp4, cover.png
bun run render app-store          # launched trailer
bun run contrast                  # contrast ratios on the three colour fields
```

Each MP4 is 1080 × 1920, 30 fps, 870 frames, h264 yuv420p, stereo AAC (silent). The length comes from the last shot's end in `src/shots.ts` (`TOTAL_FRAMES`); any whole-frame duration works. `scripts/render.ts` renders, then remuxes to exactly that frame count and `frames / 30` seconds. Check with ffprobe.

## TikTok slideshows

Five photo sets (25 stills, 1080 x 1920) and a 1080 x 1080 `Avatar` still, same style as the trailer. Copy, colours and screenshots are one table in `src/slides.ts`; the `Slide` composition takes `set`, `index`, `safeZones` and `copy`. Screenshots come from `web/src/assets/app-images/` and are copied to the ignored `public/screens/` on render.

Only the `short` headlines are rendered: `Slide.short` where set, otherwise the headline, at one size (`HEADLINE_SIZE` in `src/slide.tsx`), max two lines. Slides with a screenshot put the headline block at y 210 and the phone at `top` 469 with `scale` 0.337, so the bezel box ends at y 1480, the bottom of TikTok's safe area. Slide 1 of set 3 and the CTA slides have no phone.

```sh
bun run render:slides   # build/marketing/tiktok/set-<n>-<slug>/<i>.png, avatar.png, captions.md
bun run sheets:slides   # docs/evidence/tiktok-slides/set-<n>-<slug>.jpg (five tracked sheets)
bun run render:slides:instagram --out=/absolute/dir   # 4:5, 1080 x 1350; default build/marketing/instagram/
```

The Instagram carousel uses the same 25 slides at 1080 x 1350 (`format: 'instagram'` on the `Slide` composition). Its layout is `LAYOUT.instagram` in `src/slide.tsx`; see `docs/evidence/instagram-slides/README.md`.

Slide 5 of each set is the end card: rings mark, MACROS, the launched CTA and macrosios.com. The TikTok end card uses text only because no verified Apple App Store badge is bundled. Text and the phone stay in x 120-940, y 200-1480, clear of TikTok's photo-mode overlays (see `docs/evidence/tiktok-slides/README.md`). TikTok slides have no rings icon or `n/5` marker, because TikTok draws its own counter.

## Shot table

All shots live in `src/shots.ts` as data: time, colour, headline phases, support line, counters and clip. Layout values (sizes, text and bezel positions) live in `src/styles.ts`. Change timings or copy there, not in components.

## Sources

None of these are tracked. Raw takes are native 1320 x 2868 simulator recordings from the media simulator, in `build/marketing/trailer/sources/v3/` (hook, search, home) and `v4/` (rings, insights). `bun run prepare:sources` cuts them into the clips the composition reads (`tools/media/trailer/public/sources/`, ignored): it normalises to 30 fps, removes idle frames and never speeds a clip up.

| Raw take | Clip | Shot |
| --- | --- | --- |
| `v3/flow-take1.mov` 0.5-4.0 s | `hook.mp4` | Hook: Today before logging, then the Add Food tap (3.5 s) |
| `v3/flow-take1.mov` 4.4-5.3, 6.3-7.6, 11.8-12.6, 13.0-13.9 s | `search.mp4` | Search it. |
| `web/public/media/macros-demo.d72c87d2.mp4` 6.3-10.2 s, cropped to x 112, y 222 (496 x 1028) under a status bar strip from 10.2 s, last frame held 0.1 s | `scan.mp4` | Scan it. (4.0 s) |
| `v4/rings-take1.mov` 2.4-3.0, 6.43-7.53, 12.23-13.33, 18.13-19.23, 24.13-25.23 s | `rings.mp4` | Rings fill as you go. (5.0 s) |
| `v4/insights-take1.mov` 4.2-8.2 s | `insights.mp4` | Track it. (4.0 s, 1.0x) |
| `v3/flow-take1.mov` 17.6-22.6 s | `home.mp4` | Glance at it. |

The other files are not tracked either. Copy them once:

```sh
ffmpeg -f lavfi -i anullsrc=channel_layout=stereo:sample_rate=48000 -t 30 -c:a pcm_s16le tools/media/trailer/public/silence.wav
```

## 3D lesson videos

`bun run render:3d-videos` writes three vertical videos of at most 15 s to `build/marketing/3d-videos/`, each a short lesson in a dark studio (hook headline in the first second, one lesson with 3D food, MACROS end card with a short call to action in the last 2.5 s). Compositions: `Marketing3D1` "Same 200 calories" (strawberries, rice, peanut butter) (14.5 s), `Marketing3D2` Starbucks breakfast ranked by protein per 100 kcal (14.5 s), `Marketing3D3` protein bar rule of thumb (14.9 s). Every number lives in `src/lesson-data.ts` with its USDA FoodData Central or starbucks.com source; the list with URLs is in `build/marketing/3d-videos/concepts.md`. Timings and copy are in `src/three-marketing-video.tsx` (beats) and `src/lesson-scenes.tsx` (scenes and labels); food models are in `src/lesson-foods.tsx` and `src/three-foods.tsx`.

No app UI appears before the end card. The phone is Apple's unmodified iPhone 18 Pro Max bezel as a flat, face-on layer (`src/bezel-clip.tsx`) and appears only in video 3's ending, with the owner's real scan recording (`public/screens/scan/owner-bar-scan.mp4`, from `scan-ui/owner-bar-scan.mp4` on `transfer/scan-ui-2026-11-25`; ignored with the rest of `public/screens/`) playing inside its screen opening. `src/home-rings.ts` and `ring-test.tsx` stay as the round-cap ring component.

Into and out of the phone nothing cuts (`PHONE_TRANSITION_SECONDS`, 0.5 s, in `src/three-marketing-video.tsx`): the studio stays, the 3D food shrinks away and the lesson text fades over the first half, then the phone rises 140 px into place with an ease-out while it fades in, landing at y 430-1470. The recording rests on its first frame until the phone has landed. Leaving the phone runs the same steps in reverse; into the end card the phone stays up and the card cross-fades over it (0.4 s).

Bezel: download `https://devimages-cdn.apple.com/design/resources/download/Bezel-iPhone-18.dmg`, accept Apple's license, mount it, and copy `PNG/iPhone 18 Pro Max/iPhone 18 Pro Max - Black - Portrait.png` to `tools/media/trailer/public/bezel.png`. The PNG is 1470 × 3000 with a 1320 × 2868 screen opening at (75, 66). Use it unmodified.

### Recording the takes

Follow `docs/app-store/creative-assets/README.md`: lock the media simulator, build Debug for it, install, Settings > Developer > Load Demo Data, override the status bar to 9:41 with full signal, Wi-Fi and battery, then `xcrun simctl io <udid> recordVideo --codec h264 --force <file>.mov` (stop with SIGINT). Flow take: from Today, Add Food, search "banana", Banana, Log Food, then the Home Screen with only the MACROS icon and widgets. Scan take: Camera, photo picker, a barcode image, Log, Logged. Reload demo data before each take so the totals start at 1310 kcal. Rings take: after Load Demo Data swipe-delete Today's entries down to Oatmeal (350 kcal), start recording, then four times Add Food, a recent food chip (Turkey sandwich, Chicken and rice bowl, Pasta with tomato sauce, Salmon fillet), Log Food. Insights take: from Today (1310 kcal), tap the Insights button and rest on the top (Grant Debug Pro first). Recordings must be full screen with the 9:41 status bar.

## Feature videos

`bun run prepare:feature-clips` then `bun run render:feature-videos [1,2,...]` write eight 14.9 s outcome videos (`outcome-<n>-<outcome>.mp4`) to `build/marketing/feature-videos/` (1080 x 1920, 30 fps, h264), a frame sheet per video and `captions.md`. Each sells an outcome (weight loss, getting fit, eating healthier, sticking with it) and shows the feature that delivers it. Copy, captions and timings live in `src/feature-video-data.ts`; the layout is `src/feature-videos.tsx`.

Each video: the hook question in big type, whole on frame 1 (videos 1, 2 and 9 add a turning, unbranded 3D chicken sandwich, a bowl of oatmeal with banana, or a burger with fries from `src/lesson-foods.tsx`; the others have no object), a 6 s app clip from 3.1 s in the largest bezel the safe area allows (y 200-1480), the answer line from 9.3 s, then the end card.

Transitions are frame-driven in `src/feature-videos.tsx`; no cut is hard. Into the phone (2.6-3.1 s): over 0.4 s the hook text fades and drifts up 40 px and the food shrinks into the table while the studio fades (cubic-bezier(0.4, 0, 0.2, 1)); over 0.5 s the phone rises 480 px into place (cubic-bezier(0.16, 1, 0.3, 1)) and fades in over its first 0.25 s. The recording rests on its first frame until the phone lands and on its last while it leaves, so all 6 s play on a still phone. Out of the phone (9.1-9.5 s): it sinks 288 px and fades out while the answer's words rise in from 9.3 s. Into the end card (12.4-12.8 s): the orange card fades in while the answer fades and drifts up. Video 6 (meal photo) is skipped until the owner's recording is at `public/screens/owner/meal-photo.mp4`.

Raw takes live in the ignored `build/marketing/feature-videos/sources/v2/`. They were recorded on the iPhone 17e with a temporary, uncommitted UI test that drove each flow with pauses (UI test fixture: in-memory demo data, scripted Pro and sharing), while `xcrun simctl io <udid> recordVideo --codec h264 --force <file>.mov` ran from before `xcodebuild test-without-building` until a SIGINT after it. Status bar overridden to 9:41, full bars, battery 100. Flows 1, 2, 4, 5 and 9 came from `release/1.2`, flows 7 and 8 from `release/1.3` (flow 8 for the sharing person screen; flow 7 with `MACROS_FIXTURE_PRO=1`, so the weight card shows its trend and no unlock button). Flows 1 and 9 set `PACKAGED_FOOD_SEARCH_BASE_URL_OVERRIDE` to the production food search for a read-only search. The widget take is the launch trailer's `b3-widgets.mov`. `scripts/prepare-feature-clips.ts` lists the segments cut from each take; it never speeds footage up and holds the last frame to fill 6 s.
## TikTok Dec 11-24

Two posts a day: a carousel at midday (`src/carousel-data-dec11.ts`, rendered by `bun run render:carousels`, PNG and JPEG per slide) and a 14.9 s video in the evening (`src/tiktok-video-data.ts`, on the FeatureVideo layout). Output goes to `build/marketing/tiktok-dec/<date>-<HHMM>/` with `caption.txt` and `sources.md`.

```sh
bun run prepare:tiktok-clips          # cut raw takes into public/screens/tiktok-dec/
bun run render:tiktok-videos [ids]    # video.mp4, caption.txt, sources.md, a frame sheet
bun run render:carousels [ids]        # 1.png/1.jpg..., caption.txt, sources.md, a sheet
```

Carousels follow the slideshow structure in `docs/marketing/tiktok/playbook.md`: a text-only hook, the problem, a real MACROS frame on slide 3, one pick and one number per slide, then a soft recap. `sources.md` lists the ten hook candidates (`hookCandidates` in `src/carousel-notes.ts`). Slide 3 is either cut from a take (`frames`) or a still under `public/carousel/` captured from the same Debug build with `MACROS_FIXTURE_PRO=1` (`APP_STILL` notes say which).

Video beats can carry a product or label `photo` (Open Food Facts, CC BY-SA, under `public/carousel/`). Guess videos label their two hook foods and add a `reveal` beat in which the winner lifts while the other shrinks back.

Raw takes live in the ignored `build/marketing/tiktok-dec/sources/`. They were recorded on the iPhone 17e from `release/1.3` with a temporary, uncommitted UI test that ran a step list (tap, search, type, stepper taps) with `MACROS_UI_FIXTURE=1` and `MACROS_FIXTURE_PRO=1`, while `xcrun simctl io <udid> recordVideo --codec h264` ran. Restaurant searches set `PACKAGED_FOOD_SEARCH_BASE_URL_OVERRIDE` to the production food search (read-only). Label scans use `MACROS_FIXTURE_CAMERA_IMAGE` with an Open Food Facts Nutrition Facts photo, cropped to the label when the photo also shows a barcode. Simulator takes have B-frames with out-of-order timestamps, so choose cut points on a 30 fps re-encode (`ffmpeg -vf fps=30`), which is the timeline `scripts/clip-cut.ts` trims on.
## Beat sheet

The grid is 120 BPM, so one beat is 0.5 s. Cuts land on it; the type recap words use dotted-eighth beats (0.375 s).

| Time | Beat |
| --- | --- |
| 0.0 | "Log your food." Today before logging, counter 0 to 1310 |
| 1.5 | "Get on with your day." (2.0 s, fully readable 1.4 s) |
| 3.5 | "Search it." Banana search, counter 105 kcal |
| 7.5 | "Scan it." Camera, barcode, result, Logged, counter 200 kcal |
| 11.5 | "Rings fill as you go." Four logs, each back on Today: counter 350, 740, 1340, 1620, 2080 kcal |
| 16.5 | "Track it." Tap Insights, rest on its top, counter 125.7 g protein |
| 20.5 | "Glance at it." Clean Home Screen, widgets at 1415 (first 3.5 s of the clip) |
| 24.0 | "Search." |
| 24.375 | "Scan." |
| 24.75 | "Track." |
| 25.125 | "Done." |
| 26.0 | End card: rings mark on a white tile (rings sweep in over 0.6 s) |
| 26.5 | "MACROS" |
| 27.0 | "Out now on the App Store." |
| 28.0 | `macrosios.com` |
| 29.0 | End |

## Transitions

All frame-driven (`src/transitions.tsx`, `src/media.tsx`, `src/text.tsx`); timings live in `src/styles.ts`. Each is centred on its cut.

- **Colour change (0.5 s, every cut):** the next ring colour grows as a disc from the centre of the phone, eased cubic-bezier(0.65, 0, 0.35, 1). Between two app shots the disc is behind the phone. Into a shot without a phone (type recap) it is drawn over the phone, which is covered and never animated.
- **Text:** headline, support line and counter fade out and drift up 24 px over the 0.25 s before the cut. Counters stay hidden until their count starts, after the headline has landed. Words reveal 0.06 s apart.
- **Screen:** between app shots (including hook to Search) only the recording inside the bezel cross-fades over 0.3 s; the bezel stays solid and identical. The outgoing clip rests on its last frame and the incoming one on its first, so footage is never moved or sped up.
