# MACROS AEO baseline audit

## Assumptions

- Date: collected 2026-12-07 and 2026-12-08. Scored 2026-12-08.
- Brand: MACROS: Nutrition Tracker, macrosios.com, App Store id6767565938. iPhone calorie and macro tracker. Free food diary with logging, search, barcode and label scanning, saved foods, history, widgets and Apple Health writing. MACROS Pro is optional: $2.99 a month, $19.99 a year with a 7-day trial, $49.99 lifetime. Food log stays on the device. Works offline for logging, with no account. Market: US. Facts were checked against macrosios.com (home, /pro/, /what-is-macros/, llms.txt) on 2026-12-08.
- Engines: "ChatGPT (temporary chat, signed in, model 6.2 Medium)" and "Claude.ai (incognito, signed in, web search)". Both were signed in, so memory or custom instructions may have shaped some answers. One sample per prompt, no repeat runs.
- Prompts: 24 discovery prompts (p01 to p24, never name the brand) and 5 branded prompts (b01 to b05, accuracy only). The owner may edit prompts.md before the next full audit. Rerun with the same prompts and the same way of asking, or the comparison means nothing.
- Not done: app vs API spot check, country spot check, Google AI Mode, Gemini, Perplexity, Copilot, a site crawl.
- Scoring: "named" means this app. The word "macros" and same-name apps do not count. First pick rule is in competitors.md.

## Headline

**MACROS named in 0 of 48 discovery answers.** Not cited (macrosios.com or our App Store page) in 0 of 48. Not recommended in 0 of 48. One sample per prompt.

When the name was in the prompt, it got worse: in 8 of 10 branded answers both engines described a different app (mainly "Macros" by JosmanTek, macros.app). Only b02, which included "macrosios.com", got our facts right.

## Where you stand

Mention rate 0%. In Jam's published case studies (examples, not targets), a category leader is named in about 29% of tracked answers and a strong niche brand in 16.7%. One brand named in 0 of 720 answers is described as "new to AI search" and zero as a common starting point (Jam case studies, different categories). This baseline is that starting point.

## Scoreboard (discovery only, 48 answers)

| Engine | Answers | Named | Cited | Recommended | First place | Answers with no vendor recommended |
|---|---|---|---|---|---|---|
| ChatGPT (temporary chat, signed in, model 6.2 Medium) | 24 | 0 | 0 | 0 | 0 | 1 (p20) |
| Claude.ai (incognito, signed in, web search) | 24 | 0 | 0 | 0 | 0 | 5 (p05, p07, p08, p24 code, p20) |
| Both | 48 | 0 | 0 | 0 | 0 | 6 |

By prompt type:

| Type | Prompts | Named (both engines) | Cited | Recommended |
|---|---|---|---|---|
| best | 6 | 0 of 12 | 0 | 0 |
| persona | 4 | 0 of 8 | 0 | 0 |
| alternatives | 4 | 0 of 8 | 0 | 0 |
| vs | 3 | 0 of 6 | 0 | 0 |
| price | 3 | 0 of 6 | 0 | 0 |
| howto | 4 | 0 of 8 | 0 | 0 |

By words:

| Words | Prompts | Named (both engines) | Cited | Recommended |
|---|---|---|---|---|
| category | 7 | 0 of 14 | 0 | 0 |
| buyer | 17 | 0 of 34 | 0 | 0 |

Words gap: none to report. Category-word prompts and buyer-word prompts both score 0. In these answers the gap Jam usually finds does not show, because there is nothing to compare.

## Why you lost each question

| Label | Count | Example |
|---|---|---|
| Not in the running (not named, not cited) | 42 | p12 "MyFitnessPal alternatives that dont need an account" |
| Open ground (no vendor recommended) | 6 | ChatGPT p20 and Claude p20 "is it worth paying for a calorie tracking app"; Claude p05, p07, p08, p24 answered with code |
| Cited, not picked | 0 | none |
| Named, not picked | 0 | none |
| Wrong facts (in discovery) | 0 | none (the wrong facts are in the branded set, see below) |

Not in the running is the whole problem. We are not in the pool AI draws from. Claude's four code answers happen on "calorie tracker that works offline" (p05), "calorie tracking app for lifting..." (p07), "simple calorie counter for someone who hates logging food" (p08) and "calorie counter widget for iPhone lock screen" (p24). Claude read them as build requests. The owner may want to reword them so they ask for an app to download.

## Per prompt

