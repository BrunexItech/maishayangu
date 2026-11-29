/// Transparent, non-diagnostic hypertension risk-FACTOR assessment.
///
/// There is no validated general-population hypertension probability model
/// that this app can legitimately compute client-side (validated scores
/// such as Framingham-derived ones are for cardiovascular events, require
/// lab inputs this app doesn't collect, and are not hypertension-specific).
/// Per spec §9 this therefore counts present, named risk factors instead of
/// fabricating a percentage. The result is always: which named factors are
/// present, which of those are modifiable, and a plain-language summary
/// level derived purely from the count — never a probability, never a
/// diagnosis. [kRiskModelVersion] is bumped whenever this logic changes;
/// past [HealthRiskAssessments] rows keep whatever version they were
/// computed with and are never rewritten.
library;

const kRiskModelVersion = 1;

enum RiskLevel { lower, moderate, higher }

class RiskFactorInputs {
  const RiskFactorInputs({
    required this.ageYears,
    this.recentBpBand, // 'typical' | 'raised' | 'high' | null if no BP history
    this.heightCm,
    this.weightKg,
    this.activityLevel, // 'sedentary' | 'light' | 'moderate' | 'active'
    this.smokes = false,
    this.familyHistoryHypertension = false,
    this.existingConditions = const <String>[], // e.g. 'diabetes', 'kidney_disease'
    this.highSodiumDiet = false,
    this.alcoholFrequency, // 'none' | 'occasional' | 'frequent'
    this.sleepHoursTypical,
    this.highStress = false,
  });

  final int ageYears;
  final String? recentBpBand;
  final double? heightCm;
  final double? weightKg;
  final String? activityLevel;
  final bool smokes;
  final bool familyHistoryHypertension;
  final List<String> existingConditions;
  final bool highSodiumDiet;
  final String? alcoholFrequency;
  final double? sleepHoursTypical;
  final bool highStress;

  double? get bmi {
    if (heightCm == null || weightKg == null || heightCm! <= 0) return null;
    final heightM = heightCm! / 100;
    return weightKg! / (heightM * heightM);
  }

  Map<String, dynamic> toJson() => {
        'ageYears': ageYears,
        'recentBpBand': recentBpBand,
        'heightCm': heightCm,
        'weightKg': weightKg,
        'activityLevel': activityLevel,
        'smokes': smokes,
        'familyHistoryHypertension': familyHistoryHypertension,
        'existingConditions': existingConditions,
        'highSodiumDiet': highSodiumDiet,
        'alcoholFrequency': alcoholFrequency,
        'sleepHoursTypical': sleepHoursTypical,
        'highStress': highStress,
      };

  factory RiskFactorInputs.fromJson(Map<String, dynamic> json) => RiskFactorInputs(
        ageYears: json['ageYears'] as int,
        recentBpBand: json['recentBpBand'] as String?,
        heightCm: (json['heightCm'] as num?)?.toDouble(),
        weightKg: (json['weightKg'] as num?)?.toDouble(),
        activityLevel: json['activityLevel'] as String?,
        smokes: json['smokes'] as bool? ?? false,
        familyHistoryHypertension: json['familyHistoryHypertension'] as bool? ?? false,
        existingConditions: (json['existingConditions'] as List<dynamic>? ?? const []).cast<String>(),
        highSodiumDiet: json['highSodiumDiet'] as bool? ?? false,
        alcoholFrequency: json['alcoholFrequency'] as String?,
        sleepHoursTypical: (json['sleepHoursTypical'] as num?)?.toDouble(),
        highStress: json['highStress'] as bool? ?? false,
      );
}

class RiskFactor {
  const RiskFactor({required this.key, required this.label, required this.modifiable});
  final String key;
  final String label;
  final bool modifiable;

  Map<String, dynamic> toJson() => {'key': key, 'label': label, 'modifiable': modifiable};

  factory RiskFactor.fromJson(Map<String, dynamic> json) =>
      RiskFactor(key: json['key'] as String, label: json['label'] as String, modifiable: json['modifiable'] as bool);
}

class RiskAssessmentResult {
  const RiskAssessmentResult({
    required this.level,
    required this.presentFactors,
    required this.modifiableFactors,
    required this.nonModifiableFactors,
    required this.recommendedActions,
    required this.screeningRecommendation,
    required this.incompleteData,
  });

  final RiskLevel level;
  final List<RiskFactor> presentFactors;
  final List<RiskFactor> modifiableFactors;
  final List<RiskFactor> nonModifiableFactors;
  final List<String> recommendedActions;
  final String screeningRecommendation;
  /// True when key inputs (BP history, weight/height) were missing, so the
  /// factor count is a floor, not a complete picture — surfaced to the user
  /// rather than silently treated as "no risk factors".
  final bool incompleteData;

  Map<String, dynamic> toJson() => {
        'level': level.name,
        'presentFactors': presentFactors.map((f) => f.toJson()).toList(),
        'recommendedActions': recommendedActions,
        'screeningRecommendation': screeningRecommendation,
        'incompleteData': incompleteData,
      };

