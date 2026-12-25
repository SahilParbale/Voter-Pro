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

  const SpecialVotersScreen({
    super.key,
    this.embedded = false,
    this.initialPartNo,
  });

  @override
  ConsumerState<SpecialVotersScreen> createState() => _SpecialVotersScreenState();
}

class _SpecialVotersScreenState extends ConsumerState<SpecialVotersScreen> {
  VoterService get _voterService => ref.read(voterServiceProvider);
  final _scrollController = ScrollController();
  final int _pageSize = 50;

  List<Map<String, dynamic>> _voters = [];
  List<String> _partNumbers = [];
  String _selectedPart = 'all';
  String _statusFilter = 'all'; // 'all' | 'pending' | 'completed'
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _currentPage = 0;
  int _requestGeneration = 0;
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

  Future<void> _removeSpecialStatus(String voterId) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await _voterService.updateVoter(voterId, {'is_special': false});
      ref.read(voterRevisionProvider.notifier).state++;
      ref.invalidate(voterStatisticsProvider);

      setState(() {
        _voters.removeWhere((v) => v['id'] == voterId);
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.special_removedSuccess)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.special_errorRemoving(e.toString())),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  bool _isVoterVoted(Map<String, dynamic> voter) {
    return voter['has_voted'] == true ||
        voter['favor_status']?.toString() == 'voted';
  }

