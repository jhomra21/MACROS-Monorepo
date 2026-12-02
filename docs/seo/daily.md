# Daily SEO workflow

Make at most one SEO change per day. Every change must be backed by one Search Console number. Do not change a page because a change "usually helps."

## Read Search Console

Use the Windows preview browser's default profile and the `sc-domain:macrosios.com` property. Review:

- Performance for the last 28 days and the last 3 months
- Queries and Pages
- Page indexing
- URL Inspection, using the "Inspect any URL" box
- Links

When 28-day impressions reach 200, apply these query filters once:

- Comparisons: `\b(vs|versus|compare|compared|comparing|comparisons?|alternatives?|competitors?|instead of|replacements?|better than|difference between|switch from|switching from)\b`
- Long questions: `^(?:\S+\s+){7,}\S+$`
- Questions: `^(who|what|why|when|where|how|which|can|does|do|is|are|should)\b`

Pick one change in this order:

1. A sitemap page is not on Google and URL Inspection shows a visible cause.
2. A query has average position 4–20.
3. A page has impressions, no clicks, and average position at or better than 10.
4. Google or an AI answer shows a wrong fact.

If none applies, make no change and record that result.

## Weekly checks

Once a week, review Bing Webmaster Tools and its AI Performance report. Also run a signed-out Google check for `macros ios` and `macros app`.

Draft ideas for outside sites in [backlog.md](backlog.md). This workflow never posts or submits to another site.

## Ship and record

For a chosen change:

1. Run the web check and build, then `make lint-js`. Confirm Oxlint reports `Found 0 warnings and 0 errors`.
2. Deploy from `web/` with the documented deployment command. It builds, applies remote D1 migrations, and publishes, so deploy only with owner authorization.
3. From `web/`, run `bun run indexnow https://macrosios.com/changed/path/` with only the URLs that changed.
4. Fetch every changed URL live and verify its title, meta description, and relevant JSON-LD.
5. Commit the change and add one concise line to [log.md](log.md).
