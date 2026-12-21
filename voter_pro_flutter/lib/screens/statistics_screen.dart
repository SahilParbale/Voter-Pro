import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/services/excel_service.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class StatisticsScreen extends ConsumerStatefulWidget {
  const StatisticsScreen({super.key});

  @override
  ConsumerState<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends ConsumerState<StatisticsScreen>
    with SingleTickerProviderStateMixin {
  VoterService get _voterService => ref.read(voterServiceProvider);
  late final TabController _tabController;

  bool _isLoading = true;
  int _requestGeneration = 0;
  String? _error;

  int _totalVoters = 0;
  int _totalBooths = 0;
  List<Map<String, dynamic>> _ageData = [];
  List<Map<String, dynamic>> _genderData = [];
  Map<String, dynamic> _rawStats = {};
  Map<String, dynamic> _boothStats = {};
  List<Map<String, dynamic>> _favourCounts = [];
  bool _exporting = false;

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

  Future<void> _fetchStatistics({bool forceRefresh = false}) async {
    final epoch = ref.read(tenantEpochProvider);
    final gen = ++_requestGeneration;
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final response = await _voterService.getVoterStatistics(forceRefresh: forceRefresh);
      if (!mounted ||
          gen != _requestGeneration ||
          epoch != ref.read(tenantEpochProvider)) {
        return;
      }

      if (response.isNotEmpty) {
        _rawStats = response;
        _totalVoters = (response['total_voters'] as num?)?.toInt() ?? 0;

        final ageGroups = response['age_groups'] as Map<String, dynamic>? ?? {};
        int totalAgeVoters = 0;
        ageGroups.forEach((_, v) =>
            totalAgeVoters += (num.tryParse(v?.toString() ?? '') ?? 0).toInt());

        _ageData = ageGroups.entries.map((e) {
          final count = (num.tryParse(e.value?.toString() ?? '') ?? 0).toInt();
          return {
            'range': e.key,
            'count': count,
            'percentage': totalAgeVoters > 0 ? ((count / totalAgeVoters) * 100).round() : 0,
          };
        }).toList();
        _ageData.sort((a, b) => (a['range'] as String).compareTo(b['range'] as String));

        final genderGroups = response['gender_groups'] as Map<String, dynamic>? ?? {};
        int totalGenderVoters = 0;
        genderGroups.forEach((_, v) =>
            totalGenderVoters += (num.tryParse(v?.toString() ?? '') ?? 0).toInt());

        _genderData = genderGroups.entries.map((e) {
          final count = (num.tryParse(e.value?.toString() ?? '') ?? 0).toInt();
          return {
            'gender': e.key,
            'count': count,
            'percentage': totalGenderVoters > 0 ? ((count / totalGenderVoters) * 100).round() : 0,
          };
        }).toList();
        _genderData.sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));
      }

      try {
        final extras = await Future.wait([
          _voterService.getDistinctPartNumbers(forceRefresh: forceRefresh),
          _voterService.getBoothVotingStats(forceRefresh: forceRefresh),
        ]);
        if (mounted &&
            gen == _requestGeneration &&
            epoch == ref.read(tenantEpochProvider)) {
          _totalBooths = (extras[0] as List).length;
          _boothStats = extras[1] as Map<String, dynamic>;
        }
      } catch (_) {
        if (mounted &&
            gen == _requestGeneration &&
            epoch == ref.read(tenantEpochProvider)) {
          _totalBooths = 0;
        }
      }
      // Load heavy favour breakdown asynchronously after charts & KPIs are already painted.
      _voterService.getFavourCounts(forceRefresh: forceRefresh).then((favs) {
        if (mounted &&
            gen == _requestGeneration &&
            epoch == ref.read(tenantEpochProvider)) {
          setState(() => _favourCounts = favs);
        }
      }).catchError((_) {});
    } catch (e) {
      if (mounted &&
          gen == _requestGeneration &&
          epoch == ref.read(tenantEpochProvider)) {
        _error = e.toString();
      }
    } finally {
      if (mounted &&
          gen == _requestGeneration &&
          epoch == ref.read(tenantEpochProvider)) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(tenantEpochProvider, (prev, next) {
      if (prev != null && prev != next && mounted) {
        _requestGeneration++;
        setState(() {
          _totalVoters = 0;
          _totalBooths = 0;
          _ageData = [];
          _genderData = [];
        });
        _fetchStatistics();
      }
    });

    final l10n = AppLocalizations.of(context)!;
    final r = DesktopResponsive.of(context);

    if (r.isDesktop) {
      return _buildDesktopLayout(context, l10n, r);
    }

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            title: l10n.dashboard_statistics,
            subtitle: l10n.stats_subtitle,
            actions: [
              AppHeaderActionButton(
                icon: Icons.refresh_rounded,
                tooltip: l10n.common_refresh,
                onTap: () => _fetchStatistics(forceRefresh: true),
              ),
              const SizedBox(width: 8),
              AppHeaderActionButton(
                icon: Icons.download_rounded,
                tooltip: l10n.common_export,
                onTap: _exporting ? () {} : _exportStatisticsExcel,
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
                labelStyle: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 12.5),
                unselectedLabelStyle: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 12.5),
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
                        onRetry: () => _fetchStatistics(forceRefresh: true),
                        retryLabel: l10n.common_retry,
                      )
                    : Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppTheme.pagePadding,
                              16,
                              AppTheme.pagePadding,
                              8,
                            ),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final totalCard = _SummaryKpiCard(
                                  icon: Icons.people_alt_rounded,
                                  title: l10n.dashboard_totalVoters,
                                  value: L10nFormat.number(context, _totalVoters),
                                  color: AppTheme.primaryDark,
                                );
                                final boothsCard = _SummaryKpiCard(
                                  icon: Icons.apartment_rounded,
                                  title: l10n.stats_totalBooths,
                                  value: L10nFormat.number(context, _totalBooths),
                                  color: AppTheme.successColor,
                                );
                                if (constraints.maxWidth < 240) {
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      totalCard,
                                      const SizedBox(height: 12),
                                      boothsCard,
                                    ],
                                  );
                                }
                                return IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(child: totalCard),
                                      const SizedBox(width: 12),
                                      Expanded(child: boothsCard),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                          Expanded(
                            child: TabBarView(
                              physics: const NeverScrollableScrollPhysics(),
                              controller: _tabController,
                              children: [
                                _buildAgeTab(l10n),
                                _buildGenderTab(l10n),
                                _buildCountersTab(l10n),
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

  Widget _buildDesktopLayout(BuildContext context, AppLocalizations l10n, DesktopResponsive r) {
    if (_isLoading) {
      return const AppListShimmer(itemCount: 4, cardHeight: 140);
    }
    if (_error != null) {
      return AppErrorState(
        message: l10n.stats_rpcErrorText,
        onRetry: () => _fetchStatistics(forceRefresh: true),
        retryLabel: l10n.common_retry,
      );
    }

    return SingleChildScrollView(
      padding: r.screenPadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1360),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final stackHeader = w < 760;
              final stackCharts = w < 820;

              final totalCard = _SummaryKpiCard(
                icon: Icons.people_alt_rounded,
                title: l10n.dashboard_totalVoters,
                value: L10nFormat.number(context, _totalVoters),
                color: AppTheme.primaryDark,
              );
              final boothsCard = _SummaryKpiCard(
                icon: Icons.apartment_rounded,
                title: l10n.stats_totalBooths,
                value: L10nFormat.number(context, _totalBooths),
                color: AppTheme.successColor,
              );
              final exportBtn = ElevatedButton.icon(
                onPressed: _exporting ? null : _exportStatisticsExcel,
                icon: _exporting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.download_rounded, size: 18),
                label: Text(_exporting ? 'Exporting...' : l10n.common_export),
              );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (stackHeader) ...[
                    if (w < 460) ...[
                      totalCard,
                      const SizedBox(height: 12),
                      boothsCard,
                    ] else
                      Row(
                        children: [
                          Expanded(child: totalCard),
                          const SizedBox(width: 14),
                          Expanded(child: boothsCard),
                        ],
                      ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: exportBtn,
                    ),
                  ] else
                    Row(
                      children: [
                        Expanded(child: totalCard),
                        const SizedBox(width: 16),
                        Expanded(child: boothsCard),
                        const SizedBox(width: 16),
                        exportBtn,
                      ],
                    ),
                  const SizedBox(height: 20),
                  if (stackCharts) ...[
                    _buildAgeCard(l10n),
                    const SizedBox(height: 16),
                    _buildGenderCard(l10n),
                    const SizedBox(height: 16),
                    _buildCountersCard(l10n),
                  ] else ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _buildAgeCard(l10n)),
                        const SizedBox(width: 16),
                        Expanded(child: _buildGenderCard(l10n)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildCountersCard(l10n),
                  ],
                ],
              );
            },
          ),
        ),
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
      onRefresh: () => _fetchStatistics(forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(AppTheme.pagePadding, 8, AppTheme.pagePadding, 24),
        children: [_buildAgeCard(l10n)],
      ),
    );
  }

  Widget _buildAgeCard(AppLocalizations l10n) {
    if (_ageData.isEmpty) {
      return AppCard(
        padding: const EdgeInsets.all(24),
        child: AppEmptyState(icon: Icons.bar_chart_rounded, title: l10n.stats_noAgeData),
      );
    }
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionHeader(
            title: l10n.stats_ageDistribution,
            subtitle: l10n.stats_ageSubtitle,
            trailing: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.brand50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.pie_chart_rounded, color: AppTheme.primaryDark, size: 18),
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
                      final pctText = L10nFormat.digits(context, '$pct%');
                      return PieChartSectionData(
                        color: _chartColors[index % _chartColors.length],
                        value: (item['count'] as num).toDouble(),
                        title: pct >= 5 ? pctText : '',
                        radius: 38,
                        titleStyle: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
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
                      L10nFormat.number(context, _totalVoters),
                      style: AppTheme.numberStyle(size: 20, color: AppTheme.inkPrimary),
                    ),
                    Text(
                      l10n.common_total,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppTheme.inkMuted,
                        fontWeight: FontWeight.w500,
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
            final pct = (item['percentage'] as int).clamp(0, 100);
            final rangeText = L10nFormat.digits(context, '${item['range']}');
            final countFormatted = L10nFormat.number(context, item['count'] as num);
            final pctText = L10nFormat.digits(context, '$pct%');
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _DistributionBarRow(
                label: '$rangeText ${l10n.stats_years}',
                countText: '$countFormatted ($pctText)',
                progress: pct / 100,
                color: color,
              ),
            );
          }),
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
    return RefreshIndicator(
      color: AppTheme.primaryDark,
      onRefresh: () => _fetchStatistics(forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(AppTheme.pagePadding, 8, AppTheme.pagePadding, 24),
        children: [_buildGenderCard(l10n)],
      ),
    );
  }

  Widget _buildGenderCard(AppLocalizations l10n) {
    if (_genderData.isEmpty) {
      return AppCard(
        padding: const EdgeInsets.all(24),
        child: AppEmptyState(icon: Icons.people_outline_rounded, title: l10n.stats_noGenderData),
      );
    }

    final genderColors = [
      AppTheme.primaryDark,
      AppTheme.brand400,
      AppTheme.successColor,
      AppTheme.inkMuted,
    ];

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionHeader(
            title: l10n.stats_genderDistribution,
            subtitle: l10n.stats_genderSubtitle,
            trailing: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.brand50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.wc_rounded, color: AppTheme.primaryDark, size: 18),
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
                    sections: _genderData.asMap().entries.map((entry) {
                      final index = entry.key;
                      final item = entry.value;
                      final pct = item['percentage'] as int;
                      final pctText = L10nFormat.digits(context, '$pct%');
                      return PieChartSectionData(
                        color: genderColors[index % genderColors.length],
                        value: (item['count'] as num).toDouble(),
                        title: pct >= 5 ? pctText : '',
                        radius: 38,
                        titleStyle: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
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
                      L10nFormat.number(context, _totalVoters),
                      style: AppTheme.numberStyle(size: 20, color: AppTheme.inkPrimary),
                    ),
                    Text(
                      l10n.common_total,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppTheme.inkMuted,
                        fontWeight: FontWeight.w500,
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
            final color = genderColors[index % genderColors.length];
            final pct = (item['percentage'] as int).clamp(0, 100);
            final genderLabel = L10nFormat.gender(context, '${item['gender']}');
            final countFormatted = L10nFormat.number(context, item['count'] as num);
            final pctText = L10nFormat.digits(context, '$pct%');
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _DistributionBarRow(
                label: genderLabel,
                countText: '$countFormatted ($pctText)',
                progress: pct / 100,
                color: color,
              ),
            );
          }),
        ],
      ),
    );
  }

  Future<void> _exportStatisticsExcel() async {
    setState(() => _exporting = true);
    try {
      final msg = await ExcelService.exportStatistics(
        stats: {
          'total': _totalVoters,
          'booths': _totalBooths,
          'gender': _rawStats['gender_groups'] ?? const {},
          'ageGroups': _rawStats['age_groups'] ?? const {},
        },
        favourCounts: _favourCounts,
        boothStats: _boothStats,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppTheme.successColor),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e'), backgroundColor: AppTheme.errorColor),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Widget _buildCountersTab(AppLocalizations l10n) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.pagePadding,
        10,
        AppTheme.pagePadding,
        24,
      ),
      children: [
        _buildCountersCard(l10n),
      ],
    );
  }

  Widget _buildCountersCard(AppLocalizations l10n) {
    final voted = (_boothStats['voted_count'] as num?)?.toInt() ?? 0;
    final pending = (_boothStats['pending_count'] as num?)?.toInt() ??
        (_totalVoters - voted).clamp(0, _totalVoters);
    final total = _totalVoters > 0 ? _totalVoters : (voted + pending);
    final turnoutPct = total > 0 ? (voted / total * 100).round() : 0;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppTheme.brand50,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.how_to_vote_rounded,
                  size: 18,
                  color: AppTheme.primaryDark,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Turnout & Favour Summary',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.inkPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _DistributionBarRow(
            label: 'Votes Polled',
            countText: '${L10nFormat.number(context, voted)} ($turnoutPct%)',
            progress: total > 0 ? voted / total : 0,
            color: AppTheme.successColor,
          ),
          const SizedBox(height: 12),
          _DistributionBarRow(
            label: 'Pending Votes',
            countText: '${L10nFormat.number(context, pending)} (${100 - turnoutPct}%)',
            progress: total > 0 ? pending / total : 0,
            color: AppTheme.warningDark,
          ),
          if (_favourCounts.isNotEmpty) ...[
            const Divider(height: 24),
            Text(
              'Favour Breakdown',
              style: GoogleFonts.inter(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.inkSecondary,
              ),
            ),
            const SizedBox(height: 12),
            ..._favourCounts.take(8).toList().asMap().entries.map((entry) {
              final row = entry.value;
              final count = (row['voter_count'] as num?)?.toInt() ?? 0;
              final label = (row['label'] ?? 'Unassigned').toString();
              final pct = total > 0 ? (count / total * 100).round() : 0;
              final color = _chartColors[entry.key % _chartColors.length];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _DistributionBarRow(
                  label: label,
                  countText: '${L10nFormat.number(context, count)} ($pct%)',
                  progress: total > 0 ? (count / total).clamp(0.0, 1.0) : 0.0,
                  color: color,
                ),
              );
            }),
          ],
        ],
      ),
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
                    fontWeight: FontWeight.w500,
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
            Expanded(
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w500,
                        fontSize: 13.5,
                        color: AppTheme.inkPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              countText,
              style: GoogleFonts.inter(
                color: AppTheme.inkSecondary,
                fontWeight: FontWeight.w500,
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
