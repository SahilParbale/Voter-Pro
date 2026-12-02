import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class FamilyVotingListScreen extends StatelessWidget {
  const FamilyVotingListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: l10n.reports_familyVoting,
            subtitle: l10n.familyVoting_subtitle,
          ),
          Expanded(
            child: AppEmptyState(
              icon: Icons.how_to_vote_rounded,
              title: l10n.reports_familyVoting,
              subtitle: l10n.familyVoting_emptySubtitle,
            ),
          ),
        ],
      ),
    );
  }
}
