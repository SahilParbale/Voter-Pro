import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/app_features.dart';
import 'package:voter_pro_flutter/core/router.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/auth_provider.dart';
import 'package:voter_pro_flutter/providers/language_provider.dart';
import 'package:voter_pro_flutter/providers/main_nav_provider.dart';
import 'package:voter_pro_flutter/providers/voter_provider.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
import 'package:voter_pro_flutter/widgets/offline_sync_card.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  String _getGreeting(AppLocalizations l10n) {
    final hour = DateTime.now().hour;
    if (hour < 12) return l10n.greeting_morning;
    if (hour < 17) return l10n.greeting_afternoon;
    return l10n.greeting_evening;
  }

  String _langShortLabel(String code, AppLocalizations l10n) {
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

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final l10n = AppLocalizations.of(context)!;
    final currentLocale = ref.watch(languageProvider);
    final displayName = (user?.name.trim().isNotEmpty ?? false)
        ? user!.name.trim()
        : l10n.dashboard_officialUser;
    final voterCountAsync = ref.watch(voterCountProvider);
    final votedCountAsync = ref.watch(votedCountProvider);
    final tenantState = ref.watch(tenantManagerProvider);
    final activeTenant = tenantState.activeTenant;
    final hasMultipleTenants = tenantState.availableTenants.length > 1;
    final initials = _initials(displayName);

    final actions = _getActions(l10n).where((item) {
      final key = AppFeatureCatalog.featureKeyForMobileRoute(item.route);
      if (key == null) return true;
      return activeTenant?.hasFeature(key) ?? true;
    }).toList();
    final canSearch = activeTenant?.hasFeature('search') ?? true;
    final canScan = activeTenant?.hasFeature('scanner') ?? true;
    final canNotify = activeTenant?.hasFeature('notifications') ?? true;
    final canStats = activeTenant?.hasFeature('statistics') ?? true;
    final canReports = activeTenant?.hasFeature('reports') ?? true;

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          // ─── Responsive Executive Header ───
          AppCurvedHeader(
            showBack: false,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
            titleWidget: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Utility Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    // Language Chip
                    Material(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _showLanguageSelector(context, ref, currentLocale),
                        child: SizedBox(
                          height: 40,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 9),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.language_rounded, color: Colors.white, size: 16),
                                const SizedBox(width: 4),
                                Text(
                                  _langShortLabel(currentLocale.languageCode, l10n),
                                  style: GoogleFonts.inter(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (canScan) ...[
                      const SizedBox(width: 6),
                      AppHeaderActionButton(
                        icon: Icons.qr_code_scanner_rounded,
                        tooltip: l10n.scanner_title,
                        onTap: () => context.push(AppRoutes.scanner),
                      ),
                    ],
                    if (canNotify) ...[
                      const SizedBox(width: 6),
                      AppHeaderActionButton(
                        icon: Icons.notifications_outlined,
                        tooltip: l10n.notification_title,
                        showBadge: true,
                        onTap: () => context.push(AppRoutes.notifications),
                      ),
                    ],
                    const SizedBox(width: 6),
                    AppHeaderActionButton(
                      icon: Icons.logout_rounded,
                      tooltip: l10n.dashboard_logout,
                      onTap: () => _confirmLogout(context, ref, l10n),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                // Profile Greeting Row
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.4),
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: initials.isNotEmpty
                            ? Text(
                                initials,
                                style: GoogleFonts.inter(
                                  color: AppTheme.primaryDark,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              )
                            : const Icon(
                                Icons.person_rounded,
                                color: AppTheme.primaryDark,
                                size: 22,
                              ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _getGreeting(l10n),
                            style: GoogleFonts.inter(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w500,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (activeTenant != null) ...[
                  const SizedBox(height: 12),
                  Material(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: hasMultipleTenants
                          ? () => _showTenantSelector(context, ref)
                          : null,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.apartment_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                activeTenant.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                activeTenant.role.toUpperCase(),
                                style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (hasMultipleTenants) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.unfold_more_rounded,
                                color: Colors.white,
                                size: 17,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            // Quick Search Launcher
            bottom: !canSearch
                ? null
                : Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              elevation: 0,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  HapticFeedback.selectionClick();
                  context.push(AppRoutes.search);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.brand100),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search_rounded, color: AppTheme.primaryDark, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.search_placeholder,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 13.5,
                            color: AppTheme.inkMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.brand50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          l10n.common_search,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.primaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ─── Scrollable Content ───
          Expanded(
            child: RefreshIndicator(
              color: AppTheme.primaryDark,
              onRefresh: () async {
                final service = ref.read(voterServiceProvider);
                await Future.wait([
                  service.getVoterCount(forceRefresh: true),
                  service.getVotedVoterCount(forceRefresh: true),
                ]);
                ref.invalidate(voterCountProvider);
                ref.invalidate(votedCountProvider);
                await ref.read(voterCountProvider.future).catchError((_) => 0);
              },
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  const SliverToBoxAdapter(child: SizedBox(height: 16)),

                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        AppTheme.pagePadding,
                        0,
                        AppTheme.pagePadding,
                        14,
                      ),
                      child: OfflineSyncCard(compactMode: true),
                    ),
                  ),

                  // ─── Quick Stats KPI Row ───
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppTheme.pagePadding),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final totalCard = _QuickStatCard(
                            icon: Icons.people_rounded,
                            title: l10n.dashboard_totalVoters,
                            value: voterCountAsync.when(
                              data: (count) => L10nFormat.number(context, count),
                              loading: () => '...',
                              error: (_, _) => '-',
                            ),
                            color: AppTheme.primaryDark,
                            onTap: canStats
                                ? () => ref.read(mainNavProvider.notifier).state = 2
                                : () {},
                          );
                          final votedCard = _QuickStatCard(
                            icon: Icons.how_to_vote_rounded,
                            title: l10n.dashboard_votedToday,
                            value: votedCountAsync.when(
                              data: (count) => L10nFormat.number(context, count),
                              loading: () => '...',
                              error: (_, _) => '-',
                            ),
                            color: AppTheme.successColor,
                            onTap: canReports
                                ? () => ref.read(mainNavProvider.notifier).state = 1
                                : () {},
                          );

                          if (constraints.maxWidth < 240) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                totalCard,
                                const SizedBox(height: 12),
                                votedCard,
                              ],
                            );
                          }
                          return IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: totalCard),
                                const SizedBox(width: 12),
                                Expanded(child: votedCard),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 24)),

                  // ─── Quick Actions Header ───
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppTheme.pagePadding),
                      child: AppSectionHeader(
                        title: l10n.dashboard_adminActions,
                        subtitle: l10n.dashboard_adminActionsDesc,
                        trailing: AppStatusPill(
                          label: l10n.dashboard_modulesCount(
                            L10nFormat.number(context, actions.length),
                          ),
                          color: AppTheme.primaryDark,
                        ),
                      ),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 14)),

                  // ─── Administrative Actions Grid ───
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppTheme.pagePadding,
                      0,
                      AppTheme.pagePadding,
                      28,
                    ),
                    sliver: SliverLayoutBuilder(
                      builder: (context, constraints) {
                        final w = constraints.crossAxisExtent;
                        final cols = w < 320 ? 1 : (w < 580 ? 2 : (w < 820 ? 3 : 4));
                        return SliverGrid(
                          delegate: SliverChildBuilderDelegate(
                            (context, i) => _DashboardCard(item: actions[i]),
                            childCount: actions.length,
                          ),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            mainAxisExtent: 134,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.dashboard_logout),
        content: Text(
          l10n.dashboard_logoutConfirm(l10n.appName),
          style: AppTheme.bodyStyle(size: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.common_cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.dashboard_logout),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authProvider.notifier).logout();
      if (context.mounted) context.go(AppRoutes.login);
    }
  }

  void _showTenantSelector(BuildContext context, WidgetRef ref) {
    final tenantState = ref.read(tenantManagerProvider);
    final available = tenantState.availableTenants;
    final activeId = tenantState.activeTenant?.tenantId;
    if (available.isEmpty) return;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Switch Workspace'),
        content: SizedBox(
          width: 380,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: available.map((t) {
                final selected = t.tenantId == activeId;
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  tileColor: selected ? AppTheme.brand50 : null,
                  leading: Icon(
                    Icons.apartment_rounded,
                    color: selected ? AppTheme.primaryDark : AppTheme.inkMuted,
                  ),
                  title: Text(
                    t.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      fontSize: 13.5,
                      color: selected ? AppTheme.primaryDark : AppTheme.inkPrimary,
                    ),
                  ),
                  subtitle: Text(
                    t.role.toUpperCase(),
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.inkMuted,
                    ),
                  ),
                  trailing: selected
                      ? const Icon(Icons.check_circle_rounded, color: AppTheme.primaryColor)
                      : null,
                  onTap: () async {
                    Navigator.of(dialogContext).pop();
                    if (t.tenantId == activeId) return;
                    await ref.read(tenantManagerProvider.notifier).switchTenant(t.tenantId);
                    ref.invalidate(voterCountProvider);
                    ref.invalidate(votedCountProvider);
                    ref.invalidate(voterStatisticsProvider);
                  },
                );
              }).toList(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(AppLocalizations.of(context)!.common_cancel),
          ),
        ],
      ),
    );
  }

  void _showLanguageSelector(
    BuildContext context,
    WidgetRef ref,
    Locale currentLocale,
  ) {
    final l10n = AppLocalizations.of(context)!;

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(l10n.settings_language),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildLanguageOption(
                dialogContext,
                ref,
                l10n.language_english,
                'en',
                currentLocale.languageCode == 'en',
              ),
              _buildLanguageOption(
                dialogContext,
                ref,
                l10n.language_hindi,
                'hi',
                currentLocale.languageCode == 'hi',
              ),
              _buildLanguageOption(
                dialogContext,
                ref,
                l10n.language_marathi,
                'mr',
                currentLocale.languageCode == 'mr',
              ),
              _buildLanguageOption(
                dialogContext,
                ref,
                l10n.language_tamil,
                'ta',
                currentLocale.languageCode == 'ta',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.common_cancel),
            ),
          ],
        );
      },
    );
  }

  Widget _buildLanguageOption(
    BuildContext context,
    WidgetRef ref,
    String languageName,
    String languageCode,
    bool isSelected,
  ) {
    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      tileColor: isSelected ? AppTheme.brand50 : null,
      title: Text(
        languageName,
        style: GoogleFonts.inter(
          fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
          color: isSelected ? AppTheme.primaryDark : AppTheme.inkPrimary,
        ),
      ),
      trailing: isSelected
          ? const Icon(Icons.check_circle_rounded, color: AppTheme.primaryColor)
          : null,
      onTap: () {
        ref.read(languageProvider.notifier).setLanguage(languageCode);
        Navigator.of(context).pop();
      },
    );
  }
}

