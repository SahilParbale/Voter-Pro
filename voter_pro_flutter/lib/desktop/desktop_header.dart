import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/desktop_nav_provider.dart';
import 'package:voter_pro_flutter/providers/language_provider.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class DesktopHeader extends ConsumerWidget {
  final VoidCallback onOpenCommandPalette;

  const DesktopHeader({
    super.key,
    required this.onOpenCommandPalette,
  });

  String _titleForKey(String key, AppLocalizations l10n, String? customTitle) {
    if (customTitle != null && customTitle.isNotEmpty) return customTitle;
    switch (key) {
      case 'dashboard':
        return l10n.dashboard_title;
      case 'reports':
        return l10n.dashboard_reports;
      case 'search':
        return l10n.search_title;
      case 'statistics':
        return l10n.dashboard_statistics;
      case 'users':
        return l10n.dashboard_users;
      case 'settings':
        return l10n.dashboard_settings;
      case 'survey':
        return l10n.dashboard_survey;
      case 'query':
        return l10n.dashboard_query;
      case 'ward_map':
        return l10n.dashboard_map;
      case 'about':
        return l10n.dashboard_about;
      case 'my_team':
        return l10n.team_title;
      case 'notifications':
        return l10n.notification_title;
      case 'scanner':
        return l10n.scanner_qrTitle;
      case 'booth_wise':
        return l10n.reports_boothWise;
      case 'address_wise':
        return l10n.reports_addressWise;
      case 'house_num_wise':
        return l10n.reports_houseNumberWise;
      case 'nagar_wise':
        return l10n.reports_nagarWise;
      case 'society_wise':
        return l10n.reports_societyWise;
      case 'caste_wise':
        return l10n.reports_casteWise;
      case 'education_wise':
        return l10n.reports_educationWise;
      case 'profession_wise':
        return l10n.reports_professionWise;
      case 'last_name_wise':
        return l10n.reports_lastNameWise;
      case 'duplicate_voters':
        return l10n.reports_duplicate;
      case 'special_voters':
        return l10n.reports_special;
      case 'family_wise':
        return l10n.reports_familyWise;
      case 'family_slip':
        return l10n.reports_familySlip;
      case 'family_member_slip':
        return l10n.reports_familyMemberSlip;
      case 'family_voting':
        return l10n.reports_familyVoting;
      default:
        return l10n.appName;
    }
  }

  String _langLabel(String code, AppLocalizations l10n) {
    switch (code) {
      case 'hi':
        return l10n.language_hindi;
      case 'mr':
        return l10n.language_marathi;
      case 'ta':
        return l10n.language_tamil;
      default:
        return l10n.language_englishShort;
    }
  }

  String _formatHeaderDate(BuildContext context, String langCode) {
    try {
      final raw = DateFormat('EEEE, d MMM yyyy', langCode).format(DateTime.now());
      return L10nFormat.digits(context, raw);
    } catch (_) {
      return L10nFormat.digits(
        context,
        DateFormat('EEEE, d MMM yyyy').format(DateTime.now()),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final navState = ref.watch(desktopNavProvider);
    final activeTenant = ref.watch(activeTenantProvider);
    final canNotify = activeTenant?.hasFeature('notifications') ?? true;
    final canSearch = activeTenant?.hasFeature('search') ?? true;
    final l10n = AppLocalizations.of(context)!;
    final locale = ref.watch(languageProvider);
    final r = DesktopResponsive.of(context);
    final title = _titleForKey(navState.activeKey, l10n, navState.title);
    final nowFormatted = _formatHeaderDate(context, locale.languageCode);
    final rootKey = activeTenant?.firstAllowedFeatureKey() ?? 'dashboard';
    final isDashboard = navState.activeKey == rootKey;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compactHeader = constraints.maxWidth < 860;
        return Container(
          height: r.headerHeight,
          padding: EdgeInsets.symmetric(horizontal: compactHeader ? 16 : r.headerPadding),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: AppTheme.lightBorder, width: 1)),
          ),
          child: Row(
            children: [
              // Active Title + Breadcrumb
              Expanded(
                flex: compactHeader ? 3 : 4,
                child: Row(
                  children: [
                    if (navState.activeKey != rootKey) ...[
                      IconButton(
                        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                        onPressed: () => ref.read(desktopNavProvider.notifier).goBack(),
                        style: IconButton.styleFrom(
                          backgroundColor: AppTheme.surfaceSubtle,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: const BorderSide(color: AppTheme.lightBorder),
                          ),
                        ),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 16,
                          color: AppTheme.primaryDark,
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.brand50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.brand100),
                      ),
                      child: const Icon(
                        Icons.layers_rounded,
                        color: AppTheme.primaryDark,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: compactHeader ? 15 : 17,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.inkPrimary,
                              letterSpacing: -0.3,
                            ),
                          ),
                          if (!compactHeader)
                            Text(
                              l10n.desktop_portalSubtitle(l10n.appName, nowFormatted),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.inkMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              if (isDashboard) ...[
                const SizedBox(width: 10),

                // Command Palette Quick Search
                Expanded(
                  flex: compactHeader ? 3 : 4,
                  child: InkWell(
                    onTap: onOpenCommandPalette,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceSubtle,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.lightBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.search_rounded, color: AppTheme.inkMuted, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              compactHeader
                                  ? l10n.desktop_quickJumpShort
                                  : l10n.desktop_quickJumpFull,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: AppTheme.inkMuted,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          if (!compactHeader)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: AppTheme.lightBorder),
                              ),
                              child: Text(
                                'Ctrl+K',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: AppTheme.inkSecondary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                // Language Dropdown Pill
                PopupMenuButton<String>(
                  initialValue: locale.languageCode,
                  onSelected: (code) => ref.read(languageProvider.notifier).setLanguage(code),
                  itemBuilder: (_) => buildThemedLanguageMenuItems(
                    l10n,
                    locale.languageCode,
                    showEnglishNames: true,
                  ),
                  child: Container(
                    height: 38,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.brand50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.brand200),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.language_rounded, size: 16, color: AppTheme.primaryDark),
                        const SizedBox(width: 5),
                        Text(
                          _langLabel(locale.languageCode, l10n),
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.primaryDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Notifications Shortcut
                if (canNotify) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: l10n.notification_title,
                    onPressed: () =>
                        ref.read(desktopNavProvider.notifier).setScreen('notifications'),
                    style: IconButton.styleFrom(
                      backgroundColor: AppTheme.surfaceSubtle,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: const BorderSide(color: AppTheme.lightBorder),
                      ),
                    ),
                    icon: const Icon(
                      Icons.notifications_outlined,
                      size: 19,
                      color: AppTheme.inkPrimary,
                    ),
                  ),
                ],

                // Primary Quick CTA
                if (canSearch) ...[
                  const SizedBox(width: 8),
                  if (compactHeader)
                    Tooltip(
                      message: l10n.dashboard_search,
                      child: IconButton(
                        onPressed: () => ref.read(desktopNavProvider.notifier).setScreen('search'),
                        style: IconButton.styleFrom(
                          backgroundColor: AppTheme.primaryDark,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.person_search_rounded, size: 19),
                      ),
                    )
                  else
                    ElevatedButton.icon(
                      onPressed: () => ref.read(desktopNavProvider.notifier).setScreen('search'),
                      icon: const Icon(Icons.person_search_rounded, size: 17),
                      label: Text(l10n.dashboard_search),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                        textStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
                      ),
                    ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}