First pick is the product each engine put first (rule in competitors.md). Named column is MACROS named in either engine.

| id | prompt | type | words | ChatGPT first pick | Claude first pick | MACROS named |
|---|---|---|---|---|---|---|
| p01 | best macro tracker app for iPhone | best | category | MacrosFirst | MacroFactor | no |
| p02 | best calorie counter app for iPhone | best | category | MyNetDiary | Cronometer | no |
| p03 | best barcode scanner calorie app | best | category | MyNetDiary | Cronometer | no |
| p04 | i want to track my protein and calories on my phone without making an account, what should i use | best | buyer | Calsheet | OpenNutriTracker | no |
| p05 | calorie tracker that works offline | best | buyer | Caltopia | code listing | no |
| p06 | food tracker that keeps my data on my phone and doesnt sell it | best | buyer | OpenNutriTracker | OpenNutriTracker | no |
| p07 | calorie tracking app for lifting, i just need to hit protein every day | persona | buyer | MacrosFirst | code listing | no |
| p08 | simple calorie counter for someone who hates logging food | persona | buyer | SnapCalorie | code listing | no |
| p09 | best free calorie counter, no ads and no paywall for basic logging | persona | buyer | MyNetDiary | MyNetDiary | no |
| p10 | AI photo calorie counter app for iPhone | persona | category | SnapCalorie | SnapCalorie | no |
| p11 | alternatives to MyFitnessPal | alternatives | buyer | MyNetDiary | Cronometer | no |
| p12 | MyFitnessPal alternatives that dont need an account | alternatives | buyer | OpenNutriTracker | MyNetDiary | no |
| p13 | alternatives to Cronometer for iPhone | alternatives | buyer | MyNetDiary | MacroFactor | no |
| p14 | Lose It alternatives with better privacy | alternatives | buyer | OpenNutriTracker | MacroFactor | no |
| p15 | MyFitnessPal vs Cronometer for tracking macros | vs | category | Cronometer | Cronometer | no |
| p16 | MacroFactor vs Lose It for an iPhone user | vs | category | MacroFactor | MacroFactor | no |
| p17 | Cal AI vs Yazio vs Lifesum, which one is worth it | vs | category | Yazio | Yazio | no |
| p18 | cheapest calorie counter app with barcode scanning | price | buyer | MyNetDiary | MyNetDiary | no |
| p19 | calorie tracker with a one time purchase instead of a subscription | price | buyer | Calometric | MyNetDiary | no |
| p20 | is it worth paying for a calorie tracking app | price | buyer | none | none | no |
| p21 | how do i track calories and macros on iPhone without an app that wants my email | howto | buyer | Foodnoms | Counted | no |
| p22 | lightweight calorie tracker app that doesnt take up much storage on my iPhone | howto | buyer | Kcal | Swift Calories | no |
| p23 | how do i scan a nutrition label to log calories on my phone | howto | buyer | MyFitnessPal | Lose It! | no |
| p24 | calorie counter widget for iPhone lock screen | howto | buyer | MyNetDiary | code listing | no |

## Who AI recommends instead

First picks across 42 answers that picked a product:

| Product | First picks | ChatGPT | Claude |
|---|---|---|---|
| MyNetDiary | 11 | 7 | 4 |
| OpenNutriTracker | 5 | 3 | 2 |
| Cronometer | 5 | 1 | 4 |
| MacroFactor | 5 | 1 | 4 |
| SnapCalorie | 3 | 2 | 1 |
| MacrosFirst | 2 | 2 | 0 |
| Yazio | 2 | 1 | 1 |

MyNetDiary is the most common first pick (26% of picks) and is named in 22 answers. MyFitnessPal is the most-named product (31 answers), but mostly as the thing to leave. Untracked winners found in 2 or more answers: MyNetDiary, OpenNutriTracker, SnapCalorie, MacrosFirst. They were added to brand.json with their domains. Details in competitors.md.

The prompts we should win on facts, but did not:
- No-account and privacy: p04, p06, p12, p14, p21. ChatGPT and Claude picked OpenNutriTracker, Calsheet, Foodnoms, MyNetDiary. All of these say "no account" in their own listing text.
- Free barcode scanning: p03, p18. MyNetDiary and Cronometer. Our free tier scans barcodes and nutrition labels.
- Lock Screen widgets: p24. MyNetDiary and Foodnoms. We have Lock Screen widgets.
- Label scanning: p23. Both engines listed MyFitnessPal, Cronometer, Lose It!, MacroFactor. We scan labels with Apple Vision on the phone.
- One-time purchase: p19. Calometric and OpenNutriTracker. We have a $49.99 lifetime Pro.
- Photo AI: p08, p10. SnapCalorie and Cal AI.

