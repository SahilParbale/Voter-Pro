import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class CasteAllocationView extends ConsumerStatefulWidget {
  const CasteAllocationView({super.key});

  @override
  ConsumerState<CasteAllocationView> createState() => _CasteAllocationViewState();
}

class _CasteAllocationViewState extends ConsumerState<CasteAllocationView> {
  static const List<String> _casteOptions = [
    'Hindu',
    'Muslim',
    'Christian',
    'Jain',
    'Buddhist',
    'Sikh',
    'Brahmin',
    'Maratha',
    'OBC',
    'SC/ST',
    'Mali',
    'Parsi',
    'Kannada',
    'Tamil',
    'Telugu',
    'Gujarati',
    'Marwadi',
    'Bengali',
    'UP/MP',
    'Punjabi',
    'Other',
  ];

  final _lastNameCtrl = TextEditingController();
  final _firstNameCtrl = TextEditingController();
  final _customCasteCtrl = TextEditingController();

  Timer? _lastDebounce;
  Timer? _firstDebounce;
  List<Map<String, dynamic>> _lastNames = [];
  List<Map<String, dynamic>> _firstNames = [];
  final Set<String> _selectedLastNames = {};
  final Set<String> _selectedFirstNames = {};
  String _selectedCaste = '';
  bool _loadingLast = true;
  bool _loadingFirst = true;
  bool _saving = false;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _lastDebounce?.cancel();
    _firstDebounce?.cancel();
    _lastNameCtrl.dispose();
    _firstNameCtrl.dispose();
    _customCasteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    await Future.wait([_loadLastNames(), _loadFirstNames()]);
  }

  Future<void> _loadLastNames() async {
    final epoch = ref.read(tenantEpochProvider);
    final gen = _gen;
    setState(() => _loadingLast = true);
    try {
      final res = await ref.read(voterServiceProvider).getGroupSummariesPage(
            groupType: 'last_name',
            partNo: 'ALL',
            searchQuery: _lastNameCtrl.text.trim(),
            page: 0,
            pageSize: 80,
          );
      if (!mounted || gen != _gen || epoch != ref.read(tenantEpochProvider)) return;
      setState(() {
        _lastNames = res.items;
        _loadingLast = false;
      });
    } catch (_) {
      if (mounted && gen == _gen && epoch == ref.read(tenantEpochProvider)) {
        setState(() => _loadingLast = false);
      }
    }
  }

  Future<void> _loadFirstNames() async {
    final epoch = ref.read(tenantEpochProvider);
    final gen = _gen;
    setState(() => _loadingFirst = true);
    try {
      final rows = await ref.read(voterServiceProvider).getFirstNameCounts(
            search: _firstNameCtrl.text.trim(),
            limit: 80,
          );
      if (!mounted || gen != _gen || epoch != ref.read(tenantEpochProvider)) return;
      setState(() {
        _firstNames = rows;
        _loadingFirst = false;
      });
    } catch (_) {
      if (mounted && gen == _gen && epoch == ref.read(tenantEpochProvider)) {
        setState(() => _loadingFirst = false);
      }
    }
  }

  Future<void> _saveCaste() async {
    final value = _selectedCaste == 'Other' && _customCasteCtrl.text.trim().isNotEmpty
        ? _customCasteCtrl.text.trim()
        : _selectedCaste.trim();

    if (value.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select or enter a caste value.'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }
    if (_selectedLastNames.isEmpty && _selectedFirstNames.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select at least one surname or first name.'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final count = await ref.read(voterServiceProvider).bulkAllocateVoterField(
            field: 'caste',
            value: value,
            lastNames: _selectedLastNames.toList(),
            firstNames: _selectedFirstNames.toList(),
          );
      if (!mounted) return;
      setState(() {
        _selectedLastNames.clear();
        _selectedFirstNames.clear();
        _selectedCaste = '';
        _customCasteCtrl.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Assigned "$value" to $count voter(s).'),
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
        _selectedLastNames.clear();
        _selectedFirstNames.clear();
        _loadAll();
      }
    });

    final totalSelected = _selectedLastNames.length + _selectedFirstNames.length;
    final canEdit = ref.watch(activeTenantProvider)?.canEditSurvey ?? true;

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        if (canEdit)
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Assign Caste ($totalSelected name filters selected)',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _casteOptions.contains(_selectedCaste) ? _selectedCaste : null,
                  decoration: const InputDecoration(
                    labelText: 'Select Caste',
                    prefixIcon: Icon(Icons.groups_rounded),
                  ),
                  items: _casteOptions
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedCaste = v ?? ''),
                ),
                if (_selectedCaste == 'Other') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: _customCasteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Custom Caste Name',
                      hintText: 'Enter custom caste label...',
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _saving || totalSelected == 0 ? null : _saveCaste,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryDark,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  icon: _saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.save_rounded, size: 18),
                  label: Text('Apply Caste to Matching Voters'),
                ),
              ],
            ),
          ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoCol = constraints.maxWidth >= 760;
            final lastCard = _NamePickerCard(
              title: 'Select Surnames (Last Names)',
              controller: _lastNameCtrl,
              hint: 'Search surname...',
              loading: _loadingLast,
              items: _lastNames
                  .map((e) => MapEntry(
                        (e['item_key'] ?? '').toString(),
                        (e['voter_count'] as num?)?.toInt() ?? 0,
                      ))
                  .where((e) => e.key.isNotEmpty)
                  .toList(),
              selected: _selectedLastNames,
              onSearchChanged: () {
                _lastDebounce?.cancel();
                _lastDebounce = Timer(const Duration(milliseconds: 300), _loadLastNames);
              },
              onToggle: (key, checked) {
                setState(() {
                  if (checked) {
                    _selectedLastNames.add(key);
                  } else {
                    _selectedLastNames.remove(key);
                  }
                });
              },
            );

            final firstCard = _NamePickerCard(
              title: 'Select First Names',
              controller: _firstNameCtrl,
              hint: 'Search first name...',
              loading: _loadingFirst,
              items: _firstNames
                  .map((e) => MapEntry(
                        (e['first_name'] ?? '').toString(),
                        (e['voter_count'] as num?)?.toInt() ?? 0,
                      ))
                  .where((e) => e.key.isNotEmpty)
                  .toList(),
              selected: _selectedFirstNames,
              onSearchChanged: () {
                _firstDebounce?.cancel();
                _firstDebounce = Timer(const Duration(milliseconds: 300), _loadFirstNames);
              },
              onToggle: (key, checked) {
                setState(() {
                  if (checked) {
                    _selectedFirstNames.add(key);
                  } else {
                    _selectedFirstNames.remove(key);
                  }
                });
              },
            );

            if (twoCol) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: lastCard),
                  const SizedBox(width: 14),
                  Expanded(child: firstCard),
                ],
              );
            }
            return Column(
              children: [
                lastCard,
                const SizedBox(height: 14),
                firstCard,
              ],
            );
          },
        ),
      ],
    );
  }
}

