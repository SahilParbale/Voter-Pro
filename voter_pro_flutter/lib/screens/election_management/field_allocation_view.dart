import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

enum AllocationFieldMode { education, profession }

/// Shared multi-tenant batch allocation screen for voters missing Education or Profession.
class FieldAllocationView extends ConsumerStatefulWidget {
  final AllocationFieldMode mode;

  const FieldAllocationView({super.key, required this.mode});

  @override
  ConsumerState<FieldAllocationView> createState() => _FieldAllocationViewState();
}

class _FieldAllocationViewState extends ConsumerState<FieldAllocationView> {
  static const _educationOptions = [
    'Illiterate',
    'Primary (1-5)',
    'Middle (6-8)',
    'Secondary (9-10)',
    'Higher Secondary (11-12)',
    'Diploma',
    'Graduate',
    'Post Graduate',
    'Professional Degree',
    'Doctorate',
    'Other',
  ];

  static const _professionOptions = [
    'Farmer',
    'Teacher',
    'Engineer',
    'Doctor',
    'Lawyer',
    'Business Owner',
    'Government Employee',
    'Private Employee',
    'Student',
    'Housewife',
    'Retired',
    'Unemployed',
    'Laborer',
    'Driver',
    'Shopkeeper',
    'Clerk',
    'Nurse',
    'Accountant',
    'Salesperson',
    'Other',
  ];

  final _searchCtrl = TextEditingController();
  final _customValCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  Timer? _debounce;
  List<String> _parts = [];
  String _selectedPart = 'all';
  String _selectedValue = '';
  List<Map<String, dynamic>> _voters = [];
  final Set<String> _selectedIds = {};
  bool _loading = true;
  bool _loadingMore = false;
  bool _saving = false;
  bool _hasMore = true;
  int _page = 0;
  int _gen = 0;
  String? _cursorName;
  String? _cursorId;
  String? _lastPrefetchSig;

  String get _fieldKey =>
      widget.mode == AllocationFieldMode.education ? 'education' : 'profession';

  List<String> get _options =>
      widget.mode == AllocationFieldMode.education ? _educationOptions : _professionOptions;

