import { describe, expect, it } from "vitest";
import {
  detectBreakfastSkipping,
  detectIrregularMealLogging,
  detectLowActivity,
  detectLowHydration,
  detectShortSleep,
} from "./recommendations.js";

describe("detectBreakfastSkipping", () => {
  it("says nothing with fewer than 4 meal-logged days", () => {
    expect(detectBreakfastSkipping(0, 3)).toBeNull();
  });

  it("flags when breakfast is logged less than half the time", () => {
    const result = detectBreakfastSkipping(1, 5);
    expect(result?.id).toBe("breakfast_skipping");
    expect(result?.basis).toContain("1 of 5");
  });

  it("says nothing when breakfast is logged at least half the time", () => {
    expect(detectBreakfastSkipping(3, 5)).toBeNull();
  });
});

describe("detectLowHydration", () => {
  it("says nothing with fewer than 3 days of hydration data", () => {
    expect(detectLowHydration(2, 500)).toBeNull();
  });

  it("flags an average below the general 2000ml guidance", () => {
    const result = detectLowHydration(5, 1200);
    expect(result?.id).toBe("low_hydration");
    expect(result?.body).toContain("general information");
  });

  it("says nothing when the average already meets general guidance", () => {
    expect(detectLowHydration(5, 2200)).toBeNull();
  });
});

describe("detectShortSleep", () => {
  it("flags an average under 6 hours with at least 3 logged nights", () => {
    const result = detectShortSleep(4, 300);
    expect(result?.id).toBe("short_sleep");
  });

  it("says nothing at or above 6 hours", () => {
    expect(detectShortSleep(4, 420)).toBeNull();
  });
});

describe("detectLowActivity", () => {
  it("flags under 90 minutes logged in the last 7 days", () => {
    const result = detectLowActivity(2, 40);
    expect(result?.id).toBe("low_activity");
  });

  it("says nothing with no activity logged at all (insufficient data, not a verdict)", () => {
    expect(detectLowActivity(0, 0)).toBeNull();
  });

  it("says nothing at or above the 90-minute threshold", () => {
    expect(detectLowActivity(3, 120)).toBeNull();
  });
});

describe("detectIrregularMealLogging", () => {
  it("flags sparse logging (1 day) distinctly from zero logging", () => {
    expect(detectIrregularMealLogging(1)?.id).toBe("irregular_meal_logging");
    expect(detectIrregularMealLogging(0)).toBeNull();
  });

  it("says nothing once logging is reasonably regular", () => {
    expect(detectIrregularMealLogging(4)).toBeNull();
  });
});
