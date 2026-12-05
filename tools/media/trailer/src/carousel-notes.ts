/** Shared sources.md helpers for the carousel data files. */

export const OFF_CREDIT = "Photo: Open Food Facts contributors, CC BY-SA";

export const OFF_LABEL_CREDIT = "Label photo: Open Food Facts contributors, CC BY-SA";

/** Slide 3's source line for a still captured from MACROS (release/1.3 Debug, MACROS_FIXTURE_PRO=1, demo day). */
export const APP_STILL = (what: string) => `Slide 3 is a real screenshot of MACROS (release/1.3 Debug, MACROS_FIXTURE_PRO=1, demo day, captured 2026-12-04): ${what}.`;

/** The ten hooks written from hooks.md, the chosen one first. */
export const hookCandidates = (hooks: readonly string[]) => ["", "## Hook candidates (hooks.md)", "", ...hooks.map((hook, i) => `${i + 1}. ${hook}`)].join("\n");
