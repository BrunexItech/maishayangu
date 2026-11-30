import { describe, expect, it } from "vitest";
import { computeActivityMinutesTrend, computeMoodTrend, computeSleepDurationTrend, computeWeightTrend } from "./trends.js";

const now = new Date("2026-11-30T12:00:00Z");
const daysAgo = (n: number) => new Date(now.getTime() - n * 24 * 60 * 60 * 1000);

describe("computeWeightTrend (Health Intelligence / Trend Detection)", () => {
  it("reports not enough data with fewer than 3 readings in a window", () => {
    const result = computeWeightTrend([{ kg: 70, measuredAt: daysAgo(1) }], now);
    expect(result.hasEnoughData).toBe(false);
    expect(result.direction).toBeNull();
  });

  it("detects an increasing trend without naming a cause or diagnosis", () => {
    const readings = [
      { kg: 60, measuredAt: daysAgo(12) },
      { kg: 60.5, measuredAt: daysAgo(10) },
      { kg: 61, measuredAt: daysAgo(8) },
      { kg: 70, measuredAt: daysAgo(5) },
      { kg: 71, measuredAt: daysAgo(3) },
      { kg: 72, measuredAt: daysAgo(1) },
    ];
    const result = computeWeightTrend(readings, now);
    expect(result.hasEnoughData).toBe(true);
    expect(result.direction).toBe("increasing");
    expect(result.changeFraction).toBeGreaterThan(0.1);
  });

  it("reports stable when the swing is under 10%", () => {
    const readings = [
      { kg: 70, measuredAt: daysAgo(12) },
      { kg: 70.2, measuredAt: daysAgo(9) },
      { kg: 69.8, measuredAt: daysAgo(8) },
      { kg: 70.1, measuredAt: daysAgo(5) },
      { kg: 69.9, measuredAt: daysAgo(3) },
      { kg: 70.3, measuredAt: daysAgo(1) },
    ];
    const result = computeWeightTrend(readings, now);
    expect(result.direction).toBe("stable");
  });
});

describe("computeSleepDurationTrend", () => {
  it("detects a decreasing trend across two windows of 3+ nights", () => {
    const nights = [
      { durationMinutes: 480, wakeDate: daysAgo(13) },
      { durationMinutes: 470, wakeDate: daysAgo(11) },
      { durationMinutes: 460, wakeDate: daysAgo(9) },
      { durationMinutes: 360, wakeDate: daysAgo(5) },
      { durationMinutes: 350, wakeDate: daysAgo(3) },
      { durationMinutes: 340, wakeDate: daysAgo(1) },
    ];
    const result = computeSleepDurationTrend(nights, now);
    expect(result.hasEnoughData).toBe(true);
    expect(result.direction).toBe("decreasing");
  });
});

describe("computeMoodTrend", () => {
  it("needs at least 3 entries per window", () => {
    const entries = [
      { scaleValue: 4, occurredAt: daysAgo(10) },
      { scaleValue: 2, occurredAt: daysAgo(1) },
    ];
    expect(computeMoodTrend(entries, now).hasEnoughData).toBe(false);
  });
});

describe("computeActivityMinutesTrend", () => {
  it("compares total minutes across distinct active days, not raw log rows", () => {
    const logs = [
      { durationMinutes: 30, occurredAt: daysAgo(12) },
      { durationMinutes: 30, occurredAt: daysAgo(10) },
      { durationMinutes: 30, occurredAt: daysAgo(8) },
      { durationMinutes: 10, occurredAt: daysAgo(5) },
      { durationMinutes: 10, occurredAt: daysAgo(3) },
      { durationMinutes: 10, occurredAt: daysAgo(1) },
    ];
    const result = computeActivityMinutesTrend(logs, now);
    expect(result.hasEnoughData).toBe(true);
    expect(result.direction).toBe("decreasing");
  });

  it("is insufficient with fewer than 3 distinct active days in a window even with many log rows on one day", () => {
    const logs = [
      { durationMinutes: 10, occurredAt: daysAgo(1) },
      { durationMinutes: 10, occurredAt: daysAgo(1) },
      { durationMinutes: 10, occurredAt: daysAgo(1) },
      { durationMinutes: 30, occurredAt: daysAgo(10) },
      { durationMinutes: 30, occurredAt: daysAgo(9) },
      { durationMinutes: 30, occurredAt: daysAgo(8) },
    ];
    expect(computeActivityMinutesTrend(logs, now).hasEnoughData).toBe(false);
  });
});
