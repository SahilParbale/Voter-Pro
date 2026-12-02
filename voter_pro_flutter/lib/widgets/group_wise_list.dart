import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/routes.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';

class GroupWiseList extends StatefulWidget {
  final String title;
  final String rpcFunction;
  final String itemKey; // e.g., 'address', 'caste_name', 'society'
  final String countKey; // e.g., 'voter_count' or 'count'
  final String searchHint;
  final String dbFilterColumn; // e.g. 'v_address' to fetch voters later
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

  Future<void> _fetchGroups() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await _supabase.rpc(widget.rpcFunction);
      final List<Map<String, dynamic>> rawData = List<Map<String, dynamic>>.from(response as List);

      _allRawData = rawData;

      // Extract AC numbers (Part Nos)
      final parts = rawData
          .map((e) => e['part_no']?.toString())
          .where((p) => p != null && p.isNotEmpty)
          .cast<String>()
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
    // 1. Filter by selected AC
    List<Map<String, dynamic>> data = _allRawData;
    if (_selectedAc != 'all') {
      data = _allRawData.where((e) => e['part_no']?.toString() == _selectedAc).toList();
    }

    // 2. Aggregate counts by itemKey
    final Map<String, int> aggregate = {};
    for (var row in data) {
      String key = (row[widget.itemKey]?.toString() ?? '').trim();
      if (key.isEmpty) key = _othersSentinel;

      final count = int.tryParse(row[widget.countKey]?.toString() ?? row['count']?.toString() ?? '1') ?? 1;
      aggregate[key] = (aggregate[key] ?? 0) + count;
    }

    // 3. Convert to list and sort
    final List<Map<String, dynamic>> groups = aggregate.entries.map((e) => {
      widget.itemKey: e.key,
      'count': e.value,
    }).toList();

    groups.sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));

    // 4. Filter by search query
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

    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => const Center(child: CircularProgressIndicator()));

    try {
      // Fetch voters for this specific group
      var query = _supabase.from('voters').select();

      // Apply AC Number (Part No) filter if selected
      if (_selectedAc != 'all') {
        query = query.eq('part_no', _selectedAc);
      }

      // Handle "Others" category (null or empty values in database)
      if (itemName == _othersSentinel) {
        query = query.or('${widget.dbFilterColumn}.is.null,${widget.dbFilterColumn}.eq.');
      } else if (widget.isIlikeFilter) {
        query = query.ilike(widget.dbFilterColumn, '%$itemName%');
      } else {
        query = query.eq(widget.dbFilterColumn, itemName);
      }

      final response = await query.limit(1000);
      final voters = List<Map<String, dynamic>>.from(response);

      if (mounted) {
        Navigator.pop(context); // Close loading dialog

        // Navigate to search screen with pre-loaded voters
        context.push(AppRoutes.search, extra: {
          'voters': voters,
          'title': widget.title,
        });
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.group_errorLoadingVoters('$e'))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Stack(
        children: [
          // Background Curve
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
                // Custom AppBar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        widget.title,
                        style: GoogleFonts.inter(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),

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
          ),
        ],
      ),
    );
  }
}
