import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class FamilyMemberSlipScreen extends StatelessWidget {
  const FamilyMemberSlipScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: l10n.reports_familyMemberSlip,
            subtitle: l10n.familyMemberSlip_subtitle,
          ),
          Expanded(
            child: AppEmptyState(
              icon: Icons.receipt_rounded,
              title: l10n.familyMemberSlip_emptyTitle,
              subtitle: l10n.familyMemberSlip_emptySubtitle,
            ),
          ),
        ],
      ),
    );
  }
}
