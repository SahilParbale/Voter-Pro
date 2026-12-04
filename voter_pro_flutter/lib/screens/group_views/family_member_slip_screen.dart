import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
import 'package:voter_pro_flutter/widgets/family_groups_browser.dart';

class FamilyMemberSlipScreen extends StatelessWidget {
  const FamilyMemberSlipScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    const body = FamilyGroupsBrowser(mode: FamilyBrowserMode.familyMemberSlip);
    if (DesktopResponsive.isDesktopMode(context)) return body;
    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: l10n.reports_familyMemberSlip,
            subtitle: l10n.familyMemberSlip_subtitleShort,
          ),
          const Expanded(child: body),
        ],
      ),
    );
  }
}
