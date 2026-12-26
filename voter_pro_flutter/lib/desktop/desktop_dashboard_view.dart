import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/auth_provider.dart';
import 'package:voter_pro_flutter/providers/desktop_nav_provider.dart';
import 'package:voter_pro_flutter/providers/voter_provider.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
import 'package:voter_pro_flutter/widgets/offline_sync_card.dart';

class DesktopDashboardView extends ConsumerStatefulWidget {
  const DesktopDashboardView({super.key});

  @override
  ConsumerState<DesktopDashboardView> createState() => _DesktopDashboardViewState();
}

class _DesktopDashboardViewState extends ConsumerState<DesktopDashboardView> {
  bool _refreshing = false;

  Future<void> _refreshCounts() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      final service = ref.read(voterServiceProvider);
      await Future.wait([
        service.getVoterCount(forceRefresh: true),
        service.getVotedVoterCount(forceRefresh: true),
      ]);
      ref.invalidate(voterCountProvider);
      ref.invalidate(votedCountProvider);
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  String _getGreeting(AppLocalizations l10n) {
    final hour = DateTime.now().hour;
    if (hour < 12) return l10n.greeting_morning;
    if (hour < 17) return l10n.greeting_afternoon;
    return l10n.greeting_evening;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.watch(authProvider).user;
    final activeTenant = ref.watch(activeTenantProvider);
    bool canSee(String key) => activeTenant?.hasFeature(key) ?? true;
    final voterCountAsync = ref.watch(voterCountProvider);
    final votedCountAsync = ref.watch(votedCountProvider);
    final r = DesktopResponsive.of(context);
    final displayName = (user?.name.trim().isNotEmpty ?? false)
        ? L10nFormat.digits(context, user!.name.trim())
        : l10n.dashboard_officialUser;

    final modules = [
      _ModuleEntry(
        key: 'reports',
        title: l10n.dashboard_reports,
        subtitle: l10n.dashboard_reportsDesc,
        icon: Icons.insert_chart_rounded,
        color: AppTheme.primaryDark,
      ),
      _ModuleEntry(
        key: 'search',
        title: l10n.dashboard_search,
        subtitle: l10n.dashboard_searchDesc,
        icon: Icons.person_search_rounded,
        color: AppTheme.successColor,
      ),
      _ModuleEntry(
        key: 'users',
        title: l10n.dashboard_users,
        subtitle: l10n.dashboard_usersDesc,
        icon: Icons.group_rounded,
        color: AppTheme.brand800,
      ),
      _ModuleEntry(
        key: 'booth_management',
        title: l10n.dashboard_boothMgt,
        subtitle: l10n.dashboard_boothMgtDesc,
        icon: Icons.how_to_vote_rounded,
        color: AppTheme.successColor,
      ),
      _ModuleEntry(
        key: 'election_management',
        title: l10n.dashboard_electionMgt,
        subtitle: l10n.dashboard_electionMgtDesc,
        icon: Icons.ballot_rounded,
        color: AppTheme.warningDark,
      ),
      _ModuleEntry(
        key: 'statistics',
        title: l10n.dashboard_statistics,
        subtitle: l10n.dashboard_statisticsDesc,
        icon: Icons.pie_chart_rounded,
        color: AppTheme.primaryColor,
      ),
      _ModuleEntry(
        key: 'survey',
        title: l10n.dashboard_survey,
        subtitle: l10n.dashboard_surveyDesc,
        icon: Icons.assignment_rounded,
        color: AppTheme.brand600,
      ),
      _ModuleEntry(
        key: 'query',
        title: l10n.dashboard_query,
        subtitle: l10n.dashboard_queryDesc,
        icon: Icons.support_agent_rounded,
        color: AppTheme.successColor,
      ),
      _ModuleEntry(
        key: 'ward_map',
        title: l10n.dashboard_map,
        subtitle: l10n.dashboard_mapDesc,
        icon: Icons.map_rounded,
        color: AppTheme.brand700,
      ),
      _ModuleEntry(
        key: 'about',
        title: l10n.dashboard_about,
        subtitle: l10n.dashboard_aboutDesc,
        icon: Icons.info_outline_rounded,
        color: AppTheme.brand900,
      ),
    ].where((m) => canSee(m.key)).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final contentWidth = constraints.maxWidth - (r.contentPadding * 2);
        final kpiCols = contentWidth < 920 ? 2 : 4;
        final moduleCols = contentWidth < 680 ? 2 : (contentWidth < 980 ? 3 : 4);

        return SingleChildScrollView(
          padding: r.screenPadding,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1360),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Welcome Banner Bar
                  AppCard(
                    padding: EdgeInsets.symmetric(
                      horizontal: contentWidth < 560 ? 16 : 22,
                      vertical: 16,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryDark,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.waving_hand_rounded, color: Colors.white, size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_getGreeting(l10n)} $displayName',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.inkPrimary,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.dashboard_adminActionsDesc,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  color: AppTheme.inkMuted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: l10n.common_refresh,
                          onPressed: _refreshing ? null : _refreshCounts,
                          icon: _refreshing
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppTheme.primaryDark,
                                  ),
                                )
                              : const Icon(
                                  Icons.refresh_rounded,
                                  color: AppTheme.primaryDark,
                                  size: 20,
                                ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),
                  const OfflineSyncCard(compactMode: true),
                  const SizedBox(height: 16),

