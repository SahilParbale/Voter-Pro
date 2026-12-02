import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';

class SurveyFormScreen extends StatelessWidget {
  final List<Map<String, dynamic>> voters;
  const SurveyFormScreen({super.key, required this.voters});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.survey_genericFormTitle), leading: const BackButton()),
      body: Center(child: Text(l10n.common_comingSoonInProgress)));
  }
}
