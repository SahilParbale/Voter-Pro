import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:voter_pro_flutter/core/router.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/providers/auth_provider.dart';

import 'package:voter_pro_flutter/providers/main_nav_provider.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final name = user?.name ?? 'Admin';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ─── Header ───
            SliverToBoxAdapter(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppTheme.primaryColor, AppTheme.accentColor],
                  ),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(28),
                    bottomRight: Radius.circular(28),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: Colors.white.withOpacity(0.25),
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : 'A',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Welcome back,',
                            style: TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                          Text(
                            name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.logout_rounded, color: Colors.white),
                      onPressed: () async {
                        await ref.read(authProvider.notifier).logout();
                        if (context.mounted) context.go(AppRoutes.login);
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 20)),

            // ─── Banner Carousel ───
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: _BannerCarousel(),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 20)),

            // ─── Quick Actions heading ───
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Quick Actions',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),

            // ─── Grid of action cards ───
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, i) => _DashboardCard(item: _actions[i]),
                  childCount: _actions.length,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.2,
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
          ],
        ),
      ),
    );
  }
}

class _DashboardCard extends ConsumerWidget {
  final _ActionItem item;
  const _DashboardCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      elevation: 2,
      shadowColor: item.color.withOpacity(0.15),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          if (item.route.startsWith('tab:')) {
            final tabIndex = int.parse(item.route.split(':')[1]);
            ref.read(mainNavProvider.notifier).state = tabIndex;
          } else {
            context.push(item.route);
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [item.color.withOpacity(0.8), item.color],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(item.icon, color: Colors.white, size: 22),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  if (item.subtitle != null)
                    Text(
                      item.subtitle!,
                      style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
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

const List<_ActionItem> _actions = [
  _ActionItem(
    label: 'Report',
    subtitle: 'All reports',
    icon: Icons.insert_chart_rounded,
    color: AppTheme.primaryColor,
    route: 'tab:1:${AppRoutes.reports}',
  ),
  _ActionItem(
    label: 'Search Voter',
    subtitle: 'Find by name/ID',
    icon: Icons.search_rounded,
    color: Color(0xFF10B981),
    route: AppRoutes.search,
  ),
  _ActionItem(
    label: 'User Mgt',
    subtitle: 'Manage users',
    icon: Icons.group_rounded,
    color: Color(0xFFF59E0B),
    route: 'tab:3:${AppRoutes.userManagement}',
  ),
  _ActionItem(
    label: 'Statistics',
    subtitle: 'View stats',
    icon: Icons.pie_chart_rounded,
    color: Color(0xFFEF4444),
    route: 'tab:2:${AppRoutes.statistics}',
  ),
  _ActionItem(
    label: 'Survey',
    subtitle: 'Conduct survey',
    icon: Icons.assignment_rounded,
    color: Color(0xFF8B5CF6),
    route: AppRoutes.survey,
  ),
  _ActionItem(
    label: 'Query',
    subtitle: 'Custom queries',
    icon: Icons.help_outline_rounded,
    color: Color(0xFF06B6D4),
    route: AppRoutes.query,
  ),
  _ActionItem(
    label: 'About',
    subtitle: 'App info',
    icon: Icons.info_outline_rounded,
    color: Color(0xFFF97316),
    route: AppRoutes.about,
  ),
  _ActionItem(
    label: 'Ward Map',
    subtitle: 'View on map',
    icon: Icons.map_rounded,
    color: Color(0xFFEC4899),
    route: AppRoutes.wardMap,
  ),
];

// ───────────────────────────────────────────────
// Banner Carousel
// ───────────────────────────────────────────────
class _BannerCarousel extends StatefulWidget {
  const _BannerCarousel();

  @override
  State<_BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<_BannerCarousel> {
  late PageController _pageController;
  int _currentIndex = 0;
  
  // Same banner names as the React project's public folder
  final List<String> _banners = [
    'assets/images/banner 1.jpeg',
    'assets/images/banner 2.jpeg',
    'assets/images/banner 3.jpeg',
    'assets/images/Banner 4.jpeg',
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    _startAutoScroll();
  }

  void _startAutoScroll() {
    Future.delayed(const Duration(seconds: 4), () {
      if (!mounted) return;
      if (_pageController.hasClients) {
        final nextPage = (_currentIndex + 1) % _banners.length;
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOut,
        );
      }
      _startAutoScroll();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 160,
          width: double.infinity,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: PageView.builder(
              controller: _pageController,
              onPageChanged: (index) {
                setState(() => _currentIndex = index);
              },
              itemCount: _banners.length,
              itemBuilder: (context, index) {
                return Image.asset(
                  _banners[index],
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    // Fallback gradient if images are not yet placed in assets/images/
                    return Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppTheme.primaryColor.withOpacity(0.6), 
                            AppTheme.accentColor.withOpacity(0.6)
                          ],
                        ),
                      ),
                      child: Center(
                        child: Text(
                          'Banner ${index + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Dots indicator
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            _banners.length,
            (index) => AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              height: 8,
              width: _currentIndex == index ? 24 : 8,
              decoration: BoxDecoration(
                color: _currentIndex == index 
                    ? AppTheme.primaryColor 
                    : Colors.grey.withOpacity(0.4),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