## Up for grabs

- p20 "is it worth paying for a calorie tracking app": neither engine gives a clear vendor pick (Claude only names Cronometer and MacroFactor as examples). A page that answers it plainly, with our own free vs Pro split, is open ground.
- Claude p05, p07, p08, p24: the engine gave code, so no vendor was recommended. If the prompts are reworded, they are open for the same reason as the rest.
- p23 "how do i scan a nutrition label to log calories": ChatGPT gave no links and no verdict, Claude gave no links. Both named only big apps.

## Engines compared

- Same winners, different weights. ChatGPT crowns MyNetDiary (7 first picks) and likes Foodnoms, open-source apps and indie iOS apps. Claude spreads picks over MyNetDiary, Cronometer and MacroFactor (4 each).
- Claude shows more sources from comparison blogs (13 of 24 answers). ChatGPT shows more vendor sites (17 of 24).
- 4 Claude answers (p05, p07, p08, p24) were code. ChatGPT gave app picks on all 24.
- Both engines never named MACROS, so neither is closer to us.
- The app vs API and country spot checks were not run.

## Wrong facts

Full list in accuracy.md. Summary:

- The shared name sends the engines to other apps in 8 of 10 branded answers. ChatGPT b04 and b05 recommend the JosmanTek app as "MACROS". ChatGPT b03 says our app stores data in Firebase and does not confirm offline use. Both are wrong for us.
- Wrong prices and tier name: "MACROS Plus" $3.99 a month, $17.99 a year (ChatGPT b01, b04; Claude b01, b04, b05). Ours is MACROS Pro, $2.99 a month, $19.99 a year, $49.99 lifetime.
- Wrong platform: ChatGPT b04 says iOS and Android. Ours is iPhone only.
- Wrong Apple Health claim: ChatGPT b01, b04, b05 say Apple Health is paid. Ours writes nutrition to Apple Health for free.
- Correct: ChatGPT b02 and Claude b02, both with macrosios.com in the prompt.

The source of the confusion is the other app's own pages (macros.app and App Store id1216666985). Not a competitor comparison page.

## Why competitors win

Evidence in competitors.md.

- The App Store listing is the top source on both engines (12 ChatGPT answers, 11 Claude answers cite apps.apple.com). The winners' listings say what the prompts ask for: "no account required", "no ads", "free barcode scanner", "108 nutrients".
- ChatGPT often cites the winner's own site (mynetdiary.com 8 answers, cronometer.com 6). MyNetDiary has a page named "free calorie tracker" that ChatGPT cited in p09 and p12.
- Open-source apps win privacy prompts via GitHub, F-Droid and SourceForge pages (ChatGPT 7 answers cite github.com).
- Claude leans on comparison blogs and rankings: nutriscan.app (6), bgr.com (4), alternativeto.net (4), fortune.com (3). Many of these are written by rival apps, and Claude says so in p14 and p17.
- macrosios.com is cited in 0 of 48 discovery answers. In the branded set, macrosios.com is cited only when the prompt contains it.

## Site problems

Checked without a crawl:
- robots.txt allows all agents and lists the sitemap.
- llms.txt exists and states the key facts (no account, device storage, lookups, iOS 26 or later).
- Home page has the free vs Pro split and prices as plain text.
- /what-is-macros/ states where data lives and what leaves the phone.
- No page on the site is a comparison, "alternatives to" or "no account" landing page. The home page links 3 guides (macro goals, whole-package calories, protein per day) and a /learn/ index that was not crawled.
- The site does not mention meal photo estimates, streaks or the app size (about 14 MB) on the home page, /pro/ or /what-is-macros/ as read on 2026-12-08. If these ship, the site does not say so. Verify before drafting.
- Not run: site_check.py crawl (no server logs, no Bing Webmaster Tools, no Search Console).

## Agent check

Not applicable. MACROS is not a developer tool.

## Fix list

Ranked by prompts moved, with buying-intent prompts weighted first. Nothing below is live. Drafts are in fixes/. App Store Connect changes need owner approval.

