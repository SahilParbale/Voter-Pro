import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/routes.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/desktop_nav_provider.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class GroupWiseList extends ConsumerStatefulWidget {
  final String title;
  final String rpcFunction;
  final String? groupType;
  final String itemKey;
  final String countKey;
  final String searchHint;
  final String dbFilterColumn;
  final bool isIlikeFilter;

  const GroupWiseList({
    super.key,
    required this.title,
    required this.rpcFunction,
    this.groupType,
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
  static const int _pageSize = 50;

  VoterService get _voterService => ref.read(voterServiceProvider);
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  Timer? _searchDebounce;
  List<Map<String, dynamic>> _displayGroups = [];
  List<String> _acNumbers = [];
  String _selectedAc = 'all';
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  int _currentPage = 0;
  int _totalCategoryCount = 0;
  int? _allVotersCount;
  int? _cursorCount;
  int? _cursorId;
  String? _cursorKey;
  String? _lastPrefetchSig;
  String? _error;
  String _searchQuery = '';
  int _requestGeneration = 0;

  bool get _isNagarBucket => widget.dbFilterColumn == 'nagar_bucket';
  bool get _isSocietyBucket => widget.dbFilterColumn == 'society_bucket';
  bool get _isAddressBucket => _isNagarBucket || _isSocietyBucket;

  String get _resolvedGroupType =>
      widget.groupType ?? VoterService.resolveGroupType(widget.rpcFunction);

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    _initLoad();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients || _isLoading || _isLoadingMore || !_hasMore) {
      return;
    }
    final pos = _scrollCtrl.position;
    if (pos.maxScrollExtent > 0 && pos.pixels >= pos.maxScrollExtent * 0.75) {
      final sig = '$_selectedAc:$_searchQuery:${_currentPage + 1}:$_cursorCount:$_cursorId:$_cursorKey';
      if (_lastPrefetchSig != sig) {
        _lastPrefetchSig = sig;
        if (_isNagarBucket) {
          _voterService.prefetchNagarBucketGroupsNextPage(
            partNo: _selectedAc,
            searchQuery: _searchQuery,
            cursorCount: _cursorCount,
            cursorKey: _cursorKey,
            pageSize: _pageSize,
          );
        } else if (_isSocietyBucket) {
          _voterService.prefetchSocietyBucketGroupsNextPage(
            partNo: _selectedAc,
            searchQuery: _searchQuery,
            cursorCount: _cursorCount,
            cursorKey: _cursorKey,
            pageSize: _pageSize,
          );
        } else {
          _voterService.prefetchGroupSummariesNextPage(
            groupType: _resolvedGroupType,
            partNo: _selectedAc,
            searchQuery: _searchQuery,
            nextPage: _currentPage + 1,
            pageSize: _pageSize,
            cursorCount: _cursorCount,
            cursorId: _cursorId,
          );
        }
      }
    }
    if (pos.pixels >= pos.maxScrollExtent - 320) {
      _loadMore();
    }
  }

  Future<void> _initLoad() async {
    await Future.wait([
      _loadBoothNumbers(),
      _loadTotalVoters(),
      _fetchGroups(forceRefresh: false),
    ]);
  }

  Future<void> _loadBoothNumbers({bool forceRefresh = false}) async {
    final epoch = ref.read(tenantEpochProvider);
    try {
      final partsRaw = await _voterService.getDistinctPartNumbers(
        forceRefresh: forceRefresh,
      );
      if (!mounted || epoch != ref.read(tenantEpochProvider)) return;
      final parts = partsRaw
          .map((e) => e is Map ? (e['part_no']?.toString() ?? '') : e.toString())
          .where((p) => p.isNotEmpty)
          .toSet()
          .toList();
      parts.sort((a, b) => int.tryParse(a) != null && int.tryParse(b) != null
          ? int.parse(a).compareTo(int.parse(b))
          : a.compareTo(b));
      if (mounted) {
        setState(() => _acNumbers = parts);
      }
    } catch (_) {}
  }

  Future<void> _loadTotalVoters({bool forceRefresh = false}) async {
    final epoch = ref.read(tenantEpochProvider);
    try {
      final total = await _voterService.getVoterCount(forceRefresh: forceRefresh);
      if (mounted && epoch == ref.read(tenantEpochProvider)) {
        setState(() => _allVotersCount = total);
      }
    } catch (_) {}
  }

  Future<void> _fetchGroups({bool forceRefresh = false}) async {
    final gen = ++_requestGeneration;
    final epoch = ref.read(tenantEpochProvider);
    setState(() {
      _isLoading = true;
      _isLoadingMore = false;
      _error = null;
      _currentPage = 0;
      _cursorCount = null;
      _cursorId = null;
      _cursorKey = null;
      _lastPrefetchSig = null;
    });

    if (forceRefresh) {
      _loadBoothNumbers(forceRefresh: true);
      _loadTotalVoters(forceRefresh: true);
    }

    try {
      if (_isAddressBucket) {
        final bucketRes = _isNagarBucket
            ? await _voterService.getNagarBucketGroupsPage(
                partNo: _selectedAc,
                searchQuery: _searchQuery,
                pageSize: _pageSize,
                forceRefresh: forceRefresh,
              )
            : await _voterService.getSocietyBucketGroupsPage(
                partNo: _selectedAc,
                searchQuery: _searchQuery,
                pageSize: _pageSize,
                forceRefresh: forceRefresh,
              );
        if (!mounted ||
            gen != _requestGeneration ||
            epoch != ref.read(tenantEpochProvider)) {
          return;
        }
        setState(() {
          _displayGroups = bucketRes.items;
          _totalCategoryCount = bucketRes.totalCount;
          _cursorCount = bucketRes.nextCursorCount;
          _cursorKey = bucketRes.nextCursorKey;
          _hasMore = bucketRes.hasMore(_pageSize);
          _isLoading = false;
        });
        return;
      }

      final pageRes = await _voterService.getGroupSummariesPage(
        groupType: _resolvedGroupType,
        partNo: _selectedAc,
        searchQuery: _searchQuery,
        page: 0,
        pageSize: _pageSize,
        fallbackRpcFunction: widget.rpcFunction,
        fallbackItemKey: widget.itemKey,
        fallbackCountKey: widget.countKey,
        forceRefresh: forceRefresh,
      );

      if (!mounted ||
          gen != _requestGeneration ||
          epoch != ref.read(tenantEpochProvider)) {
        return;
      }
      setState(() {
        _displayGroups = pageRes.items;
        _totalCategoryCount = pageRes.totalCount;
        _cursorCount = pageRes.nextCursorCount;
        _cursorId = pageRes.nextCursorId;
        _hasMore = pageRes.items.length >= _pageSize &&
            (pageRes.nextCursorId != null || _displayGroups.length < pageRes.totalCount);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted ||
          gen != _requestGeneration ||
          epoch != ref.read(tenantEpochProvider)) {
        return;
      }
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasMore) return;
    final gen = _requestGeneration;
    final epoch = ref.read(tenantEpochProvider);
    final nextPage = _currentPage + 1;
    setState(() => _isLoadingMore = true);

    try {
      if (_isAddressBucket) {
        final bucketRes = _isNagarBucket
            ? await _voterService.getNagarBucketGroupsPage(
                partNo: _selectedAc,
                searchQuery: _searchQuery,
                cursorCount: _cursorCount,
                cursorKey: _cursorKey,
                pageSize: _pageSize,
              )
            : await _voterService.getSocietyBucketGroupsPage(
                partNo: _selectedAc,
                searchQuery: _searchQuery,
                cursorCount: _cursorCount,
                cursorKey: _cursorKey,
                pageSize: _pageSize,
              );
        if (!mounted ||
            gen != _requestGeneration ||
            epoch != ref.read(tenantEpochProvider)) {
          return;
        }
        setState(() {
          _currentPage = nextPage;
          _displayGroups.addAll(bucketRes.items);
          if (bucketRes.totalCount > _totalCategoryCount) {
            _totalCategoryCount = bucketRes.totalCount;
          }
          _cursorCount = bucketRes.nextCursorCount;
          _cursorKey = bucketRes.nextCursorKey;
          _hasMore = bucketRes.hasMore(_pageSize);
          _isLoadingMore = false;
        });
        return;
      }

      final pageRes = await _voterService.getGroupSummariesPage(
        groupType: _resolvedGroupType,
        partNo: _selectedAc,
        searchQuery: _searchQuery,
        page: nextPage,
        pageSize: _pageSize,
        cursorCount: _cursorCount,
        cursorId: _cursorId,
        fallbackRpcFunction: widget.rpcFunction,
        fallbackItemKey: widget.itemKey,
        fallbackCountKey: widget.countKey,
      );

      if (!mounted ||
          gen != _requestGeneration ||
          epoch != ref.read(tenantEpochProvider)) {
        return;
      }
      setState(() {
        _currentPage = nextPage;
        _displayGroups.addAll(pageRes.items);
        if (pageRes.totalCount > _totalCategoryCount) {
          _totalCategoryCount = pageRes.totalCount;
        }
        _cursorCount = pageRes.nextCursorCount;
        _cursorId = pageRes.nextCursorId;
        _hasMore = pageRes.items.length >= _pageSize &&
            (pageRes.nextCursorId != null || _displayGroups.length < _totalCategoryCount);
        _isLoadingMore = false;
      });
    } catch (_) {
      if (!mounted ||
          gen != _requestGeneration ||
          epoch != ref.read(tenantEpochProvider)) {
        return;
      }
      setState(() => _isLoadingMore = false);
    }
  }

  void _filterGroups(String query) {
    setState(() => _searchQuery = query);
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) _fetchGroups();
    });
  }

  void _submitGroupSearch(String query) {
    _searchDebounce?.cancel();
    setState(() => _searchQuery = query);
    if (mounted) _fetchGroups();
  }

  String _localizedGroupLabel(Map<String, dynamic> group, AppLocalizations l10n) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final enLabel =
        (group['item_label_en']?.toString() ?? group['label_en']?.toString() ?? '').trim();
    final mrLabel = (group['item_label']?.toString() ??
            group['label_mr']?.toString() ??
            group[widget.itemKey]?.toString() ??
            l10n.users_unknown)
        .trim();

    String raw;
    if (isEnglish) {
      final candidate = enLabel.isNotEmpty ? enLabel : mrLabel;
      raw = L10nFormat.hasDevanagari(candidate)
          ? L10nFormat.devanagariToEnglish(candidate)
          : candidate;
    } else {
      raw = mrLabel.isNotEmpty ? mrLabel : enLabel;
    }

    if (raw.isEmpty || raw == 'Others') return l10n.common_others;
    return L10nFormat.digits(context, raw);
  }

  Future<void> _onGroupSelect(Map<String, dynamic> group) async {
    final l10n = AppLocalizations.of(context)!;
    final itemKey = (group['item_key']?.toString() ??
            group['nagar_key']?.toString() ??
            group['society_key']?.toString() ??
            group[widget.itemKey]?.toString() ??
            '')
        .trim();
    if (itemKey.isEmpty) return;

    final displayName = _localizedGroupLabel(group, l10n);

    final filters = AdvancedSearchFilters(
      boothNo: _selectedAc == 'all' ? null : _selectedAc,
      groupColumn: widget.dbFilterColumn,
      groupValue: itemKey,
      groupIlike: widget.isIlikeFilter,
    );

    if (DesktopResponsive.isDesktopMode(context)) {
      ref.read(desktopNavProvider.notifier).setScreen(
            'search',
            filters: filters,
            title: '$displayName (${widget.title})',
          );
    } else {
      context.push(AppRoutes.search, extra: {
        'filters': filters,
        'title': '$displayName (${widget.title})',
      });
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
          setState(() => _selectedAc = v);
          _fetchGroups();
        },
      ),
    );
  }

  Widget _buildGroupCard(Map<String, dynamic> group, int index, AppLocalizations l10n) {
    final itemName = _localizedGroupLabel(group, l10n);
    final count = (group['voter_count'] as num?)?.toInt() ??
        (group['count'] as num?)?.toInt() ??
        0;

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
    ref.listen<int>(tenantEpochProvider, (prev, next) {
      if (prev != null && prev != next && mounted) {
        _requestGeneration++;
        setState(() {
          _displayGroups = [];
          _acNumbers = [];
          _selectedAc = 'all';
          _cursorCount = null;
          _cursorId = null;
          _cursorKey = null;
          _lastPrefetchSig = null;
          _totalCategoryCount = 0;
          _allVotersCount = null;
        });
        _initLoad();
      }
    });

    final l10n = AppLocalizations.of(context)!;
    final r = DesktopResponsive.of(context);
    final loadedVoters = _displayGroups.fold<int>(
      0,
      (sum, g) =>
          sum +
          ((g['voter_count'] as num?)?.toInt() ??
              (g['count'] as num?)?.toInt() ??
              0),
    );
    final int? exactTotalVoters = !_hasMore
        ? loadedVoters
        : (_selectedAc == 'all' && _searchQuery.isEmpty && !_isAddressBucket
            ? _allVotersCount
            : null);
    final displayCategoryTotal =
        _totalCategoryCount > 0 ? _totalCategoryCount : _displayGroups.length;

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
                              onSubmitted: _submitGroupSearch,
                              onClear: () {
                                _searchCtrl.clear();
                                _searchDebounce?.cancel();
                                setState(() => _searchQuery = '');
                                _fetchGroups();
                              },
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
                                    L10nFormat.number(context, displayCategoryTotal),
                                  ),
                            color: AppTheme.primaryDark,
                            icon: Icons.folder_outlined,
                          ),
                          if (!_isLoading &&
                              _displayGroups.isNotEmpty &&
                              exactTotalVoters != null)
                            AppStatusPill(
                              label: l10n.group_votersCount(
                                L10nFormat.number(context, exactTotalVoters),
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
                                    final itemCount = _displayGroups.length +
                                        (_isLoadingMore ? 1 : 0);
                                    return GridView.builder(
                                      controller: _scrollCtrl,
                                      itemCount: itemCount,
                                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: cols,
                                        crossAxisSpacing: 12,
                                        mainAxisSpacing: 12,
                                        mainAxisExtent: 74,
                                      ),
                                      itemBuilder: (_, index) {
                                        if (index >= _displayGroups.length) {
                                          return const Center(
                                            child: SizedBox(
                                              width: 24,
                                              height: 24,
                                              child: CircularProgressIndicator(strokeWidth: 2.2),
                                            ),
                                          );
                                        }
                                        return _buildGroupCard(
                                          _displayGroups[index],
                                          index,
                                          l10n,
                                        );
                                      },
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
                    onSubmitted: _submitGroupSearch,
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
                                _searchDebounce?.cancel();
                                setState(() => _searchQuery = '');
                                _fetchGroups();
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
                          L10nFormat.number(context, displayCategoryTotal),
                        ),
                  color: AppTheme.primaryDark,
                  icon: Icons.folder_outlined,
                ),
                const SizedBox(width: 8),
                if (!_isLoading &&
                    _displayGroups.isNotEmpty &&
                    exactTotalVoters != null)
                  AppStatusPill(
                    label: l10n.group_votersCount(
                      L10nFormat.number(context, exactTotalVoters),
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
                        onRetry: () => _fetchGroups(forceRefresh: true),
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
                                final itemCount =
                                    _displayGroups.length + (_isLoadingMore ? 1 : 0);
                                if (constraints.maxWidth >= 620) {
                                  return GridView.builder(
                                    controller: _scrollCtrl,
                                    padding: const EdgeInsets.fromLTRB(
                                      AppTheme.pagePadding,
                                      4,
                                      AppTheme.pagePadding,
                                      24,
                                    ),
                                    itemCount: itemCount,
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      crossAxisSpacing: 12,
                                      mainAxisSpacing: 12,
                                      mainAxisExtent: 74,
                                    ),
                                    itemBuilder: (context, index) {
                                      if (index >= _displayGroups.length) {
                                        return const Center(
                                          child: SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: CircularProgressIndicator(strokeWidth: 2.2),
                                          ),
                                        );
                                      }
                                      return _buildGroupCard(
                                        _displayGroups[index],
                                        index,
                                        l10n,
                                      );
                                    },
                                  );
                                }
                                return ListView.separated(
                                  controller: _scrollCtrl,
                                  padding: const EdgeInsets.fromLTRB(
                                    AppTheme.pagePadding,
                                    4,
                                    AppTheme.pagePadding,
                                    24,
                                  ),
                                  itemCount: itemCount,
                                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                                  itemBuilder: (context, index) {
                                    if (index >= _displayGroups.length) {
                                      return const Padding(
                                        padding: EdgeInsets.symmetric(vertical: 12),
                                        child: Center(
                                          child: SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: CircularProgressIndicator(strokeWidth: 2.2),
                                          ),
                                        ),
                                      );
                                    }
                                    return _buildGroupCard(
                                      _displayGroups[index],
                                      index,
                                      l10n,
                                    );
                                  },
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
