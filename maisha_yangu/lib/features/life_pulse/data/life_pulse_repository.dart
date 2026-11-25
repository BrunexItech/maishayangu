import '../../../core/network/api_client.dart';

/// §12.2: "the default MUST NOT be one opaque life score." Every indicator
/// carries its own [hasEnoughData] and raw basis fields (never pre-rendered
/// English) so the screen builds the explanation itself, in the user's
/// chosen language.
class LifePulseIndicators {
  LifePulseIndicators({
    required this.financeTrackingConsistency,
    required this.healthLoggingConsistency,
    required this.sleepRegularity,
    required this.movementConsistency,
    required this.habitCompletionTrend,
    required this.nextGoalMilestone,
    required this.reflectionFrequency,
  });

  final PercentIndicator financeTrackingConsistency;
  final PercentIndicator healthLoggingConsistency;
  final SleepRegularityIndicator sleepRegularity;
  final PercentIndicator movementConsistency;
  final HabitCompletionIndicator habitCompletionTrend;
  final NextGoalMilestoneIndicator nextGoalMilestone;
  final ReflectionFrequencyIndicator reflectionFrequency;

  factory LifePulseIndicators.fromJson(Map<String, dynamic> json) => LifePulseIndicators(
        financeTrackingConsistency: PercentIndicator.fromJson(json['financeTrackingConsistency'] as Map<String, dynamic>),
        healthLoggingConsistency: PercentIndicator.fromJson(json['healthLoggingConsistency'] as Map<String, dynamic>),
        sleepRegularity: SleepRegularityIndicator.fromJson(json['sleepRegularity'] as Map<String, dynamic>),
        movementConsistency: PercentIndicator.fromJson(json['movementConsistency'] as Map<String, dynamic>),
        habitCompletionTrend: HabitCompletionIndicator.fromJson(json['habitCompletionTrend'] as Map<String, dynamic>),
        nextGoalMilestone: NextGoalMilestoneIndicator.fromJson(json['nextGoalMilestone'] as Map<String, dynamic>),
        reflectionFrequency: ReflectionFrequencyIndicator.fromJson(json['reflectionFrequency'] as Map<String, dynamic>),
      );
}

class PercentIndicator {
  PercentIndicator({required this.hasEnoughData, required this.percent, required this.loggedDays, required this.totalDays});
  final bool hasEnoughData;
  final int percent;
  final int loggedDays;
  final int totalDays;

  factory PercentIndicator.fromJson(Map<String, dynamic> json) {
    final basis = json['basis'] as Map<String, dynamic>;
    return PercentIndicator(
      hasEnoughData: json['hasEnoughData'] as bool,
      percent: json['percent'] as int,
      loggedDays: basis['loggedDays'] as int,
      totalDays: basis['totalDays'] as int,
    );
  }
}

class SleepRegularityIndicator {
  SleepRegularityIndicator({required this.hasEnoughData, required this.label, required this.nights});
  final bool hasEnoughData;
  final String label; // 'regular' | 'variable'
  final int nights;

  factory SleepRegularityIndicator.fromJson(Map<String, dynamic> json) {
    final basis = json['basis'] as Map<String, dynamic>;
    return SleepRegularityIndicator(
      hasEnoughData: json['hasEnoughData'] as bool,
      label: json['label'] as String,
      nights: basis['nights'] as int,
    );
  }
}

class HabitCompletionIndicator {
  HabitCompletionIndicator({required this.hasEnoughData, required this.percent, required this.done, required this.skipped});
  final bool hasEnoughData;
  final int? percent;
  final int done;
  final int skipped;

  factory HabitCompletionIndicator.fromJson(Map<String, dynamic> json) {
    final basis = json['basis'] as Map<String, dynamic>;
    return HabitCompletionIndicator(
      hasEnoughData: json['hasEnoughData'] as bool,
      percent: json['percent'] as int?,
      done: basis['done'] as int,
      skipped: basis['skipped'] as int,
    );
  }
}

class NextGoalMilestoneIndicator {
  NextGoalMilestoneIndicator({required this.hasEnoughData, this.goalTitle, this.targetDate, this.milestoneTitle});
  final bool hasEnoughData;
  final String? goalTitle;
  final DateTime? targetDate;
  final String? milestoneTitle;

  factory NextGoalMilestoneIndicator.fromJson(Map<String, dynamic> json) => NextGoalMilestoneIndicator(
        hasEnoughData: json['hasEnoughData'] as bool,
        goalTitle: json['goalTitle'] as String?,
        targetDate: json['targetDate'] == null ? null : DateTime.parse(json['targetDate'] as String),
        milestoneTitle: json['milestoneTitle'] as String?,
      );
}

class ReflectionFrequencyIndicator {
  ReflectionFrequencyIndicator({required this.hasEnoughData, required this.count});
  final bool hasEnoughData;
  final int count;

  factory ReflectionFrequencyIndicator.fromJson(Map<String, dynamic> json) => ReflectionFrequencyIndicator(
        hasEnoughData: json['hasEnoughData'] as bool,
        count: json['count'] as int,
      );
}

/// §12.3: "Insights show co-occurrence, never causation." [hasPattern]
/// false means either there wasn't enough data or no notable difference
/// was found — the UI treats both the same way (show nothing), since the
/// spec draws no distinction between them for display purposes.
class SleepSpendingInsight {
  SleepSpendingInsight({
    required this.hasEnoughData,
    required this.hasPattern,
    required this.pairedDays,
    this.shortSleepAvgMinor,
    this.normalSleepAvgMinor,
    this.percentHigher,
    this.earliestDate,
    this.latestDate,
  });

  final bool hasEnoughData;
  final bool hasPattern;
  final int pairedDays;
  final int? shortSleepAvgMinor;
  final int? normalSleepAvgMinor;
  final int? percentHigher;
  final DateTime? earliestDate;
  final DateTime? latestDate;

  factory SleepSpendingInsight.fromJson(Map<String, dynamic> json) => SleepSpendingInsight(
        hasEnoughData: json['hasEnoughData'] as bool,
        hasPattern: json['hasPattern'] as bool,
        pairedDays: json['pairedDays'] as int,
        shortSleepAvgMinor: json['shortSleepAvgMinor'] as int?,
        normalSleepAvgMinor: json['normalSleepAvgMinor'] as int?,
        percentHigher: json['percentHigher'] as int?,
        earliestDate: json['earliestDate'] == null ? null : DateTime.parse(json['earliestDate'] as String),
        latestDate: json['latestDate'] == null ? null : DateTime.parse(json['latestDate'] as String),
      );
}

class LifePulseRepository {
  LifePulseRepository(this._apiClient);
  final ApiClient _apiClient;

  Future<LifePulseIndicators> getLifePulse() async {
    final response = await _apiClient.dio.get<Map<String, dynamic>>('/insights/life-pulse');
    return LifePulseIndicators.fromJson(response.data!);
  }

  Future<SleepSpendingInsight> getSleepVsSpendingInsight() async {
    final response = await _apiClient.dio.get<Map<String, dynamic>>('/insights/cross-module/sleep-vs-spending');
    return SleepSpendingInsight.fromJson(response.data!);
  }
}
