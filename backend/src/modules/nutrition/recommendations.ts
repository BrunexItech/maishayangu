/**
 * Nutrition & Lifestyle Recommendations. Deliberately NOT calorie/macro
 * based — food_items.nutrition_json is null for every row pending the Kenya
 * Food Composition Tables licensing decision (migrations/0007_nutrition.sql,
 * docs/product/open_decisions.md), so nothing here invents a nutrient
 * number. Instead these are honest, rule-based nudges from the user's own
 * logging patterns across nutrition/hydration/sleep/activity — same ethos
 * as fitness/workout_recommendations.dart ("no scoring model, no fabricated
 * match percentage") and thresholds.ts's "never alarming" wording. Every
 * recommendation names the data it's based on; a pattern with too little
 * data to support it is simply not reported rather than guessed at.
 */

export type RecommendationId =
  | "breakfast_skipping"
  | "low_hydration"
  | "short_sleep"
  | "low_activity"
  | "irregular_meal_logging";

export interface LifestyleRecommendation {
  id: RecommendationId;
  title: string;
  body: string;
  basis: string;
}

const MIN_DAYS_FOR_PATTERN = 4;

export function detectBreakfastSkipping(mealDaysWithBreakfast: number, totalDaysWithAnyMeal: number): LifestyleRecommendation | null {
  if (totalDaysWithAnyMeal < MIN_DAYS_FOR_PATTERN) return null;
  const breakfastRate = mealDaysWithBreakfast / totalDaysWithAnyMeal;
  if (breakfastRate >= 0.5) return null;
  return {
    id: "breakfast_skipping",
    title: "You often skip breakfast",
    body: "Over the days you've logged meals recently, breakfast is logged less than half the time. Eating something in the morning can help steady energy through the day — just a pattern in your own logs, not a rule.",
    basis: `${mealDaysWithBreakfast} of ${totalDaysWithAnyMeal} meal-logged days had breakfast`,
  };
}

export function detectLowHydration(daysWithHydrationData: number, averageMlPerDay: number): LifestyleRecommendation | null {
  if (daysWithHydrationData < 3) return null;
  const generalGuidanceMl = 2000; // commonly cited general adult guidance, not a personalized target
  if (averageMlPerDay >= generalGuidanceMl) return null;
  return {
    id: "low_hydration",
    title: "Your logged water intake is below general guidance",
    body: `You've averaged about ${Math.round(averageMlPerDay)}ml a day over the days you logged water — general guidance for adults suggests around ${generalGuidanceMl}ml (about 8 cups). This is general information, not a personalized target.`,
    basis: `averaged over ${daysWithHydrationData} logged days`,
  };
}

export function detectShortSleep(nightsLogged: number, averageDurationMinutes: number): LifestyleRecommendation | null {
  if (nightsLogged < 3) return null;
  if (averageDurationMinutes >= 360) return null; // 6 hours
  return {
    id: "short_sleep",
    title: "Your logged sleep has been on the shorter side",
    body: `You've averaged about ${(averageDurationMinutes / 60).toFixed(1)} hours a night over the nights you logged sleep. Many adults feel better around 7–9 hours — worth considering an earlier wind-down if that fits your schedule.`,
    basis: `averaged over ${nightsLogged} logged nights`,
  };
}

export function detectLowActivity(activeDaysLogged: number, totalMinutesLogged: number): LifestyleRecommendation | null {
  if (activeDaysLogged < 1) return null;
  if (totalMinutesLogged >= 90) return null; // a modest weekly movement threshold, not a clinical prescription
  return {
    id: "low_activity",
    title: "Logged activity has been light this week",
    body: `You've logged about ${totalMinutesLogged} minutes of activity across ${activeDaysLogged} day(s) in the last 7 days. Even short walks add up — no pressure, just a pattern from your own log.`,
    basis: `${totalMinutesLogged} minutes over ${activeDaysLogged} active day(s), last 7 days`,
  };
}

export function detectIrregularMealLogging(daysWithAnyMealInLast7: number): LifestyleRecommendation | null {
  if (daysWithAnyMealInLast7 > 0 && daysWithAnyMealInLast7 < 2) {
    // Too little logging to say anything else meaningful about meals this
    // week — distinct from "no data at all", which reports nothing.
    return {
      id: "irregular_meal_logging",
      title: "Only a little meal logging this week",
      body: "You've logged meals on just one day in the last week. Logging more consistently would let Maisha Yangu notice real patterns instead of guessing from a single day.",
      basis: `${daysWithAnyMealInLast7} day(s) with a logged meal, last 7 days`,
    };
  }
  return null;
}
