import { describe, expect, it } from "vitest";
import { CRISIS_RESOURCES, detectCrisisLanguage } from "./safety.js";

describe("crisis language detection (§10, §12.1: conservative, run before any other AI step)", () => {
  it("detects direct English crisis language", () => {
    expect(detectCrisisLanguage("I want to kill myself")).toBe(true);
    expect(detectCrisisLanguage("sometimes I think about suicide")).toBe(true);
    expect(detectCrisisLanguage("I just want to end it all")).toBe(true);
  });

  it("detects Kiswahili crisis language", () => {
    expect(detectCrisisLanguage("nataka kufa")).toBe(true);
  });

  it("is case-insensitive", () => {
    expect(detectCrisisLanguage("I WANT TO END MY LIFE")).toBe(true);
  });

  it("does not flag ordinary questions about spending or habits", () => {
    expect(detectCrisisLanguage("How much did I spend this month?")).toBe(false);
    expect(detectCrisisLanguage("What's my habit streak?")).toBe(false);
  });

  it("does not flag an ordinary 'how am I doing overall' Life Pulse question", () => {
    expect(detectCrisisLanguage("How am I doing overall?")).toBe(false);
  });

  it("ships the exact emergency numbers from spec section 10", () => {
    const services = CRISIS_RESOURCES.map((r) => r.service);
    expect(services).toContain("Emergency services");
    expect(services).toContain("Kenya Red Cross");
    expect(services).toContain("Befrienders Kenya");
    expect(CRISIS_RESOURCES.find((r) => r.service === "Emergency services")?.contact).toBe("999 or 112");
  });
});
