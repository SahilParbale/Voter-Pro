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
import 'package:voter_pro_flutter/providers/voter_provider.dart';
import 'package:voter_pro_flutter/screens/group_views/family_voting_list_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/special_voters_screen.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class BoothManagementScreen extends ConsumerStatefulWidget {
  const BoothManagementScreen({super.key});

  @override
  ConsumerState<BoothManagementScreen> createState() => _BoothManagementScreenState();
}

class _BoothManagementScreenState extends ConsumerState<BoothManagementScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  List<String> _parts = [];
  String _selectedPart = 'all';
  Map<String, dynamic> _stats = const {};
  bool _loadingStats = true;
  int _refreshSignal = 0;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
    _initHeader();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _initHeader({bool forceRefresh = false}) async {
    await Future.wait([
      _loadParts(forceRefresh: forceRefresh),
      _loadStats(forceRefresh: forceRefresh),
    ]);
  }

  Future<void> _loadParts({bool forceRefresh = false}) async {
    final epoch = ref.read(tenantEpochProvider);
    try {
      final raw = await ref
          .read(voterServiceProvider)
          .getDistinctPartNumbers(forceRefresh: forceRefresh);
      if (!mounted || epoch != ref.read(tenantEpochProvider)) return;
      final list = raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toSet().toList()
        ..sort((a, b) => (int.tryParse(a) != null && int.tryParse(b) != null)
            ? int.parse(a).compareTo(int.parse(b))
            : a.compareTo(b));
      setState(() => _parts = list);
    } catch (_) {}
  }

  Future<void> _loadStats({bool forceRefresh = false}) async {
    final epoch = ref.read(tenantEpochProvider);
    setState(() => _loadingStats = true);
    try {
      final res = await ref
          .read(voterServiceProvider)
          .getBoothVotingStats(partNo: _selectedPart, forceRefresh: forceRefresh);
      if (!mounted || epoch != ref.read(tenantEpochProvider)) return;
      setState(() {
        _stats = res;
        _loadingStats = false;
      });
    } catch (_) {
      if (mounted && epoch == ref.read(tenantEpochProvider)) {
        setState(() => _loadingStats = false);
      }
    }
  }

  void _onVotingMutated() {
    ref.invalidate(votedCountProvider);
    ref.invalidate(voterCountProvider);
    ref.read(voterRevisionProvider.notifier).state++;
    setState(() => _refreshSignal++);
    _loadStats(forceRefresh: true);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(tenantEpochProvider, (prev, next) {
      if (prev != null && prev != next && mounted) {
        setState(() {
          _parts = [];
          _selectedPart = 'all';
          _stats = const {};
          _refreshSignal++;
        });
        _initHeader(forceRefresh: true);
      }
    });

    final l10n = AppLocalizations.of(context)!;
    final r = DesktopResponsive.of(context);
    final isDesktop = DesktopResponsive.isDesktopMode(context);

    final total = (_stats['total_voters'] as num?)?.toInt() ?? 0;
    final voted = (_stats['voted_count'] as num?)?.toInt() ?? 0;
    final pending = (_stats['pending_count'] as num?)?.toInt() ?? 0;
    final pct = (_stats['completion_pct'] as num?)?.toDouble() ?? 0.0;

    final tabBar = TabBar(
      controller: _tabCtrl,
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      labelColor: isDesktop ? AppTheme.primaryDark : Colors.white,
      unselectedLabelColor:
          isDesktop ? AppTheme.inkMuted : Colors.white.withValues(alpha: 0.72),
      indicatorColor: isDesktop ? AppTheme.primaryDark : Colors.white,
      labelStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
      tabs: [
        const Tab(text: 'Pending Voting'),
        const Tab(text: 'Voting Complete'),
        const Tab(text: 'Family Voting'),
        Tab(text: l10n.special_listTitle),
      ],
    );

    final summaryStrip = Padding(
      padding: EdgeInsets.fromLTRB(
        isDesktop ? r.contentPadding : AppTheme.pagePadding,
        12,
        isDesktop ? r.contentPadding : AppTheme.pagePadding,
        0,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: AppCard(
            padding: EdgeInsets.all(isDesktop ? 14 : 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = isDesktop && constraints.maxWidth >= 680;
                    final kpiRow = SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _KpiChip(
                            label: 'Total',
                            value: _loadingStats
                                ? '...'
                                : L10nFormat.number(context, total),
                            color: AppTheme.primaryDark,
                          ),
                          const SizedBox(width: 8),
                          _KpiChip(
                            label: 'Voted',
                            value: _loadingStats
                                ? '...'
                                : L10nFormat.number(context, voted),
                            color: AppTheme.successColor,
                          ),
                          const SizedBox(width: 8),
                          _KpiChip(
                            label: 'Pending',
                            value: _loadingStats
                                ? '...'
                                : L10nFormat.number(context, pending),
                            color: AppTheme.warningDark,
                          ),
                          const SizedBox(width: 8),
                          _KpiChip(
                            label: 'Turnout',
                            value: _loadingStats ? '...' : '${pct.toStringAsFixed(1)}%',
                            color: AppTheme.brand700,
                          ),
                        ],
                      ),
                    );
                    final partDropdown = SizedBox(
                      width: wide ? 230 : constraints.maxWidth,
                      child: AppDropdown<String>(
                        value: _selectedPart == 'all' || _parts.contains(_selectedPart)
                            ? _selectedPart
                            : 'all',
                        height: isDesktop ? 44 : 40,
                        prefixIcon: const Icon(Icons.ballot_outlined),
                        items: [
                          DropdownMenuItem(
                            value: 'all',
                            child: Text(
                              l10n.group_allPartBooths(
                                L10nFormat.number(context, _parts.length),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          ..._parts.map(
                            (p) => DropdownMenuItem(
                              value: p,
                              child: Text(
                                l10n.group_partBoothItem(p),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() => _selectedPart = v);
                          _loadStats();
                        },
                      ),
                    );

                    if (wide) {
                      return Row(
                        children: [
                          Expanded(child: kpiRow),
                          const SizedBox(width: 12),
                          partDropdown,
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        kpiRow,
                        const SizedBox(height: 8),
                        partDropdown,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: (pct / 100.0).clamp(0.0, 1.0),
                    minHeight: 7,
                    backgroundColor: AppTheme.brand50,
                    valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.successColor),
                  ),
                ),
                if (isDesktop) ...[
                  const SizedBox(height: 8),
                  tabBar,
                ],
              ],
            ),
          ),
        ),
      ),
    );

    final tabsBody = TabBarView(
      controller: _tabCtrl,
      children: [
        _VotingStatusListTab(
          voted: false,
          partNo: _selectedPart,
          refreshSignal: _refreshSignal,
          onMutated: _onVotingMutated,
        ),
        _VotingStatusListTab(
          voted: true,
          partNo: _selectedPart,
          refreshSignal: _refreshSignal,
          onMutated: _onVotingMutated,
        ),
        FamilyVotingListScreen(
          embedded: true,
          initialPartNo: _selectedPart,
        ),
        SpecialVotersScreen(
          embedded: true,
          initialPartNo: _selectedPart,
          onMutated: _onVotingMutated,
        ),
      ],
    );

    if (isDesktop) {
      return Column(
        children: [
          summaryStrip,
          Expanded(child: tabsBody),
        ],
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: l10n.dashboard_boothMgt,
            subtitle: 'Track polling turnout and booth-wise voter status',
            bottom: tabBar,
          ),
          summaryStrip,
          Expanded(child: tabsBody),
        ],
      ),
    );
  }
}

