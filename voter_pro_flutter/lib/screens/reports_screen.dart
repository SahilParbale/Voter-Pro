import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/app_features.dart';
import 'package:voter_pro_flutter/core/router.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

enum _ReportCategory { all, voterLists, location, demographics, family }

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  _ReportCategory _selectedCategory = _ReportCategory.all;
  List<_ReportOption> _allOptions = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final l10n = AppLocalizations.of(context)!;
    _allOptions = [
      _ReportOption(
        id: AppRoutes.search,
        searchType: 'advanced-search',
        label: l10n.search_title,
        icon: Icons.tune_rounded,
        color: AppTheme.primaryDark,
        category: _ReportCategory.voterLists,
      ),
      _ReportOption(
        id: AppRoutes.search,
        searchType: 'name',
        label: l10n.reports_nameWise,
        icon: Icons.person_rounded,
        color: AppTheme.primaryColor,
        category: _ReportCategory.voterLists,
      ),
      _ReportOption(
        id: AppRoutes.search,
        searchType: 'alphabetical',
        label: l10n.reports_alphabetical,
        icon: Icons.sort_by_alpha_rounded,
        color: AppTheme.successColor,
        category: _ReportCategory.voterLists,
      ),
      _ReportOption(
        id: AppRoutes.boothWise,
        label: l10n.reports_boothWise,
        icon: Icons.apartment_rounded,
        color: AppTheme.brand800,
        category: _ReportCategory.location,
      ),
      _ReportOption(
        id: AppRoutes.search,
        searchType: 'age',
        label: l10n.reports_ageWise,
        icon: Icons.calendar_today_rounded,
        color: AppTheme.primaryColor,
        category: _ReportCategory.demographics,
      ),
      _ReportOption(
        id: AppRoutes.duplicateVoters,
        label: l10n.reports_duplicate,
        icon: Icons.content_copy_rounded,
        color: AppTheme.errorColor,
        category: _ReportCategory.voterLists,
      ),
      _ReportOption(
        id: AppRoutes.search,
        searchType: 'mobile',
        label: l10n.reports_mobileWise,
        icon: Icons.phone_rounded,
        color: AppTheme.successColor,
        category: _ReportCategory.voterLists,
      ),
      _ReportOption(
        id: AppRoutes.addressWise,
        label: l10n.reports_addressWise,
        icon: Icons.location_on_rounded,
        color: AppTheme.primaryDark,
        category: _ReportCategory.location,
      ),
      _ReportOption(
        id: AppRoutes.houseNumWise,
        label: l10n.reports_houseNumberWise,
        icon: Icons.home_rounded,
        color: AppTheme.brand600,
        category: _ReportCategory.location,
      ),
      _ReportOption(
        id: AppRoutes.lastNameWise,
        label: l10n.reports_lastNameWise,
        icon: Icons.badge_rounded,
        color: AppTheme.brand800,
        category: _ReportCategory.demographics,
      ),
      _ReportOption(
        id: AppRoutes.casteWise,
        label: l10n.reports_casteWise,
        icon: Icons.people_rounded,
        color: AppTheme.primaryDark,
        category: _ReportCategory.demographics,
      ),
      _ReportOption(
        id: AppRoutes.search,
        searchType: 'favourwise',
        label: l10n.reports_favourWise,
        icon: Icons.thumb_up_rounded,
        color: AppTheme.successColor,
        category: _ReportCategory.voterLists,
      ),
      _ReportOption(
        id: AppRoutes.nagarWise,
        label: l10n.reports_nagarWise,
        icon: Icons.location_city_rounded,
        color: AppTheme.brand700,
        category: _ReportCategory.location,
      ),
      _ReportOption(
        id: AppRoutes.societyWise,
        label: l10n.reports_societyWise,
        icon: Icons.holiday_village_rounded,
        color: AppTheme.successColor,
        category: _ReportCategory.location,
      ),
      _ReportOption(
        id: AppRoutes.search,
        searchType: 'dead',
        label: l10n.reports_deadVoters,
        icon: Icons.person_off_rounded,
        color: AppTheme.errorColor,
        category: _ReportCategory.voterLists,
      ),
      _ReportOption(
        id: AppRoutes.search,
        searchType: 'birthday',
        label: l10n.reports_birthday,
        icon: Icons.cake_rounded,
        color: AppTheme.brand500,
        category: _ReportCategory.demographics,
      ),
      _ReportOption(
        id: AppRoutes.search,
        searchType: 'nonvoters',
        label: l10n.reports_nonVoters,
        icon: Icons.how_to_vote_outlined,
        color: AppTheme.inkSecondary,
        category: _ReportCategory.voterLists,
      ),
      _ReportOption(
        id: AppRoutes.survey,
        label: l10n.dashboard_survey,
        icon: Icons.assignment_rounded,
        color: AppTheme.primaryDark,
        category: _ReportCategory.voterLists,
      ),
      _ReportOption(
        id: AppRoutes.search,
        searchType: 'visited',
        label: l10n.reports_visited,
        icon: Icons.verified_rounded,
        color: AppTheme.successColor,
        category: _ReportCategory.voterLists,
      ),
      _ReportOption(
        id: AppRoutes.userManagement,
        label: l10n.reports_partyWorker,
        icon: Icons.groups_rounded,
        color: AppTheme.brand800,
        category: _ReportCategory.voterLists,
      ),
      _ReportOption(
        id: AppRoutes.educationWise,
        label: l10n.reports_educationWise,
        icon: Icons.school_rounded,
        color: AppTheme.primaryColor,
        category: _ReportCategory.demographics,
      ),
      _ReportOption(
        id: AppRoutes.professionWise,
        label: l10n.reports_professionWise,
        icon: Icons.work_rounded,
        color: AppTheme.brand700,
        category: _ReportCategory.demographics,
      ),
      _ReportOption(
        id: AppRoutes.familySlip,
        label: l10n.reports_familySlip,
        icon: Icons.receipt_long_rounded,
        color: AppTheme.primaryDark,
        category: _ReportCategory.family,
      ),
      _ReportOption(
        id: AppRoutes.familyWise,
        label: l10n.reports_familyWise,
        icon: Icons.family_restroom_rounded,
        color: AppTheme.brand600,
        category: _ReportCategory.family,
      ),
      _ReportOption(
        id: AppRoutes.familyMemberSlip,
        label: l10n.reports_familyMemberSlip,
        icon: Icons.group_rounded,
        color: AppTheme.brand800,
        category: _ReportCategory.family,
      ),
      _ReportOption(
        id: AppRoutes.familyVoting,
        label: l10n.reports_familyVoting,
        icon: Icons.how_to_vote_rounded,
        color: AppTheme.successColor,
        category: _ReportCategory.family,
      ),
      _ReportOption(
        id: AppRoutes.specialVoters,
        label: l10n.reports_special,
        icon: Icons.star_rounded,
        color: AppTheme.warningDark,
        category: _ReportCategory.voterLists,
      ),
    ];
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _categoryLabel(AppLocalizations l10n, _ReportCategory cat) {
    switch (cat) {
      case _ReportCategory.all:
        return l10n.reports_catAll;
      case _ReportCategory.voterLists:
        return l10n.reports_catVoterLists;
      case _ReportCategory.location:
        return l10n.reports_catLocation;
      case _ReportCategory.demographics:
        return l10n.reports_catDemographics;
      case _ReportCategory.family:
        return l10n.reports_catFamily;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final activeTenant = ref.watch(activeTenantProvider);
    final filteredOptions = _allOptions.where((option) {
      final hasPerm = option.searchType != null
          ? ((activeTenant?.hasFeature('reports') ?? true) ||
              (activeTenant?.hasFeature('search') ?? true))
          : (activeTenant?.hasFeature(
                  AppFeatureCatalog.featureKeyForMobileRoute(option.id) ??
                      'reports',
                ) ??
              true);
      if (!hasPerm) return false;
      final matchesCategory =
          _selectedCategory == _ReportCategory.all || option.category == _selectedCategory;
      final matchesQuery =
          option.label.toLowerCase().contains(_searchQuery.trim().toLowerCase());
      return matchesCategory && matchesQuery;
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            title: l10n.reports_title,
            subtitle: l10n.reports_subtitle,
            actions: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  L10nFormat.number(context, filteredOptions.length),
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
            bottom: AppSearchBar(
              controller: _searchCtrl,
              hintText: l10n.reports_searchPlaceholder,
              hasText: _searchQuery.isNotEmpty,
              onChanged: (val) => setState(() => _searchQuery = val),
              onClear: () => setState(() => _searchQuery = ''),
            ),
          ),

          // Category Filter Pills
          SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(
                AppTheme.pagePadding,
                12,
                AppTheme.pagePadding,
                4,
              ),
              itemCount: _ReportCategory.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = _ReportCategory.values[index];
                return Center(
                  child: AppFilterPill(
                    label: _categoryLabel(l10n, cat),
                    selected: _selectedCategory == cat,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedCategory = cat);
                    },
                  ),
                );
              },
            ),
          ),

          // Reports Grid
          Expanded(
            child: filteredOptions.isEmpty
                ? AppEmptyState(
                    icon: Icons.insert_chart_outlined_rounded,
                    title: l10n.reports_noReportsFound,
                    subtitle: l10n.reports_emptySubtitle,
                    actionLabel: l10n.reports_resetFilters,
                    onAction: () {
                      _searchCtrl.clear();
                      setState(() {
                        _searchQuery = '';
                        _selectedCategory = _ReportCategory.all;
                      });
                    },
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final w = constraints.maxWidth;
                      final cols = w < 320 ? 1 : (w < 580 ? 2 : (w < 820 ? 3 : 4));
                      return GridView.builder(
                        padding: const EdgeInsets.fromLTRB(
                          AppTheme.pagePadding,
                          12,
                          AppTheme.pagePadding,
                          24,
                        ),
                        itemCount: filteredOptions.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          mainAxisExtent: 138,
                        ),
                        itemBuilder: (context, index) => _ReportCard(
                          option: filteredOptions[index],
                          categoryLabel: _categoryLabel(l10n, filteredOptions[index].category),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _ReportOption {
  final String id;
  final String? searchType;
  final String label;
  final IconData icon;
  final Color color;
  final _ReportCategory category;

  const _ReportOption({
    required this.id,
    this.searchType,
    required this.label,
    required this.icon,
    required this.color,
    required this.category,
  });
}

class _ReportCard extends StatelessWidget {
  final _ReportOption option;
  final String categoryLabel;

  const _ReportCard({
    required this.option,
    required this.categoryLabel,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: () {
        HapticFeedback.lightImpact();
        if (option.searchType != null) {
          context.push(
            option.id,
            extra: {'searchType': option.searchType, 'title': option.label},
          );
        } else {
          context.push(option.id);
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
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: option.color.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(option.icon, color: option.color, size: 21),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 13,
                color: AppTheme.inkMuted,
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                option.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.inkPrimary,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                categoryLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.inkMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
