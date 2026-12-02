import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/routes.dart';
import 'package:voter_pro_flutter/core/theme.dart';
<<<<<<< HEAD
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
=======
import 'package:voter_pro_flutter/widgets/app_ui.dart';
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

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
  static const String _othersSentinel = '__OTHERS__';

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
<<<<<<< HEAD
      final List<Map<String, dynamic>> rawData = List<Map<String, dynamic>>.from(response as List);

      _allRawData = rawData;

      // Extract AC numbers (Part Nos)
      final parts = rawData
          .map((e) => e['part_no']?.toString())
          .where((p) => p != null && p.isNotEmpty)
          .cast<String>()
=======
      final rawData = List<Map<String, dynamic>>.from(response as List);

      _allRawData = rawData;

      final parts = rawData
          .map((e) => e['part_no']?.toString())
          .whereType<String>()
          .where((p) => p.isNotEmpty)
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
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
<<<<<<< HEAD
      if (key.isEmpty) key = _othersSentinel;

      final count = int.tryParse(row[widget.countKey]?.toString() ?? row['count']?.toString() ?? '1') ?? 1;
=======
      if (key.isEmpty) key = 'Others';

      final count =
          int.tryParse(row[widget.countKey]?.toString() ?? row['count']?.toString() ?? '1') ?? 1;
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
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
      final q = _searchQuery.toLowerCase();
      _displayGroups = groups.where((g) {
        final raw = g[widget.itemKey]?.toString() ?? '';
        final display = raw == _othersSentinel
            ? (mounted ? AppLocalizations.of(context)!.common_others : 'Others')
            : raw;
        return display.toLowerCase().contains(q) || raw.toLowerCase().contains(q);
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

<<<<<<< HEAD
      // Apply AC Number (Part No) filter if selected
=======
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
      if (_selectedAc != 'all') {
        query = query.eq('part_no', _selectedAc);
      }

<<<<<<< HEAD
      // Handle "Others" category (null or empty values in database)
      if (itemName == _othersSentinel) {
=======
      if (itemName == 'Others') {
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
        query = query.or('${widget.dbFilterColumn}.is.null,${widget.dbFilterColumn}.eq.');
      } else if (widget.isIlikeFilter) {
        query = query.ilike(widget.dbFilterColumn, '%$itemName%');
      } else {
        query = query.eq(widget.dbFilterColumn, itemName);
      }

      final response = await query.limit(1000);
      final voters = List<Map<String, dynamic>>.from(response);

      if (mounted) {
<<<<<<< HEAD
        Navigator.pop(context); // Close loading dialog

        // Navigate to search screen with pre-loaded voters
=======
        Navigator.pop(context);
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
        context.push(AppRoutes.search, extra: {
          'voters': voters,
          'title': '$itemName (${widget.title})',
        });
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
<<<<<<< HEAD
          SnackBar(content: Text(l10n.group_errorLoadingVoters('$e'))));
=======
          SnackBar(content: Text('Error loading voters: $e'), backgroundColor: AppTheme.errorColor),
        );
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
      }
    }
  }

  @override
  Widget build(BuildContext context) {
<<<<<<< HEAD
    final l10n = AppLocalizations.of(context)!;
=======
    final totalVoters = _displayGroups.fold<int>(
      0,
      (sum, g) => sum + ((g['count'] as int?) ?? 0),
    );
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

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

<<<<<<< HEAD
                // Search & Filter Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        TextField(
                          onChanged: _filterGroups,
                          style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w500),
                          decoration: InputDecoration(
                            hintText: widget.searchHint,
                            hintStyle: GoogleFonts.inter(fontSize: 14, color: Colors.black38),
                            prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.primaryDark, size: 20),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(vertical: 14))),

                        const Divider(height: 1, indent: 16, endIndent: 16),

                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedAc,
                                isExpanded: true,
                                icon: const Padding(
                                  padding: EdgeInsets.only(right: 12),
                                  child: Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.primaryDark),
                                ),
                                style: GoogleFonts.inter(color: Colors.black87, fontSize: 13, fontWeight: FontWeight.w600),
                                dropdownColor: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                items: [
                                  DropdownMenuItem(
                                    value: 'all',
                                    child: Padding(
                                      padding: const EdgeInsets.only(left: 12),
                                      child: Row(
                                        children: [
                                          Icon(Icons.layers_rounded, size: 18, color: AppTheme.primaryDark.withValues(alpha: 0.7)),
                                          const SizedBox(width: 10),
                                          Text(l10n.group_allAcNumbers),
                                        ],
                                      ),
                                    ),
                                  ),
                                  ..._acNumbers.map((ac) => DropdownMenuItem(
                                    value: ac,
                                    child: Padding(
                                      padding: const EdgeInsets.only(left: 12),
                                      child: Row(
                                        children: [
                                          Icon(Icons.location_on_rounded, size: 18, color: AppTheme.primaryDark.withValues(alpha: 0.7)),
                                          const SizedBox(width: 10),
                                          Text(l10n.group_acNumber(L10nFormat.digits(context, ac))),
                                        ],
                                      ),
                                    ),
                                  )),
                                ],
                                onChanged: (v) {
                                  _selectedAc = v!;
                                  _processData();
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Count header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Text(
                          l10n.group_totalCategories(
                            _isLoading
                                ? '...'
                                : L10nFormat.number(context, _displayGroups.length),
                          ),
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                            color: AppTheme.primaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // List
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryDark))
                      : _error != null
                          ? Center(child: Text(l10n.group_rpcError(_error!), textAlign: TextAlign.center))
                          : _displayGroups.isEmpty
                              ? Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.search_off_rounded, size: 64, color: Colors.black12),
                                      const SizedBox(height: 16),
                                      Text(
                                        l10n.search_noResults,
                                        style: GoogleFonts.inter(fontSize: 16, color: Colors.blueGrey.shade200, fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                  itemCount: _displayGroups.length,
                                  itemBuilder: (context, index) {
                                    final group = _displayGroups[index];
                                    final rawItemName = group[widget.itemKey]?.toString() ?? '';
                                    final itemName = rawItemName == _othersSentinel
                                        ? l10n.common_others
                                        : (rawItemName.isEmpty
                                            ? l10n.users_unknown
                                            : L10nFormat.digits(context, rawItemName));
                                    final count = L10nFormat.number(
                                      context,
                                      (group['count'] ?? group['voter_count'] ?? 0) as int,
                                    );

                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 12),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(16),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.04),
                                            blurRadius: 12,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: ListTile(
                                        onTap: () => _onGroupSelect(group),
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                        leading: Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            color: AppTheme.primaryDark.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Center(
                                            child: Text(
                                              L10nFormat.number(context, index + 1, groupThousands: false),
                                              style: GoogleFonts.inter(
                                                color: AppTheme.primaryDark,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                              ),
                                            ),
                                          ),
                                        ),
                                        title: Text(
                                          itemName,
                                          style: GoogleFonts.inter(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                            color: Colors.black87,
                                          ),
                                        ),
                                        trailing: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: AppTheme.primaryDark,
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            count,
                                            style: GoogleFonts.inter(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                ),
              ],
            ),
=======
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
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
          ),
        ],
      ),
    );
  }
}
