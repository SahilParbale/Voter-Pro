import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:voter_pro_flutter/core/theme.dart';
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

  final List<_NavItem> _navItems = const [
    _NavItem(icon: Icons.home_rounded,        label: 'Home'),
    _NavItem(icon: Icons.bar_chart_rounded,   label: 'Reports'),
    _NavItem(icon: Icons.pie_chart_rounded,   label: 'Stats'),
    _NavItem(icon: Icons.group_rounded,       label: 'Users'),
    _NavItem(icon: Icons.settings_rounded,    label: 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(mainNavProvider);

    return Scaffold(
      body: IndexedStack(
        index: currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(_navItems.length, (i) {
                final item = _navItems[i];
                final isActive = currentIndex == i;
                return GestureDetector(
                  onTap: () => ref.read(mainNavProvider.notifier).state = i,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isActive
                          ? AppTheme.primaryColor
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item.icon,
                          color: isActive ? Colors.white : const Color(0xFF94A3B8),
                          size: 22,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.label,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: isActive ? Colors.white : const Color(0xFF94A3B8),
                          ),
                        ),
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
