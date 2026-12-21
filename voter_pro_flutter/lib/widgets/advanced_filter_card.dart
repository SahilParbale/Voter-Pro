import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

/// Nagarsevak-Managment style multi-field filter panel for [SearchScreen] &
/// [DesktopSearchView] with preloaded autocomplete suggestions (Address,
/// House No, Caste), single-input Age/Range (`25` or `25-30`), instant dropdown
/// triggers, and debounced auto-filtering.
class AdvancedFilterCard extends StatefulWidget {
  final TextEditingController addressCtrl;
  final TextEditingController houseNoCtrl;
  final TextEditingController ageRangeCtrl;
  final TextEditingController casteCtrl;
  final TextEditingController firstNameCtrl;
  final TextEditingController lastNameCtrl;
  final TextEditingController cardNoCtrl;
  final TextEditingController boothNoCtrl;
  final TextEditingController srNoCtrl;
  final TextEditingController societyCtrl;
  final TextEditingController nagarCtrl;
  final TextEditingController ageFromCtrl;
  final TextEditingController ageToCtrl;
  final String selectedGender;
  final String selectedFavour;
  final List<Map<String, dynamic>> addressSuggestions;
  final List<Map<String, dynamic>> houseNoSuggestions;
  final List<Map<String, dynamic>> casteSuggestions;
  final ValueChanged<String> onGenderChanged;
  final ValueChanged<String> onFavourChanged;
  final VoidCallback onFilterInputChanged;
  final VoidCallback onApply;
  final VoidCallback onReset;

  const AdvancedFilterCard({
    super.key,
    required this.addressCtrl,
    required this.houseNoCtrl,
    required this.ageRangeCtrl,
    required this.casteCtrl,
    required this.firstNameCtrl,
    required this.lastNameCtrl,
    required this.cardNoCtrl,
    required this.boothNoCtrl,
    required this.srNoCtrl,
    required this.societyCtrl,
    required this.nagarCtrl,
    required this.ageFromCtrl,
    required this.ageToCtrl,
    required this.selectedGender,
    required this.selectedFavour,
    this.addressSuggestions = const [],
    this.houseNoSuggestions = const [],
    this.casteSuggestions = const [],
    required this.onGenderChanged,
    required this.onFavourChanged,
    required this.onFilterInputChanged,
    required this.onApply,
    required this.onReset,
  });

  static const List<String> _favourOptions = [
    '',
    'Favour (Our Party)',
    'Neutral / Swing',
    'Neutral',
    'Opponent',
    'Undecided',
    'Voted',
    'BJP',
    'Congress',
    'Rashtravadi Congress (SP)',
    'Rashtravadi Congress (AP)',
    'Shiv Sena (UBT)',
    'Shiv Sena (Shinde)',
    'MNS',
    'Vanchit Aghadi',
    'Prahar',
    'Other',
  ];

  /// Parses Nagarsevak-style single age (`25`) or range (`25-30`), including
  /// localized Devanagari/Tamil digits, plus optional explicit From/To fallback.
  static ({int? from, int? to}) parseAgeRange(
    String rawRange, {
    String? rawFrom,
    String? rawTo,
  }) {
    final norm = L10nFormat.normalizeAsciiDigits(rawRange).trim();
    if (norm.isNotEmpty) {
      if (norm.contains('-')) {
        final parts = norm.split('-');
        final a = int.tryParse(parts.first.trim());
        final b = parts.length > 1 ? int.tryParse(parts[1].trim()) : null;
        if (a != null || b != null) return (from: a, to: b);
      } else {
        final single = int.tryParse(norm);
        if (single != null) return (from: single, to: single);
      }
    }
    final f = rawFrom == null
        ? null
        : int.tryParse(L10nFormat.normalizeAsciiDigits(rawFrom).trim());
    final t = rawTo == null
        ? null
        : int.tryParse(L10nFormat.normalizeAsciiDigits(rawTo).trim());
    return (from: f, to: t);
  }

  /// Builds [AdvancedSearchFilters] from the current controllers & selections.
  AdvancedSearchFilters buildFilters({String? mainTerm}) {
    final ages = parseAgeRange(
      ageRangeCtrl.text,
      rawFrom: ageFromCtrl.text,
      rawTo: ageToCtrl.text,
    );
    String? opt(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();

    return AdvancedSearchFilters(
      term: (mainTerm != null && mainTerm.trim().isNotEmpty)
          ? mainTerm.trim()
          : null,
      address: opt(addressCtrl),
      houseNo: opt(houseNoCtrl),
      caste: opt(casteCtrl),
      firstName: opt(firstNameCtrl),
      lastName: opt(lastNameCtrl),
      cardNo: opt(cardNoCtrl),
      boothNo: opt(boothNoCtrl),
      srNo: opt(srNoCtrl),
      society: opt(societyCtrl),
      nagar: opt(nagarCtrl),
      ageFrom: ages.from,
      ageTo: ages.to,
      gender: selectedGender == 'all' ? null : selectedGender,
      favour: selectedFavour.isEmpty ? null : selectedFavour,
    );
  }

  @override
  State<AdvancedFilterCard> createState() => _AdvancedFilterCardState();
}

class _AdvancedFilterCardState extends State<AdvancedFilterCard> {
  bool _showMore = false;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 520;
          final twoCol = constraints.maxWidth >= 300;

