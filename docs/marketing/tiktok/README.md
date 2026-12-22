# TikTok improvement loop

A daily, numbers-first loop for @macrosios, run the same way as the [daily SEO workflow](../../seo/daily.md). Every upcoming post that fails a check is fixed in the run that finds it, and every change cites a number from this folder.

- [style.md](style.md): the carousel style every post follows since 2026-12-14. It overrides older rules here and in the other files.
- [playbook.md](playbook.md): what we post and why, with the evidence behind each rule.
- [formats.md](formats.md): the only formats we post, each copied from a 100K+ like post in our niche. No invented formats.
- [hooks.md](hooks.md): hook bank. Slide 1 or frame 1 always comes from here.
- [competitors.md](competitors.md): saved TikTok searches and the weekly snapshot.
- [posts.csv](posts.csv): one row per post, with its format and its views at 24 and 72 hours.
- [log.md](log.md): one dated line per run.
- [../video-checklist.md](../video-checklist.md): pre-publish checklist for every post.
- Hook reference image: [reference/volume-hooks-2026-12.jpg](reference/volume-hooks-2026-12.jpg) (@usevolume, Dec 2026).

## Daily run (10:30 CST)

1. Read TikTok Studio > Posts in the T3 preview browser (default profile, @macrosios). Run the extractor in `tools/marketing/studio-extract.js` with `preview_evaluate` while scrolling the list, and save the rows to `build/evidence/<date>-tiktok/studio.tsv`.
2. From `tools/marketing`, run `bun run score -- build/evidence/<date>-tiktok/studio.tsv`. It fills `views_24h` and `views_72h` in posts.csv for posts that crossed 24 or 72 hours, and prints each format's median at 72 hours against the account median of the last 14 posts, with a decision per the rules below. Never edit numbers by hand.
3. Re-check every post in the 7-day window from scratch, every run. Open each post's current media in PostJr (slide 1, or frame 1 through second 3 and the payoff), run every check below against today's numbers, and record each post's result in log.md. Never carry a pass over from an earlier day: new numbers can fail a post that passed yesterday, and a reason used to change one post applies to every post in the window. Fix every post that fails a check in this run. There is no daily cap, and a known fix is never deferred to a later run; if a fix is blocked (worker or machine down, missing footage), say so in the log and the summary and retry it before the run ends or first thing next run:
   - A post whose format is marked **retire** is replaced by the best **double** format.
   - A post scheduled in the next 7 days that fits no ID in formats.md is remade into the closest ID (formats.md lists the target). This check looks 7 days ahead so the remake is ready in time.
   - A post in the next 7 days whose slide 1 or frame 1 fails the 2-second test in hooks.md (audience + tension + promise, one mechanism M1-M5, payoff delivered) gets a rewritten hook from hooks.md. Record the test result per post in log.md.
   - A post with a hook not taken from hooks.md gets one from it (slide 1 or frame 1 only).
   - A post in the 7-day window whose app beat is manual search when a camera path (barcode, label or Meal Photo) could show the same sourced number gets its app beat re-captured through the camera (playbook.md, slide 3).
   - A **winner** post (72 h views at least 1.5x the account median) gets a remake queued within 3 days: same format, structure and sound, new subject and hook. Never repost the file.
4. Media changes go to a Sonnet 5.5 (medium) or Opus 5.6 (medium) worker, built to style.md. Verify the new frames yourself, then swap media and caption in PostJr with `update_post` and keep the schedule.
5. Create 3 new posts every run and schedule them on the day after the last scheduled day (see "New posts every day" below).
6. Append one line to log.md: numbers read, decisions, what changed (or "changed nothing" and why), and the 3 new posts with their dates. Commit with the same worker or on Windows.

## New posts every day

Every daily run creates one new day of posts, so the schedule never runs out.

