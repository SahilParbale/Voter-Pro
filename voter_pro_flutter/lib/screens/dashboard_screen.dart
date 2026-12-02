import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:voter_pro_flutter/core/router.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/auth_provider.dart';
import 'package:voter_pro_flutter/providers/language_provider.dart';
import 'package:voter_pro_flutter/providers/main_nav_provider.dart';
<<<<<<< HEAD
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
=======
import 'package:voter_pro_flutter/providers/voter_provider.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  String _getGreeting(AppLocalizations l10n) {
    final hour = DateTime.now().hour;
    if (hour < 12) return l10n.greeting_morning;
    if (hour < 17) return l10n.greeting_afternoon;
    return l10n.greeting_evening;
  }

  String _langShortLabel(String code) {
    switch (code) {
      case 'hi':
        return 'हिंदी';
      case 'mr':
        return 'मराठी';
      case 'ta':
        return 'தமிழ்';
      default:
        return 'EN';
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'VP';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final l10n = AppLocalizations.of(context)!;
    final currentLocale = ref.watch(languageProvider);
    final displayName = (user?.name.trim().isNotEmpty ?? false)
        ? user!.name.trim()
        : l10n.dashboard_officialUser;
    final voterCountAsync = ref.watch(voterCountProvider);
    final numberFmt = NumberFormat.decimalPattern();

    final actions = _getActions(l10n);

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
<<<<<<< HEAD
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
=======
          // ─── Responsive Executive Header ───
          AppCurvedHeader(
            showBack: false,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
            titleWidget: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
              children: [
                // Top Utility Row
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.how_to_vote_rounded, color: Colors.white, size: 14),
                          const SizedBox(width: 6),
                          Text(
                            'VOTER PRO',
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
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
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.language_rounded, color: Colors.white, size: 17),
                                const SizedBox(width: 5),
                                Text(
                                  _langShortLabel(currentLocale.languageCode),
                                  style: GoogleFonts.inter(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    AppHeaderActionButton(
                      icon: Icons.qr_code_scanner_rounded,
                      tooltip: 'Scanner',
                      onTap: () => context.push(AppRoutes.scanner),
                    ),
                    const SizedBox(width: 8),
                    AppHeaderActionButton(
                      icon: Icons.notifications_outlined,
                      tooltip: l10n.notification_title,
                      showBadge: true,
                      onTap: () => context.push(AppRoutes.notifications),
                    ),
                    const SizedBox(width: 8),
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
                        child: Text(
                          _initials(displayName),
                          style: GoogleFonts.inter(
                            color: AppTheme.primaryDark,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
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
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            // Quick Search Launcher
            bottom: Material(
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
                            fontWeight: FontWeight.w700,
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
                ref.invalidate(voterCountProvider);
                await ref.read(voterCountProvider.future).catchError((_) => 0);
              },
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  const SliverToBoxAdapter(child: SizedBox(height: 16)),

                  // ─── Banner Carousel ───
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: AppTheme.pagePadding),
                      child: _BannerCarousel(),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 20)),

                  // ─── Quick Stats KPI Row ───
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppTheme.pagePadding),
                      child: Row(
                        children: [
                          Expanded(
                            child: _QuickStatCard(
                              icon: Icons.people_rounded,
                              title: l10n.dashboard_totalVoters,
                              value: voterCountAsync.when(
                                data: (count) => count > 0 ? numberFmt.format(count) : '12,458',
                                loading: () => '...',
                                error: (_, _) => '12,458',
                              ),
                              color: AppTheme.primaryDark,
                              badge: 'LIVE',
                              onTap: () => ref.read(mainNavProvider.notifier).state = 2,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _QuickStatCard(
                              icon: Icons.how_to_vote_rounded,
                              title: l10n.dashboard_votedToday,
                              value: '847',
                              color: AppTheme.successColor,
                              badge: '+12%',
                              onTap: () => ref.read(mainNavProvider.notifier).state = 1,
                            ),
                          ),
                        ],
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
                          label: '${actions.length} Modules',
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
                    sliver: SliverGrid(
                      delegate: SliverChildBuilderDelegate(
                        (context, i) => _DashboardCard(item: actions[i]),
                        childCount: actions.length,
                      ),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 1.24,
                      ),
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
          'Are you sure you want to sign out of ${l10n.appName}?',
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
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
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
                  fontWeight: FontWeight.w700,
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
  final String badge;
  final VoidCallback? onTap;

  const _QuickStatCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
    required this.badge,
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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const Spacer(),
              AppStatusPill(label: badge, color: color),
            ],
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

class _BannerCarousel extends StatefulWidget {
  const _BannerCarousel();

  @override
  State<_BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<_BannerCarousel> {
  final PageController _pageController = PageController(initialPage: 0);
  Timer? _timer;
  int _currentIndex = 0;
  int _direction = 1; // +1 = left-to-right, -1 = right-to-left (no wrap-around loop)

  final List<String> _banners = const [
    'assets/images/banner_1.jpg',
    'assets/images/banner_2.jpg',
    'assets/images/banner_3.jpg',
    'assets/images/banner_4.jpg',
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_pageController.hasClients) return;
      if (_currentIndex >= _banners.length - 1) {
        _direction = -1;
      } else if (_currentIndex <= 0) {
        _direction = 1;
      }
      final nextPage = (_currentIndex + _direction).clamp(0, _banners.length - 1);
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 152,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.lightBorder),
            boxShadow: AppTheme.cardShadow,
          ),
          child: ClipRRect(
<<<<<<< HEAD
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
=======
            borderRadius: BorderRadius.circular(17),
            child: Stack(
              children: [
                PageView.builder(
                  controller: _pageController,
                  physics: const ClampingScrollPhysics(),
                  onPageChanged: (index) {
                    setState(() {
                      if (index > _currentIndex) {
                        _direction = 1;
                      } else if (index < _currentIndex) {
                        _direction = -1;
                      }
                      _currentIndex = index;
                    });
                  },
                  itemCount: _banners.length,
                  itemBuilder: (context, index) {
                    return Image.asset(
                      _banners[index],
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        decoration: const BoxDecoration(gradient: AppTheme.softBlueGradient),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.campaign_rounded,
                                size: 34,
                                color: AppTheme.primaryColor,
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Voter Outreach Banner ${index + 1}',
                                style: GoogleFonts.inter(
                                  color: AppTheme.inkMuted,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                // Bottom pill indicator overlay
                Positioned(
                  bottom: 10,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(
                        _banners.length,
                        (index) => AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: const EdgeInsets.symmetric(horizontal: 2.5),
                          height: 5,
                          width: _currentIndex == index ? 16 : 5,
                          decoration: BoxDecoration(
                            color: _currentIndex == index
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
