import { describe, expect, it } from "vitest";
import { habitCompletionPercent, loggingConsistencyPercent, sleepRegularityLabel } from "./domain.js";

describe("Life Pulse (§12.2: explainable indicators, no hidden life score)", () => {
  it("logging consistency is a plain percentage of days logged", () => {
    expect(loggingConsistencyPercent(7, 7)).toBe(100);
    expect(loggingConsistencyPercent(0, 7)).toBe(0);
    expect(loggingConsistencyPercent(3, 7)).toBe(43);
  });

  it("habit completion is null rather than 0 when there's no data, so it never reads as a failure", () => {
    expect(habitCompletionPercent(0, 0)).toBeNull();
  });

  it("habit completion ignores days with no logs at all, only done vs skipped", () => {
    expect(habitCompletionPercent(5, 5)).toBe(50);
    expect(habitCompletionPercent(4, 1)).toBe(80);
  });

  it("sleep regularity labels low variance as regular", () => {
    expect(sleepRegularityLabel(30)).toBe("regular");
  });

  it("sleep regularity labels high variance as variable", () => {
    expect(sleepRegularityLabel(150)).toBe("variable");
  });
});
