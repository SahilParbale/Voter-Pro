import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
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
      _ReportOption(id: AppRoutes.addressWise, label: l10n.reports_addressWise, icon: Icons.location_on, color: const Color(0xFFEAB308)),
      _ReportOption(id: AppRoutes.casteWise, label: l10n.reports_casteWise, icon: Icons.people, color: const Color(0xFF06B6D4)),
      _ReportOption(id: AppRoutes.familyWise, label: l10n.reports_familyWise, icon: Icons.family_restroom, color: const Color(0xFFEF4444)),
      _ReportOption(id: AppRoutes.lastNameWise, label: l10n.reports_lastNameWise, icon: Icons.description, color: const Color(0xFF4B5563)),
      _ReportOption(id: AppRoutes.houseNumWise, label: l10n.reports_houseNumberWise, icon: Icons.home, color: const Color(0xFF14B8A6)),
      _ReportOption(id: AppRoutes.nagarWise, label: l10n.reports_nagarWise, icon: Icons.apartment, color: const Color(0xFF84CC16)),
      _ReportOption(id: AppRoutes.societyWise, label: l10n.reports_societyWise, icon: Icons.holiday_village, color: const Color(0xFF10B981)),
      _ReportOption(id: AppRoutes.educationWise, label: l10n.reports_educationWise, icon: Icons.school, color: const Color(0xFF3B82F6)),
      _ReportOption(id: AppRoutes.professionWise, label: l10n.reports_professionWise, icon: Icons.work, color: const Color(0xFF22C55E)),
      _ReportOption(id: AppRoutes.familySlip, label: l10n.reports_familySlip, icon: Icons.receipt_long, color: const Color(0xFFEC4899)),
      _ReportOption(id: AppRoutes.duplicateVoters, label: l10n.reports_duplicate, icon: Icons.filter_none, color: const Color(0xFFDC2626)),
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
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (Navigator.canPop(context))
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: Colors.white),
                          onPressed: () => context.pop(),
                        ),
                      Expanded(
                        child: Text(
                          l10n.reports_title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Browse all available reports',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  
                  // Search Bar
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (val) => setState(() => _searchQuery = val),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Search reports...',
                      hintStyle: const TextStyle(color: Colors.white60),
                      prefixIcon: const Icon(Icons.search, color: Colors.white60),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, color: Colors.white60),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.1),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.white24),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.white24),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.white, width: 1.5),
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    ),
                  ),
                ],
              ),
            ),
            
            // Grid
            Expanded(
              child: filteredOptions.isEmpty
                  ? Center(
                      child: Text(
                        'No reports found',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[500],
                        ),
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filteredOptions.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 2.2,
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
    );
  }
}

class _ReportOption {
  final String id;
  final String label;
  final IconData icon;
  final Color color;

  const _ReportOption({
    required this.id,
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
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200, width: 1.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push(option.id),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: option.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(option.icon, color: option.color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  option.label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                    height: 1.1,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
