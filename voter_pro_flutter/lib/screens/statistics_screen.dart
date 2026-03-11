import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/core/theme.dart';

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
    const Color(0xFF3B82F6), // Blue
    const Color(0xFF10B981), // Emerald
    const Color(0xFFF59E0B), // Amber
    const Color(0xFFEF4444), // Red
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

      // Fetch stats RPC
      final response = await _supabase.rpc('get_voter_statistics');
      
      if (response != null && response is Map) {
        _totalVoters = (response['total_voters'] as num?)?.toInt() ?? 0;
        
        // Process Age Data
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

        // Sort age ranges (basic string sort works for "18-25", "26-35" etc.)
        _ageData.sort((a, b) => a['range'].compareTo(b['range']));

        // Process Gender Data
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
        
        _genderData.sort((a, b) => b['count'].compareTo(a['count'])); // Descending count
      }

      // Fetch booths (unique part numbers) - simplified to avoid downloading all rows
      // We can use the 'get_distinct_part_numbers' RPC if it exists, otherwise fallback to empty if too heavy
      try {
        final partsResponse = await _supabase.rpc('get_distinct_part_numbers');
        _totalBooths = (partsResponse as List).length;
      } catch (e) {
        // Fallback for getting distinct booths without downloading everything
        // Note: For large DBs, don't download everything just for a count.
        // If getting distinct fails, we just show 0 or handle it gracefully.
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
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(l10n.dashboard_statistics),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: 'Export',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Export coming soon')),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text('Error: $_error\nPlease ensure get_voter_statistics RPC exists.'))
              : Column(
                  children: [
                    // Summary Cards
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          _buildSummaryCard('Total Voters', _totalVoters.toString(), AppTheme.primaryColor),
                          const SizedBox(width: 12),
                          _buildSummaryCard('Total Booths', _totalBooths.toString(), const Color(0xFFF59E0B)),
                        ],
                      ),
                    ),
                    
                    // Tabs
                    Container(
                      color: Colors.white,
                      child: TabBar(
                        controller: _tabController,
                        labelColor: AppTheme.primaryColor,
                        unselectedLabelColor: Colors.grey,
                        indicatorColor: AppTheme.primaryColor,
                        indicatorWeight: 3,
                        tabs: const [
                          Tab(text: 'Age Count'),
                          Tab(text: 'Gender Count'),
                          Tab(text: 'Voter Counter'),
                        ],
                      ),
                    ),
                    
                    // Tab Content
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildAgeTab(),
                          _buildGenderTab(),
                          _buildComingSoonTab(),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildSummaryCard(String title, String value, Color color) {
    return Expanded(
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.1),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAgeTab() {
    if (_ageData.isEmpty) return const Center(child: Text('No age data available'));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Age Distribution', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      Icon(Icons.bar_chart, color: Colors.grey),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  // Linear Progress Bars
                  ..._ageData.asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;
                    final color = _chartColors[index % _chartColors.length];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('${item['range']} years', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                              Text('${item['count']} (${item['percentage']}%)', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: item['percentage'] / 100,
                              backgroundColor: Colors.grey.shade200,
                              valueColor: AlwaysStoppedAnimation<Color>(color),
                              minHeight: 12,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  
                  const SizedBox(height: 32),
                  
                  // Pie Chart
                  SizedBox(
                    height: 220,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        PieChart(
                          PieChartData(
                            sectionsSpace: 2,
                            centerSpaceRadius: 60,
                            sections: _ageData.asMap().entries.map((entry) {
                              final index = entry.key;
                              final item = entry.value;
                              return PieChartSectionData(
                                color: _chartColors[index % _chartColors.length],
                                value: (item['count'] as num).toDouble(),
                                title: '${item['percentage']}%',
                                radius: 40,
                                titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                              );
                            }).toList(),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$_totalVoters',
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                            ),
                            const Text(
                              'Total',
                              style: TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Legend
                  Wrap(
                    spacing: 16,
                    runSpacing: 12,
                    alignment: WrapAlignment.center,
                    children: _ageData.asMap().entries.map((entry) {
                      final index = entry.key;
                      final item = entry.value;
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: _chartColors[index % _chartColors.length],
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text('${item['range']}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        ],
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGenderTab() {
    if (_genderData.isEmpty) return const Center(child: Text('No gender data available'));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Gender Distribution', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      Icon(Icons.pie_chart, color: Colors.grey),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  // Linear Progress Bars
                  ..._genderData.asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;
                    final color = index == 0 ? const Color(0xFF3B82F6) : const Color(0xFFF472B6);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('${item['gender']}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                              Text('${item['count']} (${item['percentage']}%)', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: item['percentage'] / 100,
                              backgroundColor: Colors.grey.shade200,
                              valueColor: AlwaysStoppedAnimation<Color>(color),
                              minHeight: 16,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  
                  const SizedBox(height: 32),
                  
                  // Pie chart
                  if (_genderData.length >= 2)
                    SizedBox(
                      height: 180,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          PieChart(
                            PieChartData(
                              sectionsSpace: 2,
                              centerSpaceRadius: 50,
                              sections: [
                                PieChartSectionData(
                                  color: const Color(0xFF3B82F6),
                                  value: (_genderData[0]['count'] as num).toDouble(),
                                  title: '${_genderData[0]['percentage']}%',
                                  radius: 35,
                                  titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                                PieChartSectionData(
                                  color: const Color(0xFFF472B6),
                                  value: (_genderData[1]['count'] as num).toDouble(),
                                  title: '${_genderData[1]['percentage']}%',
                                  radius: 35,
                                  titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                  // Legend
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildLegendItem(const Color(0xFF3B82F6), 'Male'),
                      const SizedBox(width: 24),
                      _buildLegendItem(const Color(0xFFF472B6), 'Female'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
      ],
    );
  }

  Widget _buildComingSoonTab() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.trending_up, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            'Coming Soon',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'Advanced analytics and voter counter will be available in the next update.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
