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
