# Website

- Use Bun and frozen lockfiles. See [setup](../docs/development/setup.md) and [validation](../docs/development/validation.md).
- Run `bun run check` for Wrangler types, Astro checks, and TypeScript. Oxlint does not validate Astro template semantics.
- Run `bun run build` on macOS when checking social-image output. The generator uses macOS Helvetica; Linux CI runs check, not build.
- Never run deploy as validation: it builds, applies remote D1 migrations, and publishes. Remote migrations and deployment require authorization.
- Keep wrangler.jsonc tooling for dev/deploy. Do not run cf init/dev/build/deploy while the cf Astro limitation remains.
- Long-form copy in guides, blog, and other pages always gets an unslop pass before shipping, without waiting to be asked.
- Never talk MACROS down or sell a competitor in site copy (owner rule). Lead with what MACROS does well. State real requirements, such as iPhone and iOS 26, once as plain facts, without calling the app small, limited, or unable to replace another app. Do not volunteer features it lacks, such as importing from other apps, and never imply it has them.
- Read competitor app sizes, ads, and plan facts from their official US App Store pages and date the check.
- Cite primary sources for health/nutrition figures. App behavior claims must match current code.
- Illustrate guides with real app screenshots from `src/assets/app-images/` or authorized fresh media-simulator captures.
- Use static inline SVG or HTML/CSS diagrams, with no extra client JavaScript for illustrations.
- Give numbers and math a visual explainer wherever they appear on the site, and lean toward more visuals rather than fewer: a static HTML/CSS or inline SVG diagram (in articles, placed with a `<!-- visual:... -->` marker as described in [SEO](SEO.md)) rather than a bare table or prose math. Every number stays as real text.
- State prices on `/pro/` only (owner rule). No other page, guide, post, structured data, or `llms.txt` states an amount, for MACROS or a competitor; link to `/pro/` instead. Saying a feature is free, and a structured-data offer of 0, are fine. Keep the prices on `/pro/` plain, with no cost-over-time or savings charts.
- Follow [SEO](SEO.md); preserve support/waitlist privacy and retention behavior when changing forms.
- Keep README screenshots and `docs/app-store/` creative assets. Raw captures belong in ignored build/evidence; tracked evidence follows the root 2 MiB/five-image policy.
