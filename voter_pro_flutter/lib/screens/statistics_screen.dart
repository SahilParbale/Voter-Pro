import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> with SingleTickerProviderStateMixin {
  final _supabase = Supabase.instance.client;
  late TabController _tabController;
  
  bool _isLoading = true;
  String? _error;
  
  int _totalVoters = 0;
  int _totalBooths = 0;
  List<Map<String, dynamic>> _ageData = [];
  List<Map<String, dynamic>> _genderData = [];

  final List<Color> _chartColors = [
    AppTheme.primaryDark,
    AppTheme.successColor,
    const Color(0xFFF59E0B), // Amber
    AppTheme.errorColor,
    const Color(0xFF8B5CF6), // Violet
    const Color(0xFF14B8A6), // Teal
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _fetchStatistics();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchStatistics() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final response = await _supabase.rpc('get_voter_statistics');
      
      if (response != null && response is Map) {
        _totalVoters = (response['total_voters'] as num?)?.toInt() ?? 0;
        
        // Age Data
        final ageGroups = response['age_groups'] as Map<String, dynamic>? ?? {};
        int totalAgeVoters = 0;
        ageGroups.forEach((k, v) => totalAgeVoters += (v as num).toInt());
        
        _ageData = ageGroups.entries.map((e) {
          final count = (e.value as num).toInt();
          return {
            'range': e.key,
            'count': count,
            'percentage': totalAgeVoters > 0 ? ((count / totalAgeVoters) * 100).round() : 0,
          };
        }).toList();

        _ageData.sort((a, b) => a['range'].compareTo(b['range']));

        // Gender Data
        final genderGroups = response['gender_groups'] as Map<String, dynamic>? ?? {};
        int totalGenderVoters = 0;
        genderGroups.forEach((k, v) => totalGenderVoters += (v as num).toInt());
        
        _genderData = genderGroups.entries.map((e) {
          final count = (e.value as num).toInt();
          return {
            'gender': e.key,
            'count': count,
            'percentage': totalGenderVoters > 0 ? ((count / totalGenderVoters) * 100).round() : 0,
          };
        }).toList();
        
        _genderData.sort((a, b) => b['count'].compareTo(a['count'])); 
      }

      try {
        final partsResponse = await _supabase.rpc('get_distinct_part_numbers');
        _totalBooths = (partsResponse as List).length;
      } catch (e) {
        _totalBooths = 0;
      }

    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Stack(
        children: [
          // Background Curved Header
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
                // Custom App Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                      IconButton(
                        icon: const Icon(Icons.download_rounded, color: Colors.white),
                        tooltip: l10n.common_export,
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l10n.stats_exportComingSoon, style: const TextStyle(color: Colors.white)), backgroundColor: AppTheme.primaryDark),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                
                if (_isLoading)
                  const Expanded(child: Center(child: CircularProgressIndicator(color: Colors.white)))
                else if (_error != null)
                  Expanded(
                    child: Center(
                      child: Container(
                        margin: const EdgeInsets.all(24),
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                        child: Text(
                          l10n.stats_rpcErrorText,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(color: AppTheme.errorColor, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: Column(
                      children: [
                        // Summary Cards
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 16, 8, 16),
                          child: Row(
                            children: [
                              _buildSummaryCard(
                                Icons.people_alt_rounded,
                                l10n.dashboard_totalVoters,
                                L10nFormat.number(context, _totalVoters),
                                Colors.white,
                                AppTheme.primaryDark,
                              ),
                              const SizedBox(width: 16),
                              _buildSummaryCard(
                                Icons.apartment_rounded,
                                l10n.stats_totalBooths,
                                L10nFormat.number(context, _totalBooths),
                                Colors.white,
                                const Color(0xFFF59E0B),
                              ),
                            ],
                          ),
                        ),
                        
                        // Custom Tab Bar
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.04),
                                  blurRadius: 16,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: TabBar(
                              controller: _tabController,
                              labelStyle: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13),
                              unselectedLabelStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
                              labelColor: AppTheme.primaryDark,
                              unselectedLabelColor: Colors.black45,
                              indicatorColor: AppTheme.primaryDark,
                              indicatorWeight: 3,
                              indicatorSize: TabBarIndicatorSize.label,
                              dividerColor: Colors.transparent,
                              tabs: [
                                Tab(text: l10n.stats_tabAge),
                                Tab(text: l10n.stats_tabGender),
                                Tab(text: l10n.stats_tabCounters),
                              ],
                            ),
                          ),
                        ),
                        
                        // Tab Content
                        Expanded(
                          child: TabBarView(
                            controller: _tabController,
                            children: [
                              _buildAgeTab(l10n),
                              _buildGenderTab(l10n),
                              _buildComingSoonTab(l10n),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(IconData icon, String title, String value, Color bgColor, Color iconColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 28),
            ),
            const SizedBox(height: 16),
            Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: Colors.black45,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAgeTab(AppLocalizations l10n) {
    if (_ageData.isEmpty) return Center(child: Text(l10n.stats_noAgeData, style: GoogleFonts.inter(color: Colors.black45, fontWeight: FontWeight.bold)));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 16, offset: const Offset(0, 8)),
              ],
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(l10n.stats_ageDistribution, style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                    Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: AppTheme.lightBg, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.bar_chart_rounded, color: Colors.black45, size: 20)),
                  ],
                ),
                const SizedBox(height: 32),
                
                // Pie Chart
                SizedBox(
                  height: 240,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          sectionsSpace: 4,
                          centerSpaceRadius: 65,
                          sections: _ageData.asMap().entries.map((entry) {
                            final index = entry.key;
                            final item = entry.value;
                            return PieChartSectionData(
                              color: _chartColors[index % _chartColors.length],
                              value: (item['count'] as num).toDouble(),
                              title: '${L10nFormat.digits(context, '${item['percentage']}')}%',
                              radius: 40,
                              titleStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                            );
                          }).toList(),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            L10nFormat.number(context, _totalVoters),
                            style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.black87),
                          ),
                          Text(
                            l10n.common_total,
                            style: GoogleFonts.inter(fontSize: 13, color: Colors.black45, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 48),
                
                // Linear Progress Bars
                ..._ageData.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  final color = _chartColors[index % _chartColors.length];
                  final rangeText = L10nFormat.digits(context, '${item['range']}');
                  final countText = L10nFormat.number(context, item['count'] as int);
                  final pctText = L10nFormat.digits(context, '${item['percentage']}');
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                                const SizedBox(width: 8),
                                Text('$rangeText ${l10n.stats_years}', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87)),
                              ],
                            ),
                            Text('$countText ($pctText%)', style: GoogleFonts.inter(color: Colors.black54, fontWeight: FontWeight.w600, fontSize: 13)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: item['percentage'] / 100,
                            backgroundColor: AppTheme.lightBg,
                            valueColor: AlwaysStoppedAnimation<Color>(color),
                            minHeight: 12,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGenderTab(AppLocalizations l10n) {
    if (_genderData.isEmpty) return Center(child: Text(l10n.stats_noGenderData, style: GoogleFonts.inter(color: Colors.black45, fontWeight: FontWeight.bold)));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 16, offset: const Offset(0, 8)),
              ],
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(l10n.stats_genderDistribution, style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                    Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: AppTheme.lightBg, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.pie_chart_rounded, color: Colors.black45, size: 20)),
                  ],
                ),
                const SizedBox(height: 32),
                
                // Pie chart
                if (_genderData.length >= 2)
                  SizedBox(
                    height: 220,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        PieChart(
                          PieChartData(
                            sectionsSpace: 4,
                            centerSpaceRadius: 65,
                            sections: [
                              PieChartSectionData(
                                color: const Color(0xFF3B82F6),
                                value: (_genderData[0]['count'] as num).toDouble(),
                                title: '${L10nFormat.digits(context, '${_genderData[0]['percentage']}')}%',
                                radius: 40,
                                titleStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                              PieChartSectionData(
                                color: const Color(0xFFF472B6),
                                value: (_genderData[1]['count'] as num).toDouble(),
                                title: '${L10nFormat.digits(context, '${_genderData[1]['percentage']}')}%',
                                radius: 40,
                                titleStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                const SizedBox(height: 48),

                // Linear Progress Bars
                ..._genderData.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  final color = index == 0 ? const Color(0xFF3B82F6) : const Color(0xFFF472B6);
                  final genderLabel = L10nFormat.gender(context, '${item['gender']}');
                  final countText = L10nFormat.number(context, item['count'] as int);
                  final pctText = L10nFormat.digits(context, '${item['percentage']}');
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                                const SizedBox(width: 8),
                                Text(genderLabel, style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87)),
                              ],
                            ),
                            Text('$countText ($pctText%)', style: GoogleFonts.inter(color: Colors.black54, fontWeight: FontWeight.w600, fontSize: 13)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: item['percentage'] / 100,
                            backgroundColor: AppTheme.lightBg,
                            valueColor: AlwaysStoppedAnimation<Color>(color),
                            minHeight: 16,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComingSoonTab(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 10))],
            ),
            child: const Icon(Icons.trending_up_rounded, size: 64, color: Colors.black12),
          ),
          const SizedBox(height: 24),
          Text(
            l10n.stats_comingSoonTitle,
            style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.stats_comingSoonDesc,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(color: Colors.black45, fontSize: 14, height: 1.5),
          ),
        ],
      ),
    );
  }
}
