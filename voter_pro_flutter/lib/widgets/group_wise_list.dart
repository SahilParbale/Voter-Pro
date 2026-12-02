import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/routes.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/desktop_nav_provider.dart';
import 'package:voter_pro_flutter/services/cache_service.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class GroupWiseList extends ConsumerStatefulWidget {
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
  ConsumerState<GroupWiseList> createState() => _GroupWiseListState();
}

class _GroupWiseListState extends ConsumerState<GroupWiseList> {
  final _supabase = Supabase.instance.client;
  final _voterService = VoterService();
  final _cache = CacheService.instance;
  final _searchCtrl = TextEditingController();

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

  Future<void> _fetchGroups({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final rawData = await _voterService.callCachedRpcList(
        widget.rpcFunction,
        forceRefresh: forceRefresh,
      );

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

      final count = int.tryParse(
            row[widget.countKey]?.toString() ??
                row['voter_count']?.toString() ??
                row['count']?.toString() ??
                '1',
          ) ??
          1;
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
      final cacheKey = 'voters:grp:${widget.dbFilterColumn}:$_selectedAc:${widget.isIlikeFilter}:$itemName';
      final voters = await _cache.getOrFetch<List<Map<String, dynamic>>>(
        key: cacheKey,
        ttl: const Duration(minutes: 15),
        decode: (raw) => (raw as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList(),
        fetcher: () async {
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
          return List<Map<String, dynamic>>.from(response);
        },
      );

      if (mounted) {
        Navigator.pop(context);
        if (DesktopResponsive.isDesktopMode(context)) {
          ref.read(desktopNavProvider.notifier).setScreen(
                'search',
                voters: voters,
                title: '$itemName (${widget.title})',
              );
        } else {
          context.push(AppRoutes.search, extra: {
            'voters': voters,
            'title': '$itemName (${widget.title})',
          });
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.group_errorLoadingVoters(e.toString())),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Widget _buildAcDropdown(AppLocalizations l10n) {
    return DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: _selectedAc,
        isExpanded: true,
        icon: Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: AppTheme.brand50,
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppTheme.primaryDark,
            size: 18,
          ),
        ),
        style: GoogleFonts.inter(
          color: AppTheme.inkPrimary,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        dropdownColor: AppTheme.lightSurface,
        borderRadius: BorderRadius.circular(14),
        elevation: 4,
        menuMaxHeight: 340,
        items: [
          DropdownMenuItem(
            value: 'all',
            child: Row(
              children: [
                const Icon(Icons.layers_rounded, size: 16, color: AppTheme.primaryDark),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.group_allPartBooths(L10nFormat.number(context, _acNumbers.length)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: _selectedAc == 'all' ? AppTheme.primaryDark : AppTheme.inkPrimary,
                      fontWeight: _selectedAc == 'all' ? FontWeight.w600 : FontWeight.w400,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ..._acNumbers.map(
            (ac) => DropdownMenuItem(
              value: ac,
              child: Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 16, color: AppTheme.primaryColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.group_partBoothItem(L10nFormat.digits(context, ac)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        color: _selectedAc == ac ? AppTheme.primaryDark : AppTheme.inkPrimary,
                        fontWeight: _selectedAc == ac ? FontWeight.w600 : FontWeight.w400,
                        fontSize: 13,
                      ),
                    ),
                  ),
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
    );
  }

  Widget _buildGroupCard(Map<String, dynamic> group, int index, AppLocalizations l10n) {
    final rawItemName = group[widget.itemKey]?.toString() ?? l10n.users_unknown;
    final itemName = rawItemName == 'Others'
        ? l10n.common_others
        : L10nFormat.digits(context, rawItemName);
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
                L10nFormat.number(context, index + 1),
                style: GoogleFonts.inter(
                  color: AppTheme.primaryDark,
                  fontWeight: FontWeight.w500,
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
                fontWeight: FontWeight.w500,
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
              L10nFormat.number(context, count),
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: Colors.white,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right_rounded, size: 18, color: AppTheme.inkMuted),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final r = DesktopResponsive.of(context);
    final totalVoters = _displayGroups.fold<int>(
      0,
      (sum, g) => sum + ((g['count'] as int?) ?? 0),
    );

    if (r.isDesktop) {
      return Padding(
        padding: r.screenPadding,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1360),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final w = constraints.maxWidth;
                      final searchW = w < 640 ? w : 300.0;
                      final acW = w < 640 ? w : 260.0;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: searchW,
                            child: AppSearchBar(
                              controller: _searchCtrl,
                              hintText: widget.searchHint,
                              hasText: _searchQuery.isNotEmpty,
                              onChanged: _filterGroups,
                              onClear: () => _filterGroups(''),
                            ),
                          ),
                          if (_acNumbers.isNotEmpty)
                            Container(
                              width: acW,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: AppTheme.brand50.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppTheme.brand200),
                              ),
                              child: _buildAcDropdown(l10n),
                            ),
                          AppStatusPill(
                            label: _isLoading
                                ? l10n.common_loading
                                : l10n.group_categoriesCount(
                                    L10nFormat.number(context, _displayGroups.length),
                                  ),
                            color: AppTheme.primaryDark,
                            icon: Icons.folder_outlined,
                          ),
                          if (!_isLoading && _displayGroups.isNotEmpty)
                            AppStatusPill(
                              label: l10n.group_votersCount(
                                L10nFormat.number(context, totalVoters),
                              ),
                              color: AppTheme.successColor,
                              icon: Icons.people_outline_rounded,
                            ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: _isLoading
                      ? const AppListShimmer(itemCount: 6, cardHeight: 68)
                      : _error != null
                          ? AppErrorState(
                              message: l10n.group_unableToLoadCategories,
                              retryLabel: l10n.common_retry,
                              onRetry: () => _fetchGroups(forceRefresh: true),
                            )
                          : _displayGroups.isEmpty
                              ? AppEmptyState(
                                  icon: Icons.search_off_rounded,
                                  title: l10n.group_noMatchingCategories,
                                  subtitle: l10n.group_noMatchingSubtitle,
                                )
                              : LayoutBuilder(
                                  builder: (_, constraints) {
                                    final cols = constraints.maxWidth < 680
                                        ? 1
                                        : (constraints.maxWidth < 1020 ? 2 : 3);
                                    return GridView.builder(
                                      itemCount: _displayGroups.length,
                                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: cols,
                                        crossAxisSpacing: 12,
                                        mainAxisSpacing: 12,
                                        mainAxisExtent: 74,
                                      ),
                                      itemBuilder: (_, index) =>
                                          _buildGroupCard(_displayGroups[index], index, l10n),
                                    );
                                  },
                                ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: widget.title,
            subtitle: l10n.group_tapCategoryHint,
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
                      child: _buildAcDropdown(l10n),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppTheme.pagePadding, 14, AppTheme.pagePadding, 8),
            child: Row(
              children: [
                AppStatusPill(
                  label: _isLoading
                      ? l10n.group_loadingCategories
                      : l10n.group_categoriesCount(
                          L10nFormat.number(context, _displayGroups.length),
                        ),
                  color: AppTheme.primaryDark,
                  icon: Icons.folder_outlined,
                ),
                const SizedBox(width: 8),
                if (!_isLoading && _displayGroups.isNotEmpty)
                  AppStatusPill(
                    label: l10n.group_votersCount(
                      L10nFormat.number(context, totalVoters),
                    ),
                    color: AppTheme.successColor,
                    icon: Icons.people_outline_rounded,
                  ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const AppListShimmer(itemCount: 7, cardHeight: 68)
                : _error != null
                    ? AppErrorState(
                        message: l10n.group_unableToLoadCategories,
                        retryLabel: l10n.common_retry,
                        onRetry: _fetchGroups,
                      )
                    : _displayGroups.isEmpty
                        ? AppEmptyState(
                            icon: Icons.search_off_rounded,
                            title: l10n.group_noMatchingCategories,
                            subtitle: l10n.group_noMatchingSubtitle,
                          )
                        : RefreshIndicator(
                            color: AppTheme.primaryDark,
                            onRefresh: () => _fetchGroups(forceRefresh: true),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                if (constraints.maxWidth >= 620) {
                                  return GridView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                      AppTheme.pagePadding,
                                      4,
                                      AppTheme.pagePadding,
                                      24,
                                    ),
                                    itemCount: _displayGroups.length,
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      crossAxisSpacing: 12,
                                      mainAxisSpacing: 12,
                                      mainAxisExtent: 74,
                                    ),
                                    itemBuilder: (context, index) => _buildGroupCard(
                                      _displayGroups[index],
                                      index,
                                      l10n,
                                    ),
                                  );
                                }
                                return ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(
                                    AppTheme.pagePadding,
                                    4,
                                    AppTheme.pagePadding,
                                    24,
                                  ),
                                  itemCount: _displayGroups.length,
                                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                                  itemBuilder: (context, index) =>
                                      _buildGroupCard(_displayGroups[index], index, l10n),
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
