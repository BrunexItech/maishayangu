import 'package:flutter/material.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';

class _Article {
  const _Article({required this.icon, required this.titleBuilder, required this.bodyBuilder});
  final IconData icon;
  final String Function(AppLocalizations) titleBuilder;
  final String Function(AppLocalizations) bodyBuilder;
}

final _articles = <_Article>[
  _Article(icon: Icons.water_drop_outlined, titleBuilder: (l) => l.educationWhatIsCycleTitle, bodyBuilder: (l) => l.educationWhatIsCycleBody),
  _Article(icon: Icons.bloodtype_outlined, titleBuilder: (l) => l.educationMenstrualPhaseTitle, bodyBuilder: (l) => l.educationMenstrualPhaseBody),
  _Article(icon: Icons.eco_outlined, titleBuilder: (l) => l.educationFollicularPhaseTitle, bodyBuilder: (l) => l.educationFollicularPhaseBody),
  _Article(icon: Icons.egg_outlined, titleBuilder: (l) => l.educationOvulationTitle, bodyBuilder: (l) => l.educationOvulationBody),
  _Article(icon: Icons.nightlight_outlined, titleBuilder: (l) => l.educationLutealPhaseTitle, bodyBuilder: (l) => l.educationLutealPhaseBody),
  _Article(icon: Icons.favorite_border, titleBuilder: (l) => l.educationFertileWindowTitle, bodyBuilder: (l) => l.educationFertileWindowBody),
  _Article(icon: Icons.sync_alt, titleBuilder: (l) => l.educationCycleVariationTitle, bodyBuilder: (l) => l.educationCycleVariationBody),
  _Article(icon: Icons.sentiment_dissatisfied_outlined, titleBuilder: (l) => l.educationCommonSymptomsTitle, bodyBuilder: (l) => l.educationCommonSymptomsBody),
  _Article(icon: Icons.medical_services_outlined, titleBuilder: (l) => l.educationWhenToSeekAdviceTitle, bodyBuilder: (l) => l.educationWhenToSeekAdviceBody),
  _Article(icon: Icons.calculate_outlined, titleBuilder: (l) => l.educationHowEstimatesWorkTitle, bodyBuilder: (l) => l.educationHowEstimatesWorkBody),
  _Article(icon: Icons.warning_amber_outlined, titleBuilder: (l) => l.educationLimitationsTitle, bodyBuilder: (l) => l.educationLimitationsBody),
];

/// §13 Menstrual Health Education — short, readable articles, never
/// presented as diagnosis.
class CycleEducationScreen extends StatelessWidget {
  const CycleEducationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.educationTitle)),
      body: ListView.builder(
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: _articles.length,
        itemBuilder: (context, index) {
          final article = _articles[index];
          return Card(
            child: ExpansionTile(
              leading: CircleAvatar(backgroundColor: AppColors.softLavender, child: Icon(article.icon, color: AppColors.primary)),
              title: Text(article.titleBuilder(l10n), style: const TextStyle(fontWeight: FontWeight.bold)),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
                  child: Align(alignment: Alignment.centerLeft, child: Text(article.bodyBuilder(l10n))),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
