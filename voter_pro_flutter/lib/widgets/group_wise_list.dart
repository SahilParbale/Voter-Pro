import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/routes.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class GroupWiseList extends StatefulWidget {
  final String title;
  final String rpcFunction;
  final String itemKey;
  final String countKey;
  final String searchHint;
  final String dbFilterColumn;
  final bool isIlikeFilter;

  const GroupWiseList({
    super.key,
    required this.title,
    required this.rpcFunction,
    required this.itemKey,
    this.countKey = 'voter_count',
    required this.searchHint,
    required this.dbFilterColumn,
    this.isIlikeFilter = false,
  });

  @override
  State<GroupWiseList> createState() => _GroupWiseListState();
}

class _GroupWiseListState extends State<GroupWiseList> {
  final _supabase = Supabase.instance.client;
  final _searchCtrl = TextEditingController();
  final _numFmt = NumberFormat.decimalPattern();

  List<Map<String, dynamic>> _allRawData = [];
  List<Map<String, dynamic>> _displayGroups = [];
  List<String> _acNumbers = [];
  String _selectedAc = 'all';
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchGroups();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchGroups() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await _supabase.rpc(widget.rpcFunction);
      final rawData = List<Map<String, dynamic>>.from(response as List);

      _allRawData = rawData;

      final parts = rawData
          .map((e) => e['part_no']?.toString())
          .whereType<String>()
          .where((p) => p.isNotEmpty)
          .toSet()
          .toList();
      parts.sort((a, b) => int.tryParse(a) != null && int.tryParse(b) != null
          ? int.parse(a).compareTo(int.parse(b))
          : a.compareTo(b));
      _acNumbers = parts;

