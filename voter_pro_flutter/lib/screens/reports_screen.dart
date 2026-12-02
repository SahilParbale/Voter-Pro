import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/router.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

enum _ReportCategory { all, voterLists, location, demographics, family }

class _ReportsScreenState extends State<ReportsScreen> {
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

  String _categoryLabel(_ReportCategory cat) {
    switch (cat) {
      case _ReportCategory.all:
        return 'All';
      case _ReportCategory.voterLists:
        return 'Voter Lists';
      case _ReportCategory.location:
        return 'Location';
      case _ReportCategory.demographics:
        return 'Demographics';
      case _ReportCategory.family:
        return 'Family';
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final filteredOptions = _allOptions.where((option) {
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
<<<<<<< HEAD
          // Background Curve Header
          Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 180,
          child: Container(
            decoration: const BoxDecoration(
              color: AppTheme.primaryDark,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(32),
                bottomRight: Radius.circular(32),
              ),
            ),
          ),
        ),
          
          SafeArea(
            child: Column(
              children: [
                // Header Content
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (Navigator.canPop(context))
                            IconButton(
                              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                              onPressed: () => context.pop(),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l10n.reports_title,
                        style: GoogleFonts.inter(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.reports_subtitle,
                        style: GoogleFonts.inter(color: Colors.white.withOpacity(0.9), fontSize: 13, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 24),
                      
                      // Search Bar
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.08),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (val) => setState(() => _searchQuery = val),
                          style: GoogleFonts.inter(color: Colors.black87, fontWeight: FontWeight.w500),
                          decoration: InputDecoration(
                            hintText: l10n.reports_searchPlaceholder,
                            hintStyle: GoogleFonts.inter(color: Colors.black38),
                            prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.primaryDark),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded, color: Colors.black38),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() => _searchQuery = '');
                                    })
                                : null,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Grid
                Expanded(
                  child: filteredOptions.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.insert_chart_outlined, size: 64, color: Colors.black12),
                              const SizedBox(height: 16),
                              Text(
                                l10n.reports_noReportsFound,
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black38,
                                ),
                              ),
                            ],
                          ),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
                          itemCount: filteredOptions.length,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            childAspectRatio: 1.15,
                          ),
                          itemBuilder: (context, index) {
                            final option = filteredOptions[index];
                            return _ReportCard(option: option);
                          },
                        ),
                ),
              ],
=======
          AppCurvedHeader(
            title: l10n.reports_title,
            subtitle: 'Structured voter segmentation & analytical reports',
            actions: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${filteredOptions.length}',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
            bottom: AppSearchBar(
              controller: _searchCtrl,
              hintText: l10n.search_placeholder,
              hasText: _searchQuery.isNotEmpty,
              onChanged: (val) => setState(() => _searchQuery = val),
              onClear: () => setState(() => _searchQuery = ''),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
            ),
          ),

          // Category Filter Chips
          SizedBox(
            height: 54,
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
                final isSelected = _selectedCategory == cat;
                return ChoiceChip(
                  label: Text(_categoryLabel(cat)),
                  selected: isSelected,
                  showCheckmark: false,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedCategory = cat);
                  },
                  backgroundColor: Colors.white,
                  selectedColor: AppTheme.primaryDark,
                  side: BorderSide(
                    color: isSelected ? AppTheme.primaryDark : AppTheme.lightBorder,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  labelStyle: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : AppTheme.inkSecondary,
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
                    title: 'No matching reports',
                    subtitle: 'Try adjusting your search keyword or category filter.',
                    actionLabel: 'Reset Filters',
                    onAction: () {
                      _searchCtrl.clear();
                      setState(() {
                        _searchQuery = '';
                        _selectedCategory = _ReportCategory.all;
                      });
                    },
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      AppTheme.pagePadding,
                      12,
                      AppTheme.pagePadding,
                      24,
                    ),
                    itemCount: filteredOptions.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.25,
                    ),
                    itemBuilder: (context, index) => _ReportCard(
                      option: filteredOptions[index],
                      categoryLabel: _categoryLabel(filteredOptions[index].category),
                    ),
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
                  fontWeight: FontWeight.w700,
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
