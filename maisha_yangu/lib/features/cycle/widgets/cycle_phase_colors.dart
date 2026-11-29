import 'package:flutter/material.dart';
import '../../../app/design_system/tokens.dart';
import '../../../app/localization/app_localizations.dart';
import '../domain/cycle_prediction.dart';

/// Single source of truth for which brand color represents each cycle
/// phase (§15.2 "reusable cycle phase component", reused by the wheel, the
/// calendar and the fertility screen per §15.2's instruction).
Color colorForCyclePhase(CyclePhase phase) {
  switch (phase) {
    case CyclePhase.menstrual:
      return AppColors.periodIndicator;
    case CyclePhase.follicular:
      return AppColors.follicularPhase;
    case CyclePhase.ovulation:
      return AppColors.ovulationHighlight;
    case CyclePhase.luteal:
      return AppColors.lutealPhase;
  }
}

String labelForCyclePhase(CyclePhase phase, AppLocalizations l10n) {
  switch (phase) {
    case CyclePhase.menstrual:
      return l10n.cyclePhaseMenstrual;
    case CyclePhase.follicular:
      return l10n.cyclePhaseFollicular;
    case CyclePhase.ovulation:
      return l10n.cyclePhaseOvulation;
    case CyclePhase.luteal:
      return l10n.cyclePhaseLuteal;
  }
}