      _processData();
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _processData() {
    List<Map<String, dynamic>> data = _allRawData;
    if (_selectedAc != 'all') {
      data = _allRawData.where((e) => e['part_no']?.toString() == _selectedAc).toList();
    }

    final Map<String, int> aggregate = {};
    for (final row in data) {
      String key = (row[widget.itemKey]?.toString() ?? '').trim();
      if (key.isEmpty) key = 'Others';

      final count =
          int.tryParse(row[widget.countKey]?.toString() ?? row['count']?.toString() ?? '1') ?? 1;
      aggregate[key] = (aggregate[key] ?? 0) + count;
    }

    final groups = aggregate.entries
        .map((e) => {
              widget.itemKey: e.key,
              'count': e.value,
            })
        .toList();

    groups.sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));

    if (_searchQuery.isEmpty) {
      _displayGroups = groups;
    } else {
      _displayGroups = groups.where((g) {
        final name = (g[widget.itemKey]?.toString() ?? '').toLowerCase();
        return name.contains(_searchQuery.toLowerCase());
      }).toList();
    }

    setState(() {});
  }

  void _filterGroups(String query) {
    _searchQuery = query;
    _processData();
  }

  Future<void> _onGroupSelect(Map<String, dynamic> group) async {
    final itemName = group[widget.itemKey]?.toString() ?? '';
    if (itemName.isEmpty) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: CircularProgressIndicator(color: AppTheme.primaryDark),
          ),
        ),
      ),
    );

    try {
      var query = _supabase.from('voters').select();

      if (_selectedAc != 'all') {
        query = query.eq('part_no', _selectedAc);
      }

      if (itemName == 'Others') {
        query = query.or('${widget.dbFilterColumn}.is.null,${widget.dbFilterColumn}.eq.');
      } else if (widget.isIlikeFilter) {
        query = query.ilike(widget.dbFilterColumn, '%$itemName%');
      } else {
        query = query.eq(widget.dbFilterColumn, itemName);
      }

      final response = await query.limit(1000);
      final voters = List<Map<String, dynamic>>.from(response);

      if (mounted) {
        Navigator.pop(context);
        context.push(AppRoutes.search, extra: {
          'voters': voters,
          'title': '$itemName (${widget.title})',
        });
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading voters: $e'), backgroundColor: AppTheme.errorColor),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalVoters = _displayGroups.fold<int>(
      0,
      (sum, g) => sum + ((g['count'] as int?) ?? 0),
    );

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: widget.title,
            subtitle: 'Tap any category to inspect matching voters',
            bottom: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.brand100),
                boxShadow: AppTheme.floatingShadow,
              ),
              child: Column(
                children: [
                  TextField(
                    controller: _searchCtrl,
                    onChanged: _filterGroups,
                    style: GoogleFonts.inter(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.inkPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: widget.searchHint,
                      hintStyle: GoogleFonts.inter(fontSize: 14, color: AppTheme.inkMuted),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppTheme.primaryDark,
                        size: 20,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, color: AppTheme.inkMuted, size: 18),
                              onPressed: () {
                                _searchCtrl.clear();
                                _filterGroups('');
                              },
                            )
                          : null,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                  if (_acNumbers.isNotEmpty) ...[
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedAc,
                          isExpanded: true,
                          icon: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: AppTheme.primaryDark,
                          ),
                          style: GoogleFonts.inter(
                            color: AppTheme.inkPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                          dropdownColor: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          items: [
                            DropdownMenuItem(
                              value: 'all',
                              child: Row(
                                children: [
                                  const Icon(Icons.layers_rounded, size: 16, color: AppTheme.primaryDark),
                                  const SizedBox(width: 8),
                                  Text('All Part / Booth Numbers (${_acNumbers.length})'),
                                ],
                              ),
                            ),
                            ..._acNumbers.map(
                              (ac) => DropdownMenuItem(
                                value: ac,
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on_outlined,
                                      size: 16,
                                      color: AppTheme.primaryColor,
                                    ),
                                    const SizedBox(width: 8),
                                    Text('Part / Booth $ac'),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          onChanged: (v) {
                            if (v == null) return;
                            _selectedAc = v;
                            _processData();
                          },
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Summary Strip
          Padding(
            padding: const EdgeInsets.fromLTRB(AppTheme.pagePadding, 14, AppTheme.pagePadding, 8),
            child: Row(
              children: [
                AppStatusPill(
                  label: _isLoading
                      ? 'Loading categories...'
                      : '${_numFmt.format(_displayGroups.length)} Categories',
                  color: AppTheme.primaryDark,
                  icon: Icons.folder_outlined,
                ),
                const SizedBox(width: 8),
                if (!_isLoading && _displayGroups.isNotEmpty)
                  AppStatusPill(
                    label: '${_numFmt.format(totalVoters)} Voters',
                    color: AppTheme.successColor,
                    icon: Icons.people_outline_rounded,
                  ),
              ],
            ),
          ),

          // List
          Expanded(
            child: _isLoading
                ? const AppListShimmer(itemCount: 7, cardHeight: 68)
                : _error != null
                    ? AppErrorState(
                        message: 'Unable to load categories.\nMake sure the RPC exists in Supabase.',
                        onRetry: _fetchGroups,
                      )
                    : _displayGroups.isEmpty
                        ? AppEmptyState(
                            icon: Icons.search_off_rounded,
                            title: 'No matching categories',
                            subtitle: 'Try clearing your search or selecting another part number.',
                          )
                        : RefreshIndicator(
                            color: AppTheme.primaryDark,
                            onRefresh: _fetchGroups,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(
                                AppTheme.pagePadding,
                                4,
                                AppTheme.pagePadding,
                                24,
                              ),
                              itemCount: _displayGroups.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final group = _displayGroups[index];
                                final itemName = group[widget.itemKey]?.toString() ?? 'Unknown';
                                final count = (group['count'] as int?) ?? 0;

                                return AppCard(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  onTap: () => _onGroupSelect(group),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 38,
                                        height: 38,
                                        decoration: BoxDecoration(
                                          color: AppTheme.brand50,
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(color: AppTheme.brand200),
                                        ),
                                        child: Center(
                                          child: Text(
                                            '${index + 1}',
                                            style: GoogleFonts.inter(
                                              color: AppTheme.primaryDark,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13.5,
                                              fontFeatures: const [FontFeature.tabularFigures()],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Text(
                                          itemName,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.inter(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14.5,
                                            color: AppTheme.inkPrimary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: AppTheme.primaryDark,
                                          borderRadius: BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          _numFmt.format(count),
                                          style: GoogleFonts.inter(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                            fontFeatures: const [FontFeature.tabularFigures()],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        size: 18,
                                        color: AppTheme.inkMuted,
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
