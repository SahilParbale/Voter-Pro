import 'package:flutter/material.dart';
<<<<<<< HEAD
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
=======
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

class SurveyFormScreen extends StatelessWidget {
  final List<Map<String, dynamic>> voters;
  const SurveyFormScreen({super.key, required this.voters});

  @override
  Widget build(BuildContext context) {
<<<<<<< HEAD
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.survey_genericFormTitle), leading: const BackButton()),
      body: Center(child: Text(l10n.common_comingSoonInProgress)));
=======
    return const Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: 'Survey Form',
            subtitle: 'Targeted voter survey workflow',
          ),
          Expanded(
            child: AppEmptyState(
              icon: Icons.assignment_outlined,
              title: 'Survey Form',
              subtitle: 'Targeted batch voter survey form is coming in the next update.',
            ),
          ),
        ],
      ),
    );
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
  }
}