                  // KPI Row (fixed height via mainAxisExtent to prevent overflow)
                  GridView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: contentWidth < 460 ? 1 : kpiCols,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      mainAxisExtent: 108,
                    ),
                    children: [
                      _DesktopKpiCard(
                        title: l10n.dashboard_totalVoters,
                        value: voterCountAsync.when(
                          data: (c) => L10nFormat.number(context, c),
                          loading: () => '...',
                          error: (_, _) => '-',
                        ),
                        icon: Icons.people_rounded,
                        color: AppTheme.primaryDark,
                        onTap: canSee('search')
                            ? () => ref.read(desktopNavProvider.notifier).setScreen('search')
                            : () {},
                      ),
                      _DesktopKpiCard(
                        title: l10n.dashboard_votedToday,
                        value: votedCountAsync.when(
                          data: (c) => L10nFormat.number(context, c),
                          loading: () => '...',
                          error: (_, _) => '-',
                        ),
                        icon: Icons.how_to_vote_rounded,
                        color: AppTheme.successColor,
                        onTap: canSee('reports')
                            ? () => ref.read(desktopNavProvider.notifier).setScreen('reports')
                            : () {},
                      ),
                      _DesktopKpiCard(
                        title: l10n.stats_totalBooths,
                        value: l10n.desktop_boothAnalytics,
                        badge: l10n.desktop_viewBadge,
                        icon: Icons.apartment_rounded,
                        color: AppTheme.primaryColor,
                        onTap: canSee('booth_wise')
                            ? () => ref.read(desktopNavProvider.notifier).setScreen('booth_wise')
                            : () {},
                      ),
                      _DesktopKpiCard(
                        title: l10n.dashboard_statistics,
                        value: l10n.desktop_demographics,
                        badge: l10n.desktop_chartsBadge,
                        icon: Icons.pie_chart_rounded,
                        color: AppTheme.brand800,
                        onTap: canSee('statistics')
                            ? () => ref.read(desktopNavProvider.notifier).setScreen('statistics')
                            : () {},
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  AppSectionHeader(
                    title: l10n.dashboard_adminActions,
                    subtitle: l10n.dashboard_adminActionsDesc,
                    trailing: AppStatusPill(
                      label: l10n.dashboard_modulesCount(
                        L10nFormat.number(context, modules.length),
                      ),
                      color: AppTheme.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 14),

                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: modules.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: moduleCols,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      mainAxisExtent: 136,
                    ),
                    itemBuilder: (context, index) => _DesktopModuleCard(
                      entry: modules[index],
                      onTap: () => ref.read(desktopNavProvider.notifier).setScreen(modules[index].key),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DesktopKpiCard extends StatefulWidget {
  final String title;
  final String value;
  final String? badge;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _DesktopKpiCard({
    required this.title,
    required this.value,
    this.badge,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  State<_DesktopKpiCard> createState() => _DesktopKpiCardState();
}

class _DesktopKpiCardState extends State<_DesktopKpiCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _hovered ? AppTheme.brand300 : AppTheme.lightBorder,
              width: _hovered ? 1.5 : 1,
            ),
            boxShadow: _hovered ? AppTheme.floatingShadow : AppTheme.cardShadow,
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: widget.color.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(widget.icon, color: widget.color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.inkMuted,
                            ),
                          ),
                        ),
                        if (widget.badge != null) ...[
                          const SizedBox(width: 6),
                          Flexible(
                            flex: 0,
                            child: AppStatusPill(label: widget.badge!, color: widget.color),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        widget.value,
                        maxLines: 1,
                        style: AppTheme.numberStyle(size: 19, color: AppTheme.inkPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModuleEntry {
  final String key;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _ModuleEntry({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
  });
}

class _DesktopModuleCard extends StatefulWidget {
  final _ModuleEntry entry;
  final VoidCallback onTap;

  const _DesktopModuleCard({required this.entry, required this.onTap});

  @override
  State<_DesktopModuleCard> createState() => _DesktopModuleCardState();
}

class _DesktopModuleCardState extends State<_DesktopModuleCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _hovered ? AppTheme.brand300 : AppTheme.lightBorder,
              width: _hovered ? 1.5 : 1,
            ),
            boxShadow: _hovered ? AppTheme.floatingShadow : AppTheme.cardShadow,
          ),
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
                      color: widget.entry.color.withValues(alpha: 0.11),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(widget.entry.icon, color: widget.entry.color, size: 22),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: _hovered ? AppTheme.primaryDark : AppTheme.inkMuted,
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.entry.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.entry.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      color: AppTheme.inkMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