class _NamePickerCard extends StatelessWidget {
  final String title;
  final TextEditingController controller;
  final String hint;
  final bool loading;
  final List<MapEntry<String, int>> items;
  final Set<String> selected;
  final VoidCallback onSearchChanged;
  final void Function(String key, bool checked) onToggle;

  const _NamePickerCard({
    required this.title,
    required this.controller,
    required this.hint,
    required this.loading,
    required this.items,
    required this.selected,
    required this.onSearchChanged,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 10),
          AppSearchBar(
            controller: controller,
            hintText: hint,
            hasText: controller.text.isNotEmpty,
            onChanged: (_) => onSearchChanged(),
            onClear: () {
              controller.clear();
              onSearchChanged();
            },
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 300,
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : items.isEmpty
                    ? const Center(child: Text('No matching names'))
                    : ListView.builder(
                        itemCount: items.length,
                        itemBuilder: (context, idx) {
                          final entry = items[idx];
                          final isChecked = selected.contains(entry.key);
                          return CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            activeColor: AppTheme.primaryDark,
                            value: isChecked,
                            title: Text(
                              '${entry.key} (${L10nFormat.number(context, entry.value)})',
                              style: GoogleFonts.inter(fontSize: 13.5),
                            ),
                            onChanged: (v) => onToggle(entry.key, v ?? false),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
