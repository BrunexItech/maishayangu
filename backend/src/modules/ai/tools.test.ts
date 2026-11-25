import { describe, expect, it } from "vitest";
import { extractDraftTaskTitle } from "./tools.js";

describe("extractDraftTaskTitle (§12.1: draft tasks with confirmation, never auto-saved)", () => {
  it("extracts the title from a 'remind me to' phrasing", () => {
    expect(extractDraftTaskTitle("remind me to buy groceries")).toBe("buy groceries");
  });

  it("extracts the title from 'add a task' phrasing, case-insensitively", () => {
    expect(extractDraftTaskTitle("Add a task to pay rent")).toBe("pay rent");
    expect(extractDraftTaskTitle("ADD TASK: pay rent")).toBe("pay rent");
  });

  it("extracts the title from 'create a task' phrasing", () => {
    expect(extractDraftTaskTitle("create a task to call the plumber")).toBe("call the plumber");
  });

  it("extracts the title from a to-do phrasing", () => {
    expect(extractDraftTaskTitle("add todo: renew ID card")).toBe("renew ID card");
  });

  it("strips trailing punctuation", () => {
    expect(extractDraftTaskTitle("remind me to buy groceries.")).toBe("buy groceries");
  });

  it("returns null for a trigger phrase with nothing after it, rather than an empty title", () => {
    expect(extractDraftTaskTitle("remind me to")).toBeNull();
    expect(extractDraftTaskTitle("add a task")).toBeNull();
  });

  it("returns null for ordinary questions that aren't a draft-task request", () => {
    expect(extractDraftTaskTitle("How much did I spend this month?")).toBeNull();
    expect(extractDraftTaskTitle("What's my habit streak?")).toBeNull();
  });
});