  factory RiskAssessmentResult.fromJson(Map<String, dynamic> json, RiskFactorInputs inputs) {
    final present =
        (json['presentFactors'] as List<dynamic>).map((e) => RiskFactor.fromJson(e as Map<String, dynamic>)).toList();
    return RiskAssessmentResult(
      level: RiskLevel.values.firstWhere((l) => l.name == json['level']),
      presentFactors: present,
      modifiableFactors: present.where((f) => f.modifiable).toList(),
      nonModifiableFactors: present.where((f) => !f.modifiable).toList(),
      recommendedActions: (json['recommendedActions'] as List<dynamic>).cast<String>(),
      screeningRecommendation: json['screeningRecommendation'] as String,
      incompleteData: json['incompleteData'] as bool,
    );
  }
}

/// Counts named, documented risk factors and buckets by count. Thresholds
/// (0-1 lower / 2-3 moderate / 4+ higher) are a transparent heuristic, not a
/// validated clinical score — the UI must always present it as a factor
/// checklist, never a percentage.
RiskAssessmentResult assessHypertensionRisk(RiskFactorInputs i) {
  final factors = <RiskFactor>[];
  var incomplete = false;

  if (i.ageYears >= 45) {
    factors.add(const RiskFactor(key: 'age', label: 'Age 45 or older', modifiable: false));
  }
  if (i.recentBpBand == null) {
    incomplete = true;
  } else if (i.recentBpBand == 'raised' || i.recentBpBand == 'high') {
    factors.add(RiskFactor(
      key: 'bp_history',
      label: i.recentBpBand == 'high' ? 'Recent blood pressure readings in the high range' : 'Recent blood pressure readings in the raised range',
      modifiable: true,
    ));
  }
  final bmi = i.bmi;
  if (bmi == null) {
    incomplete = true;
  } else if (bmi >= 25) {
    factors.add(const RiskFactor(key: 'bmi', label: 'Body mass index above the typical range', modifiable: true));
  }
  if (i.activityLevel == 'sedentary') {
    factors.add(const RiskFactor(key: 'activity', label: 'Low physical activity', modifiable: true));
  }
  if (i.smokes) {
    factors.add(const RiskFactor(key: 'smoking', label: 'Current smoking', modifiable: true));
  }
  if (i.familyHistoryHypertension) {
    factors.add(const RiskFactor(key: 'family_history', label: 'Family history of high blood pressure', modifiable: false));
  }
  if (i.existingConditions.contains('diabetes')) {
    factors.add(const RiskFactor(key: 'diabetes', label: 'Diabetes', modifiable: false));
  }
  if (i.existingConditions.contains('kidney_disease')) {
    factors.add(const RiskFactor(key: 'kidney_disease', label: 'Kidney condition', modifiable: false));
  }
  if (i.highSodiumDiet) {
    factors.add(const RiskFactor(key: 'sodium', label: 'High-sodium diet', modifiable: true));
  }
  if (i.alcoholFrequency == 'frequent') {
    factors.add(const RiskFactor(key: 'alcohol', label: 'Frequent alcohol intake', modifiable: true));
  }
  if (i.sleepHoursTypical != null && i.sleepHoursTypical! < 6) {
    factors.add(const RiskFactor(key: 'sleep', label: 'Regularly under 6 hours of sleep', modifiable: true));
  }
  if (i.highStress) {
    factors.add(const RiskFactor(key: 'stress', label: 'High, ongoing stress', modifiable: true));
  }

  final level = factors.length >= 4
      ? RiskLevel.higher
      : factors.length >= 2
          ? RiskLevel.moderate
          : RiskLevel.lower;

  final actions = <String>[];
  for (final f in factors.where((f) => f.modifiable)) {
    switch (f.key) {
      case 'bp_history':
        actions.add('Record your blood pressure regularly and note the trend over time.');
      case 'bmi':
        actions.add('Consider discussing a gradual, sustainable weight goal with a health worker.');
      case 'activity':
        actions.add('Build up to at least 150 minutes of moderate activity a week.');
      case 'smoking':
        actions.add('Consider support for stopping smoking — ask a health worker about local options.');
      case 'sodium':
        actions.add('Gradually reduce added salt and high-sodium packaged foods.');
      case 'alcohol':
        actions.add('Consider reducing alcohol intake.');
      case 'sleep':
        actions.add('Aim for 7 or more hours of sleep most nights.');
      case 'stress':
        actions.add('Build in regular stress-reduction practices, such as short daily walks or breathing exercises.');
    }
  }

  final screening = level == RiskLevel.higher
      ? 'Consider a blood pressure check with a health worker within the next 2-4 weeks, and routine screening after that.'
      : level == RiskLevel.moderate
          ? 'Consider a blood pressure check with a health worker in the next 1-3 months.'
          : 'Continue routine blood pressure checks at your usual schedule.';

  return RiskAssessmentResult(
    level: level,
    presentFactors: factors,
    modifiableFactors: factors.where((f) => f.modifiable).toList(),
    nonModifiableFactors: factors.where((f) => !f.modifiable).toList(),
    recommendedActions: actions,
    screeningRecommendation: screening,
    incompleteData: incomplete,
  );
}
