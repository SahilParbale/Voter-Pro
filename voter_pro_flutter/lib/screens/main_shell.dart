import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
<<<<<<< HEAD
=======
import 'package:voter_pro_flutter/providers/main_nav_provider.dart';
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
import 'package:voter_pro_flutter/screens/dashboard_screen.dart';
import 'package:voter_pro_flutter/screens/reports_screen.dart';
import 'package:voter_pro_flutter/screens/settings_screen.dart';
import 'package:voter_pro_flutter/screens/statistics_screen.dart';
import 'package:voter_pro_flutter/screens/user_management_screen.dart';

/// MainShell — bottom navigation shell with non-looping horizontal screen slider.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  PageController? _pageController;
  bool _isAnimatingToPage = false;

  final List<Widget> _pages = const [
    _KeepAlivePage(child: DashboardScreen()),
    _KeepAlivePage(child: ReportsScreen()),
    _KeepAlivePage(child: StatisticsScreen()),
    _KeepAlivePage(child: UserManagementScreen()),
    _KeepAlivePage(child: SettingsScreen()),
  ];

<<<<<<< HEAD
  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(mainNavProvider);
    final l10n = AppLocalizations.of(context)!;

    final navItems = [
      _NavItem(icon: Icons.home_rounded, label: l10n.nav_home),
      _NavItem(icon: Icons.bar_chart_rounded, label: l10n.reports_title),
      _NavItem(icon: Icons.pie_chart_rounded, label: l10n.nav_stats),
      _NavItem(icon: Icons.group_rounded, label: l10n.nav_users),
      _NavItem(icon: Icons.settings_rounded, label: l10n.settings_title),
=======
  PageController _ensureController() {
    return _pageController ??= PageController(initialPage: ref.read(mainNavProvider));
  }

  @override
  void initState() {
    super.initState();
    _ensureController();
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  Future<void> _slideToPage(int targetIndex) async {
    final controller = _ensureController();
    if (!controller.hasClients) return;
    final currentPage = controller.page?.round() ?? 0;
    if (currentPage == targetIndex) return;

    _isAnimatingToPage = true;
    try {
      await controller.animateToPage(
        targetIndex,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    } finally {
      _isAnimatingToPage = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(mainNavProvider);
    final controller = _ensureController();
    final l10n = AppLocalizations.of(context)!;

    // Sync programmatic tab changes (e.g. from Dashboard quick actions) to PageView
    ref.listen<int>(mainNavProvider, (previous, next) {
      if (previous != next) {
        _slideToPage(next);
      }
    });

    final navItems = [
      _NavItem(
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: l10n.dashboard_title,
      ),
      _NavItem(
        icon: Icons.insert_chart_outlined_rounded,
        activeIcon: Icons.insert_chart_rounded,
        label: l10n.dashboard_reports,
      ),
      _NavItem(
        icon: Icons.pie_chart_outline_rounded,
        activeIcon: Icons.pie_chart_rounded,
        label: l10n.dashboard_statistics,
      ),
      _NavItem(
        icon: Icons.group_outlined,
        activeIcon: Icons.group_rounded,
        label: l10n.dashboard_users,
      ),
      _NavItem(
        icon: Icons.settings_outlined,
        activeIcon: Icons.settings_rounded,
        label: l10n.dashboard_settings,
      ),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
    ];

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: PageView(
        controller: controller,
        // Strictly bounded left-to-right and right-to-left (never loops)
        physics: const ClampingScrollPhysics(),
        onPageChanged: (index) {
          if (_isAnimatingToPage) return;
          if (ref.read(mainNavProvider) != index) {
            HapticFeedback.selectionClick();
            ref.read(mainNavProvider.notifier).state = index;
          }
        },
        children: _pages,
      ),
      bottomNavigationBar: Container(
<<<<<<< HEAD
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppTheme.lightBorder, width: 1)),
=======
        decoration: BoxDecoration(
          color: AppTheme.lightSurface,
          border: const Border(top: BorderSide(color: AppTheme.lightBorder, width: 1)),
          boxShadow: [
            BoxShadow(
              color: AppTheme.brand950.withValues(alpha: 0.05),
              blurRadius: 18,
              offset: const Offset(0, -4),
            ),
          ],
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
<<<<<<< HEAD
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(navItems.length, (i) {
                final item = navItems[i];
                final isActive = currentIndex == i;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => ref.read(mainNavProvider.notifier).state = i,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item.icon,
                          color: isActive ? AppTheme.primaryColor : Colors.black38,
                          size: 26),
                        const SizedBox(height: 4),
                        Text(
                          item.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                            color: isActive ? AppTheme.primaryColor : Colors.black45)),
                      ],
=======
              children: List.generate(navItems.length, (i) {
                final item = navItems[i];
                final isActive = currentIndex == i;
                return Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      if (currentIndex != i) {
                        HapticFeedback.selectionClick();
                        ref.read(mainNavProvider.notifier).state = i;
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: isActive ? AppTheme.brand100 : Colors.transparent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Icon(
                              isActive ? item.activeIcon : item.icon,
                              color: isActive ? AppTheme.primaryDark : AppTheme.inkMuted,
                              size: 22,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                              color: isActive ? AppTheme.primaryDark : AppTheme.inkMuted,
                            ),
                          ),
                        ],
                      ),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
<<<<<<< HEAD
=======
  }
}

class _KeepAlivePage extends StatefulWidget {
  final Widget child;
  const _KeepAlivePage({required this.child});

  @override
  State<_KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<_KeepAlivePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}
