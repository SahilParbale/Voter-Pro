import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/theme.dart';
<<<<<<< HEAD
import 'package:voter_pro_flutter/utils/l10n_format.dart';
=======
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> with SingleTickerProviderStateMixin {
  final _supabase = Supabase.instance.client;
  final _numFmt = NumberFormat.decimalPattern();
  late final TabController _tabController;

  bool _isLoading = true;
  String? _error;

  int _totalVoters = 0;
  int _totalBooths = 0;
  List<Map<String, dynamic>> _ageData = [];
  List<Map<String, dynamic>> _genderData = [];

  final List<Color> _chartColors = const [
    AppTheme.primaryDark,
    AppTheme.primaryColor,
    AppTheme.successColor,
    AppTheme.brand400,
    AppTheme.warningDark,
    AppTheme.brand900,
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

        final ageGroups = response['age_groups'] as Map<String, dynamic>? ?? {};
        int totalAgeVoters = 0;
        ageGroups.forEach((_, v) => totalAgeVoters += (v as num).toInt());

        _ageData = ageGroups.entries.map((e) {
          final count = (e.value as num).toInt();
          return {
            'range': e.key,
            'count': count,
            'percentage': totalAgeVoters > 0 ? ((count / totalAgeVoters) * 100).round() : 0,
          };
        }).toList();
        _ageData.sort((a, b) => (a['range'] as String).compareTo(b['range'] as String));

        final genderGroups = response['gender_groups'] as Map<String, dynamic>? ?? {};
        int totalGenderVoters = 0;
        genderGroups.forEach((_, v) => totalGenderVoters += (v as num).toInt());

        _genderData = genderGroups.entries.map((e) {
          final count = (e.value as num).toInt();
          return {
            'gender': e.key,
            'count': count,
            'percentage': totalGenderVoters > 0 ? ((count / totalGenderVoters) * 100).round() : 0,
          };
        }).toList();
        _genderData.sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));
      }

      try {
        final partsResponse = await _supabase.rpc('get_distinct_part_numbers');
        _totalBooths = (partsResponse as List).length;
      } catch (_) {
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
      body: Column(
        children: [
          AppCurvedHeader(
            title: l10n.dashboard_statistics,
            subtitle: 'Electoral demographics & booth distribution',
            actions: [
              AppHeaderActionButton(
                icon: Icons.refresh_rounded,
                tooltip: 'Refresh',
                onTap: _fetchStatistics,
              ),
              const SizedBox(width: 8),
              AppHeaderActionButton(
                icon: Icons.download_rounded,
                tooltip: l10n.common_export,
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.stats_exportComingSoon)),
                  );
                },
              ),
            ],
            bottom: Container(
              height: 46,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: TabBar(
                controller: _tabController,
                dividerColor: Colors.transparent,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                labelColor: AppTheme.primaryDark,
                unselectedLabelColor: Colors.white.withValues(alpha: 0.9),
                labelStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 12.5),
                unselectedLabelStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 12.5),
                tabs: [
                  Tab(text: l10n.stats_tabAge),
                  Tab(text: l10n.stats_tabGender),
                  Tab(text: l10n.stats_tabCounters),
                ],
              ),
            ),
          ),

          Expanded(
            child: _isLoading
                ? const AppListShimmer(itemCount: 4, cardHeight: 130)
                : _error != null
                    ? AppErrorState(
                        message: l10n.stats_rpcErrorText,
                        onRetry: _fetchStatistics,
                        retryLabel: l10n.common_retry,
                      )
                    : Column(
                        children: [
                          // Summary KPI Row
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppTheme.pagePadding,
                              16,
                              AppTheme.pagePadding,
                              8,
                            ),
<<<<<<< HEAD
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
=======
                            child: Row(
                              children: [
                                Expanded(
                                  child: _SummaryKpiCard(
                                    icon: Icons.people_alt_rounded,
                                    title: l10n.dashboard_totalVoters,
                                    value: _numFmt.format(_totalVoters),
                                    color: AppTheme.primaryDark,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _SummaryKpiCard(
                                    icon: Icons.apartment_rounded,
                                    title: l10n.stats_totalBooths,
                                    value: _numFmt.format(_totalBooths),
                                    color: AppTheme.successColor,
                                  ),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                                ),
                              ],
                            ),
                          ),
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
    );
  }

  Widget _buildAgeTab(AppLocalizations l10n) {
    if (_ageData.isEmpty) {
      return AppEmptyState(
        icon: Icons.bar_chart_rounded,
        title: l10n.stats_noAgeData,
      );
    }

    return RefreshIndicator(
      color: AppTheme.primaryDark,
      onRefresh: _fetchStatistics,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.pagePadding,
          8,
          AppTheme.pagePadding,
          24,
        ),
        children: [
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSectionHeader(
                  title: l10n.stats_ageDistribution,
                  subtitle: 'Breakdown by age bracket',
                  trailing: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.brand50,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.pie_chart_rounded,
                      color: AppTheme.primaryDark,
                      size: 18,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 220,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          sectionsSpace: 3,
                          centerSpaceRadius: 60,
                          sections: _ageData.asMap().entries.map((entry) {
                            final index = entry.key;
                            final item = entry.value;
                            final pct = item['percentage'] as int;
                            return PieChartSectionData(
                              color: _chartColors[index % _chartColors.length],
                              value: (item['count'] as num).toDouble(),
<<<<<<< HEAD
                              title: '${L10nFormat.digits(context, '${item['percentage']}')}%',
                              radius: 40,
                              titleStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
=======
                              title: pct >= 5 ? '$pct%' : '',
                              radius: 38,
                              titleStyle: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                            );
                          }).toList(),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
<<<<<<< HEAD
                            L10nFormat.number(context, _totalVoters),
                            style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.black87),
=======
                            _numFmt.format(_totalVoters),
                            style: AppTheme.numberStyle(size: 20, color: AppTheme.inkPrimary),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                          ),
                          Text(
                            l10n.common_total,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AppTheme.inkMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Divider(height: 1),
                const SizedBox(height: 20),
                ..._ageData.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  final color = _chartColors[index % _chartColors.length];
<<<<<<< HEAD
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
=======
                  final pct = (item['percentage'] as int).clamp(0, 100);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _DistributionBarRow(
                      label: '${item['range']} ${l10n.stats_years}',
                      countText: '${_numFmt.format(item['count'])} ($pct%)',
                      progress: pct / 100,
                      color: color,
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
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
    if (_genderData.isEmpty) {
      return AppEmptyState(
        icon: Icons.people_outline_rounded,
        title: l10n.stats_noGenderData,
      );
    }

    final genderColors = [
      AppTheme.primaryDark,
      AppTheme.brand400,
      AppTheme.successColor,
      AppTheme.inkMuted,
    ];

    return RefreshIndicator(
      color: AppTheme.primaryDark,
      onRefresh: _fetchStatistics,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.pagePadding,
          8,
          AppTheme.pagePadding,
          24,
        ),
        children: [
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
<<<<<<< HEAD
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
=======
                AppSectionHeader(
                  title: l10n.stats_genderDistribution,
                  subtitle: 'Registered voters by gender',
                  trailing: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.brand50,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.wc_rounded,
                      color: AppTheme.primaryDark,
                      size: 18,
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 210,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          sectionsSpace: 3,
                          centerSpaceRadius: 60,
                          sections: _genderData.asMap().entries.map((entry) {
                            final index = entry.key;
                            final item = entry.value;
                            final pct = item['percentage'] as int;
                            return PieChartSectionData(
                              color: genderColors[index % genderColors.length],
                              value: (item['count'] as num).toDouble(),
                              title: pct >= 5 ? '$pct%' : '',
                              radius: 38,
                              titleStyle: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _numFmt.format(_totalVoters),
                            style: AppTheme.numberStyle(size: 20, color: AppTheme.inkPrimary),
                          ),
                          Text(
                            l10n.common_total,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AppTheme.inkMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Divider(height: 1),
                const SizedBox(height: 20),
                ..._genderData.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
<<<<<<< HEAD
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
=======
                  final color = genderColors[index % genderColors.length];
                  final pct = (item['percentage'] as int).clamp(0, 100);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _DistributionBarRow(
                      label: '${item['gender']}',
                      countText: '${_numFmt.format(item['count'])} ($pct%)',
                      progress: pct / 100,
                      color: color,
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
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
    return AppEmptyState(
      icon: Icons.trending_up_rounded,
      title: l10n.stats_comingSoonTitle,
      subtitle: l10n.stats_comingSoonDesc,
    );
  }
}

class _SummaryKpiCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;

  const _SummaryKpiCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.numberStyle(size: 20, color: AppTheme.inkPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppTheme.inkMuted,
                    fontWeight: FontWeight.w600,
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

class _DistributionBarRow extends StatelessWidget {
  final String label;
  final String countText;
  final double progress;
  final Color color;

  const _DistributionBarRow({
    required this.label,
    required this.countText,
    required this.progress,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: AppTheme.inkPrimary,
                  ),
                ),
              ],
            ),
            Text(
              countText,
              style: GoogleFonts.inter(
                color: AppTheme.inkSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: AppTheme.brand50,
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 10,
          ),
        ),
      ],
    );
  }
}