          Widget pairOrStack(Widget left, Widget right) {
            if (!twoCol) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [left, const SizedBox(height: 8), right],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: left),
                const SizedBox(width: 8),
                Expanded(child: right),
              ],
            );
          }

          final addressField = _SuggestionFilterField(
            controller: widget.addressCtrl,
            label: 'Address',
            icon: Icons.location_on_outlined,
            suggestions: widget.addressSuggestions,
            onChanged: widget.onFilterInputChanged,
            onSelected: widget.onApply,
            onSubmitted: widget.onApply,
          );

          final houseNoField = _SuggestionFilterField(
            controller: widget.houseNoCtrl,
            label: 'House No',
            icon: Icons.home_outlined,
            suggestions: widget.houseNoSuggestions,
            onChanged: widget.onFilterInputChanged,
            onSelected: widget.onApply,
            onSubmitted: widget.onApply,
          );

          final ageRangeField = TextField(
            controller: widget.ageRangeCtrl,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.search,
            onChanged: (_) => widget.onFilterInputChanged(),
            onSubmitted: (_) => widget.onApply(),
            decoration: const InputDecoration(
              labelText: 'Age / Range (25-30)',
              prefixIcon: Icon(Icons.cake_outlined, size: 18),
              isDense: true,
            ),
          );

          final genderField = AppDropdown<String>(
            value: widget.selectedGender,
            height: 44,
            prefixIcon: const Icon(Icons.person_outline_rounded, size: 18),
            items: const [
              DropdownMenuItem(value: 'all', child: Text('All Genders')),
              DropdownMenuItem(value: 'M', child: Text('Male')),
              DropdownMenuItem(value: 'F', child: Text('Female')),
              DropdownMenuItem(value: 'O', child: Text('Other')),
            ],
            onChanged: (v) {
              if (v != null) widget.onGenderChanged(v);
            },
          );

          final favourField = AppDropdown<String>(
            value: AdvancedFilterCard._favourOptions.contains(widget.selectedFavour)
                ? widget.selectedFavour
                : '',
            height: 44,
            prefixIcon: const Icon(Icons.flag_outlined, size: 18),
            items: AdvancedFilterCard._favourOptions
                .map(
                  (f) => DropdownMenuItem(
                    value: f,
                    child: Text(
                      f.isEmpty ? 'All Favour Statuses' : f,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) widget.onFavourChanged(v);
            },
          );

          final casteField = _SuggestionFilterField(
            controller: widget.casteCtrl,
            label: 'Caste',
            icon: Icons.filter_alt_outlined,
            suggestions: widget.casteSuggestions,
            onChanged: widget.onFilterInputChanged,
            onSelected: widget.onApply,
            onSubmitted: widget.onApply,
          );

          final firstNameField = TextField(
            controller: widget.firstNameCtrl,
            textInputAction: TextInputAction.search,
            onChanged: (_) => widget.onFilterInputChanged(),
            onSubmitted: (_) => widget.onApply(),
            decoration: const InputDecoration(labelText: 'First Name', isDense: true),
          );
          final lastNameField = TextField(
            controller: widget.lastNameCtrl,
            textInputAction: TextInputAction.search,
            onChanged: (_) => widget.onFilterInputChanged(),
            onSubmitted: (_) => widget.onApply(),
            decoration: const InputDecoration(labelText: 'Last Name', isDense: true),
          );
          final cardField = TextField(
            controller: widget.cardNoCtrl,
            textInputAction: TextInputAction.search,
            onChanged: (_) => widget.onFilterInputChanged(),
            onSubmitted: (_) => widget.onApply(),
            decoration: const InputDecoration(labelText: 'EPIC / Card No', isDense: true),
          );
          final boothField = TextField(
            controller: widget.boothNoCtrl,
            textInputAction: TextInputAction.search,
            onChanged: (_) => widget.onFilterInputChanged(),
            onSubmitted: (_) => widget.onApply(),
            decoration: const InputDecoration(labelText: 'Booth', isDense: true),
          );
          final srField = TextField(
            controller: widget.srNoCtrl,
            textInputAction: TextInputAction.search,
            onChanged: (_) => widget.onFilterInputChanged(),
            onSubmitted: (_) => widget.onApply(),
            decoration: const InputDecoration(labelText: 'Sr. No', isDense: true),
          );
          final nagarField = TextField(
            controller: widget.nagarCtrl,
            textInputAction: TextInputAction.search,
            onChanged: (_) => widget.onFilterInputChanged(),
            onSubmitted: (_) => widget.onApply(),
            decoration: const InputDecoration(labelText: 'Nagar', isDense: true),
          );
          final societyField = TextField(
            controller: widget.societyCtrl,
            textInputAction: TextInputAction.search,
            onChanged: (_) => widget.onFilterInputChanged(),
            onSubmitted: (_) => widget.onApply(),
            decoration: const InputDecoration(labelText: 'Society', isDense: true),
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.tune_rounded, size: 17, color: AppTheme.primaryDark),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Voter Filters',
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.inkPrimary,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => setState(() => _showMore = !_showMore),
                    icon: Icon(
                      _showMore
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 18,
                    ),
                    label: Text(
                      _showMore ? 'Less' : 'More',
                      style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Primary Nagarsevak-style 6-filter grid
              if (isWide) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: addressField),
                    const SizedBox(width: 8),
                    Expanded(child: houseNoField),
                    const SizedBox(width: 8),
                    Expanded(child: ageRangeField),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: genderField),
                    const SizedBox(width: 8),
                    Expanded(child: favourField),
                    const SizedBox(width: 8),
                    Expanded(child: casteField),
                  ],
                ),
              ] else ...[
                addressField,
                const SizedBox(height: 8),
                pairOrStack(houseNoField, ageRangeField),
                const SizedBox(height: 8),
                pairOrStack(genderField, favourField),
                const SizedBox(height: 8),
                casteField,
              ],
              if (_showMore) ...[
                const SizedBox(height: 10),
                const Divider(height: 1),
                const SizedBox(height: 10),
                pairOrStack(firstNameField, lastNameField),
                const SizedBox(height: 8),
                if (isWide)
                  Row(
                    children: [
                      Expanded(flex: 2, child: cardField),
                      const SizedBox(width: 8),
                      Expanded(child: boothField),
                      const SizedBox(width: 8),
                      Expanded(child: srField),
                    ],
                  )
                else ...[
                  cardField,
                  const SizedBox(height: 8),
                  pairOrStack(boothField, srField),
                ],
                const SizedBox(height: 8),
                pairOrStack(nagarField, societyField),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  OutlinedButton(onPressed: widget.onReset, child: const Text('Reset')),
                  ElevatedButton.icon(
                    onPressed: widget.onApply,
                    icon: const Icon(Icons.search_rounded, size: 17),
                    label: const Text('Apply'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SuggestionFilterField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final List<Map<String, dynamic>> suggestions;
  final VoidCallback onChanged;
  final VoidCallback onSelected;
  final VoidCallback onSubmitted;

  const _SuggestionFilterField({
    required this.controller,
    required this.label,
    required this.icon,
    required this.suggestions,
    required this.onChanged,
    required this.onSelected,
    required this.onSubmitted,
  });

  @override
  State<_SuggestionFilterField> createState() => _SuggestionFilterFieldState();
}

class _SuggestionFilterFieldState extends State<_SuggestionFilterField> {
  final _focusNode = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (mounted && _focused != _focusNode.hasFocus) {
        setState(() => _focused = _focusNode.hasFocus);
      }
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  String _displayValue(BuildContext context, Map<String, dynamic> row) {
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final en = (row['item_label_en']?.toString() ?? '').trim();
    final mr = (row['item_label']?.toString() ?? row['item_key']?.toString() ?? '').trim();
    return (isEn && en.isNotEmpty) ? en : (mr.isNotEmpty ? mr : en);
  }

  @override
  Widget build(BuildContext context) {
    final q = L10nFormat.normalizeAsciiDigits(widget.controller.text)
        .trim()
        .toLowerCase();
    final filtered = widget.suggestions.where((row) {
      if (q.isEmpty) return true;
      final en = (row['item_label_en']?.toString() ?? '').toLowerCase();
      final mr = (row['item_label']?.toString() ?? '').toLowerCase();
      final key = (row['item_key']?.toString() ?? '').toLowerCase();
      return en.contains(q) || mr.contains(q) || key.contains(q);
    }).take(25).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: widget.controller,
          focusNode: _focusNode,
          textInputAction: TextInputAction.search,
          onChanged: (_) {
            setState(() {});
            widget.onChanged();
          },
          onSubmitted: (_) {
            _focusNode.unfocus();
            widget.onSubmitted();
          },
          decoration: InputDecoration(
            labelText: widget.label,
            prefixIcon: Icon(widget.icon, size: 18),
            isDense: true,
            suffixIcon: widget.controller.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded, size: 16),
                    onPressed: () {
                      widget.controller.clear();
                      setState(() {});
                      widget.onSelected();
                    },
                  )
                : null,
          ),
        ),
        if (_focused && filtered.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            constraints: const BoxConstraints(maxHeight: 160),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.brand200),
              boxShadow: AppTheme.cardShadow,
            ),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final item = filtered[i];
                final label = _displayValue(ctx, item);
                final count = (item['voter_count'] as num?)?.toInt() ?? 0;
                return InkWell(
                  onTap: () {
                    final exactKey = (item['item_key']?.toString() ?? label).trim();
                    widget.controller.text = exactKey.isNotEmpty ? exactKey : label;
                    _focusNode.unfocus();
                    setState(() => _focused = false);
                    widget.onSelected();
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            L10nFormat.digits(ctx, label),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              color: AppTheme.inkPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.brand50,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            L10nFormat.number(ctx, count),
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: AppTheme.primaryDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
