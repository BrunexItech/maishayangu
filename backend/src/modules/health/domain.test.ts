import { describe, expect, it } from "vitest";
import { computeSleepSession, localDateFromUtc } from "./domain.js";

describe("sleep sessions crossing midnight are attributed to the wake date (§9.4)", () => {
  it("attributes a session that starts before midnight and ends after it to the wake (end) date", () => {
    // Started 23:00 Nairobi (UTC+3) on the 1st = 20:00 UTC on the 1st.
    // Ended 06:00 Nairobi on the 2nd = 03:00 UTC on the 2nd.
    const result = computeSleepSession({
      startedAtIso: "2026-11-01T20:00:00.000Z",
      endedAtIso: "2026-11-02T03:00:00.000Z",
      utcOffsetMinutes: 180,
    });
    expect(result.wakeDateLocal).toBe("2026-11-02");
    expect(result.durationMinutes).toBe(7 * 60);
  });

  it("computes duration correctly even though the UTC calendar date also changed", () => {
    const result = computeSleepSession({
      startedAtIso: "2026-11-01T21:30:00.000Z",
      endedAtIso: "2026-11-02T04:45:00.000Z",
      utcOffsetMinutes: 180,
    });
    expect(result.durationMinutes).toBe(7 * 60 + 15);
  });

  it("attributes a nap that doesn't cross midnight to the same local date", () => {
    const result = computeSleepSession({
      startedAtIso: "2026-11-01T10:00:00.000Z",
      endedAtIso: "2026-11-01T11:30:00.000Z",
      utcOffsetMinutes: 180,
    });
    expect(result.wakeDateLocal).toBe("2026-11-01");
  });

  it("rejects an end time before the start time", () => {
    expect(() =>
      computeSleepSession({
        startedAtIso: "2026-11-02T03:00:00.000Z",
        endedAtIso: "2026-11-01T20:00:00.000Z",
        utcOffsetMinutes: 180,
      }),
    ).toThrow();
  });
});

describe("local date attribution for daily totals (§9.3)", () => {
  it("rolls over at local midnight, not UTC midnight", () => {
    // 2026-11-01T22:00:00Z + 3h offset = 2026-11-02T01:00:00 local.
    expect(localDateFromUtc("2026-11-01T22:00:00.000Z", 180)).toBe("2026-11-02");
    // Same UTC timestamp with no offset is still the 1st.
    expect(localDateFromUtc("2026-11-01T22:00:00.000Z", 0)).toBe("2026-11-01");
  });
});