  List<Map<String, dynamic>> get _filteredVoters {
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
      return true;
    }).toList();
  }

  Widget _buildCard(Map<String, dynamic> voter, AppLocalizations l10n, bool canEdit) {
    final name = L10nFormat.voterName(context, voter);
    final serial = L10nFormat.digits(context, voter['slnoinpart']?.toString() ?? '-');
    final partNo = L10nFormat.digits(context, voter['part_no']?.toString() ?? '-');
    final age = L10nFormat.digits(context, voter['age']?.toString() ?? '-');
    final rawGender = voter['gender']?.toString() ?? '';
    final gender = rawGender.isNotEmpty ? L10nFormat.gender(context, rawGender) : '-';
    final address = L10nFormat.voterAddress(context, voter);
    final isVoted = _isVoterVoted(voter);

    return AppCard(
      borderColor: AppTheme.brand200,
      onTap: () {
        if (DesktopResponsive.isDesktopMode(context)) {
          ref.read(desktopNavProvider.notifier).setScreen(
                'search',
                voters: [voter],
                title: name,
              );
        } else {
          context.push(AppRoutes.userDetail, extra: voter);
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.warningColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.star_rounded,
                  color: AppTheme.warningDark,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.inkPrimary,
                  ),
                ),
              ),
              if (canEdit)
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppTheme.errorColor,
                    size: 20,
                  ),
                  onPressed: () => _removeSpecialStatus(voter['id'].toString()),
                  tooltip: l10n.special_removeTooltip,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              AppStatusPill(label: l10n.special_serial(serial), color: AppTheme.primaryDark),
              AppStatusPill(label: l10n.special_part(partNo), color: AppTheme.inkSecondary),
              AppStatusPill(
                label: isVoted ? l10n.special_completed : l10n.special_pending,
                color: isVoted ? AppTheme.successColor : AppTheme.warningDark,
                icon: isVoted ? Icons.check_circle_rounded : Icons.schedule_rounded,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            address.isNotEmpty ? address : '-',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              color: AppTheme.inkSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${l10n.special_age(age)}  •  ${l10n.special_gender(gender)}',
            style: GoogleFonts.inter(
              color: AppTheme.inkMuted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolbar(AppLocalizations l10n, bool canEdit, int visibleCount) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 600;
          final statusField = SizedBox(
            width: compact ? 150 : 170,
            child: AppDropdown<String>(
              value: _statusFilter,
              height: 38,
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
            ),
          );

          final addBtn = canEdit
              ? ElevatedButton.icon(
                  onPressed: _openAddSpecialVoter,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryDark,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
                  label: Text(
                    l10n.special_addToSpecial,
                    style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                )
              : null;

          final countPill = AppStatusPill(
            label: l10n.special_votersTitle(L10nFormat.number(context, visibleCount)),
            color: AppTheme.warningDark,
            icon: Icons.star_rounded,
          );

          final partField = (!widget.embedded && _partNumbers.isNotEmpty)
              ? SizedBox(
                  width: compact ? 150 : 185,
                  child: AppDropdown<String>(
                    value: _selectedPart == 'all' || _partNumbers.contains(_selectedPart)
                        ? _selectedPart
                        : 'all',
                    height: 38,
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
                  ),
                )
              : null;

          return Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    countPill,
                    if (partField != null) partField,
                    statusField,
                  ],
                ),
              ),
              if (addBtn != null) ...[
                const SizedBox(width: 10),
                addBtn,
              ],
            ],
          );
        },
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

    final listContent = _isLoading
        ? const AppListShimmer(itemCount: 6, cardHeight: 120)
        : _error != null && _voters.isEmpty
            ? AppErrorState(
                message: l10n.special_unableToLoad,
                retryLabel: l10n.common_retry,
                onRetry: () => _fetchSpecialVoters(0, forceRefresh: true),
              )
            : displayed.isEmpty
                ? AppEmptyState(
                    icon: Icons.star_outline_rounded,
                    title: l10n.special_noFound,
                    subtitle: l10n.special_emptySubtitle,
                  )
                : RefreshIndicator(
                    color: AppTheme.primaryDark,
                    onRefresh: () => _fetchSpecialVoters(0, forceRefresh: true),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        if (isDesktop || constraints.maxWidth >= 620) {
                          final cols = constraints.maxWidth < 540
                              ? 1
                              : (isDesktop && constraints.maxWidth >= 920 ? 3 : 2);
                          return GridView.builder(
                            controller: _scrollController,
                            padding: EdgeInsets.only(
                              top: 4,
                              bottom: 24,
                              left: isDesktop ? 0 : AppTheme.pagePadding,
                              right: isDesktop ? 0 : AppTheme.pagePadding,
                            ),
                            itemCount: displayed.length + (_hasMore ? 1 : 0),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: cols,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              mainAxisExtent: 214,
                            ),
                            itemBuilder: (_, index) {
                              if (index == displayed.length) {
                                return const Center(
                                  child: CircularProgressIndicator(
                                    color: AppTheme.primaryDark,
                                  ),
                                );
                              }
                              return _buildCard(displayed[index], l10n, canEdit);
                            },
                          );
                        }
                        return ListView.separated(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(
                            AppTheme.pagePadding,
                            4,
                            AppTheme.pagePadding,
                            24,
                          ),
                          itemCount: displayed.length + (_hasMore ? 1 : 0),
                          separatorBuilder: (_, _) => const SizedBox(height: 12),
                          itemBuilder: (_, index) {
                            if (index == displayed.length) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppTheme.primaryDark,
                                  ),
                                ),
                              );
                            }
                            return _buildCard(displayed[index], l10n, canEdit);
                          },
                        );
                      },
                    ),
                  );

    if (widget.embedded || isDesktop) {
      return Padding(
        padding: widget.embedded
            ? EdgeInsets.fromLTRB(
                isDesktop ? r.contentPadding : 0,
                isDesktop ? r.contentPadding : 10,
                isDesktop ? r.contentPadding : 0,
                0,
              )
            : r.screenPadding,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 0 : AppTheme.pagePadding,
                  ),
                  child: _buildToolbar(l10n, canEdit, displayed.length),
                ),
                const SizedBox(height: 10),
                Expanded(child: listContent),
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
            title: l10n.special_listTitle,
            subtitle: _isLoading
                ? l10n.special_loadingPriority
                : l10n.special_priorityCount(
                    L10nFormat.number(context, displayed.length),
                  ),
            actions: [
              if (canEdit)
                AppHeaderActionButton(
                  icon: Icons.person_add_alt_1_rounded,
                  tooltip: l10n.special_addToSpecial,
                  onTap: _openAddSpecialVoter,
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.pagePadding,
              12,
              AppTheme.pagePadding,
              8,
            ),
            child: _buildToolbar(l10n, canEdit, displayed.length),
          ),
          Expanded(child: listContent),
        ],
      ),
    );
  }
}
