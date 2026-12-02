import 'package:flutter/material.dart';
<<<<<<< HEAD
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
=======
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

class FamilyWiseScreen extends StatelessWidget {
  const FamilyWiseScreen({super.key});

  @override
  Widget build(BuildContext context) {
<<<<<<< HEAD
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.reports_familyWise),
        leading: Navigator.canPop(context) ? const BackButton() : null),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.family_restroom_rounded, size: 64, color: Color(0xFFCBD5E1)),
            const SizedBox(height: 16),
            Text(
              l10n.reports_familyWise,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey)),
            const SizedBox(height: 8),
            Text(
              l10n.common_comingSoonInProgress,
              style: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8))),
          ])));
=======
    return const Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: 'Family Wise',
            subtitle: 'Household & family voter grouping',
          ),
          Expanded(
            child: AppEmptyState(
              icon: Icons.family_restroom_rounded,
              title: 'Family Wise Module',
              subtitle: 'Household grouping and family analytics are coming in the next update.',
            ),
          ),
        ],
      ),
    );
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
  }
}
