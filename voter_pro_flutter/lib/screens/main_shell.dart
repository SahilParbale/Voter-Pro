import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/screens/dashboard_screen.dart';
import 'package:voter_pro_flutter/screens/reports_screen.dart';
import 'package:voter_pro_flutter/screens/statistics_screen.dart';
import 'package:voter_pro_flutter/screens/user_management_screen.dart';
import 'package:voter_pro_flutter/screens/settings_screen.dart';

import 'package:voter_pro_flutter/providers/main_nav_provider.dart';

/// MainShell — bottom navigation shell (replicates the 5-tab bottom nav in App.tsx)
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  final List<Widget> _pages = const [
    DashboardScreen(),
    ReportsScreen(),
    StatisticsScreen(),
    UserManagementScreen(),
    SettingsScreen(),
  ];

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
    ];

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: IndexedStack(
        index: currentIndex,
        children: _pages),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppTheme.lightBorder, width: 1)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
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
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem({required this.icon, required this.label});
}
