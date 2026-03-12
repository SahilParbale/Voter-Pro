import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/router.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  late List<_ReportOption> _allOptions;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final l10n = AppLocalizations.of(context)!;
    _allOptions = [
      _ReportOption(id: AppRoutes.search, searchType: 'advanced-search', label: 'Advanced Search', icon: Icons.tune, color: const Color(0xFF9333EA)),
      _ReportOption(id: AppRoutes.search, searchType: 'name', label: l10n.reports_nameWise, icon: Icons.person, color: const Color(0xFF2563EB)),
      _ReportOption(id: AppRoutes.search, searchType: 'alphabetical', label: l10n.reports_alphabetical, icon: Icons.sort_by_alpha, color: const Color(0xFF16A34A)),
      _ReportOption(id: AppRoutes.search, searchType: 'booth', label: l10n.reports_boothWise, icon: Icons.apartment, color: const Color(0xFFEA580C)),
      _ReportOption(id: AppRoutes.search, searchType: 'age', label: l10n.reports_ageWise, icon: Icons.calendar_today, color: const Color(0xFFDB2777)),
      _ReportOption(id: AppRoutes.duplicateVoters, label: l10n.reports_duplicate, icon: Icons.filter_none, color: const Color(0xFFDC2626)),
      _ReportOption(id: AppRoutes.search, searchType: 'mobile', label: l10n.reports_mobileWise, icon: Icons.phone, color: const Color(0xFF4F46E5)),
      _ReportOption(id: AppRoutes.addressWise, label: l10n.reports_addressWise, icon: Icons.location_on, color: const Color(0xFFEAB308)),
      _ReportOption(id: AppRoutes.houseNumWise, label: l10n.reports_houseNumberWise, icon: Icons.home, color: const Color(0xFF0D9488)),
      _ReportOption(id: AppRoutes.lastNameWise, label: l10n.reports_lastNameWise, icon: Icons.description, color: const Color(0xFF4B5563)),
      _ReportOption(id: AppRoutes.casteWise, label: l10n.reports_casteWise, icon: Icons.people, color: const Color(0xFF0891B2)),
      _ReportOption(id: AppRoutes.search, searchType: 'favourwise', label: l10n.reports_favourWise, icon: Icons.thumb_up, color: const Color(0xFFD97706)),
      _ReportOption(id: AppRoutes.nagarWise, label: l10n.reports_nagarWise, icon: Icons.apartment, color: const Color(0xFF65A30D)),
      _ReportOption(id: AppRoutes.societyWise, label: l10n.reports_societyWise, icon: Icons.holiday_village, color: const Color(0xFF059669)),
      _ReportOption(id: AppRoutes.search, searchType: 'dead', label: l10n.reports_deadVoters, icon: Icons.person_off, color: const Color(0xFFE11D48)),
      _ReportOption(id: AppRoutes.search, searchType: 'birthday', label: l10n.reports_birthday, icon: Icons.cake, color: const Color(0xFF7C3AED)),
      _ReportOption(id: AppRoutes.search, searchType: 'role', label: l10n.reports_roleWise, icon: Icons.how_to_reg, color: const Color(0xFF0284C7)),
      _ReportOption(id: AppRoutes.search, searchType: 'nonvoters', label: l10n.reports_nonVoters, icon: Icons.person_off_outlined, color: const Color(0xFF475569)),
      _ReportOption(id: AppRoutes.survey, label: 'Survey', icon: Icons.assignment, color: const Color(0xFF52525B)),
      _ReportOption(id: AppRoutes.search, searchType: 'visited', label: l10n.reports_visited, icon: Icons.visibility, color: const Color(0xFFC026D3)),
      _ReportOption(id: AppRoutes.search, searchType: 'partyworker', label: l10n.reports_partyWorker, icon: Icons.group_work, color: const Color(0xFF57534E)),
      _ReportOption(id: AppRoutes.educationWise, label: l10n.reports_educationWise, icon: Icons.school, color: const Color(0xFF2563EB)),
      _ReportOption(id: AppRoutes.professionWise, label: l10n.reports_professionWise, icon: Icons.work, color: const Color(0xFF16A34A)),
      _ReportOption(id: AppRoutes.search, searchType: 'prabhag', label: l10n.reports_prabhagWise, icon: Icons.message, color: const Color(0xFFEA580C)),
      _ReportOption(id: AppRoutes.familySlip, label: l10n.reports_familySlip, icon: Icons.receipt_long, color: const Color(0xFFDB2777)),
      _ReportOption(id: AppRoutes.familyWise, label: l10n.reports_familyWise, icon: Icons.family_restroom, color: const Color(0xFFDC2626)),
      _ReportOption(id: AppRoutes.familyMemberSlip, label: l10n.reports_familyMemberSlip, icon: Icons.group, color: const Color(0xFF4F46E5)),
      _ReportOption(id: AppRoutes.familyVoting, label: l10n.reports_familyVoting, icon: Icons.how_to_vote, color: const Color(0xFF0D9488)),
      _ReportOption(id: AppRoutes.specialVoters, label: l10n.reports_special, icon: Icons.star, color: const Color(0xFFF59E0B)),
    ];
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final filteredOptions = _allOptions.where((option) =>
        option.label.toLowerCase().contains(_searchQuery.toLowerCase())).toList();

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Stack(
        children: [
          // Background Curve Header
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 240,
            child: Container(
              decoration: const BoxDecoration(
                color: AppTheme.primaryColor,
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
                          Expanded(
                            child: Text(
                              l10n.reports_title.toUpperCase(),
                              style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Browse Available Reports',
                        style: GoogleFonts.inter(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Generate powerful insights and analytics.',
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
                            hintText: 'Search for a report...',
                            hintStyle: GoogleFonts.inter(color: Colors.black38),
                            prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.primaryColor),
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
                                'No reports found.',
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
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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

  const _ReportOption({
    required this.id,
    this.searchType,
    required this.label,
    required this.icon,
    required this.color,
  });
}

class _ReportCard extends StatelessWidget {
  final _ReportOption option;

  const _ReportCard({required this.option});

  @override
  Widget build(BuildContext context) {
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
            if (option.searchType != null) {
              context.push(option.id, extra: {'searchType': option.searchType});
            } else {
              context.push(option.id);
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
                    color: option.color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(option.icon, color: option.color, size: 24),
                ),
                Text(
                  option.label,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                    height: 1.2,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
