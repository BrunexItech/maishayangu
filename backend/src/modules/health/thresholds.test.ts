import { describe, expect, it } from "vitest";
import {
  classifyBloodPressure,
  classifyGlucose,
  classifySpo2,
  classifyTemperature,
  classifyWeightOrWaist,
  detectHighTrend,
} from "./thresholds.js";

describe("blood pressure classification (§7.1 draft table)", () => {
  it("is typical below 120/80", () => {
    expect(classifyBloodPressure(110, 70).band).toBe("typical");
    expect(classifyBloodPressure(110, 70).message).toBeNull();
  });

  it("is raised in the 120-139 / 80-89 band", () => {
    expect(classifyBloodPressure(125, 82).band).toBe("raised");
    expect(classifyBloodPressure(125, 82).emergency).toBe(false);
  });

  it("is high at 140/90 without being an emergency", () => {
    const result = classifyBloodPressure(140, 90);
    expect(result.band).toBe("high");
    expect(result.emergency).toBe(false);
  });

  it("triggers the emergency message at 180/120, mentioning 999/112 and Red Cross 1199", () => {
    const result = classifyBloodPressure(182, 100);
    expect(result.emergency).toBe(true);
    expect(result.message).toContain("999 or 112");
    expect(result.message).toContain("1199");
  });

  it("triggers on diastolic alone reaching 120, even if systolic is lower", () => {
    expect(classifyBloodPressure(150, 121).emergency).toBe(true);
  });

  it("never uses diagnostic language like 'hypertension'", () => {
    const result = classifyBloodPressure(182, 100);
    expect(result.message?.toLowerCase()).not.toContain("hypertension");
    expect(result.message?.toLowerCase()).not.toContain("you have");
  });
});

describe("glucose classification (§7.1: fasting vs random differ)", () => {
  it("fasting: typical 3.9-5.5", () => {
    expect(classifyGlucose(4.5, "fasting").band).toBe("typical");
  });

  it("fasting: raised 5.6-6.9", () => {
    expect(classifyGlucose(6.0, "fasting").band).toBe("raised");
  });

  it("fasting: high at 7.0+", () => {
    expect(classifyGlucose(7.2, "fasting").band).toBe("high");
    expect(classifyGlucose(7.2, "fasting").emergency).toBe(false);
  });

  it("random: high threshold is 11.1, not the fasting 7.0", () => {
    expect(classifyGlucose(8.0, "random").band).toBe("typical");
    expect(classifyGlucose(11.5, "random").band).toBe("high");
  });

  it("emergency low below 3.0 regardless of context", () => {
    expect(classifyGlucose(2.5, "fasting").emergency).toBe(true);
    expect(classifyGlucose(2.5, "random").emergency).toBe(true);
  });

  it("non-emergency low-sugar guidance between 3.0 and 3.9", () => {
    const result = classifyGlucose(3.5, "fasting");
    expect(result.band).toBe("low");
    expect(result.emergency).toBe(false);
  });

  it("emergency high at 16.7 or above regardless of context", () => {
    expect(classifyGlucose(17.0, "fasting").emergency).toBe(true);
    expect(classifyGlucose(17.0, "random").emergency).toBe(true);
  });
});

describe("SpO2 classification (§7.1)", () => {
  it("typical 95-100", () => expect(classifySpo2(97).band).toBe("typical"));
  it("below 92 is an emergency", () => expect(classifySpo2(90).emergency).toBe(true));
  it("below 88 is an emergency", () => expect(classifySpo2(85).emergency).toBe(true));
  it("93-94 is a non-emergency raised/low flag", () => {
    const result = classifySpo2(93);
    expect(result.emergency).toBe(false);
    expect(result.band).not.toBe("typical");
  });
});

describe("temperature classification (§7.1)", () => {
  it("typical 36.1-37.5", () => expect(classifyTemperature(36.8).band).toBe("typical"));
  it("38+ is a fever, not an emergency", () => {
    const result = classifyTemperature(38.5);
    expect(result.band).toBe("high");
    expect(result.emergency).toBe(false);
  });
  it("39.5+ is an emergency", () => expect(classifyTemperature(39.8).emergency).toBe(true));
});

describe("weight/waist — always neutral, never alarming (§7.1)", () => {
  it("never classifies as anything but typical/non-emergency", () => {
    const result = classifyWeightOrWaist();
    expect(result.band).toBe("typical");
    expect(result.emergency).toBe(false);
    expect(result.message).toBeNull();
  });
});

describe("trend detection (§7.1: 3+ high readings across 2+ days, never a diagnosis)", () => {
  it("does not flag a single high reading", () => {
    expect(detectHighTrend([{ band: "high", occurredOnDate: "2026-11-01" }])).toBe(false);
  });

  it("does not flag 3 high readings on the same day", () => {
    const points = [
      { band: "high" as const, occurredOnDate: "2026-11-01" },
      { band: "high" as const, occurredOnDate: "2026-11-01" },
      { band: "high" as const, occurredOnDate: "2026-11-01" },
    ];
    expect(detectHighTrend(points)).toBe(false);
  });

  it("flags 3 high readings across 2 distinct days", () => {
    const points = [
      { band: "high" as const, occurredOnDate: "2026-11-01" },
      { band: "high" as const, occurredOnDate: "2026-11-01" },
      { band: "high" as const, occurredOnDate: "2026-11-03" },
    ];
    expect(detectHighTrend(points)).toBe(true);
  });
});
