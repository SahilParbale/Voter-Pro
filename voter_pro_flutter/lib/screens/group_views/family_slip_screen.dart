import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class FamilySlipScreen extends StatelessWidget {
  const FamilySlipScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final body = AppEmptyState(
      icon: Icons.receipt_long_rounded,
      title: l10n.familySlip_generatorTitle,
      subtitle: l10n.familySlip_comingSoon,
    );
    if (DesktopResponsive.isDesktopMode(context)) return body;
    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: l10n.reports_familySlip,
            subtitle: l10n.familySlip_subtitleShort,
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}
