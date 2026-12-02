import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class SurveyFormScreen extends StatelessWidget {
  final List<Map<String, dynamic>> voters;
  const SurveyFormScreen({super.key, required this.voters});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: l10n.survey_genericFormTitle,
            subtitle: l10n.surveyForm_subtitle,
          ),
          Expanded(
            child: AppEmptyState(
              icon: Icons.assignment_outlined,
              title: l10n.survey_genericFormTitle,
              subtitle: l10n.surveyForm_comingSoon,
            ),
          ),
        ],
      ),
    );
  }
}
