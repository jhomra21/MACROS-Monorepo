<!--
Failure modes to account for before implementation:
- Virtualized scrolling can surface the same row repeatedly; dedupe by normalized created + caption.
- TikTok uses a narrow no-break space before AM/PM; normalize it before date parsing and matching.
- Metrics may be abbreviated (for example 1.2K); parse K/M suffixes into numeric counts.
- Created dates omit the year; resolve against the run year and use the prior year when the result is in the future, including Dec-to-Jan rollover.
- Captions can be edited or truncated, breaking a prefix match; retain a conservative prefix match and add unmatched posts rather than silently replacing history.
- Posts removed from Studio will not appear in an extract; do not delete historical CSV rows just because they were absent.
- Repeated scoring can overwrite snapshots or add duplicates; only fill empty metric cells and write a deduplicated, stable CSV.
- TSV captions can contain tabs/newlines; extraction sanitizes those and TSV parsing must preserve the known field layout.
- Date strings can be malformed or unrecognized; skip invalid extracted rows instead of fabricating dates.
- Metrics can be blank or malformed; treat them as unavailable and never record a fabricated zero.
- CSV values can include commas, quotes, and newlines; encode fields with standard CSV quoting and parse quoted fields.
- Input ordering may differ from the canonical CSV; deduplicate before matching, then sort output chronologically.
- The test must not touch the real posts.csv; operate on a temporary copy and verify the second run is byte-identical.
- If a post has not crossed a snapshot age boundary, leave its metric cells empty; snapshot only the first eligible run.
- If fewer than 14 posts have 72-hour views, use all available posts for the account median; if none exist, report an unavailable median without dividing by zero.
-->
