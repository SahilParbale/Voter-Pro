import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/constants.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/auth_provider.dart';
import 'package:voter_pro_flutter/providers/language_provider.dart';
import 'package:voter_pro_flutter/providers/offline_sync_provider.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

/// Post-login tenant database setup screen that adapts cleanly between the
/// 2-column executive desktop/web layout (`>= 900px`) and mobile layout (`< 900px`).
class OfflineDataSetupScreen extends ConsumerWidget {
  const OfflineDataSetupScreen({super.key});

  String _langCodeLabel(String code) {
    switch (code) {
      case 'hi':
        return 'हि';
      case 'mr':
        return 'म';
      case 'ta':
        return 'த';
      default:
        return 'EN';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final authState = ref.watch(authProvider);
    final activeTenant = ref.watch(activeTenantProvider);
    final syncState = ref.watch(offlineSyncProvider);
    final locale = ref.watch(languageProvider);

    final userName = authState.user?.name ?? '';
    final tenantName = activeTenant?.name ?? kAppName;
    final roleLabel = activeTenant?.role ?? authState.user?.role ?? '';
    final pct = (syncState.progress * 100).round();

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= DesktopResponsive.desktopBreakpoint) {
          return _buildDesktopWebLayout(
            context: context,
            ref: ref,
            l10n: l10n,
            syncState: syncState,
            localeCode: locale.languageCode,
            userName: userName,
            tenantName: tenantName,
            roleLabel: roleLabel,
            pct: pct,
          );
        }
        return _buildMobileLayout(
          context: context,
          ref: ref,
          l10n: l10n,
          syncState: syncState,
          localeCode: locale.languageCode,
          userName: userName,
          tenantName: tenantName,
          roleLabel: roleLabel,
          pct: pct,
        );
      },
    );
  }

  Widget _buildDesktopWebLayout({
    required BuildContext context,
    required WidgetRef ref,
    required AppLocalizations l10n,
    required OfflineSyncState syncState,
    required String localeCode,
    required String userName,
    required String tenantName,
    required String roleLabel,
    required int pct,
  }) {
    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980, minHeight: 590),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppTheme.brand100),
                boxShadow: AppTheme.floatingShadow,
              ),
              clipBehavior: Clip.antiAlias,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Left Executive Workspace Panel (matching DesktopLoginScreen)
                    Expanded(
                      flex: 5,
                      child: Container(
                        decoration: const BoxDecoration(color: AppTheme.primaryDark),
                        child: Stack(
                          children: [
                            Positioned(
                              top: -60,
                              right: -50,
                              child: Container(
                                width: 200,
                                height: 200,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withValues(alpha: 0.06),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: -70,
                              left: -50,
                              child: Container(
                                width: 220,
                                height: 220,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withValues(alpha: 0.05),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(36),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 52,
                                        height: 52,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(
                                            color: Colors.white.withValues(alpha: 0.25),
                                            width: 1.5,
                                          ),
                                          boxShadow: AppTheme.floatingShadow,
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(12.5),
                                          child: Image.asset(
                                            'assets/images/app_icon.png',
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              l10n.appName.toUpperCase(),
                                              style: GoogleFonts.inter(
                                                fontSize: 20,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white,
                                                letterSpacing: 1.2,
                                              ),
                                            ),
                                            Text(
                                              tenantName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.inter(
                                                fontSize: 13,
                                                color: Colors.white.withValues(alpha: 0.82),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 24),
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.10),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: Colors.white.withValues(alpha: 0.18),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 18,
                                          backgroundColor: Colors.white.withValues(alpha: 0.20),
                                          child: Text(
                                            (userName.isNotEmpty ? userName[0] : 'U').toUpperCase(),
                                            style: GoogleFonts.inter(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                userName.isNotEmpty
                                                    ? userName
                                                    : l10n.dashboard_officialUser,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.inter(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.white,
                                                ),
                                              ),
                                              if (roleLabel.isNotEmpty)
                                                Text(
                                                  roleLabel,
                                                  style: GoogleFonts.inter(
                                                    fontSize: 11.5,
                                                    color: Colors.white.withValues(alpha: 0.78),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Spacer(),
                                  _desktopFeatureRow(
                                    Icons.person_search_rounded,
                                    l10n.desktop_featLookupTitle,
                                    l10n.desktop_featLookupDesc,
                                  ),
                                  const SizedBox(height: 18),
                                  _desktopFeatureRow(
                                    Icons.pie_chart_rounded,
                                    l10n.desktop_featAnalyticsTitle,
                                    l10n.desktop_featAnalyticsDesc,
                                  ),
                                  const SizedBox(height: 18),
                                  _desktopFeatureRow(
                                    Icons.verified_user_rounded,
                                    l10n.desktop_featSyncTitle,
                                    l10n.desktop_featSyncDesc,
                                  ),
                                  const Spacer(),
                                  Text(
                                    l10n.desktop_loginFooter(
                                      L10nFormat.digits(context, kAppVersion),
                                    ),
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      color: Colors.white.withValues(alpha: 0.72),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Right Setup & Download Workspace Panel
                    Expanded(
                      flex: 6,
                      child: Container(
                        color: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.shade50,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: Colors.amber.shade300),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.storage_rounded,
                                        size: 13.5,
                                        color: Colors.amber.shade900,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        l10n.offline_zeroStateBadge,
                                        style: GoogleFonts.inter(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.amber.shade900,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                PopupMenuButton<String>(
                                  initialValue: localeCode,
                                  tooltip: l10n.settings_language,
                                  onSelected: (code) => ref
                                      .read(languageProvider.notifier)
                                      .setLanguage(code),
                                  itemBuilder: (_) => buildThemedLanguageMenuItems(
                                    l10n,
                                    localeCode,
                                    showEnglishNames: true,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.brand50,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: AppTheme.brand200),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.language_rounded,
                                          size: 15,
                                          color: AppTheme.primaryDark,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          _langCodeLabel(localeCode),
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.primaryDark,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                OutlinedButton.icon(
                                  onPressed: syncState.isDownloading
                                      ? null
                                      : () => ref.read(authProvider.notifier).logout(),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppTheme.inkSecondary,
                                    side: const BorderSide(color: AppTheme.lightBorder),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  icon: const Icon(Icons.logout_rounded, size: 15),
                                  label: Text(
                                    l10n.dashboard_logout,
                                    style: GoogleFonts.inter(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            if (!syncState.hasCheckedLocal)
                              _buildCheckingIndicator(l10n)
                            else ...[
                              Row(
                                children: [
                                  Container(
                                    width: 54,
                                    height: 54,
                                    decoration: BoxDecoration(
                                      color: AppTheme.brand50,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: AppTheme.brand200),
                                    ),
                                    child: const Icon(
                                      Icons.cloud_download_rounded,
                                      size: 28,
                                      color: AppTheme.primaryColor,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          l10n.offline_setupTitle,
                                          style: GoogleFonts.poppins(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.inkPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          tenantName,
                                          style: GoogleFonts.inter(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.primaryColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                l10n.offline_setupSubtitle,
                                style: GoogleFonts.inter(
                                  fontSize: 13.5,
                                  height: 1.5,
                                  color: AppTheme.inkSecondary,
                                ),
                              ),
                              const SizedBox(height: 22),
                              _buildMetricTiles(context, l10n, syncState),
                              if (syncState.isDownloading) ...[
                                const SizedBox(height: 20),
                                _buildProgressSection(context, l10n, syncState, pct),
                              ],
                              if (syncState.error != null) ...[
                                const SizedBox(height: 16),
                                _buildErrorBox(syncState.error!),
                              ],
                              const SizedBox(height: 24),
                              SizedBox(
                                height: 48,
                                child: _buildDownloadButton(ref, l10n, syncState),
                              ),
                            ],
                            const Spacer(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileLayout({
    required BuildContext context,
    required WidgetRef ref,
    required AppLocalizations l10n,
    required OfflineSyncState syncState,
    required String localeCode,
    required String userName,
    required String tenantName,
    required String roleLabel,
    required int pct,
  }) {
    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 260,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.primaryDark, AppTheme.primaryColor],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(32),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tenantName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            if (userName.isNotEmpty || roleLabel.isNotEmpty)
                              Text(
                                [userName, roleLabel]
                                    .where((s) => s.isNotEmpty)
                                    .join(' • '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 12.5,
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        tooltip: l10n.settings_language,
                        onSelected: (code) => ref
                            .read(languageProvider.notifier)
                            .setLanguage(code),
                        itemBuilder: (_) => buildThemedLanguageMenuItems(
                          l10n,
                          localeCode,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.language_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _langCodeLabel(localeCode),
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: l10n.dashboard_logout,
                        onPressed: syncState.isDownloading
                            ? null
                            : () => ref.read(authProvider.notifier).logout(),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.logout_rounded, size: 19),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: AppTheme.primaryColor.withValues(alpha: 0.14),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.primaryDark.withValues(alpha: 0.10),
                                blurRadius: 24,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: !syncState.hasCheckedLocal
                              ? _buildCheckingIndicator(l10n)
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Center(
                                      child: Container(
                                        width: 68,
                                        height: 68,
                                        decoration: BoxDecoration(
                                          color: AppTheme.primaryColor
                                              .withValues(alpha: 0.10),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: const Icon(
                                          Icons.cloud_download_rounded,
                                          size: 34,
                                          color: AppTheme.primaryColor,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Center(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.amber.shade50,
                                          borderRadius: BorderRadius.circular(20),
                                          border: Border.all(
                                            color: Colors.amber.shade300,
                                          ),
                                        ),
                                        child: Text(
                                          l10n.offline_zeroStateBadge,
                                          style: GoogleFonts.inter(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.amber.shade900,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      l10n.offline_setupTitle,
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.poppins(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.inkPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      l10n.offline_setupSubtitle,
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.inter(
                                        fontSize: 13.5,
                                        height: 1.45,
                                        color: AppTheme.inkSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    _buildMetricTiles(context, l10n, syncState),
                                    if (syncState.isDownloading) ...[
                                      const SizedBox(height: 20),
                                      _buildProgressSection(context, l10n, syncState, pct),
                                    ],
                                    if (syncState.error != null) ...[
                                      const SizedBox(height: 14),
                                      _buildErrorBox(syncState.error!),
                                    ],
                                    const SizedBox(height: 20),
                                    _buildDownloadButton(ref, l10n, syncState),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _desktopFeatureRow(IconData icon, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: GoogleFonts.inter(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCheckingIndicator(AppLocalizations l10n) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 16),
        const CircularProgressIndicator(color: AppTheme.primaryColor),
        const SizedBox(height: 18),
        Text(
          l10n.offline_checkingLocal,
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 14,
            color: AppTheme.inkSecondary,
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildMetricTiles(
    BuildContext context,
    AppLocalizations l10n,
    OfflineSyncState syncState,
  ) {
    return Row(
      children: [
        Expanded(
          child: _ZeroMetricTile(
            label: l10n.dashboard_totalVoters,
            value: syncState.isDownloading
                ? L10nFormat.number(context, syncState.downloadedCount)
                : L10nFormat.number(context, 0),
            icon: Icons.people_outline_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ZeroMetricTile(
            label: l10n.dashboard_votedToday,
            value: L10nFormat.number(context, 0),
            icon: Icons.how_to_vote_outlined,
          ),
        ),
      ],
    );
  }

  Widget _buildProgressSection(
    BuildContext context,
    AppLocalizations l10n,
    OfflineSyncState syncState,
    int pct,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            minHeight: 8,
            value: syncState.totalCount > 0 ? syncState.progress : null,
            backgroundColor: AppTheme.lightBg,
            color: AppTheme.primaryColor,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                l10n.offline_downloading(
                  L10nFormat.number(context, syncState.downloadedCount),
                  L10nFormat.number(context, syncState.totalCount),
                ),
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryDark,
                ),
              ),
            ),
            if (syncState.totalCount > 0)
              Text(
                '${L10nFormat.number(context, pct)}%',
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryColor,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildErrorBox(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Text(
        message,
        style: GoogleFonts.inter(
          fontSize: 12,
          color: AppTheme.errorColor,
        ),
      ),
    );
  }

  Widget _buildDownloadButton(
    WidgetRef ref,
    AppLocalizations l10n,
    OfflineSyncState syncState,
  ) {
    return FilledButton.icon(
      onPressed: syncState.isDownloading
          ? null
          : () => ref.read(offlineSyncProvider.notifier).downloadFullDatabase(),
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      icon: syncState.isDownloading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Icon(Icons.download_rounded),
      label: Text(
        l10n.offline_downloadBtn,
        style: GoogleFonts.inter(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ZeroMetricTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _ZeroMetricTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.lightBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppTheme.primaryColor.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppTheme.primaryColor),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppTheme.inkPrimary,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: AppTheme.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
