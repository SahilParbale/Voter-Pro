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
import 'package:voter_pro_flutter/services/printer_service.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
import 'package:voter_pro_flutter/widgets/printer_dialog.dart';

enum FamilyBrowserMode {
  familyWise,
  familySlip,
  familyMemberSlip,
}

/// Shared keyset-paginated household browser powering [FamilyWiseScreen],
/// [FamilySlipScreen], and [FamilyMemberSlipScreen] with 75% scroll prefetching,
/// tenant epoch guards, and integrated thermal/PDF slip printing & WhatsApp sharing.
class FamilyGroupsBrowser extends ConsumerStatefulWidget {
  final FamilyBrowserMode mode;

  const FamilyGroupsBrowser({super.key, required this.mode});

  @override
  ConsumerState<FamilyGroupsBrowser> createState() =>
      _FamilyGroupsBrowserState();
}

class _FamilyGroupsBrowserState extends ConsumerState<FamilyGroupsBrowser> {
  static const int _pageSize = 30;
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  Timer? _debounce;
  List<String> _partNumbers = [];
  String _selectedPart = 'all';
  String _searchQuery = '';
  List<Map<String, dynamic>> _groups = [];
  Map<String, dynamic>? _focusedGroup;
  Map<String, Map<String, dynamic>> _boothLookup = {};
  final Map<String, Map<String, dynamic>> _selectedMembers = {};
  final Set<String> _expandedKeys = {};

  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  final bool _printing = false;
  int _generation = 0;
  int? _cursorTotal;
  String? _cursorPart;
  String? _cursorHouse;
  String? _lastPrefetchSig;
  String? _error;

  bool get _supportsSelection => widget.mode != FamilyBrowserMode.familyWise;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    _init();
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