1. Read every scheduled publication on the channel (`list_publications` state=scheduled, all dates). Find the last scheduled day and check that every day from today to that day has 3 posts. Fill any gap first.
2. Build 3 posts for the day after the last scheduled day, at the Cadence slots: three carousels at 08:00, 12:00 and 18:30 CT (style.md). If fewer than 7 full days are scheduled ahead, build more days until 7 are, 3 posts per day.
3. New posts meet the same checks as the review in step 3, plus:
   - **Format and decisions:** pick formats from today's scorer output, favouring formats that do best against the owner bar. Never use a format marked retire, and never use app-feature posts. Every post uses one ID from formats.md.
   - **Hook:** slide 1 or frame 1 comes from hooks.md and passes the 2-second test. Write 10 candidates and record them in sources.md.
   - **App beat:** the camera reads real food (playbook.md slide 3) and shows real photos with a known licence.
   - **Numbers and pacing:** every number has a source in sources.md. The video checklist applies: videos 15 s or less, the answer held to the end in guess formats, one number per beat, no em dashes, no Free, Pro or price.
   - **Fresh subjects:** no subject, chain or product repeats one used in the 14 days before or after the new day.
4. Media goes to the same worker, built to style.md. Verify every slide and frame yourself, as in step 4.
5. Schedule each post with PostJr `create_post` on channel 01M7JMXF9STDGPCDD2MQMVMTAM at its slot, with TikTok mode inbox. Photo posts take the first caption line as the title. Read the post back and confirm its media, time and inbox mode. List the video captions to paste in the summary.
6. If a new post cannot be built (worker or Mac down, no licensed photo), log it and the date it was for. The next run builds it first, before its own new day.

## Weekly run (Mondays, after the daily run)

1. Run every search in competitors.md in TikTok search (Videos tab) in the T3 preview browser, plus the formats.md searches. Open the top post for each new structure and read its likes, saves, shares, length and shot order. Add a format to formats.md only per its rules (100K+ likes, non-celebrity, our niche, link). Record the top 10 per search: views, format (video or photo), hook text, account type (creator, brand, app). Add any hook pattern with 50K+ views and likes at least 2% of views to hooks.md with its source.
2. Plan the next 21 slots (one week at 3 posts a day): about 70% proven formats (**double** or **keep**), 20% remakes of winners, 10% new tests from hooks.md. Every slot, tests included, uses an ID from formats.md; a test means a new subject or hook, never a new format. A test format keeps its slots until it has 10 posts.
3. Note any owner-only items (filming POV clips, replying to comments asking for the app) in log.md.

## Cadence

Three posts a day since 2026-12-12: a morning slot (08:00 CT; 14:30 on days whose first slot is 09:00), a midday slot (about 12:00) and an evening slot (about 18:30). Keep at least 4 hours between slots and every day in the scheduled window at 3 posts; when a post is removed or retired, fill its slot.

## Decision rules

Owner bar: a post is good only at **1,000+ views at 72 h**; the next bar is **10,000+**. Below 1,000 a post is not good enough, whatever its multiple of the account median. The scorer prints how many posts clear each bar; report it every run.

Account median = median 72 h views of the last 21 posts. It ranks our formats against each other; it does not say a post is good.

| Status | Rule |
| --- | --- |
| test | fewer than 10 posts in the format |
| double | 10+ posts and format median at least 1.5x account median: give it 2 more slots a week |
| keep | 10+ posts, between 0.6x and 1.5x |
| retire | 10+ posts and format median below 0.6x: stop scheduling it |
| winner (post) | one post at 1.5x account median or more: remake within 3 days |

Views decide reach; comments that ask for the app and installs decide value. Note both in the log when present.

## Limits

- TikTok Studio has no export; the extractor reads the visible list, so it must scroll the whole list.
- Owner posts the inbox drafts by hand, so the real post time can drift from the planned slot. posts.csv records the Studio time.
- TikTok's API takes no text with a video sent to the inbox as a draft, so a video draft arrives without its caption (the "#PostJr" on it is TikTok adding the app's name). Photo carousels sent as drafts keep their title and description. After sending or changing a video draft, read `captionToPaste` from the publication (`get_publication`, `list_publications` or `get_post` in PostJr) and give it to the owner in the run's summary, next to the post's date and time, so he can paste it when he adds the sound. Prefer a photo carousel when the format allows it.
- The loop never posts, comments, replies to DMs, or buys anything.