class _KpiChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _KpiChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppTheme.inkMuted,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _VotingStatusListTab extends ConsumerStatefulWidget {
  final bool voted;
  final String partNo;
  final int refreshSignal;
  final VoidCallback onMutated;

  const _VotingStatusListTab({
    required this.voted,
    required this.partNo,
    required this.refreshSignal,
    required this.onMutated,
  });

  @override
  ConsumerState<_VotingStatusListTab> createState() => _VotingStatusListTabState();
}

class _VotingStatusListTabState extends ConsumerState<_VotingStatusListTab> {
  static const int _pageSize = 50;
  static const int _searchPageSize = 20;

  int get _effectivePageSize =>
      _searchCtrl.text.trim().isNotEmpty ? _searchPageSize : _pageSize;
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  Timer? _debounce;
  List<Map<String, dynamic>> _voters = [];
  final Set<String> _selectedIds = {};
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _isSubmitting = false;
  bool _hasMore = true;
  int _page = 0;
  int _gen = 0;
  int? _cursorSlno;
  String? _cursorId;
  String? _lastPrefetchSig;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    _fetch(0);
  }

  @override
  void didUpdateWidget(covariant _VotingStatusListTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.partNo != widget.partNo ||
        oldWidget.refreshSignal != widget.refreshSignal) {
      _selectedIds.clear();
      _fetch(0, forceRefresh: oldWidget.refreshSignal != widget.refreshSignal);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients || _isLoading || _isLoadingMore || !_hasMore) return;
    final pos = _scrollCtrl.position;
    if (pos.maxScrollExtent > 0 && pos.pixels >= pos.maxScrollExtent * 0.75) {
      final sig = '${widget.partNo}:${_searchCtrl.text}:${_page + 1}:$_cursorSlno:$_cursorId';
      if (_lastPrefetchSig != sig) {
        _lastPrefetchSig = sig;
        ref.read(voterServiceProvider).prefetchBoothVotersNextPage(
              voted: widget.voted,
              partNo: widget.partNo,
              searchTerm: _searchCtrl.text,
              cursorSlno: _cursorSlno,
              cursorId: _cursorId,
              nextPage: _page + 1,
              pageSize: _effectivePageSize,
            );
      }
    }
    if (pos.pixels >= pos.maxScrollExtent - 220) {
      _fetch(_page + 1);
    }
  }

  Future<void> _fetch(int page, {bool forceRefresh = false}) async {
    final isFirst = page == 0;
    final epoch = ref.read(tenantEpochProvider);
    final gen = isFirst ? ++_gen : _gen;

    setState(() {
      if (isFirst) {
        _isLoading = true;
        _error = null;
        _cursorSlno = null;
        _cursorId = null;
        _lastPrefetchSig = null;
      } else {
        _isLoadingMore = true;
      }
    });

    final effectivePageSize = _effectivePageSize;
    try {
      final res = await ref.read(voterServiceProvider).getVotersByVotingStatusPage(
            voted: widget.voted,
            partNo: widget.partNo,
            searchTerm: _searchCtrl.text,
            cursorSlno: isFirst ? null : _cursorSlno,
            cursorId: isFirst ? null : _cursorId,
            page: page,
            pageSize: effectivePageSize,
            forceRefresh: forceRefresh,
          );
      if (!mounted || gen != _gen || epoch != ref.read(tenantEpochProvider)) return;
      setState(() {
        if (isFirst) {
          _voters = res.items;
        } else {
          _voters.addAll(res.items);
        }
        _page = page;
        _cursorSlno = res.nextCursorInt;
        _cursorId = res.nextCursorId?.toString();
        _hasMore = res.hasMore(effectivePageSize);
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted || gen != _gen || epoch != ref.read(tenantEpochProvider)) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  Future<void> _applyBulkVote(List<String> ids, bool targetVoted) async {
    if (ids.isEmpty || _isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      final updated = await ref
          .read(voterServiceProvider)
          .bulkMarkVotersVoted(ids, hasVoted: targetVoted);
      if (!mounted) return;
      _selectedIds.removeAll(ids);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            targetVoted
                ? 'Marked $updated voter(s) as Voted'
                : 'Marked $updated voter(s) as Pending',
          ),
          backgroundColor: AppTheme.successColor,
        ),
      );
      widget.onMutated();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _openVoter(Map<String, dynamic> voter) {
    if (DesktopResponsive.isDesktopMode(context)) {
      ref.read(desktopNavProvider.notifier).setScreen(
            'search',
            voters: [voter],
            title: L10nFormat.voterName(context, voter),
          );
    } else {
      context.push(AppRoutes.userDetail, extra: voter);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final r = DesktopResponsive.of(context);
    final canEdit = ref.watch(activeTenantProvider)?.canEditSurvey ?? true;

    return RefreshIndicator(
      color: AppTheme.primaryDark,
      onRefresh: () => _fetch(0, forceRefresh: true),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: CustomScrollView(
            controller: _scrollCtrl,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  r.isDesktop ? r.contentPadding : AppTheme.pagePadding,
                  r.isDesktop ? r.contentPadding : 10,
                  r.isDesktop ? r.contentPadding : AppTheme.pagePadding,
                  24,
                ),
                sliver: SliverMainAxisGroup(
                  slivers: [
                    SliverToBoxAdapter(
                      child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: r.isDesktop && constraints.maxWidth >= 560
                              ? 360
                              : constraints.maxWidth,
                          child: AppSearchBar(
                            controller: _searchCtrl,
                            hintText: l10n.search_placeholder,
                            hasText: _searchCtrl.text.isNotEmpty,
                            onChanged: (_) {
                              setState(() {});
                              _debounce?.cancel();
                              _debounce = Timer(const Duration(milliseconds: 500), () {
                                if (mounted) _fetch(0);
                              });
                            },
                            onSubmitted: (_) {
                              _debounce?.cancel();
                              if (mounted) _fetch(0);
                            },
                            onClear: () {
                              _debounce?.cancel();
                              _searchCtrl.clear();
                              setState(() {});
                              _fetch(0);
                            },
                          ),
                        ),
                        if (canEdit && _voters.isNotEmpty) ...[
                          OutlinedButton.icon(
                            onPressed: () {
                              setState(() {
                                if (_selectedIds.length == _voters.length) {
                                  _selectedIds.clear();
                                } else {
                                  _selectedIds
                                    ..clear()
                                    ..addAll(_voters.map((v) => v['id'].toString()));
                                }
                              });
                            },
                            icon: Icon(
                              _selectedIds.length == _voters.length
                                  ? Icons.deselect_rounded
                                  : Icons.select_all_rounded,
                              size: 18,
                            ),
                            label: Text(
                              _selectedIds.length == _voters.length
                                  ? 'Clear (${_selectedIds.length})'
                                  : 'Select Loaded (${_voters.length})',
                            ),
                          ),
                          if (_selectedIds.isNotEmpty)
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    widget.voted ? AppTheme.warningDark : AppTheme.successColor,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: _isSubmitting
                                  ? null
                                  : () => _applyBulkVote(_selectedIds.toList(), !widget.voted),
                              icon: _isSubmitting
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Icon(
                                      widget.voted
                                          ? Icons.undo_rounded
                                          : Icons.how_to_vote_rounded,
                                      size: 18,
                                    ),
                              label: Text(
                                widget.voted
                                    ? 'Mark Pending (${_selectedIds.length})'
                                    : 'Mark Voted (${_selectedIds.length})',
                              ),
                            ),
                        ],
                      ],
                    );
                  },
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              if (_isLoading)
                const SliverToBoxAdapter(
                  child: AppListShimmer(itemCount: 6, cardHeight: 90),
                )
              else if (_error != null && _voters.isEmpty)
                SliverToBoxAdapter(
                  child: AppErrorState(
                    message: _error!,
                    retryLabel: l10n.common_retry,
                    onRetry: () => _fetch(0, forceRefresh: true),
                  ),
                )
              else if (_voters.isEmpty)
                SliverToBoxAdapter(
                  child: AppEmptyState(
                    icon: widget.voted
                        ? Icons.how_to_vote_outlined
                        : Icons.task_alt_rounded,
                    title: widget.voted
                        ? 'No Voted Records Found'
                        : 'No Pending Voters Found',
                    subtitle: 'Adjust booth or search filter to view records.',
                  ),
                )
              else
                SliverList.separated(
                  itemCount: _voters.length + (_isLoadingMore ? 1 : 0),
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    if (idx >= _voters.length) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final v = _voters[idx];
                    final vid = v['id'].toString();
                    final selected = _selectedIds.contains(vid);
                    final name = L10nFormat.voterName(context, v);
                    final epic = v['epic_number']?.toString() ?? '-';
                    final part = v['part_no']?.toString() ?? '-';
                    final sr = v['slnoinpart']?.toString() ?? '-';

                    return AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      onTap: () => _openVoter(v),
                      child: Row(
                        children: [
                          if (canEdit)
                            Checkbox(
                              value: selected,
                              activeColor: AppTheme.primaryDark,
                              onChanged: (checked) {
                                setState(() {
                                  if (checked == true) {
                                    _selectedIds.add(vid);
                                  } else {
                                    _selectedIds.remove(vid);
                                  }
                                });
                              },
                            ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.inkPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Part $part • Sr #$sr • $epic • Age ${v['age'] ?? '-'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: AppTheme.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (canEdit)
                            IconButton(
                              tooltip: widget.voted ? 'Mark Pending' : 'Mark Voted',
                              onPressed: _isSubmitting
                                  ? null
                                  : () => _applyBulkVote([vid], !widget.voted),
                              icon: Icon(
                                widget.voted
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                color: widget.voted
                                    ? AppTheme.successColor
                                    : AppTheme.inkMuted,
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