  Future<void> _ensureBoothLookupFor(List<Map<String, dynamic>> targets) async {
    final missingParts = targets
        .where(
          (v) =>
              (v['booth_address'] ?? v['booth_address_l1'] ?? '')
                  .toString()
                  .trim()
                  .isEmpty,
        )
        .map((v) => (v['part_no'] ?? '').toString().trim())
        .where((p) => p.isNotEmpty && !_boothLookup.containsKey(p))
        .toSet();
    if (missingParts.isEmpty) return;
    final epoch = ref.read(tenantEpochProvider);
    try {
      final map = await ref
          .read(voterServiceProvider)
          .getBoothAddressesForParts(missingParts);
      if (!mounted || epoch != ref.read(tenantEpochProvider)) return;
      setState(() => _boothLookup = {..._boothLookup, ...map});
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
          if (widget.mode == FamilyBrowserMode.familyMemberSlip &&
              _expandedKeys.isEmpty) {
            for (var i = 0; i < res.items.length && i < 2; i++) {
              final k = (res.items[i]['group_key'] ?? i.toString()).toString();
              _expandedKeys.add(k);
            }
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

  void _toggleMember(Map<String, dynamic> member) {
    final id = member['id']?.toString() ?? '';
    if (id.isEmpty) return;
    setState(() {
      if (_selectedMembers.containsKey(id)) {
        _selectedMembers.remove(id);
      } else {
        _selectedMembers[id] = member;
      }
    });
  }

  void _toggleGroupAll(List<Map<String, dynamic>> members) {
    final allSelected =
        members.isNotEmpty && members.every((m) => _selectedMembers.containsKey(m['id']?.toString()));
    setState(() {
      for (final m in members) {
        final id = m['id']?.toString() ?? '';
        if (id.isEmpty) continue;
        if (allSelected) {
          _selectedMembers.remove(id);
        } else {
          _selectedMembers[id] = m;
        }
      }
    });
  }

  Future<void> _printVoters(List<Map<String, dynamic>> targets) async {
    if (targets.isEmpty) return;
    await _ensureBoothLookupFor(targets);
    if (!mounted) return;
    await showSlipPrintPreview(
      context,
      ref,
      voters: targets,
      boothLookup: _boothLookup,
      title: 'Family_Voter_Slips',
    );
  }

  Future<void> _shareVoters(List<Map<String, dynamic>> targets) async {
    if (targets.isEmpty) return;
    await _ensureBoothLookupFor(targets);
    await ref.read(printerServiceProvider).shareSlipsWhatsApp(
          targets,
          boothLookup: _boothLookup,
        );
  }

  void _openFamilyInSearch(Map<String, dynamic> group) {
    final members = (group['members'] as List? ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final house = (group['house_number'] ?? '').toString();
    final headMember = members.cast<Map<String, dynamic>?>().firstWhere(
          (m) => m != null && m['role_key'] == 'head',
          orElse: () => members.isNotEmpty ? members.first : null,
        );
    final headName =
        headMember != null ? L10nFormat.voterName(context, headMember) : '';
    final title = headName.isNotEmpty ? headName : 'Family - House $house';
    if (DesktopResponsive.isDesktopMode(context)) {
      ref.read(desktopNavProvider.notifier).setScreen(
            'search',
            voters: members,
            title: title,
          );
    } else {
      context.push(
        AppRoutes.search,
        extra: <String, dynamic>{
          'searchType': 'family-voters',
          'voters': members,
          'title': title,
        },
      );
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
          _boothLookup = {};
          _selectedMembers.clear();
          _expandedKeys.clear();
        });
        _init();
      }
    });

    final l10n = AppLocalizations.of(context)!;
    final isDesktop = DesktopResponsive.isDesktopMode(context);
    final visibleGroups = _focusedGroup != null ? [_focusedGroup!] : _groups;

    return PopScope(
      canPop: _focusedGroup == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _focusedGroup != null) {
          setState(() => _focusedGroup = null);
        }
      },
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: CustomScrollView(
            controller: _scrollCtrl,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppTheme.pagePadding,
                  14,
                  AppTheme.pagePadding,
                  24,
                ),
                sliver: SliverMainAxisGroup(
                  slivers: [
                    SliverToBoxAdapter(
                      child: AppCard(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final wide = isDesktop && constraints.maxWidth >= 600;
                                return Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: wide ? 320 : constraints.maxWidth,
                                      child: AppSearchBar(
                                        controller: _searchCtrl,
                                        hintText: 'Search head name, member, house no, EPIC...',
                                        hasText: _searchQuery.isNotEmpty,
                                        onChanged: (q) {
                                          _debounce?.cancel();
                                          _debounce = Timer(const Duration(milliseconds: 500), () {
                                            if (!mounted) return;
                                            setState(() {
                                              _searchQuery = q.trim();
                                              _focusedGroup = null;
                                            });
                                            _fetchGroups(0);
                                          });
                                        },
                                        onSubmitted: (q) {
                                          _debounce?.cancel();
                                          if (!mounted) return;
                                          setState(() {
                                            _searchQuery = q.trim();
                                            _focusedGroup = null;
                                          });
                                          _fetchGroups(0);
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
                                    if (_supportsSelection) const PrinterStatusButton(),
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
                            if (_supportsSelection) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  AppStatusPill(
                                    label: '${_selectedMembers.length} Selected',
                                    color: AppTheme.primaryDark,
                                    icon: Icons.check_circle_outline_rounded,
                                  ),
                                  ElevatedButton.icon(
                                    onPressed: (_selectedMembers.isEmpty || _printing)
                                        ? null
                                        : () => _printVoters(_selectedMembers.values.toList()),
                                    icon: _printing
                                        ? const SizedBox(
                                            width: 14,
                                            height: 14,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(Icons.print_rounded, size: 17),
                                    label: Text('Print Slip (${_selectedMembers.length})'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: _selectedMembers.isEmpty
                                        ? null
                                        : () => _shareVoters(_selectedMembers.values.toList()),
                                    icon: const Icon(Icons.chat_rounded, size: 17),
                                    label: const Text('Share WhatsApp'),
                                  ),
                                  if (_selectedMembers.isNotEmpty)
                                    TextButton(
                                      onPressed: () => setState(_selectedMembers.clear),
                                      child: const Text('Clear'),
                                    ),
                                ],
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
                        child: AppListShimmer(itemCount: 6, cardHeight: 110),
                      )
                    else if (_error != null && _groups.isEmpty)
                      SliverToBoxAdapter(
                        child: AppErrorState(
                          message: _error!,
                          onRetry: () => _fetchGroups(0, forceRefresh: true),
                        ),
                      )
                    else if (_groups.isEmpty)
                      const SliverToBoxAdapter(
                        child: AppEmptyState(
                          icon: Icons.family_restroom_rounded,
                          title: 'No families found',
                          subtitle: 'Try another search query or booth filter.',
                        ),
                      )
                    else
                      SliverList.separated(
                        itemCount: visibleGroups.length +
                            (_focusedGroup == null && _hasMore ? 1 : 0),
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (ctx, idx) {
                          if (idx == visibleGroups.length) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }
                          final g = visibleGroups[idx];
                          final gKey = (g['group_key'] ?? idx.toString()).toString();
                          final houseNo = (g['house_number'] ?? '-').toString();
                          final partNo = (g['part_no'] ?? '-').toString();
                          final locAddress = L10nFormat.voterAddress(context, g);
                          final address = locAddress.isNotEmpty
                              ? locAddress
                              : L10nFormat.digits(
                                  context,
                                  (g['address'] ?? '').toString(),
                                );
                          final members = (g['members'] as List? ?? const [])
                              .map((e) => Map<String, dynamic>.from(e as Map))
                              .toList();
                          final isExpanded =
                              _focusedGroup != null || _expandedKeys.contains(gKey);
                          final selectedCount = members
                              .where((m) =>
                                  _selectedMembers.containsKey(m['id']?.toString()))
                              .length;
                          final allGroupSelected =
                              members.isNotEmpty && selectedCount == members.length;

                          final headMember = members.cast<Map<String, dynamic>?>().firstWhere(
                                (m) => m != null && m['role_key'] == 'head',
                                orElse: () => members.isNotEmpty ? members.first : null,
                              );
                          final headName = headMember != null
                              ? L10nFormat.voterName(context, headMember)
                              : 'House ${L10nFormat.digits(context, houseNo)}';
                          final famTitle = headName;

                          return AppCard(
                            borderColor: selectedCount > 0
                                ? AppTheme.primaryColor
                                : AppTheme.brand100,
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () {
                                    setState(() {
                                      if (_focusedGroup == null) {
                                        _focusedGroup = g;
                                        _expandedKeys.add(gKey);
                                      } else {
                                        _focusedGroup = null;
                                      }
                                    });
                                  },
                                  child: Row(
                                    children: [
                                      if (_supportsSelection)
                                        Checkbox(
                                          value: allGroupSelected
                                              ? true
                                              : (selectedCount > 0 ? null : false),
                                          tristate: true,
                                          onChanged: (_) => _toggleGroupAll(members),
                                        ),
                                      Container(
                                        padding: const EdgeInsets.all(9),
                                        decoration: BoxDecoration(
                                          color: AppTheme.brand50,
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Icon(
                                          Icons.family_restroom_rounded,
                                          color: AppTheme.primaryDark,
                                          size: 20,
                                        ),
                                      ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            famTitle,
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
                                            'Booth ${L10nFormat.digits(context, partNo)}'
                                            '${houseNo.isNotEmpty && houseNo != '-' ? ' • House ${L10nFormat.digits(context, houseNo)}' : ''}'
                                            '${address.isNotEmpty ? ' • $address' : ''}',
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
                                    const SizedBox(width: 6),
                                    AppStatusPill(
                                      label: '${members.length} members',
                                      color: AppTheme.primaryDark,
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      isExpanded
                                          ? Icons.keyboard_arrow_up_rounded
                                          : Icons.keyboard_arrow_down_rounded,
                                      color: AppTheme.inkMuted,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  if (widget.mode == FamilyBrowserMode.familyWise)
                                    OutlinedButton.icon(
                                      onPressed: () => _openFamilyInSearch(g),
                                      icon: const Icon(Icons.open_in_new_rounded, size: 15),
                                      label: const Text('View Members'),
                                    ),
                                  OutlinedButton.icon(
                                    onPressed: _printing
                                        ? null
                                        : () => _printVoters(members),
                                    icon: const Icon(Icons.print_outlined, size: 15),
                                    label: const Text('Print Family'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => _shareVoters(members),
                                    icon: const Icon(Icons.share_rounded, size: 15),
                                    label: const Text('Share WhatsApp'),
                                  ),
                                ],
                              ),
                              if (isExpanded) ...[
                                const Divider(height: 16),
                                ...members.map((m) {
                                  final mId = m['id']?.toString() ?? '';
                                  final selected = _selectedMembers.containsKey(mId);
                                  final mName = L10nFormat.voterName(context, m);
                                  final mRel = L10nFormat.voterRelationOptional(context, m);
                                  final mRelTypeRaw = (m['relation_type'] ?? '').toString().trim();
                                  final mRelType = mRelTypeRaw.isNotEmpty
                                      ? L10nFormat.relationType(context, mRelTypeRaw)
                                      : '';
                                  final roleKey = (m['role_key'] ?? '').toString();
                                  final roleLabel = roleKey.isNotEmpty
                                      ? L10nFormat.familyRoleLabel(context, roleKey)
                                      : '';
                                  final treeLevel = ((m['tree_level'] as num?)?.toInt() ?? 1).clamp(1, 5);
                                  final leftIndent = (treeLevel - 1) * 14.0;
                                  final isHead = roleKey == 'head';
                                  final sr = L10nFormat.digits(
                                    context,
                                    (m['slnoinpart'] ?? '-').toString(),
                                  );
                                  final age = L10nFormat.digits(
                                    context,
                                    (m['age'] ?? '-').toString(),
                                  );
                                  final epic = (m['epic_number'] ?? '').toString();
                                  final relDisplay = mRel.isNotEmpty
                                      ? (mRelType.isNotEmpty ? '$mRelType: $mRel' : mRel)
                                      : '';
                                  final subParts = <String>[
                                    'Sr $sr',
                                    'Age $age',
                                    if (epic.isNotEmpty) epic,
                                    if (relDisplay.isNotEmpty) relDisplay,
                                  ];
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () {
                                      if (_supportsSelection) {
                                        _toggleMember(m);
                                      } else if (DesktopResponsive.isDesktopMode(context)) {
                                        ref.read(desktopNavProvider.notifier).setScreen(
                                              'search',
                                              voters: [m],
                                              title: mName,
                                            );
                                      } else {
                                        context.push(AppRoutes.userDetail, extra: m);
                                      }
                                    },
                                    child: Container(
                                      margin: EdgeInsets.only(left: leftIndent, bottom: 6),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? AppTheme.brand50
                                            : (isHead ? AppTheme.brand50.withValues(alpha: 0.55) : AppTheme.surfaceSubtle),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: selected
                                              ? AppTheme.primaryColor
                                              : (isHead ? AppTheme.brand200 : AppTheme.lightBorder),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          if (_supportsSelection)
                                            Checkbox(
                                              value: selected,
                                              onChanged: (_) => _toggleMember(m),
                                            ),
                                          if (treeLevel > 1)
                                            const Padding(
                                              padding: EdgeInsets.only(right: 6),
                                              child: Icon(
                                                Icons.subdirectory_arrow_right_rounded,
                                                size: 16,
                                                color: AppTheme.inkMuted,
                                              ),
                                            ),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        mName,
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: GoogleFonts.inter(
                                                          fontSize: 13.5,
                                                          fontWeight: isHead
                                                              ? FontWeight.w600
                                                              : FontWeight.w500,
                                                        ),
                                                      ),
                                                    ),
                                                    if (roleLabel.isNotEmpty) ...[
                                                      const SizedBox(width: 6),
                                                      AppStatusPill(
                                                        label: roleLabel,
                                                        color: isHead
                                                            ? AppTheme.primaryDark
                                                            : AppTheme.inkMuted,
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  subParts.join(' • '),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: GoogleFonts.inter(
                                                    fontSize: 11.5,
                                                    color: AppTheme.inkMuted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: 'Print single slip',
                                            icon: const Icon(
                                              Icons.print_outlined,
                                              size: 18,
                                              color: AppTheme.primaryDark,
                                            ),
                                            onPressed: _printing
                                                ? null
                                                : () => _printVoters([m]),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }),
                              ],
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
