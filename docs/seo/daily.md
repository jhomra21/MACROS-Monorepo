# Daily SEO workflow

Make at most one SEO change per day. Every change must be backed by one Search Console number or one AI-answer row in `aeo/daily.csv`. Do not change a page because a change "usually helps."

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

## AI answers, every run

The method is the openaeo audit in [aeo/report.md](aeo/report.md). Baseline 2026-12-08: MACROS named in 0 of 48 discovery answers; 8 of 10 branded answers described a different "Macros" app (JosmanTek, macros.app).

Ask 4 questions from [aeo/prompts.md](aeo/prompts.md), in order, starting after the last id in [aeo/daily.csv](aeo/daily.csv) (after p24, start again at p01), so all 24 come round every 6 runs. Ask each one on both engines in the Windows preview browser's default profile, in a tab you open and close yourself:

- Use a new address for every question and attempt (`&q=<id>-<n>`). Navigating to the same address does not start a new chat. Before reading an answer, check that the page shows this question and not the previous one.
- ChatGPT: `https://chatgpt.com/?temporary-chat=true&q=<id>-<n>`, model 6.2 Medium. Type into `.ProseMirror` (there is no `#prompt-textarea`) and press Enter. Wait until the stop button is gone and the answer length is unchanged over two checks 3 seconds apart. The answer is the text of `main` after "ChatGPT said:".
- Claude: `https://claude.ai/new?incognito&q=<id>-<n>`. Open a new tab for each Claude question and close it afterwards: on 2026-12-14 a new address in the same tab kept the previous incognito chat. Type into `.ProseMirror` and press Enter, with the same wait. The answer is the last `[data-testid="assistant-message"]` (it was `.font-claude-response` before 2026-12-13). "Already connected" (a connector) is not a mention. Claude sometimes answers p05, p07, p08 and p24 with code; record that as `code listing` in the note.
- Add one row per answer to `aeo/daily.csv`: `date,engine,id,named,cited,recommended,first_pick,note`. Named means the answer names this app (MACROS: Nutrition Tracker, macrosios.com, or clearly this iPhone app). The word "macros" and other apps called Macros (JosmanTek's macros.app, My Macros+, MacrosFirst) do not count; note a mix-up in `note`. Cited means a macrosios.com or MACROS App Store link is in the answer. Keep the answers and their links in `aeo/daily/<date>-<engine>.json`.
- Any answer that names MACROS: check it against [aeo/accuracy.md](aeo/accuracy.md) and the live site. A wrong fact is change 4 below.
- A first pick that is not in [aeo/brand.json](aeo/brand.json) goes in [backlog.md](backlog.md) for the next full audit.
- A question where AI recommends no app on both engines in two runs in a row: answer it in the first two sentences of the macrosios.com page that owns it (change 5).
- Every 4 weeks (next: 2027-01-05), and after a change meant to move AI answers (a new comparison page, the App Store description update, a directory listing going live), run the full audit again with the openaeo skill on the same prompts and `brand.json`, and add the new numbers under the old ones in `aeo/report.md`.
## Pick the change

Pick one change in this order:

1. A sitemap page is not on Google and URL Inspection shows a visible cause.
2. A query has average position 4–20.
3. A page has impressions, no clicks, and average position at or better than 10.
4. Google or an AI answer shows a wrong fact about MACROS: state the fact plainly on the page that owns it.
5. A buyer question from `aeo/prompts.md` where AI recommended no app two runs in a row: answer it in the first two sentences of the page that owns it.

If none applies, make no change and record that result.

## Weekly checks

Once a week, on Mondays:

- Review Bing Webmaster Tools for `https://macrosios.com/`: Search Performance, AI Performance, Sitemaps (last crawl and URLs discovered), and URL Inspection for any sitemap page Bing has not indexed. If the sitemap's last crawl is more than 14 days old, resubmit it there. Submit every sitemap page Bing's URL Inspection shows as not indexed through Bing's URL Submission (owner-approved 2026-12-10; quota 100 URLs a day), and record the count in the log line.
- Run signed-out searches on Google, Bing, and Brave (`search.brave.com`) for `macros ios`, `macros app`, and `site:macrosios.com`. Brave runs its own index and has no site-owner console, so these searches are the only Brave check. Record where macrosios.com ranks for each brand query and which pages each `site:` search lists.

Put the weekly numbers in the day's log line.

Draft ideas for outside sites in [backlog.md](backlog.md). Apart from Bing URL Submission for this site's own pages, this workflow never posts or submits to another site.

## Ship and record

For a chosen change:

1. Run the web check and build, then `make lint-js`. Confirm Oxlint reports `Found 0 warnings and 0 errors`.
2. Deploy from `web/` with the documented deployment command. It builds, applies remote D1 migrations, and publishes, so deploy only with owner authorization.
3. From `web/`, run `bun run indexnow https://macrosios.com/changed/path/` with only the URLs that changed.
4. Fetch every changed URL live and verify its title, meta description, and relevant JSON-LD.
5. Commit the change and add one concise line to [log.md](log.md).
