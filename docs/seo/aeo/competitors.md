# Who wins the discovery prompts, and from which sources

Date 2026-12-08. One sample per prompt, signed in. Discovery prompts p01 to p24, both engines (48 answers). Claude p05, p07, p08 and p24 were code listings, so they have no first pick. ChatGPT p20 and Claude p20 recommended no product.

First pick rule: the product in the answer's own verdict ("I'd start with", "my pick"). With no verdict, the first product it presents as a pick. The list-first product is in results.json notes when it differs.

## First picks (both engines, 48 answers)

| Product | Both | ChatGPT | Claude |
|---|---|---|---|
| MyNetDiary | 11 | 7 | 4 |
| OpenNutriTracker | 5 | 3 | 2 |
| Cronometer | 5 | 1 | 4 |
| MacroFactor | 5 | 1 | 4 |
| SnapCalorie | 3 | 2 | 1 |
| MacrosFirst | 2 | 2 | 0 |
| Yazio | 2 | 1 | 1 |
| Calsheet, Caltopia, Calometric, Foodnoms, Kcal, MyFitnessPal | 1 each | 1 each | 0 |
| Counted, Swift Calories, Lose It! | 1 each | 0 | 1 each |
| No pick (no product, or code listing) | 6 | 1 | 5 |

MyNetDiary alone took 11 of 42 picks (26%). The top four names (MyNetDiary, OpenNutriTracker, Cronometer, MacroFactor) took 26 of 42.

## Brands added to brand.json

Winning first picks that were not tracked, added with the domain the answers cite: MyNetDiary (mynetdiary.com), OpenNutriTracker (opennutritracker.com), SnapCalorie (snapcalorie.com), MacrosFirst (macrosfirst.com), Foodnoms (foodnoms.com), Calometric (calometric.app), Caltopia (caltopia.org).

Not added because the answers give only an App Store page and no site domain: Calsheet, Kcal, Simple Calories, Counted, Swift Calories. Add them if the owner wants them tracked.

Also fixed: MacroFactor's domain was macrofactor.com in brand.json. The answers cite macrofactorapp.com (3 ChatGPT answers) and macrofactor.com (1 each), so brand.json now uses macrofactorapp.com.

Also added to not_confused_with: Macros - Macro Tracker by JosmanTek (macros.app), because it is what both engines returned for branded prompts.

## Names mentioned (answers that name the product, not necessarily recommend it)

Code listings excluded for Claude. Counts are answers out of 24 per engine.

ChatGPT:

| Product | Answers naming it |
|---|---|
| MyNetDiary | 14 |
| MyFitnessPal | 14 |
| Cronometer | 13 |
| MacroFactor | 12 |
| Lose It | 12 |
| OpenNutriTracker | 7 |
| Waistline | 7 |
| Foodnoms | 7 |
| FatSecret | 5 |
| Cal AI | 3 |
| Lifesum | 3 |
| Carb Manager | 3 |
| MacrosFirst | 2 |
| Calsheet | 2 |
| Caltopia | 2 |
| SnapCalorie | 2 |
| Yazio | 2 |
| Calometric | 1 |
| Simple Calories | 1 |

Claude:

| Product | Answers naming it |
|---|---|
| MyFitnessPal | 17 |
| Lose It | 11 |
| Cronometer | 10 |
| MacroFactor | 9 |
| MyNetDiary | 8 |
| OpenNutriTracker | 7 |
| Yazio | 4 |
| FatSecret | 3 |
| Cal AI | 2 |
| Waistline | 2 |
| Caltopia | 2 |
| Foodnoms | 2 |
| Lifesum | 2 |
| Counted | 2 |
| Carb Manager | 1 |
| Noom | 1 |
| SnapCalorie | 1 |
| Calsheet | 1 |
| Calometric | 1 |

MyFitnessPal is named most (31 answers across both engines), usually as the thing to leave. MyNetDiary is named in 22. MACROS is named in 0.

## Sources cited (domains in "Links in answer", discovery only)

Answers with at least one link: ChatGPT 19 of 24, Claude 18 of 24. Total links: ChatGPT 138, Claude 101. Distinct domains: ChatGPT 35, Claude 37. Counts below are answers that cite the domain at least once.

### ChatGPT top domains

