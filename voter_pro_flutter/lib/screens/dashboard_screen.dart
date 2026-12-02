import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:voter_pro_flutter/core/router.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/providers/auth_provider.dart';
import 'package:voter_pro_flutter/providers/language_provider.dart';

import 'package:voter_pro_flutter/providers/main_nav_provider.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  String _getGreeting(AppLocalizations l10n) {
    final hour = DateTime.now().hour;
    if (hour < 12) return l10n.greeting_morning;
    if (hour < 17) return l10n.greeting_afternoon;
    return l10n.greeting_evening;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final l10n = AppLocalizations.of(context)!;
    final currentLocale = ref.watch(languageProvider);

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Stack(
        children: [
          // ─── Scrolling Content ───
          CustomScrollView(
            slivers: [
              // Padding to push content below the fixed header
              const SliverToBoxAdapter(child: SizedBox(height: 200)),

              // ─── Banner Carousel ───
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: _BannerCarousel(),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 24)),

              // ─── Quick Stats Section ───
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: _QuickStatCard(
                          icon: Icons.people_rounded,
                          title: l10n.dashboard_totalVoters,
                          value: L10nFormat.number(context, 12458),
                          color: AppTheme.primaryDark,
                          change: L10nFormat.digits(context, '+2.3%'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _QuickStatCard(
                          icon: Icons.how_to_vote_rounded,
                          title: l10n.dashboard_votedToday,
                          value: L10nFormat.number(context, 847),
                          color: AppTheme.successColor,
                          change: L10nFormat.digits(context, '+12%'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 32)),

              // ─── Quick Actions heading ───
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.dashboard_adminActions,
                        style: GoogleFonts.inter(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.dashboard_adminActionsDesc,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: Colors.black54,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 16)),

              // ─── Grid of action cards ───
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => _DashboardCard(item: _getActions(l10n)[i]),
                    childCount: _getActions(l10n).length,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: 1.15,
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 48)),
            ],
          ),

          // ─── Fixed Curved Executive Header ───
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Stack(
              children: [
                // Curved Background
                Container(
                  height: 180,
                  decoration: const BoxDecoration(
                    color: AppTheme.primaryDark,
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(32),
                      bottomRight: Radius.circular(32),
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                    child: Column(
                      children: [
                        // Top row with Language and Logout
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.language_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                              onPressed: () => _showLanguageSelector(
                                context,
                                ref,
                                currentLocale,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.logout_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                              onPressed: () async {
                                await ref.read(authProvider.notifier).logout();
                                if (context.mounted)
                                  context.go(AppRoutes.login);
                              },
                            ),
                          ],
                        ),
                        // Profile row
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 0,
                            vertical: 16,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _getGreeting(l10n),
                                    style: GoogleFonts.inter(
                                      color: Colors.white.withOpacity(0.9),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    user?.name ?? l10n.dashboard_officialUser,
                                    style: GoogleFonts.inter(
                                      color: Colors.white,
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      shape: BoxShape.circle,
                                    ),
                                    child: IconButton(
                                      icon: const Icon(
                                        Icons.qr_code_scanner_rounded,
                                        color: Colors.white,
                                      ),
                                      onPressed: () {
                                        context.push(AppRoutes.scanner);
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      shape: BoxShape.circle,
                                    ),
                                    child: IconButton(
                                      icon: const Icon(
                                        Icons.notifications_outlined,
                                        color: Colors.white,
                                      ),
                                      onPressed: () =>
                                          context.push(AppRoutes.notifications),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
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

  void _showLanguageSelector(
    BuildContext context,
    WidgetRef ref,
    Locale currentLocale,
  ) {
    final l10n = AppLocalizations.of(context)!;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            l10n.settings_language,
            style: GoogleFonts.inter(fontWeight: FontWeight.bold),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildLanguageOption(
                context,
                ref,
                l10n.language_english,
                'en',
                currentLocale.languageCode == 'en',
              ),
              _buildLanguageOption(
                context,
                ref,
                l10n.language_hindi,
                'hi',
                currentLocale.languageCode == 'hi',
              ),
              _buildLanguageOption(
                context,
                ref,
                l10n.language_marathi,
                'mr',
                currentLocale.languageCode == 'mr',
              ),
              _buildLanguageOption(
                context,
                ref,
                l10n.language_tamil,
                'ta',
                currentLocale.languageCode == 'ta',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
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
      title: Text(
        languageName,
        style: GoogleFonts.inter(fontWeight: FontWeight.w500),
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
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            HapticFeedback.lightImpact();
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: item.color.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(item.icon, color: item.color, size: 24),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: Colors.black26,
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.label,
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (item.subtitle != null)
                      Text(
                        item.subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: Colors.black54,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickStatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;
  final String change;

  const _QuickStatCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
    required this.change,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  change,
                  style: GoogleFonts.inter(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: Colors.black54,
              fontWeight: FontWeight.w600,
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
    color: AppTheme.brand700, // Deep Blue
    route: 'tab:1:${AppRoutes.reports}',
  ),
  _ActionItem(
    label: l10n.dashboard_search,
    subtitle: l10n.dashboard_searchDesc,
    icon: Icons.search_rounded,
    color: const Color(0xFF28A745), // Green
    route: AppRoutes.search,
  ),
  _ActionItem(
    label: l10n.dashboard_users,
    subtitle: l10n.dashboard_usersDesc,
    icon: Icons.group_rounded,
    color: AppTheme.brand800, // Darker Blue
    route: 'tab:3:${AppRoutes.userManagement}',
  ),
  _ActionItem(
    label: l10n.dashboard_statistics,
    subtitle: l10n.dashboard_statisticsDesc,
    icon: Icons.pie_chart_rounded,
    color: const Color(0xFF20C997), // Teal Green
    route: 'tab:2:${AppRoutes.statistics}',
  ),
  _ActionItem(
    label: l10n.dashboard_survey,
    subtitle: l10n.dashboard_surveyDesc,
    icon: Icons.assignment_rounded,
    color: AppTheme.brand500, // Mid Blue
    route: AppRoutes.survey,
  ),
  _ActionItem(
    label: l10n.dashboard_query,
    subtitle: l10n.dashboard_queryDesc,
    icon: Icons.help_outline_rounded,
    color: const Color(0xFF38B000), // Mid Green
    route: AppRoutes.query,
  ),
  _ActionItem(
    label: l10n.dashboard_about,
    subtitle: l10n.dashboard_aboutDesc,
    icon: Icons.info_outline_rounded,
    color: AppTheme.brand900, // Darkest Blue
    route: AppRoutes.about,
  ),
  _ActionItem(
    label: l10n.dashboard_map,
    subtitle: l10n.dashboard_mapDesc,
    icon: Icons.map_rounded,
    color: const Color(0xFF008000), // Classic Green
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
    'assets/images/banner_1.jpg',
    'assets/images/banner_2.jpg',
    'assets/images/banner_3.jpg',
    'assets/images/banner_4.jpg',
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
        Container(
          height: 140, // Reduced from 160
          width: double.infinity,
          margin: const EdgeInsets.symmetric(
            horizontal: 4,
          ), // Added subtle margin
          decoration: BoxDecoration(
            color: Colors.white, // Ensure white background
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 15,
                offset: const Offset(0, 6),
              ),
            ],
          ),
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
                    debugPrint(
                      'Error loading asset ${_banners[index]}: $error',
                    );
                    return Container(
                      decoration: BoxDecoration(color: Colors.grey.shade200),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.image_not_supported_outlined,
                              size: 32,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              AppLocalizations.of(context)!.dashboard_bannerNotFound(
                                L10nFormat.digits(context, '${index + 1}'),
                              ),
                              style: GoogleFonts.inter(
                                color: Colors.grey.shade500,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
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
              height: 6,
              width: _currentIndex == index ? 24 : 6,
              decoration: BoxDecoration(
                color: _currentIndex == index
                    ? AppTheme.primaryDark
                    : Colors.grey.withOpacity(0.3),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
