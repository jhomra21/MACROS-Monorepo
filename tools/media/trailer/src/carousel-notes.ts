/** Shared sources.md helpers for the carousel data files. */

export const OFF_CREDIT = "Photo: Open Food Facts contributors, CC BY-SA";

export const OFF_LABEL_CREDIT = "Label photo: Open Food Facts contributors, CC BY-SA";

/** Slide 3's source line for a still captured from MACROS (release/1.3 Debug, MACROS_FIXTURE_PRO=1, demo day). */
export const APP_STILL = (what: string) => `Slide 3 is a real screenshot of MACROS (release/1.3 Debug, MACROS_FIXTURE_PRO=1, demo day, captured 2026-12-04): ${what}.`;

/** How the 2026-12-12 camera frames were recorded. */
export const CAMERA_TAKE = "Recorded 2026-12-12 on main (c179cb7f) Debug with MACROS_UI_FIXTURE=1 and MACROS_FIXTURE_PRO=1 (demo day, 9:41 status bar) on the media iPhone 18 Pro Max simulator; the photo was added to the simulator's Photos and picked with Choose a Photo in the MACROS camera sheet.";

/** The ten hooks written from hooks.md, the chosen one first. */
export const hookCandidates = (hooks: readonly string[]) => ["", "## Hook candidates (hooks.md)", "", ...hooks.map((hook, i) => `${i + 1}. ${hook}`)].join("\n");
