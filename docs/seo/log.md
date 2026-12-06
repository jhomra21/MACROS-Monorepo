# SEO log

## 2026-12-02 baseline and round 1

Search Console, domain property `sc-domain:macrosios.com`, 28 days through about November 30: 0 clicks, 464 impressions, average position 15.7. Indexing: 16 indexed and 6 not indexed, comprising 2 pages with redirects, 2 alternates with canonicals, and 2 crawled but not indexed. External links: 0.

Top pages: `/blog/serving-size-vs-whole-package/` had 286 impressions at position 6.9; `/` had 65 at 11.0; `/guides/how-to-set-macro-goals/` had 40 at 39.2; `/blog/protein-per-day-build-muscle/` had 30 at 60.6; `/blog/label-calories-4-4-9/` had 22 at 24.6. About, support, privacy, what-is-macros, learn, terms, and calorie-counter-no-account had 6, 6, 6, 5, 5, 4, and 3 impressions respectively.

Top query patterns: whole-package calories questions had 23 and 7 impressions at positions 7.6 and 8.3; protein-to-gain-muscle queries included 8 impressions around position 70; "macros apple" had 5 at 22; brand queries included "macros ios" at 4 impressions and position 3.2, "ios macros" at 4 and 9.0, and "macro ios" at 3 and 5.3. 4-4-9/FDA queries appeared around positions 49–97; macro-goal queries around 76–77; "free macro app for iphone" at 63.

Round 1 shipped:

- The whole-package post now answers the 3 × 300 calorie question with 900 calories and gives the matching protein example, backed by a visual explainer.
- The home title and description now use "MACROS for iPhone" and "iOS macro tracker."
- The 4-4-9 post leads with FDA's 4, 4, and 9 calories-per-gram factors.
- The protein post leads with the cited daily muscle-building range.
- The App Store listing URL is present in Organization `sameAs`; `site.appStore.live` is true.
- Added this workflow, backlog, log, and sitemap crawler.

The live sitemap currently lists the same public page and published-article routes found on `origin/main`; comparison of representative live pages and sitemap did not identify an additional unreleased public route in this round.

Round 2: 28-day Search Console showed about 30 impressions at positions 7.0–8.3 for whole-package calorie and protein questions on `/blog/serving-size-vs-whole-package/`, which had 286 impressions and 0 clicks; added a serving-size calculator, linked it from Learn, and clarified the FDA calorie-factor rule.

2026-12-03: 28 days 0 clicks, 499 impressions (464 yesterday), average position 15.8 (15.7); whole-package query 25 impressions at 7.9 plus 7 at 8.3, page 309 at 7.2; home 72 at 10.6; indexing 17 indexed and 5 not (2 redirects, 2 canonical alternates, 1 crawled-not-indexed which is /rss.xml); external links 1 (github.com). URL Inspection: /tools/serving-size-calculator/ unknown to Google (shipped yesterday), indexing requested. Shipped nothing: every position 4–20 query maps to pages changed on 2026-12-02 that Google has not recrawled yet.

2026-12-04: 28 days 1 click (0 yesterday), 537 impressions (499), CTR 0.2%, average position 16.7 (15.8); 3 months identical because data starts November 5. Whole-package query 26 impressions at 8.0 plus 7 at 8.3, page 327 at 7.3; home 79 at 11.3 with the first click. Indexing 17 indexed and 5 not (unchanged; report last updated November 29); URL Inspection shows /tools/serving-size-calculator/, /pro/, and /blog/ on Google, so every sitemap URL is indexed. External links 1 (github.com); internal 132. First query-filter pass (over 200 impressions): no comparison queries; long and question queries are the whole-package, protein, and macro-goal questions above. Shipped nothing: position 4–20 queries map to pages changed on 2026-12-02 that Google has not recrawled (last crawls November 25–30), except "macros 40 protein 30 30" on the macro-goals guide at 15.0 with 1 impression, too thin to act on.

2026-12-04 weekly baseline (owner asked): Bing Webmaster Tools 0 clicks, 0 impressions and 0 AI citations from November 11 to December 2; sitemap.xml last submitted and crawled November 18 with 16 URLs. Brave: `site:macrosios.com` lists the macro-goals guide; macrosios.com is not in the first results for `macros ios` or `macros app`. Signed-out Bing results did not load in the preview browser, so Bing ranking is unrecorded. Added Bing and Brave to the Monday checks in daily.md.

2026-12-05: 28 days 1 click (1 yesterday), 570 impressions (537), CTR 0.2%, average position 16.5 (16.7); 3 months identical (data starts November 5). Whole-package query 26 impressions at 8.0 plus 7 at 8.3, page 340 at 7.3 (last crawled November 30, so the December 2 changes are not yet seen; indexing requested today); home 88 at 10.8 with 1 click (recrawled December 3, after the December 2 title change, so its effect is not yet in the data); brand queries "macros ios" 4 at 3.2, "ios macros" 4 at 9.0, "macro ios" 3 at 5.3. Indexing 17 indexed and 5 not (unchanged; report last updated November 29). External links 1 (github.com); internal 132. Shipped nothing: position 4–20 queries map to the whole-package page (awaiting recrawl) or the home page (recrawled too recently to measure); /what-is-macros/ has 7 impressions at 9.4 and 0 clicks, too few to act on; the 40/30/30 backlog item is still at 1 impression.

2026-12-06: 28 days 1 click (1 yesterday), 608 impressions (570), CTR 0.2%, average position 16.3 (16.5); 3 months identical (data starts November 5; latest data December 4). Whole-package query 26 impressions at 8.0 plus 7 at 8.3, page 349 at 7.4 (recrawled December 5 after yesterday's indexing request, so the December 2 changes are not yet in the data); home 107 at 11.3 with 1 click (recrawled December 3); brand queries "macro ios" 5 at 6.0, "ios macros" 5 at 8.4, "macros ios" 4 at 3.2, "macros apple" 5 at 22.2. Indexing 17 indexed and 5 not (unchanged; report last updated November 29); sitemap.xml read December 6 with 18 discovered pages, all previously confirmed on Google. External links 1 (github.com); internal 132. Shipped nothing: position 4–20 queries map to the whole-package page (recrawled December 5, too recent to measure) or the home page (recrawled December 3, too recent); /tools/serving-size-calculator/ (8 impressions at 6.8), /what-is-macros/ (8 at 9.4) and /about/ (6 at 9.0) have impressions and no clicks but too few to act on; the 40/30/30 backlog item is still at 1 impression. Sunday, so no weekly Bing/Brave checks.