  String get _labelTitle =>
      widget.mode == AllocationFieldMode.education ? 'Education Level' : 'Profession';

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    _init();
  }

  @override
  void didUpdateWidget(covariant FieldAllocationView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode != widget.mode) {
      _selectedIds.clear();
      _selectedValue = '';
      _customValCtrl.clear();
      _fetch(0);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    _customValCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    await Future.wait([_loadParts(), _fetch(0)]);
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

  void _onScroll() {
    if (!_scrollCtrl.hasClients || _loading || _loadingMore || !_hasMore) return;
    final pos = _scrollCtrl.position;
    if (pos.maxScrollExtent > 0 && pos.pixels >= pos.maxScrollExtent * 0.75) {
      final sig = '$_fieldKey:$_selectedPart:${_searchCtrl.text}:${_page + 1}:$_cursorName:$_cursorId';
      if (_lastPrefetchSig != sig) {
        _lastPrefetchSig = sig;
        ref.read(voterServiceProvider).prefetchMissingFieldNextPage(
              field: _fieldKey,
              partNo: _selectedPart,
              searchTerm: _searchCtrl.text,
              cursorName: _cursorName,
              cursorId: _cursorId,
              nextPage: _page + 1,
              pageSize: _searchCtrl.text.trim().isNotEmpty ? 20 : 50,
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
        _loading = true;
        _cursorName = null;
        _cursorId = null;
        _lastPrefetchSig = null;
      } else {
        _loadingMore = true;
      }
    });

    final effectivePageSize = _searchCtrl.text.trim().isNotEmpty ? 20 : 50;
    try {
      final res = await ref.read(voterServiceProvider).getVotersMissingFieldPage(
            field: _fieldKey,
            partNo: _selectedPart,
            searchTerm: _searchCtrl.text,
            cursorName: isFirst ? null : _cursorName,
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
        _cursorName = res.nextCursorText;
        _cursorId = res.nextCursorId?.toString();
        _hasMore = res.hasMore(effectivePageSize);
        _loading = false;
        _loadingMore = false;
      });
    } catch (_) {
      if (mounted && gen == _gen && epoch == ref.read(tenantEpochProvider)) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  Future<void> _saveAllocation() async {
    final val = _selectedValue == 'Other' && _customValCtrl.text.trim().isNotEmpty
        ? _customValCtrl.text.trim()
        : _selectedValue.trim();
    if (val.isEmpty || _selectedIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Select a $_labelTitle and at least one voter.'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final count = await ref.read(voterServiceProvider).bulkAllocateVoterField(
            field: _fieldKey,
            value: val,
            voterIds: _selectedIds.toList(),
          );
      if (!mounted) return;
      final savedIds = Set<String>.from(_selectedIds);
      setState(() {
        _voters.removeWhere((v) => savedIds.contains(v['id'].toString()));
        _selectedIds.clear();
        _selectedValue = '';
        _customValCtrl.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Updated $count voter(s) with "$val".'),
          backgroundColor: AppTheme.successColor,
        ),
      );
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
        _gen++;
        _selectedIds.clear();
        _parts = [];
        _selectedPart = 'all';
        _init();
      }
    });

    final l10n = AppLocalizations.of(context)!;
    final canEdit = ref.watch(activeTenantProvider)?.canEditSurvey ?? true;

    return CustomScrollView(
      controller: _scrollCtrl,
      slivers: [
        if (canEdit)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppDropdownField<String>(
                      initialValue:
                          _options.contains(_selectedValue) ? _selectedValue : null,
                      labelText: 'Assign $_labelTitle',
                      prefixIcon: Icon(
                        widget.mode == AllocationFieldMode.education
                            ? Icons.school_rounded
                            : Icons.work_rounded,
                      ),
                      items: _options
                          .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                          .toList(),
                      onChanged: (v) => setState(() => _selectedValue = v ?? ''),
                    ),
                    if (_selectedValue == 'Other') ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: _customValCtrl,
                        decoration: InputDecoration(
                          labelText: 'Custom $_labelTitle',
                          hintText: 'Enter value...',
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _voters.isEmpty
                              ? null
                              : () {
                                  setState(() {
                                    if (_selectedIds.length == _voters.length) {
                                      _selectedIds.clear();
                                    } else {
                                      _selectedIds
                                        ..clear()
                                        ..addAll(
                                          _voters.map((v) => v['id'].toString()),
                                        );
                                    }
                                  });
                                },
                          icon: const Icon(Icons.select_all_rounded, size: 18),
                          label: Text(
                            _selectedIds.length == _voters.length && _voters.isNotEmpty
                                ? 'Clear (${_selectedIds.length})'
                                : 'Select Loaded (${_voters.length})',
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed:
                              _saving || _selectedIds.isEmpty ? null : _saveAllocation,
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
                          label: Text('Save for Selected (${_selectedIds.length})'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: AppCard(
            padding: const EdgeInsets.all(12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 560;
                return Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    SizedBox(
                      width: wide ? 300 : constraints.maxWidth,
                      child: AppSearchBar(
                        controller: _searchCtrl,
                        hintText: 'Search voters missing $_labelTitle...',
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
                          _fetch(0);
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
        if (_loading)
          const SliverToBoxAdapter(
            child: AppListShimmer(itemCount: 5, cardHeight: 82),
          )
        else if (_voters.isEmpty)
          SliverToBoxAdapter(
            child: AppEmptyState(
              icon: Icons.verified_rounded,
              title: 'All Matching Voters Assigned',
              subtitle: 'No voters with missing $_labelTitle in this filter.',
            ),
          )
        else
          SliverList.separated(
            itemCount: _voters.length + (_loadingMore ? 1 : 0),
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
              final checked = _selectedIds.contains(vid);
              return AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                onTap: canEdit
                    ? () => setState(() {
                          if (checked) {
                            _selectedIds.remove(vid);
                          } else {
                            _selectedIds.add(vid);
                          }
                        })
                    : null,
                child: Row(
                  children: [
                    if (canEdit)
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
                            'Part ${v['part_no'] ?? '-'} • Sr #${v['slnoinpart'] ?? '-'} • ${v['epic_number'] ?? '-'}',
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
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
      ],
    );
  }
}
