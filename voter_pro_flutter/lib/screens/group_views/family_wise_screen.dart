import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
import 'package:voter_pro_flutter/widgets/family_groups_browser.dart';

class FamilyWiseScreen extends StatelessWidget {
  const FamilyWiseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    const body = FamilyGroupsBrowser(mode: FamilyBrowserMode.familyWise);
    if (DesktopResponsive.isDesktopMode(context)) return body;
    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: l10n.reports_familyWise,
            subtitle: l10n.familyWise_subtitle,
          ),
          const Expanded(child: body),
        ],
      ),
    );
  }
}