class _DashboardCard extends ConsumerWidget {
  final _ActionItem item;
  const _DashboardCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: () {
        HapticFeedback.lightImpact();
        if (item.route.startsWith('tab:')) {
          final tabIndex = int.parse(item.route.split(':')[1]);
          ref.read(mainNavProvider.notifier).state = tabIndex;
        } else {
          context.push(item.route);
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(item.icon, color: item.color, size: 22),
              ),
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceSubtle,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 12,
                  color: AppTheme.inkMuted,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.inkPrimary,
                  height: 1.2,
                ),
              ),
              if (item.subtitle != null) ...[
                const SizedBox(height: 3),
                Text(
                  item.subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppTheme.inkMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickStatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;
  final VoidCallback? onTap;

  const _QuickStatCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: AppTheme.numberStyle(size: 24, color: AppTheme.inkPrimary),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              color: AppTheme.inkMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionItem {
  final String label;
  final String? subtitle;
  final IconData icon;
  final Color color;
  final String route;

  const _ActionItem({
    required this.label,
    this.subtitle,
    required this.icon,
    required this.color,
    required this.route,
  });
}

List<_ActionItem> _getActions(AppLocalizations l10n) => [
      _ActionItem(
        label: l10n.dashboard_reports,
        subtitle: l10n.dashboard_reportsDesc,
        icon: Icons.insert_chart_rounded,
        color: AppTheme.primaryDark,
        route: 'tab:1:${AppRoutes.reports}',
      ),
      _ActionItem(
        label: l10n.dashboard_search,
        subtitle: l10n.dashboard_searchDesc,
        icon: Icons.person_search_rounded,
        color: AppTheme.successColor,
        route: AppRoutes.search,
      ),
      _ActionItem(
        label: l10n.dashboard_users,
        subtitle: l10n.dashboard_usersDesc,
        icon: Icons.group_rounded,
        color: AppTheme.brand800,
        route: 'tab:3:${AppRoutes.userManagement}',
      ),
      _ActionItem(
        label: l10n.dashboard_boothMgt,
        subtitle: l10n.dashboard_boothMgtDesc,
        icon: Icons.how_to_vote_rounded,
        color: AppTheme.successColor,
        route: AppRoutes.boothManagement,
      ),
      _ActionItem(
        label: l10n.dashboard_electionMgt,
        subtitle: l10n.dashboard_electionMgtDesc,
        icon: Icons.ballot_rounded,
        color: AppTheme.warningDark,
        route: AppRoutes.electionManagement,
      ),
      _ActionItem(
        label: l10n.dashboard_statistics,
        subtitle: l10n.dashboard_statisticsDesc,
        icon: Icons.pie_chart_rounded,
        color: AppTheme.primaryColor,
        route: 'tab:2:${AppRoutes.statistics}',
      ),
      _ActionItem(
        label: l10n.dashboard_survey,
        subtitle: l10n.dashboard_surveyDesc,
        icon: Icons.assignment_rounded,
        color: AppTheme.brand600,
        route: AppRoutes.survey,
      ),
      _ActionItem(
        label: l10n.dashboard_query,
        subtitle: l10n.dashboard_queryDesc,
        icon: Icons.support_agent_rounded,
        color: AppTheme.successColor,
        route: AppRoutes.query,
      ),
      _ActionItem(
        label: l10n.dashboard_map,
        subtitle: l10n.dashboard_mapDesc,
        icon: Icons.map_rounded,
        color: AppTheme.brand700,
        route: AppRoutes.wardMap,
      ),
      _ActionItem(
        label: l10n.dashboard_about,
        subtitle: l10n.dashboard_aboutDesc,
        icon: Icons.info_outline_rounded,
        color: AppTheme.brand900,
        route: AppRoutes.about,
      ),
    ];
