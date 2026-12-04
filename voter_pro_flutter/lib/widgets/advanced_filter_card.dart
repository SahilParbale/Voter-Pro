import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

/// Shared collapsible multi-field filter card for [SearchScreen] & [DesktopSearchView].
class AdvancedFilterCard extends StatelessWidget {
  final TextEditingController firstNameCtrl;
  final TextEditingController lastNameCtrl;
  final TextEditingController cardNoCtrl;
  final TextEditingController boothNoCtrl;
  final TextEditingController srNoCtrl;
  final TextEditingController casteCtrl;
  final TextEditingController societyCtrl;
  final TextEditingController nagarCtrl;
  final TextEditingController ageFromCtrl;
  final TextEditingController ageToCtrl;
  final String selectedGender;
  final String selectedFavour;
  final ValueChanged<String> onGenderChanged;
  final ValueChanged<String> onFavourChanged;
  final VoidCallback onApply;
  final VoidCallback onReset;

  const AdvancedFilterCard({
    super.key,
    required this.firstNameCtrl,
    required this.lastNameCtrl,
    required this.cardNoCtrl,
    required this.boothNoCtrl,
    required this.srNoCtrl,
    required this.casteCtrl,
    required this.societyCtrl,
    required this.nagarCtrl,
    required this.ageFromCtrl,
    required this.ageToCtrl,
    required this.selectedGender,
    required this.selectedFavour,
    required this.onGenderChanged,
    required this.onFavourChanged,
    required this.onApply,
    required this.onReset,
  });

  static const List<String> _favourOptions = [
    '',
    'Favour (Our Party)',
    'Neutral / Swing',
    'Opponent',
    'Undecided',
    'Voted',
  ];

  AdvancedSearchFilters buildFilters({String? mainTerm}) {
    return AdvancedSearchFilters(
      term: (mainTerm != null && mainTerm.trim().isNotEmpty) ? mainTerm.trim() : null,
      firstName: firstNameCtrl.text.trim().isEmpty ? null : firstNameCtrl.text.trim(),
      lastName: lastNameCtrl.text.trim().isEmpty ? null : lastNameCtrl.text.trim(),
      cardNo: cardNoCtrl.text.trim().isEmpty ? null : cardNoCtrl.text.trim(),
      boothNo: boothNoCtrl.text.trim().isEmpty ? null : boothNoCtrl.text.trim(),
      srNo: srNoCtrl.text.trim().isEmpty ? null : srNoCtrl.text.trim(),
      caste: casteCtrl.text.trim().isEmpty ? null : casteCtrl.text.trim(),
      society: societyCtrl.text.trim().isEmpty ? null : societyCtrl.text.trim(),
      nagar: nagarCtrl.text.trim().isEmpty ? null : nagarCtrl.text.trim(),
      ageFrom: int.tryParse(ageFromCtrl.text.trim()),
      ageTo: int.tryParse(ageToCtrl.text.trim()),
      gender: selectedGender == 'all' ? null : selectedGender,
      favour: selectedFavour.isEmpty ? null : selectedFavour,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.tune_rounded, size: 17, color: AppTheme.primaryDark),
              const SizedBox(width: 8),
              Text(
                'Multi-Field Filters',
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.inkPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: firstNameCtrl,
                  decoration: const InputDecoration(labelText: 'First Name', isDense: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: lastNameCtrl,
                  decoration: const InputDecoration(labelText: 'Last Name', isDense: true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: cardNoCtrl,
                  decoration: const InputDecoration(labelText: 'EPIC / Card No', isDense: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: boothNoCtrl,
                  decoration: const InputDecoration(labelText: 'Booth', isDense: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: srNoCtrl,
                  decoration: const InputDecoration(labelText: 'Sr. No', isDense: true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: casteCtrl,
                  decoration: const InputDecoration(labelText: 'Caste', isDense: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: nagarCtrl,
                  decoration: const InputDecoration(labelText: 'Nagar', isDense: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: societyCtrl,
                  decoration: const InputDecoration(labelText: 'Society', isDense: true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: ageFromCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Age From', isDense: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: ageToCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Age To', isDense: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: AppDropdown<String>(
                  value: selectedGender,
                  height: 44,
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All Genders')),
                    DropdownMenuItem(value: 'M', child: Text('Male')),
                    DropdownMenuItem(value: 'F', child: Text('Female')),
                  ],
                  onChanged: (v) {
                    if (v != null) onGenderChanged(v);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AppDropdown<String>(
            value: _favourOptions.contains(selectedFavour) ? selectedFavour : '',
            height: 44,
            prefixIcon: const Icon(Icons.flag_outlined),
            items: _favourOptions
                .map(
                  (f) => DropdownMenuItem(
                    value: f,
                    child: Text(f.isEmpty ? 'All Favour Statuses' : f),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) onFavourChanged(v);
            },
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton(onPressed: onReset, child: const Text('Reset')),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: onApply,
                icon: const Icon(Icons.search_rounded, size: 17),
                label: const Text('Apply Filters'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
