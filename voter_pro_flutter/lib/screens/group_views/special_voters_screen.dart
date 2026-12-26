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
import 'package:voter_pro_flutter/screens/search_screen.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class SpecialVotersScreen extends ConsumerStatefulWidget {
  final bool embedded;
  final String? initialPartNo;
  final VoidCallback? onMutated;

  const SpecialVotersScreen({
    super.key,
    this.embedded = false,
    this.initialPartNo,
    this.onMutated,
  });

  @override
  ConsumerState<SpecialVotersScreen> createState() => _SpecialVotersScreenState();
}

class _SpecialVotersScreenState extends ConsumerState<SpecialVotersScreen> {
  VoterService get _voterService => ref.read(voterServiceProvider);
  final _scrollController = ScrollController();
  final _searchCtrl = TextEditingController();
  final int _pageSize = 50;

  List<Map<String, dynamic>> _voters = [];
  List<String> _partNumbers = [];
  String _selectedPart = 'all';
  String _statusFilter = 'all'; // 'all' | 'pending' | 'completed'
  String _searchQuery = '';
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _currentPage = 0;
  int _requestGeneration = 0;
  final Set<String> _busyIds = {};
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedPart = widget.initialPartNo ?? 'all';
    _scrollController.addListener(_onScroll);
    if (!widget.embedded) {
      _loadParts();
    }
    _fetchSpecialVoters(0);
  }

  @override
  void didUpdateWidget(covariant SpecialVotersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialPartNo != null &&
        widget.initialPartNo != oldWidget.initialPartNo &&
        widget.initialPartNo != _selectedPart) {
      setState(() => _selectedPart = widget.initialPartNo!);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadParts() async {
    final epoch = ref.read(tenantEpochProvider);
    try {
      final raw = await _voterService.getDistinctPartNumbers();
      if (!mounted || epoch != ref.read(tenantEpochProvider)) return;
      final list = raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toSet().toList()
        ..sort((a, b) => (int.tryParse(a) != null && int.tryParse(b) != null)
            ? int.parse(a).compareTo(int.parse(b))
            : a.compareTo(b));
      setState(() => _partNumbers = list);
    } catch (_) {}
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoading && !_isLoadingMore && _hasMore) {
        _fetchSpecialVoters(_currentPage + 1);
      }
    }
  }

  Future<void> _fetchSpecialVoters(int page, {bool forceRefresh = false}) async {
    final isFirst = page == 0;
    final epoch = ref.read(tenantEpochProvider);
    final gen = isFirst ? ++_requestGeneration : _requestGeneration;
    if (isFirst) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    } else {
      setState(() => _isLoadingMore = true);
    }
    try {
      final chunk = await _voterService.getSpecialVotersPage(
        filterType: 'is_special',
        page: page,
        pageSize: _pageSize,
        forceRefresh: forceRefresh,
      );

      if (mounted &&
          gen == _requestGeneration &&
          epoch == ref.read(tenantEpochProvider)) {
        setState(() {
          if (isFirst) {
            _voters = chunk;
          } else {
            _voters.addAll(chunk);
          }
          _currentPage = page;
          _hasMore = chunk.length == _pageSize;
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      if (mounted &&
          gen == _requestGeneration &&
          epoch == ref.read(tenantEpochProvider)) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _openAddSpecialVoter() async {
    final l10n = AppLocalizations.of(context)!;
    final isDesktop = DesktopResponsive.isDesktopMode(context);
    final initialFilters = _selectedPart != 'all'
        ? AdvancedSearchFilters(boothNo: _selectedPart)
        : null;

    Future<List<Map<String, dynamic>>> markSpecialBatch(
      List<Map<String, dynamic>> chosen,
    ) async {
      final updatedList = <Map<String, dynamic>>[];
      for (var i = 0; i < chosen.length; i += 8) {
        final slice = chosen.skip(i).take(8).toList();
        await Future.wait(slice.map((voter) async {
          final vid = voter['id']?.toString() ?? '';
          if (vid.isEmpty) return;
          await _voterService.updateVoter(vid, {'is_special': true});
          updatedList.add(<String, dynamic>{...voter, 'is_special': true});
        }));
      }
      ref.read(voterRevisionProvider.notifier).state++;
      ref.invalidate(voterStatisticsProvider);
      return updatedList;
    }

    Widget buildPicker(BuildContext routeCtx) {
      return SearchScreen(
        searchType: 'special-select',
        title: l10n.special_selectVoterTitle,
        initialFilters: initialFilters,
        selectButtonLabel: l10n.special_addBtn,
        onSelectVoter: (voter) async {
          try {
            final added = await markSpecialBatch([voter]);
            if (routeCtx.mounted) {
              Navigator.of(routeCtx).pop(added);
            }
          } catch (e) {
            if (routeCtx.mounted) {
              ScaffoldMessenger.of(routeCtx).showSnackBar(
                SnackBar(
                  content: Text('Failed to add voter: $e'),
                  backgroundColor: AppTheme.errorColor,
                ),
              );
            }
          }
        },
        onSelectMultipleVoters: (voters) async {
          try {
            final added = await markSpecialBatch(voters);
            if (routeCtx.mounted) {
              Navigator.of(routeCtx).pop(added);
            }
          } catch (e) {
            if (routeCtx.mounted) {
              ScaffoldMessenger.of(routeCtx).showSnackBar(
                SnackBar(
                  content: Text('Failed to add voters: $e'),
                  backgroundColor: AppTheme.errorColor,
                ),
              );
            }
          }
        },
      );
    }

    List<Map<String, dynamic>>? addedVoters;
    if (isDesktop) {
      addedVoters = await showDialog<List<Map<String, dynamic>>>(
        context: context,
        builder: (dialogCtx) => Dialog(
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820, maxHeight: 680),
            child: buildPicker(dialogCtx),
          ),
        ),
      );
    } else {
      addedVoters = await Navigator.of(context).push<List<Map<String, dynamic>>>(
        MaterialPageRoute(
          builder: (pageCtx) => buildPicker(pageCtx),
        ),
      );
    }

    if (addedVoters != null && addedVoters.isNotEmpty && mounted) {
      setState(() {
        for (final addedVoter in addedVoters!.reversed) {
          final vid = addedVoter['id']?.toString() ?? '';
          final idx = _voters.indexWhere((v) => v['id']?.toString() == vid);
          if (idx >= 0) {
            _voters[idx] = addedVoter;
          } else {
            _voters.insert(0, addedVoter);
          }
        }
      });
      final msg = addedVoters.length == 1
          ? l10n.special_addedSuccess
          : l10n.special_addedMultipleSuccess(
              L10nFormat.number(context, addedVoters.length),
            );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: AppTheme.successColor,
        ),
      );
      await _fetchSpecialVoters(0, forceRefresh: true);
    }
  }

  Future<void> _toggleVotersVoted(
    List<String> ids,
    bool targetVoted,
  ) async {
    if (ids.isEmpty) return;
    final canEdit = ref.read(activeTenantProvider)?.canEditSurvey ?? true;
    if (!canEdit) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Operator or higher role required to update voting status.'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    setState(() => _busyIds.addAll(ids));
    try {
      await _voterService.bulkMarkVotersVoted(ids, hasVoted: targetVoted);
      if (!mounted) return;
      final idSet = ids.toSet();
      setState(() {
        for (var i = 0; i < _voters.length; i++) {
          final v = _voters[i];
          if (idSet.contains(v['id']?.toString() ?? '')) {
            _voters[i] = {
              ...v,
              'has_voted': targetVoted,
              if (targetVoted)
                'favor_status': 'voted'
              else if (v['favor_status']?.toString() == 'voted')
                'favor_status': '',
            };
          }
        }
      });
      ref.invalidate(votedCountProvider);
      ref.invalidate(voterCountProvider);
      ref.invalidate(voterStatisticsProvider);
      if (widget.onMutated != null) {
        widget.onMutated!();
      } else {
        ref.read(voterRevisionProvider.notifier).state++;
      }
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
      if (mounted) setState(() => _busyIds.removeAll(ids));
    }
  }

  Future<void> _removeSpecialStatus(String voterId) async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busyIds.add(voterId));
    try {
      await _voterService.updateVoter(voterId, {'is_special': false});
      ref.read(voterRevisionProvider.notifier).state++;
      ref.invalidate(voterStatisticsProvider);

      if (!mounted) return;
      setState(() {
        _voters.removeWhere((v) => v['id']?.toString() == voterId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.special_removedSuccess)),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.special_errorRemoving(e.toString())),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busyIds.remove(voterId));
    }
  }

  bool _isVoterVoted(Map<String, dynamic> voter) {
    return voter['has_voted'] == true ||
        voter['favor_status']?.toString() == 'voted';
  }

  List<Map<String, dynamic>> get _filteredVoters {
    final q = L10nFormat.normalizeAsciiDigits(_searchQuery).trim().toLowerCase();
    return _voters.where((voter) {
      if (_selectedPart != 'all' &&
          (voter['part_no']?.toString() ?? '') != _selectedPart) {
        return false;
      }
      if (_statusFilter != 'all') {
        final voted = _isVoterVoted(voter);
        if (_statusFilter == 'completed' && !voted) return false;
        if (_statusFilter == 'pending' && voted) return false;
      }
      if (q.isNotEmpty) {
        final nameEn = (voter['applicant_full_name_l1'] ?? '').toString().toLowerCase();
        final nameMr = (voter['applicant_full_name'] ?? '').toString().toLowerCase();
        final epic = (voter['epic_number'] ?? '').toString().toLowerCase();
        final serial = (voter['slnoinpart'] ?? '').toString().toLowerCase();
        final mobile = (voter['mobile_number'] ?? voter['mobile_no'] ?? '').toString().toLowerCase();
        final addr = '${voter['v_address_l1'] ?? ''} ${voter['v_address'] ?? ''}'.toLowerCase();
        final matched = nameEn.contains(q) ||
            nameMr.contains(q) ||
            epic.contains(q) ||
            serial == q ||
            mobile.contains(q) ||
            addr.contains(q);
        if (!matched) return false;
      }
      return true;
    }).toList();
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

  Widget _buildRowCard(
    Map<String, dynamic> voter,
    AppLocalizations l10n,
    bool canEdit,
  ) {
    final vid = voter['id']?.toString() ?? '';
    final isVoted = _isVoterVoted(voter);
    final isBusy = vid.isNotEmpty && _busyIds.contains(vid);
    final name = L10nFormat.voterName(context, voter);
    final serial = L10nFormat.digits(context, voter['slnoinpart']?.toString() ?? '-');
    final partNo = L10nFormat.digits(context, voter['part_no']?.toString() ?? '-');
    final age = L10nFormat.digits(context, voter['age']?.toString() ?? '-');
    final epic = (voter['epic_number'] ?? voter['voter_id'] ?? '-').toString();
    final address = L10nFormat.voterAddress(context, voter);

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      borderColor: isVoted ? AppTheme.successColor.withValues(alpha: 0.35) : AppTheme.brand200,
      onTap: () => _openVoter(voter),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: isVoted
                ? AppTheme.successColor.withValues(alpha: 0.14)
                : AppTheme.warningColor.withValues(alpha: 0.14),
            foregroundColor:
                isVoted ? AppTheme.successColor : AppTheme.warningDark,
            child: const Icon(Icons.star_rounded, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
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
                const SizedBox(height: 3),
                Text(
                  'Sr #$serial • Part $partNo • $epic • Age $age',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppTheme.inkMuted,
                  ),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AppStatusPill(
                      label: isVoted ? l10n.special_completed : l10n.special_pending,
                      color: isVoted ? AppTheme.successColor : AppTheme.warningDark,
                      icon: isVoted
                          ? Icons.check_circle_rounded
                          : Icons.schedule_rounded,
                    ),
                    if (address.isNotEmpty)
                      Text(
                        address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: AppTheme.inkSecondary,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (canEdit) ...[
            const SizedBox(width: 6),
            isBusy
                ? const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Tooltip(
                        message: isVoted ? 'Mark Pending' : 'Mark Voted',
                        child: Switch(
                          value: isVoted,
                          activeTrackColor: AppTheme.successColor,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          onChanged: (next) => _toggleVotersVoted([vid], next),
                        ),
                      ),
                      const SizedBox(width: 2),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppTheme.errorColor,
                          size: 19,
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                        onPressed: () => _removeSpecialStatus(vid),
                        tooltip: l10n.special_removeTooltip,
                      ),
                    ],
                  ),
          ],
        ],
      ),
    );
  }

  Widget _buildToolbarCard(
    AppLocalizations l10n,
    bool canEdit,
    List<Map<String, dynamic>> displayed,
  ) {
    final pendingIds = displayed
        .where((v) => !_isVoterVoted(v))
        .map((v) => v['id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toList();
    final votedCount = displayed.where(_isVoterVoted).length;
    final isDesktop = DesktopResponsive.isDesktopMode(context);

    return AppCard(
      padding: EdgeInsets.all(isDesktop ? 14 : 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 640;
              final searchField = SizedBox(
                width: wide ? 280 : constraints.maxWidth,
                child: AppSearchBar(
                  controller: _searchCtrl,
                  hintText: l10n.search_placeholder,
                  hasText: _searchQuery.isNotEmpty,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  onSubmitted: (v) => setState(() => _searchQuery = v),
                  onClear: () {
                    _searchCtrl.clear();
                    setState(() => _searchQuery = '');
                  },
                ),
              );

              final statusDropdown = AppDropdown<String>(
                value: _statusFilter,
                height: 40,
                items: [
                  DropdownMenuItem(
                    value: 'all',
                    child: Text(l10n.special_allStatus, overflow: TextOverflow.ellipsis),
                  ),
                  DropdownMenuItem(
                    value: 'pending',
                    child: Text(l10n.special_pending, overflow: TextOverflow.ellipsis),
                  ),
                  DropdownMenuItem(
                    value: 'completed',
                    child: Text(l10n.special_completed, overflow: TextOverflow.ellipsis),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _statusFilter = v);
                },
              );

              final partDropdown = (!widget.embedded && _partNumbers.isNotEmpty)
                  ? AppDropdown<String>(
                      value: _selectedPart == 'all' || _partNumbers.contains(_selectedPart)
                          ? _selectedPart
                          : 'all',
                      height: 40,
                      items: [
                        DropdownMenuItem(
                          value: 'all',
                          child: Text(
                            l10n.group_allPartBooths(
                              L10nFormat.number(context, _partNumbers.length),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ..._partNumbers.map(
                          (p) => DropdownMenuItem(
                            value: p,
                            child: Text(
                              l10n.group_partBoothItem(p),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedPart = v);
                      },
                    )
                  : null;

              final addLabel = wide ? l10n.special_addToSpecial : l10n.special_addVoter;
              final addBtn = canEdit
                  ? ElevatedButton.icon(
                      onPressed: _openAddSpecialVoter,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryDark,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: EdgeInsets.symmetric(
                          horizontal: wide ? 14 : 12,
                          vertical: 10,
                        ),
                        minimumSize: const Size(0, 40),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
                      label: Text(
                        addLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  : null;

              if (wide) {
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    searchField,
                    if (partDropdown != null)
                      SizedBox(width: 185, child: partDropdown),
                    SizedBox(width: 155, child: statusDropdown),
                    ?addBtn,
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  searchField,
                  const SizedBox(height: 8),
                  if (partDropdown != null) ...[
                    partDropdown,
                    const SizedBox(height: 8),
                  ],
                  Row(
                    children: [
                      Expanded(child: statusDropdown),
                      if (addBtn != null) ...[
                        const SizedBox(width: 8),
                        Flexible(child: addBtn),
                      ],
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  AppStatusPill(
                    label: l10n.special_votersTitle(
                      L10nFormat.number(context, displayed.length),
                    ),
                    color: AppTheme.warningDark,
                    icon: Icons.star_rounded,
                  ),
                  if (displayed.isNotEmpty)
                    AppStatusPill(
                      label: '$votedCount / ${displayed.length} voted',
                      color: votedCount == displayed.length
                          ? AppTheme.successColor
                          : AppTheme.primaryDark,
                      icon: Icons.how_to_vote_rounded,
                    ),
                ],
              ),
              if (canEdit && pendingIds.isNotEmpty)
                TextButton.icon(
                  onPressed: _busyIds.isNotEmpty
                      ? null
                      : () => _toggleVotersVoted(pendingIds, true),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  ),
                  icon: const Icon(Icons.done_all_rounded, size: 17),
                  label: Text('Mark All Voted (${pendingIds.length})'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(tenantEpochProvider, (prev, next) {
      if (prev != null && prev != next && mounted) {
        _requestGeneration++;
        setState(() => _voters = []);
        _fetchSpecialVoters(0);
      }
    });
    ref.listen<int>(voterRevisionProvider, (prev, next) {
      if (prev != null && prev != next && mounted) {
        _fetchSpecialVoters(0, forceRefresh: true);
      }
    });

    final l10n = AppLocalizations.of(context)!;
    final r = DesktopResponsive.of(context);
    final isDesktop = DesktopResponsive.isDesktopMode(context);
    final canEdit = ref.watch(activeTenantProvider)?.canEditSurvey ?? true;
    final displayed = _filteredVoters;

    final horizontalPad = isDesktop ? r.contentPadding : AppTheme.pagePadding;
    final topPad = isDesktop ? r.contentPadding : 10.0;

    final scrollableBody = RefreshIndicator(
      color: AppTheme.primaryDark,
      onRefresh: () => _fetchSpecialVoters(0, forceRefresh: true),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPad,
                  topPad,
                  horizontalPad,
                  24,
                ),
                sliver: SliverMainAxisGroup(
                  slivers: [
                    SliverToBoxAdapter(
                      child: _buildToolbarCard(l10n, canEdit, displayed),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 10)),
                    if (_isLoading && _voters.isEmpty)
                      const SliverToBoxAdapter(
                        child: AppListShimmer(itemCount: 6, cardHeight: 92),
                      )
                    else if (_error != null && _voters.isEmpty)
                      SliverToBoxAdapter(
                        child: AppErrorState(
                          message: l10n.special_unableToLoad,
                          retryLabel: l10n.common_retry,
                          onRetry: () => _fetchSpecialVoters(0, forceRefresh: true),
                        ),
                      )
                    else if (displayed.isEmpty)
                      SliverToBoxAdapter(
                        child: AppEmptyState(
                          icon: Icons.star_outline_rounded,
                          title: l10n.special_noFound,
                          subtitle: l10n.special_emptySubtitle,
                        ),
                      )
                    else
                      SliverList.separated(
                        itemCount: displayed.length + (_isLoadingMore ? 1 : 0),
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, index) {
                          if (index >= displayed.length) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppTheme.primaryDark,
                                ),
                              ),
                            );
                          }
                          return _buildRowCard(displayed[index], l10n, canEdit);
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

    if (widget.embedded || isDesktop) {
      return scrollableBody;
    }

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: l10n.special_listTitle,
            subtitle: _isLoading && _voters.isEmpty
                ? l10n.special_loadingPriority
                : l10n.special_priorityCount(
                    L10nFormat.number(context, displayed.length),
                  ),
          ),
          Expanded(child: scrollableBody),
        ],
      ),
    );
  }
}
