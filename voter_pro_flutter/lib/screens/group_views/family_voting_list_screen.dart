import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/routes.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/desktop_nav_provider.dart';
import 'package:voter_pro_flutter/providers/voter_provider.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class FamilyVotingListScreen extends ConsumerWidget {
  final bool embedded;
  final String initialPartNo;

  const FamilyVotingListScreen({
    super.key,
    this.embedded = false,
    this.initialPartNo = 'all',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final body = _FamilyVotingBody(initialPartNo: initialPartNo);

    if (embedded || DesktopResponsive.isDesktopMode(context)) {
      return body;
    }

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: l10n.reports_familyVoting,
            subtitle: 'Track and update voting status by household',
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _FamilyVotingBody extends ConsumerStatefulWidget {
  final String initialPartNo;

  const _FamilyVotingBody({required this.initialPartNo});

  @override
  ConsumerState<_FamilyVotingBody> createState() => _FamilyVotingBodyState();
}

class _FamilyVotingBodyState extends ConsumerState<_FamilyVotingBody> {
  static const int _pageSize = 30;
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  Timer? _debounce;
  List<String> _partNumbers = [];
  String _selectedPart = 'all';
  String _searchQuery = '';
  List<Map<String, dynamic>> _groups = [];
  Map<String, dynamic>? _focusedGroup;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _generation = 0;
  int? _cursorTotal;
  String? _cursorPart;
  String? _cursorHouse;
  String? _lastPrefetchSig;
  String? _error;
  final Set<String> _busyIds = {};

  @override
  void initState() {
    super.initState();
    _selectedPart = widget.initialPartNo;
    _scrollCtrl.addListener(_onScroll);
    _init();
  }

  @override
  void didUpdateWidget(covariant _FamilyVotingBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialPartNo != widget.initialPartNo &&
        widget.initialPartNo != _selectedPart) {
      setState(() => _selectedPart = widget.initialPartNo);
      _fetchGroups(0);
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

  Future<void> _init() async {
    await Future.wait([
      _loadBooths(),
      _fetchGroups(0),
    ]);
  }

  Future<void> _loadBooths() async {
    final epoch = ref.read(tenantEpochProvider);
    try {
      final raw = await ref.read(voterServiceProvider).getDistinctPartNumbers();
      if (!mounted || epoch != ref.read(tenantEpochProvider)) return;
      final parts = raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toSet().toList()
        ..sort((a, b) => (int.tryParse(a) != null && int.tryParse(b) != null)
            ? int.parse(a).compareTo(int.parse(b))
            : a.compareTo(b));
      setState(() => _partNumbers = parts);
    } catch (_) {}
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients || _isLoading || _isLoadingMore || !_hasMore) return;
    final pos = _scrollCtrl.position;
    if (pos.maxScrollExtent > 0 && pos.pixels >= pos.maxScrollExtent * 0.75) {
      final sig = '$_selectedPart:$_searchQuery:$_cursorTotal:$_cursorPart:$_cursorHouse';
      if (_lastPrefetchSig != sig) {
        _lastPrefetchSig = sig;
        ref.read(voterServiceProvider).prefetchFamilyVotingNextPage(
              partNo: _selectedPart,
              searchQuery: _searchQuery,
              cursorTotal: _cursorTotal,
              cursorPart: _cursorPart,
              cursorHouse: _cursorHouse,
              pageSize: _pageSize,
            );
      }
    }
    if (pos.pixels >= pos.maxScrollExtent - 240) {
      _fetchGroups(1);
    }
  }

  Future<void> _fetchGroups(int page, {bool forceRefresh = false}) async {
    final isFirst = page == 0;
    final epoch = ref.read(tenantEpochProvider);
    final gen = isFirst ? ++_generation : _generation;

    setState(() {
      if (isFirst) {
        _isLoading = true;
        _error = null;
        _cursorTotal = null;
        _cursorPart = null;
        _cursorHouse = null;
        _lastPrefetchSig = null;
      } else {
        _isLoadingMore = true;
      }
    });

    try {
      final res = await ref.read(voterServiceProvider).getFamilyVotingGroupsPage(
            partNo: _selectedPart,
            searchQuery: _searchQuery,
            cursorTotal: isFirst ? null : _cursorTotal,
            cursorPart: isFirst ? null : _cursorPart,
            cursorHouse: isFirst ? null : _cursorHouse,
            pageSize: _pageSize,
            forceRefresh: forceRefresh,
          );
      if (!mounted ||
          gen != _generation ||
          epoch != ref.read(tenantEpochProvider)) {
        return;
      }
      setState(() {
        if (isFirst) {
          _groups = res.items;
          if (_focusedGroup != null) {
            final fk = (_focusedGroup!['group_key'] ?? '').toString();
            final updated = res.items.cast<Map<String, dynamic>?>().firstWhere(
                  (e) => e != null && (e['group_key'] ?? '').toString() == fk,
                  orElse: () => null,
                );
            _focusedGroup = updated;
          }
        } else {
          _groups.addAll(res.items);
        }
        _cursorTotal = res.nextCursorInt;
        _cursorPart = res.nextCursorText;
        _cursorHouse = res.nextCursorSubText;
        _hasMore = res.hasMore(_pageSize);
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted ||
          gen != _generation ||
          epoch != ref.read(tenantEpochProvider)) {
        return;
      }
      setState(() {
        _error = e.toString();
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  Future<void> _toggleMembersVoted(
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
      await ref
          .read(voterServiceProvider)
          .bulkMarkVotersVoted(ids, hasVoted: targetVoted);
      ref.invalidate(votedCountProvider);
      ref.invalidate(voterCountProvider);
      if (!mounted) return;
      await _fetchGroups(0, forceRefresh: true);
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

  void _shareFamilySlip(Map<String, dynamic> group) {
    final members = List<Map<String, dynamic>>.from(group['members'] as List? ?? const []);
    if (members.isEmpty) return;
    final headMember = members.firstWhere(
      (m) => m['role_key'] == 'head',
      orElse: () => members.first,
    );
    final headName = L10nFormat.voterName(context, headMember);
    final part = group['part_no']?.toString() ?? '-';
    final house = group['house_number']?.toString() ?? '-';
    final address = group['address']?.toString() ?? '';

    final buf = StringBuffer()
      ..writeln('$headName • Part $part • House $house')
      ..writeln(address.isNotEmpty ? address : '')
      ..writeln('------------------------------------');

    for (final m in members) {
      final name = L10nFormat.voterName(context, m);
      final sr = m['slnoinpart']?.toString() ?? '-';
      final epic = m['epic_number']?.toString() ?? '-';
      final voted = m['has_voted'] == true ? 'Voted' : 'Pending';
      buf.writeln('#$sr • $name ($epic) [$voted]');
    }
    Share.share(buf.toString().trim());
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
    ref.listen<int>(tenantEpochProvider, (prev, next) {
      if (prev != null && prev != next && mounted) {
        _generation++;
        setState(() {
          _groups = [];
          _focusedGroup = null;
          _partNumbers = [];
          _selectedPart = 'all';
        });
        _init();
      }
    });

    final r = DesktopResponsive.of(context);
    final l10n = AppLocalizations.of(context)!;
    final visibleGroups = _focusedGroup != null ? [_focusedGroup!] : _groups;

    return PopScope(
      canPop: _focusedGroup == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _focusedGroup != null) {
          setState(() => _focusedGroup = null);
        }
      },
      child: RefreshIndicator(
        color: AppTheme.primaryDark,
        onRefresh: () => _fetchGroups(0, forceRefresh: true),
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
                        child: AppCard(
                          padding: EdgeInsets.all(r.isDesktop ? 14 : 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final wide = r.isDesktop && constraints.maxWidth >= 600;
                                  return Wrap(
                                    spacing: 12,
                                    runSpacing: 10,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      SizedBox(
                                        width: wide ? 320 : constraints.maxWidth,
                                        child: AppSearchBar(
                                          controller: _searchCtrl,
                                          hintText: 'Search head name, member, house no, EPIC...',
                                          hasText: _searchQuery.isNotEmpty,
                                          onChanged: (v) {
                                            setState(() {
                                              _searchQuery = v;
                                              _focusedGroup = null;
                                            });
                                            _debounce?.cancel();
                                            _debounce = Timer(const Duration(milliseconds: 500), () {
                                              if (mounted) _fetchGroups(0);
                                            });
                                          },
                                          onSubmitted: (v) {
                                            _debounce?.cancel();
                                            setState(() {
                                              _searchQuery = v;
                                              _focusedGroup = null;
                                            });
                                            if (mounted) _fetchGroups(0);
                                          },
                                          onClear: () {
                                            _debounce?.cancel();
                                            _searchCtrl.clear();
                                            setState(() {
                                              _searchQuery = '';
                                              _focusedGroup = null;
                                            });
                                            _fetchGroups(0);
                                          },
                                        ),
                                      ),
                                      SizedBox(
                                        width: wide ? 230 : constraints.maxWidth,
                                        child: AppDropdown<String>(
                                          value: _selectedPart == 'all' ||
                                                  _partNumbers.contains(_selectedPart)
                                              ? _selectedPart
                                              : 'all',
                                          prefixIcon: const Icon(Icons.ballot_outlined),
                                          items: [
                                            DropdownMenuItem(
                                              value: 'all',
                                              child: Text(
                                                l10n.group_allPartBooths(
                                                  L10nFormat.number(context, _partNumbers.length),
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            ..._partNumbers.map(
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
                                          onChanged: (val) {
                                            if (val == null) return;
                                            setState(() {
                                              _selectedPart = val;
                                              _focusedGroup = null;
                                            });
                                            _fetchGroups(0);
                                          },
                                        ),
                                      ),
                                      if (_isLoading)
                                        const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppTheme.primaryDark,
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                              if (_isLoading) ...[
                                const SizedBox(height: 10),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: const LinearProgressIndicator(
                                    minHeight: 3,
                                    color: AppTheme.primaryDark,
                                    backgroundColor: AppTheme.brand100,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 12)),
                      if (_focusedGroup != null)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: OutlinedButton.icon(
                                onPressed: () => setState(() => _focusedGroup = null),
                                icon: const Icon(Icons.arrow_back_rounded, size: 17),
                                label: Text(l10n.common_back),
                              ),
                            ),
                          ),
                        ),
                      if (_isLoading && _groups.isEmpty)
                        const SliverToBoxAdapter(
                          child: AppListShimmer(itemCount: 5, cardHeight: 130),
                        )
                      else if (_error != null && _groups.isEmpty)
                        SliverToBoxAdapter(
                          child: AppErrorState(
                            message: _error!,
                            retryLabel: l10n.common_retry,
                            onRetry: () => _fetchGroups(0, forceRefresh: true),
                          ),
                        )
                      else if (_groups.isEmpty)
                        const SliverToBoxAdapter(
                          child: AppEmptyState(
                            icon: Icons.family_restroom_rounded,
                            title: 'No Family Groups Found',
                            subtitle: 'Try another booth number or search filter.',
                          ),
                        )
                      else
                        SliverList.separated(
                          itemCount: visibleGroups.length +
                              (_focusedGroup == null && _isLoadingMore ? 1 : 0),
                          separatorBuilder: (_, _) => const SizedBox(height: 12),
                          itemBuilder: (context, idx) {
                            if (idx >= visibleGroups.length) {
                              return const Padding(
                                padding: EdgeInsets.all(16),
                                child: Center(child: CircularProgressIndicator()),
                              );
                            }
                            final g = visibleGroups[idx];
                            final gKey = (g['group_key'] ?? idx.toString()).toString();
                            final members = List<Map<String, dynamic>>.from(
                              g['members'] as List? ?? const [],
                            );
                            final total = (g['total_members'] as num?)?.toInt() ?? members.length;
                            final voted = (g['voted_members'] as num?)?.toInt() ?? 0;
                            final unvotedIds = members
                                .where((m) => m['has_voted'] != true)
                                .map((m) => m['id'].toString())
                                .toList();

                            return AppCard(
                              padding: EdgeInsets.zero,
                              child: ExpansionTile(
                                key: ValueKey('${_focusedGroup != null ? 'focused' : 'list'}_$gKey'),
                                initiallyExpanded: _focusedGroup != null,
                                onExpansionChanged: (expanded) {
                                  if (_focusedGroup == null && expanded) {
                                    setState(() => _focusedGroup = g);
                                  }
                                },
                                tilePadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                                leading: CircleAvatar(
                                  backgroundColor: voted == total
                                      ? AppTheme.successColor.withValues(alpha: 0.14)
                                      : AppTheme.brand50,
                                  foregroundColor: voted == total
                                      ? AppTheme.successColor
                                      : AppTheme.primaryDark,
                                  child: const Icon(Icons.family_restroom_rounded, size: 20),
                                ),
                              title: Text(
                                () {
                                  final headMember = members.cast<Map<String, dynamic>?>().firstWhere(
                                        (m) => m != null && m['role_key'] == 'head',
                                        orElse: () => members.isNotEmpty ? members.first : null,
                                      );
                                  final headName = headMember != null
                                      ? L10nFormat.voterName(context, headMember)
                                      : '';
                                  final boothStr = L10nFormat.digits(
                                    context,
                                    (g['part_no'] ?? '-').toString(),
                                  );
                                  final houseStr = L10nFormat.digits(
                                    context,
                                    (g['house_number'] ?? '-').toString(),
                                  );
                                  if (headName.isNotEmpty) {
                                    return headName;
                                  }
                                  return 'Booth $boothStr  •  House $houseStr';
                                }(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14.5,
                                  color: AppTheme.inkPrimary,
                                ),
                              ),
                              subtitle: Text(
                                () {
                                  final boothStr = L10nFormat.digits(
                                    context,
                                    (g['part_no'] ?? '-').toString(),
                                  );
                                  final houseStr = L10nFormat.digits(
                                    context,
                                    (g['house_number'] ?? '-').toString(),
                                  );
                                  final locAddr = L10nFormat.voterAddress(context, g);
                                  final rawAddr = (g['address']?.toString() ?? '').trim();
                                  final addr = locAddr.isNotEmpty
                                      ? locAddr
                                      : L10nFormat.digits(context, rawAddr);
                                  return 'Booth $boothStr • House $houseStr${addr.isNotEmpty ? ' • $addr' : ''}';
                                }(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: AppTheme.inkMuted,
                                ),
                              ),
                              trailing: AppStatusPill(
                                label: '$voted / $total voted',
                                color: voted == total
                                    ? AppTheme.successColor
                                    : AppTheme.primaryDark,
                              ),
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    if (unvotedIds.isNotEmpty)
                                      TextButton.icon(
                                        onPressed: () =>
                                            _toggleMembersVoted(unvotedIds, true),
                                        icon: const Icon(Icons.done_all_rounded, size: 17),
                                        label: Text(
                                          'Mark All Voted (${unvotedIds.length})',
                                        ),
                                      ),
                                    TextButton.icon(
                                      onPressed: () => _shareFamilySlip(g),
                                      icon: const Icon(Icons.share_rounded, size: 17),
                                      label: const Text('Share Slip'),
                                    ),
                                  ],
                                ),
                                const Divider(height: 8),
                                ...members.map((m) {
                                  final vid = m['id'].toString();
                                  final isVoted = m['has_voted'] == true;
                                  final isBusy = _busyIds.contains(vid);
                                  final roleKey = (m['role_key'] ?? '').toString();
                                  final roleLabel = roleKey.isNotEmpty
                                      ? L10nFormat.familyRoleLabel(context, roleKey)
                                      : '';
                                  final treeLevel =
                                      ((m['tree_level'] as num?)?.toInt() ?? 1).clamp(1, 5);
                                  return Padding(
                                    padding: EdgeInsets.only(left: (treeLevel - 1) * 12.0),
                                    child: ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      dense: true,
                                      onTap: () => _openVoter(m),
                                      title: Row(
                                        children: [
                                          if (treeLevel > 1)
                                            const Padding(
                                              padding: EdgeInsets.only(right: 4),
                                              child: Icon(
                                                Icons.subdirectory_arrow_right_rounded,
                                                size: 15,
                                                color: AppTheme.inkMuted,
                                              ),
                                            ),
                                          Expanded(
                                            child: Text(
                                              L10nFormat.voterName(context, m),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.inter(
                                                fontWeight: roleKey == 'head'
                                                    ? FontWeight.w600
                                                    : FontWeight.w500,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                          ),
                                          if (roleLabel.isNotEmpty) ...[
                                            const SizedBox(width: 6),
                                            AppStatusPill(
                                              label: roleLabel,
                                              color: roleKey == 'head'
                                                  ? AppTheme.primaryDark
                                                  : AppTheme.inkMuted,
                                            ),
                                          ],
                                        ],
                                      ),
                                      subtitle: Text(
                                        () {
                                          final rel = L10nFormat.voterRelationOptional(context, m);
                                          final sr = L10nFormat.digits(context, '${m['slnoinpart'] ?? '-'}');
                                          final age = L10nFormat.digits(context, '${m['age'] ?? '-'}');
                                          final ep = m['epic_number'] ?? '-';
                                          return 'Sr #$sr • $ep • Age $age${rel.isNotEmpty ? ' • $rel' : ''}';
                                        }(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          color: AppTheme.inkMuted,
                                        ),
                                      ),
                                      trailing: isBusy
                                          ? const SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : Switch(
                                              value: isVoted,
                                              activeTrackColor: AppTheme.successColor,
                                              onChanged: (next) =>
                                                  _toggleMembersVoted([vid], next),
                                            ),
                                    ),
                                  );
                                }),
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
      ),
    );
  }
}
