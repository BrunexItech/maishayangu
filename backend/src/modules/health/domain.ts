/**
 * Pure sleep/activity calculations — spec §9. Framework-free, mirrored in the
 * Flutter client's domain layer (§14.2 layer 3).
 */

export interface SleepSessionInput {
  startedAtIso: string; // UTC ISO timestamp
  endedAtIso: string; // UTC ISO timestamp
  /** User's UTC offset in minutes at the time of sleep (e.g. +180 for Africa/Nairobi), per §1: store UTC, render/attribute locally. */
  utcOffsetMinutes: number;
}

export interface SleepSessionResult {
  durationMinutes: number;
  /** §9.4 acceptance criterion: a session crossing midnight is attributed to the WAKE date, in the user's local timezone. */
  wakeDateLocal: string; // YYYY-MM-DD
}

export function computeSleepSession(input: SleepSessionInput): SleepSessionResult {
  const started = new Date(input.startedAtIso);
  const ended = new Date(input.endedAtIso);
  if (ended <= started) {
    throw new Error("Sleep session end time must be after its start time");
  }

  const durationMinutes = Math.round((ended.getTime() - started.getTime()) / 60000);
  const localEnded = new Date(ended.getTime() + input.utcOffsetMinutes * 60000);
  const wakeDateLocal = localEnded.toISOString().slice(0, 10);

  return { durationMinutes, wakeDateLocal };
}

/** §9.3: hydration daily totals reset on the user's local date, never UTC. */
export function localDateFromUtc(isoTimestamp: string, utcOffsetMinutes: number): string {
  const date = new Date(new Date(isoTimestamp).getTime() + utcOffsetMinutes * 60000);
  return date.toISOString().slice(0, 10);
}
