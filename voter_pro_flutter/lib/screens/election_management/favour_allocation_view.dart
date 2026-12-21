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

class FavourAllocationView extends ConsumerStatefulWidget {
  const FavourAllocationView({super.key});

  @override
  ConsumerState<FavourAllocationView> createState() => _FavourAllocationViewState();
}

class _FavourAllocationViewState extends ConsumerState<FavourAllocationView> {
  static const _favourOptions = [
    'BJP',
    'Congress',
    'Rashtravadi Congress (SP)',
    'Rashtravadi Congress (AP)',
    'Shiv Sena (UBT)',
    'Shiv Sena (Shinde)',
    'MNS',
    'Vanchit Aghadi',
    'Prahar',
    'Shetkari Kamgar Paksha (Shekap)',
    'Neutral',
    'Other',
  ];

  final _searchCtrl = TextEditingController();
  final _customFavourCtrl = TextEditingController();
  Timer? _debounce;

  bool _assignMode = false;
  List<String> _parts = [];
  String _selectedPart = 'all';
  List<Map<String, dynamic>> _counts = [];
  List<Map<String, dynamic>> _voters = [];
  final Set<String> _selectedIds = {};
  String _selectedFavour = '';
  bool _loading = true;
  bool _saving = false;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _customFavourCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    await Future.wait([_loadParts(), _loadCounts(), _loadVoters()]);
  }

  Future<void> _loadParts() async {
    final epoch = ref.read(tenantEpochProvider);
    try {
      final raw = await ref.read(voterServiceProvider).getDistinctPartNumbers();
      if (!mounted || epoch != ref.read(tenantEpochProvider)) return;
      final list = raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toSet().toList()
        ..sort((a, b) => (int.tryParse(a) != null && int.tryParse(b) != null)
            ? int.parse(a).compareTo(int.parse(b))
            : a.compareTo(b));
      setState(() => _parts = list);
    } catch (_) {}
  }

  Future<void> _loadCounts({bool forceRefresh = false}) async {
    final epoch = ref.read(tenantEpochProvider);
    final gen = ++_gen;
    setState(() => _loading = true);
    try {
      final rows = await ref
          .read(voterServiceProvider)
          .getFavourCounts(partNo: _selectedPart, forceRefresh: forceRefresh);
      if (!mounted || gen != _gen || epoch != ref.read(tenantEpochProvider)) return;
      setState(() {
        _counts = rows;
        _loading = false;
      });
    } catch (_) {
      if (mounted && gen == _gen && epoch == ref.read(tenantEpochProvider)) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _loadVoters() async {
    final epoch = ref.read(tenantEpochProvider);
    try {
      final svc = ref.read(voterServiceProvider);
      final term = _searchCtrl.text.trim();
      final rows = await svc.searchVotersAdvanced(
        filters: AdvancedSearchFilters(
          term: term.isEmpty ? null : term,
          boothNo: _selectedPart == 'all' ? null : _selectedPart,
        ),
        pageSize: term.isEmpty ? 50 : 20,
        page: 0,
      );
      if (!mounted || epoch != ref.read(tenantEpochProvider)) return;
      setState(() => _voters = rows);
    } catch (_) {}
  }

  void _openFavourVoters(String favorStatus) {
    if (favorStatus == 'Unassigned') return;
    final filters = AdvancedSearchFilters(
      boothNo: _selectedPart == 'all' ? null : _selectedPart,
      favour: favorStatus,
    );
    if (DesktopResponsive.isDesktopMode(context)) {
      ref.read(desktopNavProvider.notifier).setScreen(
            'search',
            filters: filters,
            title: '$favorStatus (${L10nFormat.digits(context, _selectedPart)})',
          );
    } else {
      context.push(AppRoutes.search, extra: {
        'filters': filters,
        'title': favorStatus,
      });
    }
  }

  Future<void> _saveFavour() async {
    final val = _selectedFavour == 'Other' && _customFavourCtrl.text.trim().isNotEmpty
        ? _customFavourCtrl.text.trim()
        : _selectedFavour.trim();
    if (val.isEmpty || _selectedIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select a favour/party and at least one voter.'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final count = await ref.read(voterServiceProvider).bulkAllocateVoterField(
            field: 'favor_status',
            value: val,
            voterIds: _selectedIds.toList(),
          );
      if (!mounted) return;
      setState(() {
        _selectedIds.clear();
        _selectedFavour = '';
        _customFavourCtrl.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Updated $count voter(s) to "$val".'),
          backgroundColor: AppTheme.successColor,
        ),
      );
      await Future.wait([_loadCounts(forceRefresh: true), _loadVoters()]);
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
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(tenantEpochProvider, (prev, next) {
      if (prev != null && prev != next && mounted) {
        _selectedIds.clear();
        _parts = [];
        _selectedPart = 'all';
        _init();
      }
    });

    final l10n = AppLocalizations.of(context)!;
    final canEdit = ref.watch(activeTenantProvider)?.canEditSurvey ?? true;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: AppCard(
            padding: const EdgeInsets.all(12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 540;
                return Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: wide ? null : constraints.maxWidth,
                      child: SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(
                            value: false,
                            icon: Icon(Icons.pie_chart_outline_rounded, size: 17),
                            label: Text('Summary', overflow: TextOverflow.ellipsis),
                          ),
                          ButtonSegment(
                            value: true,
                            icon: Icon(Icons.thumbs_up_down_outlined, size: 17),
                            label: Text('Bulk Assign', overflow: TextOverflow.ellipsis),
                          ),
                        ],
                        selected: {_assignMode},
                        onSelectionChanged: (s) => setState(() => _assignMode = s.first),
                      ),
                    ),
                    SizedBox(
                      width: wide ? 220 : constraints.maxWidth,
                      child: AppDropdown<String>(
                        value: _selectedPart == 'all' || _parts.contains(_selectedPart)
                            ? _selectedPart
                            : 'all',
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
                          _loadCounts();
                          _loadVoters();
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 12)),
        if (!_assignMode)
          if (_loading)
            const SliverToBoxAdapter(
              child: AppListShimmer(itemCount: 5, cardHeight: 74),
            )
          else if (_counts.isEmpty)
            const SliverToBoxAdapter(
              child: AppEmptyState(
                icon: Icons.thumbs_up_down_outlined,
                title: 'No Favour Data',
                subtitle: 'Use Bulk Assign to tag voter leanings.',
              ),
            )
          else
            SliverList.separated(
              itemCount: _counts.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, idx) {
                final item = _counts[idx];
                final name = item['favor_status']?.toString() ?? 'Unassigned';
                final count = (item['voter_count'] as num?)?.toInt() ?? 0;
                return AppCard(
                  onTap: name == 'Unassigned' ? null : () => _openFavourVoters(name),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.inkPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      AppStatusPill(
                        label: L10nFormat.number(context, count),
                        color: name == 'voted'
                            ? AppTheme.successColor
                            : AppTheme.primaryDark,
                      ),
                    ],
                  ),
                );
              },
            )
        else ...[
          if (canEdit)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppDropdownField<String>(
                        initialValue: _favourOptions.contains(_selectedFavour)
                            ? _selectedFavour
                            : null,
                        labelText: 'Select Party / Favour Status',
                        prefixIcon: const Icon(Icons.flag_outlined),
                        items: _favourOptions
                            .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedFavour = v ?? ''),
                      ),
                      if (_selectedFavour == 'Other') ...[
                        const SizedBox(height: 10),
                        TextField(
                          controller: _customFavourCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Custom Favour Status',
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final wide = constraints.maxWidth >= 460;
                          return Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              SizedBox(
                                width: wide ? 280 : constraints.maxWidth,
                                child: AppSearchBar(
                                  controller: _searchCtrl,
                                  hintText: l10n.search_placeholder,
                                  hasText: _searchCtrl.text.isNotEmpty,
                                  onChanged: (_) {
                                    setState(() {});
                                    _debounce?.cancel();
                                    _debounce = Timer(
                                      const Duration(milliseconds: 500),
                                      _loadVoters,
                                    );
                                  },
                                  onSubmitted: (_) {
                                    _debounce?.cancel();
                                    _loadVoters();
                                  },
                                  onClear: () {
                                    _debounce?.cancel();
                                    _searchCtrl.clear();
                                    setState(() {});
                                    _loadVoters();
                                  },
                                ),
                              ),
                              ElevatedButton.icon(
                                onPressed:
                                    _saving || _selectedIds.isEmpty ? null : _saveFavour,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primaryDark,
                                  foregroundColor: Colors.white,
                                ),
                                icon: _saving
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.save_rounded, size: 18),
                                label: Text('Assign (${_selectedIds.length})'),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          SliverList.separated(
            itemCount: _voters.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, idx) {
              final v = _voters[idx];
              final vid = v['id'].toString();
              final checked = _selectedIds.contains(vid);
              return AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                onTap: () => setState(() {
                  if (checked) {
                    _selectedIds.remove(vid);
                  } else {
                    _selectedIds.add(vid);
                  }
                }),
                child: Row(
                  children: [
                    Checkbox(
                      value: checked,
                      activeColor: AppTheme.primaryDark,
                      onChanged: (val) => setState(() {
                        if (val == true) {
                          _selectedIds.add(vid);
                        } else {
                          _selectedIds.remove(vid);
                        }
                      }),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            L10nFormat.voterName(context, v),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            'Part ${v['part_no'] ?? '-'} • Favour: ${v['favor_status'] ?? 'None'}',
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
                  ],
                ),
              );
            },
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
      ],
    );
  }
}