| Domain | Answers | Which |
|---|---|---|
| apps.apple.com | 12 | p04, p09, p10, p12, p13, p14, p16, p17, p19, p21, p22, p24 |
| mynetdiary.com | 8 | p08, p09, p11, p12, p13, p18, p19, p24 |
| github.com | 7 | p05, p06, p09, p12, p14, p19, p21 |
| cronometer.com | 6 | p07, p11, p14, p15, p18, p19 |
| waist-line.com | 5 | p04, p05, p09, p12, p19 |
| play.google.com | 4 | p05, p06, p12, p14 |
| f-droid.org | 3 | p06, p12, p19 |
| macrofactorapp.com | 3 | p07, p11, p16 |
| caltopia.org | 2 | p05, p06 |
| calai.app | 2 | p08, p17 |
| loseit.com | 2 | p08, p19 |
| fatsecret.com | 2 | p11, p18 |
| foodnoms.com | 2 | p12, p14 |
| myfitnesspal.com | 2 | p15, p24 |

### Claude top domains

| Domain | Answers | Which |
|---|---|---|
| apps.apple.com | 11 | p01, p02, p04, p09, p10, p12, p16, p18, p19, p21, p22 |
| nutriscan.app | 6 | p12, p14, p15, p16, p17, p19 |
| bgr.com | 4 | p02, p03, p13, p18 |
| alternativeto.net | 4 | p11, p12, p13, p14 |
| fortune.com | 3 | p01, p02, p18 |
| fitia.app | 3 | p13, p16, p17 |
| nutrola.app | 3 | p14, p15, p17 |
| macaron.im | 2 | p03, p13 |
| sourceforge.net | 2 | p04, p12 |
| feastgood.com | 2 | p13, p16 |
| fitbudd.com | 2 | p15, p16 |
| learnmuscles.com | 1 | p01 |
| positioniseverything.net | 1 | p02 |
| appstoretracker.com | 1 | p02 |

### By source type (answers citing at least one)

| Type | ChatGPT | Claude |
|---|---|---|
| App Store or Play Store or F-Droid listing | 14 | 12 |
| Code and open-source hosts (GitHub, SourceForge, Codeberg) | 7 | 4 |
| Review, comparison and listicle sites (many run by rival apps) | 5 | 13 |
| Reddit | 2 (p16, p17) | 0 |
| Product's own site or help center | 17 | 2 |
| macrosios.com | 0 | 0 |

## What this says

- The App Store listing is the most-cited source on both engines (14 ChatGPT answers, 12 Claude answers). Answers quote listing text such as "no account required", "Data Not Collected", app size and price. Our listing is the page most likely to be used.
- ChatGPT leans on the winner's own site (mynetdiary.com in 8 answers, cronometer.com in 6) and on GitHub for open-source apps (7 answers). Claude leans on comparison blogs: nutriscan.app (6), bgr.com (4), alternativeto.net (4), fortune.com (3), fitia.app (3), nutrola.app (3). Claude itself warns that several of these are written by rival apps.
- Privacy and no-account prompts (p04, p06, p12, p14) go to open-source apps (OpenNutriTracker, Waistline) because GitHub, F-Droid and SourceForge pages state "no account, local storage" in plain words. We say the same on macrosios.com but were never found.
- Reddit was cited in 2 ChatGPT answers (p16, p17) and ChatGPT's p02 text says Reddit discussions favor Cronometer and MacroFactor, with no link listed. Claude cited no Reddit page. In Jam's own audits (267 answers, 27 Nov 2026, B2B and devtool brands, different category), Reddit was second and YouTube first. YouTube links appeared in none of the 48 answers here.
- Search was not run on Google. The Claude and ChatGPT answers are the only evidence of what ranks.

## Pages that name rivals and not MACROS (from the answers)

- theroidapp.com/guides/best-myfitnesspal-alternatives (ChatGPT p11)
- hootfitness.com/blog/best-app-to-track-macros (ChatGPT p13)
- alternativeto.net lists for OpenNutriTracker, Cronometer, Lose It! and Bite Diary (Claude p11, p12, p13, p14)
- fortune.com best calorie counters, bgr.com 7 best food counter apps (Claude p01, p02, p03, p13, p18)
- nutriscan.app comparisons (Claude, 6 answers)
- heyproteinbuddy.app protein tracker comparison (ChatGPT p07)

These were not opened. They are the targets for a later outreach pass. Nothing was sent.
