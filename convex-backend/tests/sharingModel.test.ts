import { describe, expect, it } from "bun:test";

import {
  assertCurrentDayKey,
  assertValidRecognition,
  assertValidSnapshot,
  canonicalPairKey,
  closeIntervalEndDay,
  isDayVisibleFromIntervals,
  normalizeDisplayName,
} from "../convex/sharingModel";

describe("sharing model privacy rules", () => {
  it("canonicalizes profile pairs and blocks self relationships", () => {
    expect(canonicalPairKey("b", "a")).toBe("a:b");
    expect(() => canonicalPairKey("a", "a")).toThrow("Cannot share");
  });

  it("hides the current day when an interval has been closed", () => {
    expect(
      isDayVisibleFromIntervals("2026-05-06", "2026-05-06", [
        { startDay: "2026-05-01", endDay: "2026-05-05" },
      ]),
    ).toBe(false);
  });

  it("keeps prior allowed days visible while excluding disabled gaps", () => {
    const intervals = [
      { startDay: "2026-05-01", endDay: "2026-05-05" },
      { startDay: "2026-05-10" },
    ];

    expect(isDayVisibleFromIntervals("2026-05-04", "2026-05-12", intervals)).toBe(true);
    expect(isDayVisibleFromIntervals("2026-05-07", "2026-05-12", intervals)).toBe(false);
    expect(isDayVisibleFromIntervals("2026-05-12", "2026-05-12", intervals)).toBe(true);
  });

  it("closes same-day disables at the previous day for visibility", () => {
    expect(closeIntervalEndDay("2026-05-06")).toBe("2026-05-05");
  });
});

describe("sharing input validation", () => {
  it("normalizes display names", () => {
    expect(normalizeDisplayName("  Juan   R  ")).toBe("Juan R");
    expect(() => normalizeDisplayName("")).toThrow("Display name");
  });

  it("bounds snapshot payloads broadly", () => {
    expect(() =>
      assertValidSnapshot({
        day: "2026-05-06",
        timeZoneId: "America/Los_Angeles",
        calories: 1200,
        protein: 100,
        fat: 50,
        carbs: 140,
        entryCount: 3,
      }),
    ).not.toThrow();

    expect(() =>
      assertValidSnapshot({
        day: "2026-05-06",
        timeZoneId: "America/Los_Angeles",
        calories: 50_001,
        protein: 100,
        fat: 50,
        carbs: 140,
        entryCount: 3,
      }),
    ).toThrow("calories");
  });

  it("rejects invalid calendar day keys", () => {
    expect(() =>
      assertValidSnapshot({
        day: "2026-02-31",
        timeZoneId: "America/Los_Angeles",
        calories: 1200,
        protein: 100,
        fat: 50,
        carbs: 140,
        entryCount: 3,
      }),
    ).toThrow("Day must be yyyy-MM-dd.");
  });

  it("accepts optional goals and rejects goals outside finite bounds", () => {
    const valid = {
      day: "2026-05-06",
      timeZoneId: "UTC",
      calories: 1200,
      protein: 100,
      fat: 50,
      carbs: 140,
      entryCount: 3,
      calorieGoal: 0,
      proteinGoal: 50_000,
      carbsGoal: 200,
      fatGoal: 70,
    };

    expect(() => assertValidSnapshot(valid)).not.toThrow();
    expect(() => assertValidSnapshot({ ...valid, calorieGoal: -1 })).toThrow("calorieGoal");
    expect(() => assertValidSnapshot({ ...valid, proteinGoal: 50_001 })).toThrow("proteinGoal");
    expect(() => assertValidSnapshot({ ...valid, carbsGoal: Number.NaN })).toThrow("carbsGoal");
    expect(() => assertValidSnapshot({ ...valid, fatGoal: Number.POSITIVE_INFINITY })).toThrow("fatGoal");
  });

  it("limits dashboard day keys to the server-current window", () => {
    const now = new Date("2026-05-07T12:00:00.000Z");
    expect(() => assertCurrentDayKey("2026-05-06", now)).not.toThrow();
    expect(() => assertCurrentDayKey("2026-05-07", now)).not.toThrow();
    expect(() => assertCurrentDayKey("2026-05-08", now)).not.toThrow();
    expect(() => assertCurrentDayKey("2026-05-05", now)).toThrow("Dashboard is current-day only.");
  });
});

describe("recognition validation", () => {
  const day = "2026-11-28";

  it("accepts every known badge, streaks at the bounds, and either field alone", () => {
    for (const badgeDays of [7, 30, 90, 180, 365]) expect(() => assertValidRecognition({ day, badgeDays })).not.toThrow();
    expect(() => assertValidRecognition({ day, streakDays: 0 })).not.toThrow();
    expect(() => assertValidRecognition({ day, streakDays: 3660 })).not.toThrow();
    expect(() => assertValidRecognition({ day })).not.toThrow();
  });

  it("allows a badge above the current streak because badges outlive a broken streak", () => {
    expect(() => assertValidRecognition({ day, badgeDays: 365, streakDays: 3 })).not.toThrow();
  });

  it("rejects unknown badges and unbounded or non-integer streaks", () => {
    for (const badgeDays of [0, 1, 8, 31, 366, -7, 7.5, Number.NaN, Infinity]) {
      expect(() => assertValidRecognition({ day, badgeDays })).toThrow("badgeDays");
    }

    for (const streakDays of [-1, 3661, 1.5, Number.NaN, Infinity, 1e12]) {
      expect(() => assertValidRecognition({ day, streakDays })).toThrow("streakDays");
    }
  });

  it("rejects malformed days", () => {
    expect(() => assertValidRecognition({ day: "2026-02-30", streakDays: 1 })).toThrow("Day must be");
    expect(() => assertValidRecognition({ day: "today", streakDays: 1 })).toThrow("Day must be");
  });
});