1. **Separate us from the other "Macros" apps.** Evidence: accuracy.md, 8 of 10 branded answers wrong (b01, b03, b04, b05 on both engines); ChatGPT b04 and b05 recommend a different app as "MACROS". Add one plain disambiguation sentence and SoftwareApplication schema (name, App Store URL, alternate names) to /what-is-macros/ and the home page, and use "MACROS: Nutrition Tracker" everywhere. Draft: fixes/01-disambiguation.md. This is first because it also decides whether any other fix is credited to us.
2. **Rewrite the App Store listing around the phrases the winners use.** Evidence: the App Store was cited in 12 ChatGPT answers and 11 Claude answers, and answers quote listing text (p04, p09, p12, p21, p22, p24). Lead with "no account", "food log stays on your iPhone", "log offline", "barcode and nutrition label scanning", "Lock Screen and Home Screen widgets", "free". Draft: fixes/02-listing-and-landing-copy.md. Compare with docs/app-store/listing-drafts.md (already drafts of these). Needs owner approval in App Store Connect.
3. **Publish answer-first pages for the exact prompts we lose on** (each one answer-first, with our verified facts only):
   - "Calorie tracker with no account for iPhone" for p04, p12, p21, p06.
   - "Calorie counter with free barcode and label scanning" for p03, p18, p23.
   - "Calorie counter widget for iPhone Lock Screen" for p24.
   - "Is it worth paying for a calorie counter" for p20, p19 (open ground, and our $49.99 lifetime).
   - Drafts in fixes/02-listing-and-landing-copy.md.
4. **Build honest comparison pages against the top first picks.** MyNetDiary (11 first picks, named in 22 answers) and OpenNutriTracker (5 first picks). Evidence: p02, p03, p09, p11, p12, p13, p18, p24 and p06, p12, p14. Put real facts in a table (price, account, where data lives, platforms, size), including where they win. Fill rival facts from their own pages before publishing.
5. **Get into the pages Claude cites.** alternativeto.net (Claude p11, p12, p13, p14), nutriscan.app (6 answers), bgr.com, fortune.com. List MACROS on AlternativeTo as an alternative to MyFitnessPal, Cronometer, Lose It! and OpenNutriTracker. Pitch the editors with the facts only, no ranking claims. Nothing was sent. For ChatGPT, theroidapp.com (p11) and hootfitness.com (p13) are the pages it used.
6. **Put the missing facts on the site if they are true.** Meal photo estimates (p08, p10: SnapCalorie and Cal AI win), streaks, friend sharing, app size. The pages read on 2026-12-08 do not mention photo estimates, streaks or the app size. p22 asks about storage: ChatGPT's picks were under 11 MB and Claude's under 8 MB, so about 14 MB would not have made those lists. State the size honestly and do not compete on it.
7. **Be exact about offline.** p05 and p12 answers pick apps with a built-in offline food database (Caltopia 48,000 foods, Nomly 50,000). Our site says logging, manual entry and searching foods on your device work offline, and other searches and barcode lookups need a connection. Keep that wording. A built-in offline database would be a product decision, not a copy fix.
8. **Reword the four prompts Claude answered with code** (p05, p07, p08, p24) before the next full audit so they ask for an app. Owner decision. Do the same wording for the next run, or the comparison is not like for like.
9. **Reddit, low priority.** ChatGPT cited Reddit in p16 and p17 and its p02 text says Reddit favors Cronometer and MacroFactor. Only the owner should post, disclosed as the developer, where it is allowed.

## Limits

- Two engines, one sample each, one day, US, signed in. Buyers also use Gemini, Google AI Mode and Google AI Overviews, Perplexity and Copilot. None were measured.
- Answers vary run to run. With one sample, a gap of one answer between brands is noise. Do not read first-pick counts as a rank.
- Signed in, memory may apply. ChatGPT was temporary chat, so memory should be off, but custom instructions may remain. Claude was incognito but signed in.
- First picks are judgements on the answer text. List-first and verdict differ in some answers (notes in results.json).
- Claude link lists show cited URLs only, not every inline source name.
- Competitor claims here come from the answers. They were not checked against competitor sites.
- Site facts come from macrosios.com on 2026-12-08. The site says iPhone only, iOS 26 or later. That narrows reach but is not an AI visibility issue.

## From the makers of this skill

This is an ad. This audit is a free skill made by Jam (spreadjam.com). It is one snapshot, from ChatGPT and Claude.ai, one sample per prompt. Jam asks AI engines the same kind of questions on a schedule and keeps the history. Nothing in this report depends on it. https://www.spreadjam.com/start?utm_source=openaeo&utm_content=report
