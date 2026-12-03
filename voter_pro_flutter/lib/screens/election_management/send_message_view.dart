import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class SendMessageView extends ConsumerStatefulWidget {
  const SendMessageView({super.key});

  @override
  ConsumerState<SendMessageView> createState() => _SendMessageViewState();
}

class _SendMessageViewState extends ConsumerState<SendMessageView> {
  final _msgCtrl = TextEditingController(
    text: 'Namaskar {name}, Booth {booth}, Sr #{srno} ({epic}). Please cast your valuable vote.',
  );
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  List<String> _parts = [];
  String _selectedPart = 'all';
  bool _onlyWithMobile = true;
  List<Map<String, dynamic>> _voters = [];
  final Set<String> _selectedIds = {};
  bool _loading = true;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _msgCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    await Future.wait([_loadParts(), _fetchVoters()]);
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

  Future<void> _fetchVoters() async {
    final epoch = ref.read(tenantEpochProvider);
    final gen = ++_gen;
    setState(() => _loading = true);
    try {
      final term = _searchCtrl.text.trim();
      final svc = ref.read(voterServiceProvider);
      final rows = (_onlyWithMobile && term.isEmpty && _selectedPart == 'all')
          ? await svc.getSpecialVotersPage(filterType: 'mobile', page: 0, pageSize: 50)
          : await svc.searchVotersAdvanced(
              filters: AdvancedSearchFilters(
                term: term.isEmpty ? null : term,
                boothNo: _selectedPart == 'all' ? null : _selectedPart,
              ),
              page: 0,
              pageSize: 50,
            );

      final filtered = _onlyWithMobile
          ? rows
              .where((v) => (v['mobile_number']?.toString().trim() ?? '').isNotEmpty)
              .toList()
          : rows;

      if (!mounted || gen != _gen || epoch != ref.read(tenantEpochProvider)) return;
      setState(() {
        _voters = filtered;
        _loading = false;
      });
    } catch (_) {
      if (mounted && gen == _gen && epoch == ref.read(tenantEpochProvider)) {
        setState(() => _loading = false);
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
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
        const SizedBox(height: 12),
        AppCard(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 260,
                child: AppSearchBar(
                  controller: _searchCtrl,
                  hintText: l10n.search_placeholder,
                  hasText: _searchCtrl.text.isNotEmpty,
                  onChanged: (_) {
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 350), _fetchVoters);
                  },
                  onClear: () {
                    _searchCtrl.clear();
                    _fetchVoters();
                  },
                ),
              ),
              SizedBox(
                width: 200,
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedPart == 'all' || _parts.contains(_selectedPart)
                        ? _selectedPart
                        : 'all',
                    isExpanded: true,
                    items: [
                      DropdownMenuItem(
                        value: 'all',
                        child: Text(l10n.group_allPartBooths(
                          L10nFormat.number(context, _parts.length),
                        )),
                      ),
                      ..._parts.map(
                        (p) => DropdownMenuItem(
                          value: p,
                          child: Text(l10n.group_partBoothItem(p)),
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
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _loading
              ? const AppListShimmer(itemCount: 4, cardHeight: 76)
              : _voters.isEmpty
                  ? const AppEmptyState(
                      icon: Icons.mark_chat_unread_outlined,
                      title: 'No Matching Voters',
                      subtitle: 'Adjust filters or uncheck "Only With Mobile".',
                    )
                  : ListView.separated(
                      itemCount: _voters.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, idx) {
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
                                      style: GoogleFonts.inter(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      'Part ${v['part_no'] ?? '-'} • ${mob.isEmpty ? "No mobile" : mob}',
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
        ),
      ],
    );
  }
}
