import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/main_nav_provider.dart';
import 'package:voter_pro_flutter/screens/dashboard_screen.dart';
import 'package:voter_pro_flutter/screens/reports_screen.dart';
import 'package:voter_pro_flutter/screens/settings_screen.dart';
import 'package:voter_pro_flutter/screens/statistics_screen.dart';
import 'package:voter_pro_flutter/screens/user_management_screen.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';

/// MainShell — bottom navigation shell with non-looping horizontal screen slider.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  PageController? _pageController;
  final List<int> _tabHistory = [0];
  bool _isNavigatingBack = false;

  final List<Widget> _pages = const [
    _KeepAlivePage(child: DashboardScreen()),
    _KeepAlivePage(child: ReportsScreen()),
    _KeepAlivePage(child: StatisticsScreen()),
    _KeepAlivePage(child: UserManagementScreen()),
    _KeepAlivePage(child: SettingsScreen()),
  ];

  PageController _ensureController() {
    return _pageController ??= PageController(initialPage: ref.read(mainNavProvider));
  }

  @override
  void initState() {
    super.initState();
    final initial = ref.read(mainNavProvider);
    if (initial != 0) {
      _tabHistory.add(initial);
    }
    _ensureController();
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  void _switchToPage(int targetIndex) {
    final controller = _ensureController();
    if (!controller.hasClients) return;
    final currentPage = controller.page?.round() ?? 0;
    if (currentPage == targetIndex) return;
    controller.jumpToPage(targetIndex);
  }

  void _handleBackNavigation(int defaultTabIndex) {
    if (_tabHistory.length > 1) {
      _tabHistory.removeLast();
      final previousTab = _tabHistory.last;
      _isNavigatingBack = true;
      ref.read(mainNavProvider.notifier).state = previousTab;
      _isNavigatingBack = false;
      setState(() {});
      return;
    }

    if (ref.read(mainNavProvider) != defaultTabIndex) {
      _tabHistory
        ..clear()
        ..add(defaultTabIndex);
      _isNavigatingBack = true;
      ref.read(mainNavProvider.notifier).state = defaultTabIndex;
      _isNavigatingBack = false;
      setState(() {});
    }
  }

  static const List<String> _tabFeatureKeys = [
    'dashboard',
    'reports',
    'statistics',
    'users',
    'settings',
  ];

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(mainNavProvider);
    final activeTenant = ref.watch(activeTenantProvider);
    final controller = _ensureController();
    final l10n = AppLocalizations.of(context)!;

    final allowedIndices = <int>[
      for (int i = 0; i < _tabFeatureKeys.length; i++)
        if (activeTenant?.hasFeature(_tabFeatureKeys[i]) ?? true) i,
    ];
    final effectiveAllowedIndices =
        allowedIndices.isEmpty ? const [4] : allowedIndices;
    final defaultTabIndex = effectiveAllowedIndices.first;

    if (!effectiveAllowedIndices.contains(currentIndex)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(mainNavProvider.notifier).state = defaultTabIndex;
        _switchToPage(defaultTabIndex);
      });
    }

    // Sync programmatic tab changes (e.g. from Dashboard quick actions) cleanly without swipe
    ref.listen<int>(mainNavProvider, (previous, next) {
      if (!_isNavigatingBack) {
        if (next == 0) {
          _tabHistory
            ..clear()
            ..add(0);
        } else if (_tabHistory.isEmpty || _tabHistory.last != next) {
          _tabHistory.add(next);
          if (_tabHistory.length > 20) {
            _tabHistory.removeAt(0);
          }
        }
      }
      if (previous != next) {
        _switchToPage(next);
      }
    });

    final navItems = [
      _NavItem(
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: l10n.nav_home,
      ),
      _NavItem(
        icon: Icons.insert_chart_outlined_rounded,
        activeIcon: Icons.insert_chart_rounded,
        label: l10n.reports_title,
      ),
      _NavItem(
        icon: Icons.pie_chart_outline_rounded,
        activeIcon: Icons.pie_chart_rounded,
        label: l10n.nav_stats,
      ),
      _NavItem(
        icon: Icons.group_outlined,
        activeIcon: Icons.group_rounded,
        label: l10n.nav_users,
      ),
      _NavItem(
        icon: Icons.settings_outlined,
        activeIcon: Icons.settings_rounded,
        label: l10n.settings_title,
      ),
    ];

    final canPopApp = currentIndex == defaultTabIndex && _tabHistory.length <= 1;

    return PopScope(
      canPop: canPopApp,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBackNavigation(defaultTabIndex);
      },
      child: Scaffold(
        backgroundColor: AppTheme.lightBg,
        body: PageView(
          controller: controller,
          physics: const NeverScrollableScrollPhysics(),
          children: _pages,
        ),
      bottomNavigationBar: effectiveAllowedIndices.length < 2
          ? null
          : Container(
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
        ),
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1.0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  children: effectiveAllowedIndices.map((i) {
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
                              fontWeight: isActive ? FontWeight.w500 : FontWeight.w400,
                              color: isActive ? AppTheme.primaryDark : AppTheme.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
                ),
              ),
            ),
          ),
        ),
      ),
      ),
    );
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
