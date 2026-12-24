import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/desktop_nav_provider.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

enum _DesktopReportCategory { all, voterLists, location, demographics, family }

class _DesktopReportOption {
  final String targetKey;
  final String? searchType;
  final String label;
  final IconData icon;
  final Color color;
  final _DesktopReportCategory category;

  const _DesktopReportOption({
    required this.targetKey,
    this.searchType,
    required this.label,
    required this.icon,
    required this.color,
    required this.category,
  });
}

class DesktopReportsView extends ConsumerStatefulWidget {
  const DesktopReportsView({super.key});

  @override
  ConsumerState<DesktopReportsView> createState() => _DesktopReportsViewState();
}

class _DesktopReportsViewState extends ConsumerState<DesktopReportsView> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  _DesktopReportCategory _selectedCategory = _DesktopReportCategory.all;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _catLabel(AppLocalizations l10n, _DesktopReportCategory c) {
    switch (c) {
      case _DesktopReportCategory.all:
        return l10n.reports_catAll;
      case _DesktopReportCategory.voterLists:
        return l10n.reports_catVoterLists;
      case _DesktopReportCategory.location:
        return l10n.reports_catLocation;
      case _DesktopReportCategory.demographics:
        return l10n.reports_catDemographics;
      case _DesktopReportCategory.family:
        return l10n.reports_catFamily;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final r = DesktopResponsive.of(context);

    final options = [
      _DesktopReportOption(
        targetKey: 'search',
        searchType: 'advanced-search',
        label: l10n.search_title,
        icon: Icons.tune_rounded,
        color: AppTheme.primaryDark,
        category: _DesktopReportCategory.voterLists,
      ),
      _DesktopReportOption(
        targetKey: 'search',
        searchType: 'name',
        label: l10n.reports_nameWise,
        icon: Icons.person_rounded,
        color: AppTheme.primaryColor,
        category: _DesktopReportCategory.voterLists,
      ),
      _DesktopReportOption(
        targetKey: 'search',
        searchType: 'alphabetical',
        label: l10n.reports_alphabetical,
        icon: Icons.sort_by_alpha_rounded,
        color: AppTheme.successColor,
        category: _DesktopReportCategory.voterLists,
      ),
      _DesktopReportOption(
        targetKey: 'booth_wise',
        label: l10n.reports_boothWise,
        icon: Icons.apartment_rounded,
        color: AppTheme.brand800,
        category: _DesktopReportCategory.location,
      ),
      _DesktopReportOption(
        targetKey: 'search',
        searchType: 'age',
        label: l10n.reports_ageWise,
        icon: Icons.calendar_today_rounded,
        color: AppTheme.primaryColor,
        category: _DesktopReportCategory.demographics,
      ),
      _DesktopReportOption(
        targetKey: 'duplicate_voters',
        label: l10n.reports_duplicate,
        icon: Icons.content_copy_rounded,
        color: AppTheme.errorColor,
        category: _DesktopReportCategory.voterLists,
      ),
      _DesktopReportOption(
        targetKey: 'search',
        searchType: 'mobile',
        label: l10n.reports_mobileWise,
        icon: Icons.phone_rounded,
        color: AppTheme.successColor,
        category: _DesktopReportCategory.voterLists,
      ),
      _DesktopReportOption(
        targetKey: 'address_wise',
        label: l10n.reports_addressWise,
        icon: Icons.location_on_rounded,
        color: AppTheme.primaryDark,
        category: _DesktopReportCategory.location,
      ),
      _DesktopReportOption(
        targetKey: 'house_num_wise',
        label: l10n.reports_houseNumberWise,
        icon: Icons.home_rounded,
        color: AppTheme.brand600,
        category: _DesktopReportCategory.location,
      ),
      _DesktopReportOption(
        targetKey: 'last_name_wise',
        label: l10n.reports_lastNameWise,
        icon: Icons.badge_rounded,
        color: AppTheme.brand800,
        category: _DesktopReportCategory.demographics,
      ),
      _DesktopReportOption(
        targetKey: 'caste_wise',
        label: l10n.reports_casteWise,
        icon: Icons.people_rounded,
        color: AppTheme.primaryDark,
        category: _DesktopReportCategory.demographics,
      ),
      _DesktopReportOption(
        targetKey: 'search',
        searchType: 'favourwise',
        label: l10n.reports_favourWise,
        icon: Icons.thumb_up_rounded,
        color: AppTheme.successColor,
        category: _DesktopReportCategory.voterLists,
      ),
      _DesktopReportOption(
        targetKey: 'nagar_wise',
        label: l10n.reports_nagarWise,
        icon: Icons.location_city_rounded,
        color: AppTheme.brand700,
        category: _DesktopReportCategory.location,
      ),
      _DesktopReportOption(
        targetKey: 'society_wise',
        label: l10n.reports_societyWise,
        icon: Icons.holiday_village_rounded,
        color: AppTheme.successColor,
        category: _DesktopReportCategory.location,
      ),
      _DesktopReportOption(
        targetKey: 'search',
        searchType: 'dead',
        label: l10n.reports_deadVoters,
        icon: Icons.person_off_rounded,
        color: AppTheme.errorColor,
        category: _DesktopReportCategory.voterLists,
      ),
      _DesktopReportOption(
        targetKey: 'search',
        searchType: 'birthday',
        label: l10n.reports_birthday,
        icon: Icons.cake_rounded,
        color: AppTheme.brand500,
        category: _DesktopReportCategory.demographics,
      ),
      _DesktopReportOption(
        targetKey: 'search',
        searchType: 'nonvoters',
        label: l10n.reports_nonVoters,
        icon: Icons.how_to_vote_outlined,
        color: AppTheme.inkSecondary,
        category: _DesktopReportCategory.voterLists,
      ),
      _DesktopReportOption(
        targetKey: 'survey',
        label: l10n.dashboard_survey,
        icon: Icons.assignment_rounded,
        color: AppTheme.primaryDark,
        category: _DesktopReportCategory.voterLists,
      ),
      _DesktopReportOption(
        targetKey: 'search',
        searchType: 'visited',
        label: l10n.reports_visited,
        icon: Icons.verified_rounded,
        color: AppTheme.successColor,
        category: _DesktopReportCategory.voterLists,
      ),
      _DesktopReportOption(
        targetKey: 'users',
        label: l10n.reports_partyWorker,
        icon: Icons.groups_rounded,
        color: AppTheme.brand800,
        category: _DesktopReportCategory.voterLists,
      ),
      _DesktopReportOption(
        targetKey: 'education_wise',
        label: l10n.reports_educationWise,
        icon: Icons.school_rounded,
        color: AppTheme.primaryColor,
        category: _DesktopReportCategory.demographics,
      ),
      _DesktopReportOption(
        targetKey: 'profession_wise',
        label: l10n.reports_professionWise,
        icon: Icons.work_rounded,
        color: AppTheme.brand700,
        category: _DesktopReportCategory.demographics,
      ),
      _DesktopReportOption(
        targetKey: 'family_slip',
        label: l10n.reports_familySlip,
        icon: Icons.receipt_long_rounded,
        color: AppTheme.primaryDark,
        category: _DesktopReportCategory.family,
      ),
      _DesktopReportOption(
        targetKey: 'family_wise',
        label: l10n.reports_familyWise,
        icon: Icons.family_restroom_rounded,
        color: AppTheme.brand600,
        category: _DesktopReportCategory.family,
      ),
      _DesktopReportOption(
        targetKey: 'family_member_slip',
        label: l10n.reports_familyMemberSlip,
        icon: Icons.group_rounded,
        color: AppTheme.brand800,
        category: _DesktopReportCategory.family,
      ),
      _DesktopReportOption(
        targetKey: 'family_voting',
        label: l10n.reports_familyVoting,
        icon: Icons.how_to_vote_rounded,
        color: AppTheme.successColor,
        category: _DesktopReportCategory.family,
      ),
      _DesktopReportOption(
        targetKey: 'special_voters',
        label: l10n.reports_special,
        icon: Icons.star_rounded,
        color: AppTheme.warningDark,
        category: _DesktopReportCategory.voterLists,
      ),
    ];

    final activeTenant = ref.watch(activeTenantProvider);
    final filtered = options.where((o) {
      final hasPerm = o.searchType != null
          ? ((activeTenant?.hasFeature('reports') ?? true) ||
              (activeTenant?.hasFeature('search') ?? true))
          : (activeTenant?.hasFeature(o.targetKey) ?? true);
      if (!hasPerm) return false;
      final matchesCat =
          _selectedCategory == _DesktopReportCategory.all || o.category == _selectedCategory;
      final matchesQuery = o.label.toLowerCase().contains(_searchQuery.trim().toLowerCase());
      return matchesCat && matchesQuery;
    }).toList();

    return SingleChildScrollView(
      padding: r.screenPadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1360),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search Bar Above
              Row(
                children: [
                  Expanded(
                    child: AppSearchBar(
                      controller: _searchCtrl,
                      hintText: l10n.reports_searchPlaceholder,
                      hasText: _searchQuery.isNotEmpty,
                      onChanged: (v) => setState(() => _searchQuery = v),
                      onClear: () => setState(() => _searchQuery = ''),
                    ),
                  ),
                  const SizedBox(width: 12),
                  AppStatusPill(
                    label: l10n.desktop_reportsCount(
                      L10nFormat.number(context, filtered.length),
                    ),
                    color: AppTheme.primaryDark,
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Pill-Shaped Category Filters Below
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _DesktopReportCategory.values.map((cat) {
                  return AppFilterPill(
                    label: _catLabel(l10n, cat),
                    selected: _selectedCategory == cat,
                    onTap: () => setState(() => _selectedCategory = cat),
                  );
                }).toList(),
              ),

              const SizedBox(height: 20),

              if (filtered.isEmpty)
                AppEmptyState(
                  icon: Icons.insert_chart_outlined_rounded,
                  title: l10n.reports_noReportsFound,
                  subtitle: l10n.reports_emptySubtitle,
                  actionLabel: l10n.reports_resetFilters,
                  onAction: () {
                    _searchCtrl.clear();
                    setState(() {
                      _searchQuery = '';
                      _selectedCategory = _DesktopReportCategory.all;
                    });
                  },
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cols = constraints.maxWidth < 680
                        ? 2
                        : (constraints.maxWidth < 1020 ? 3 : 4);
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filtered.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        mainAxisExtent: 142,
                      ),
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        return AppCard(
                          padding: const EdgeInsets.all(16),
                          onTap: () {
                            ref.read(desktopNavProvider.notifier).setScreen(
                                  item.targetKey,
                                  searchType: item.searchType,
                                  title: item.searchType != null ? item.label : null,
                                );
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
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    child: Icon(item.icon, color: item.color, size: 22),
                                  ),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 16,
                                    color: AppTheme.inkMuted,
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.label,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w500,
                                      color: AppTheme.inkPrimary,
                                      height: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    _catLabel(l10n, item.category),
                                    style: GoogleFonts.inter(
                                      fontSize: 11.5,
                                      color: AppTheme.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
