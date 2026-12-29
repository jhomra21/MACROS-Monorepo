# Web Changes Log

Current history. Older records retain their original wording and dated limitations.

See the [web archive index](../docs/history/web/README.md) for every archived heading. See [plans](../docs/plans/README.md) for current obligations.

## December 29, 2026: discontinued Starbucks sandwich removed

Removed the Impossible Breakfast Sandwich from the restaurant menu data (PR #37), because it is not in Starbucks' current ordering menu; the other 29 Starbucks items are. The order finder's Starbucks pick at 500 calories is now the Double-Smoked Bacon, Cheddar & Egg Sandwich. App food search can still show a separate database entry for the old sandwich. Deployed from `a7236bd0`: food proxy version `140a9eb9` (rollback `75527b3d`), `macros-web` version `c9a746d5` (rollback `e8acf6cd`).

## December 28, 2026: fast food order finder page, Dutch Bros

Added `/tools/low-calorie-high-protein-fast-food/` with the finder, one food order per chain at 500 calories, Starbucks and Dutch Bros drink picks, and each source with the date it was read. Its one App Store badge sits by the results and goes through `/app?src=orderfinder`. The short address `/order` redirects to the page. Added Dutch Bros from its nutrition guide as the 14th chain, with each drink size in its row name so the app keeps every size. Its menu answers only searches that name Dutch Bros, so other searches are unchanged. The app's food search has it. Linked from the footer, Learn, `llms.txt`, and two guides. Built on a Mac and deployed December 28, 2026: `macros-web` version `e8acf6cd` (rollback `890662db`), food proxy version `75527b3d` (rollback `bb4da298`).

## December 28, 2026: order finder data and matching

Added the data and matching logic for a fast food order finder. It reads the restaurant menu tables that food search serves, so there is no second copy of the numbers. `src/lib/order-finder/` gives each row a kind and builds Chipotle and Five Guys orders, and `/menu-data/<chain>.json` is one file per chain. A menu row with no kind fails `bun test` and the build. CI now runs the web checks when the menu data changes. No page or navigation yet. Build is Mac-only and was not run here. No deployment.

## November 7, 2026: three blog posts published, with US units

The owner approved publishing the serving size, label calories, and protein posts. Publishing turns on the Blog index, its header and footer links, the RSS feed and link, and the posts in the sitemap, and their related links now resolve. The launch announcement stays a draft. The Blog index description, its social image subtitle, and the RSS description no longer promise release news.

Body weights now carry pounds (for example 80 kg (176 lb)), heights carry feet and inches, per-kilogram protein rates carry a per-pound form on first use, and the protein table shows pounds. Food portions a reader would weigh carry ounces. Nutrient grams and quoted app text stay in grams. The macro goals guide and its calculator figure caption and screenshot alt use the same units. Build is Mac-only and was not run here. No deployment.

## November 7, 2026: faster static delivery

Measured production from the Mac and Worker analytics. Every request, including images, CSS, and icons, invoked the Worker before the asset lookup, and hashed files revalidated on every use. Existing static files now skip the Worker on all hosts, while pages, feeds, forms, and every miss still run it, so www and workers.dev keep their redirects and a missing hashed file, including a `/media/` video, gets the revalidating 404 page instead of an immutable one. Media keeps its Worker-first Range handling. Hashed files are cached as immutable, alias-host static files are marked noindex, the stylesheet is inlined, the browser form scripts use zod/mini (client chunk 90 KB to 21 KB), and the Worker is minified with a current compatibility date. CI now runs the Worker tests. HTML is still served without an ETag; turning off Email Obfuscation is an owner dashboard decision.

Check, Worker tests, build, deploy dry run, lint, the local routing matrix, and form E2E passed. No deployment. See the [performance evidence](../docs/evidence/web-perf/README.md).

## November 7, 2026: privacy page describes website analytics

The privacy page said the website had no analytics SDKs. The site uses Cloudflare Web Analytics, so the page now has a "Website analytics" section that says what the beacon collects, links Cloudflare's documentation, and limits the no-analytics claim to the app. Effective date is November 7, 2026. No deployment.

## November 5, 2026: shorter copy and an earlier mobile phone

Reviewed thirteen iPhone app websites at mobile and desktop widths. Rewrote the home copy and About and Support intros. Mobile now shows the food diary before the waitlist form; desktop keeps them side by side. Visible home copy fell from 886 to 718 words. Prices, legal bodies, the guide article, native transitions, and the launch flag are unchanged. Fixed narrow-header and tablet screenshot-track overflow found during checks.

Local browser, SEO, social-image, build, and lint checks passed. Home retained Lighthouse 100 in all four categories on mobile and desktop. No deployment. See the [research](../docs/research/app-website-patterns.md) and [copy comparison and evidence](../docs/evidence/web-copy/README.md).
