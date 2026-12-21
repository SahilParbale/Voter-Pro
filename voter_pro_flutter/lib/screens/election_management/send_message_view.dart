import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class SendMessageView extends ConsumerStatefulWidget {
  const SendMessageView({super.key});

  @override
  ConsumerState<SendMessageView> createState() => _SendMessageViewState();
}

class _SendMessageViewState extends ConsumerState<SendMessageView> {
  static const int _pageSize = 50;
  static const int _searchPageSize = 20;

  int get _effectivePageSize =>
      _searchCtrl.text.trim().isNotEmpty ? _searchPageSize : _pageSize;
  final _msgCtrl = TextEditingController(
    text: 'Namaskar {name}, Booth {booth}, Sr #{srno} ({epic}). Please cast your valuable vote.',
  );
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  Timer? _debounce;

  List<String> _parts = [];
  String _selectedPart = 'all';
  bool _onlyWithMobile = true;
  List<Map<String, dynamic>> _voters = [];
  final Set<String> _selectedIds = {};
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  int _page = 0;
  int? _cursorSlno;
  String? _cursorId;
  String? _lastPrefetchSig;
  int _gen = 0;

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
    _msgCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    await Future.wait([_loadParts(), _fetchVoters(0)]);
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients || _loading || _loadingMore || !_hasMore) return;
    final pos = _scrollCtrl.position;
    if (pos.maxScrollExtent > 0 && pos.pixels >= pos.maxScrollExtent * 0.75) {
      final sig = '$_onlyWithMobile:$_selectedPart:${_searchCtrl.text}:${_page + 1}:$_cursorSlno:$_cursorId';
      if (_lastPrefetchSig != sig) {
        _lastPrefetchSig = sig;
        ref.read(voterServiceProvider).prefetchMobileVotersNextPage(
              partNo: _selectedPart,
              searchTerm: _searchCtrl.text,
              onlyWithMobile: _onlyWithMobile,
              cursorSlno: _cursorSlno,
              cursorId: _cursorId,
              nextPage: _page + 1,
              pageSize: _effectivePageSize,
            );
      }
    }
    if (pos.pixels >= pos.maxScrollExtent - 200) {
      _fetchVoters(_page + 1);
    }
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

  Future<void> _fetchVoters([int page = 0]) async {
    final isFirst = page == 0;
    final epoch = ref.read(tenantEpochProvider);
    final gen = isFirst ? ++_gen : _gen;
    setState(() {
      if (isFirst) {
        _loading = true;
        _cursorSlno = null;
        _cursorId = null;
        _lastPrefetchSig = null;
      } else {
        _loadingMore = true;
      }
    });
    final effectivePageSize = _effectivePageSize;
    try {
      final res = await ref.read(voterServiceProvider).getMobileVotersPage(
            partNo: _selectedPart,
            searchTerm: _searchCtrl.text,
            onlyWithMobile: _onlyWithMobile,
            cursorSlno: isFirst ? null : _cursorSlno,
            cursorId: isFirst ? null : _cursorId,
            page: page,
            pageSize: effectivePageSize,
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

  String _renderForVoter(Map<String, dynamic> v) {
    final name = L10nFormat.voterName(context, v);
    final booth = v['part_no']?.toString() ?? '-';
    final srno = v['slnoinpart']?.toString() ?? '-';
    final epic = v['epic_number']?.toString() ?? '-';
    return _msgCtrl.text
        .replaceAll('{name}', name)
        .replaceAll('{booth}', booth)
        .replaceAll('{srno}', srno)
        .replaceAll('{epic}', epic);
  }

  void _shareSelected({bool copyOnly = false}) {
    final template = _msgCtrl.text.trim();
    if (template.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a message before sharing.'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    final targets = _voters
        .where((v) => _selectedIds.contains(v['id'].toString()))
        .toList();
    if (targets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select at least one voter recipient.'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    final payload = targets.length == 1
        ? _renderForVoter(targets.first)
        : targets.map((v) {
            final mob = v['mobile_number']?.toString().trim() ?? '';
            return '${mob.isNotEmpty ? "[$mob] " : ""}${_renderForVoter(v)}';
          }).join('\n\n');

    if (copyOnly) {
      Clipboard.setData(ClipboardData(text: payload));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Copied personalized message(s) for ${targets.length} voter(s).'),
          backgroundColor: AppTheme.successColor,
        ),
      );
      return;
    }

    Share.share(payload);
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

    return CustomScrollView(
      controller: _scrollCtrl,
      slivers: [
        SliverToBoxAdapter(
          child: AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Campaign Message Composer',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Available placeholders: {name}, {booth}, {srno}, {epic}',
                  style: GoogleFonts.inter(fontSize: 12, color: AppTheme.inkMuted),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _msgCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Message Content',
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _selectedIds.isEmpty ? null : () => _shareSelected(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.successColor,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.share_rounded, size: 18),
                      label: Text('Share to ${_selectedIds.length} Selected'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _selectedIds.isEmpty
                          ? null
                          : () => _shareSelected(copyOnly: true),
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Copy Text'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 12)),
        SliverToBoxAdapter(
          child: AppCard(
            padding: const EdgeInsets.all(12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 560;
                return Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: wide ? 260 : constraints.maxWidth,
                      child: AppSearchBar(
                        controller: _searchCtrl,
                        hintText: l10n.search_placeholder,
                        hasText: _searchCtrl.text.isNotEmpty,
                        onChanged: (_) {
                          setState(() {});
                          _debounce?.cancel();
                          _debounce = Timer(const Duration(milliseconds: 500), _fetchVoters);
                        },
                        onSubmitted: (_) {
                          _debounce?.cancel();
                          _fetchVoters();
                        },
                        onClear: () {
                          _debounce?.cancel();
                          _searchCtrl.clear();
                          setState(() {});
                          _fetchVoters();
                        },
                      ),
                    ),
                    SizedBox(
                      width: wide ? 210 : constraints.maxWidth,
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
                          _fetchVoters();
                        },
                      ),
                    ),
                    FilterChip(
                      label: const Text('Only With Mobile'),
                      selected: _onlyWithMobile,
                      onSelected: (v) {
                        setState(() => _onlyWithMobile = v);
                        _fetchVoters();
                      },
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 10)),
        if (_loading)
          const SliverToBoxAdapter(
            child: AppListShimmer(itemCount: 4, cardHeight: 76),
          )
        else if (_voters.isEmpty)
          const SliverToBoxAdapter(
            child: AppEmptyState(
              icon: Icons.mark_chat_unread_outlined,
              title: 'No Matching Voters',
              subtitle: 'Adjust filters or uncheck "Only With Mobile".',
            ),
          )
        else
          SliverList.separated(
            itemCount: _voters.length + (_loadingMore ? 1 : 0),
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, idx) {
              if (idx >= _voters.length) {
                return const Padding(
                  padding: EdgeInsets.all(14),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final v = _voters[idx];
              final vid = v['id'].toString();
              final checked = _selectedIds.contains(vid);
              final mob = v['mobile_number']?.toString().trim() ?? '';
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
                            'Part ${v['part_no'] ?? '-'} • ${mob.isEmpty ? "No mobile" : mob}',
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
