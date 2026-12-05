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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 460;
          final twoCol = constraints.maxWidth >= 300;

          Widget pairOrStack(Widget left, Widget right) {
            if (!twoCol) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [left, const SizedBox(height: 8), right],
              );
            }
            return Row(
              children: [
                Expanded(child: left),
                const SizedBox(width: 8),
                Expanded(child: right),
              ],
            );
          }

          final firstNameField = TextField(
            controller: firstNameCtrl,
            decoration: const InputDecoration(labelText: 'First Name', isDense: true),
          );
          final lastNameField = TextField(
            controller: lastNameCtrl,
            decoration: const InputDecoration(labelText: 'Last Name', isDense: true),
          );
          final cardField = TextField(
            controller: cardNoCtrl,
            decoration: const InputDecoration(labelText: 'EPIC / Card No', isDense: true),
          );
          final boothField = TextField(
            controller: boothNoCtrl,
            decoration: const InputDecoration(labelText: 'Booth', isDense: true),
          );
          final srField = TextField(
            controller: srNoCtrl,
            decoration: const InputDecoration(labelText: 'Sr. No', isDense: true),
          );
          final casteField = TextField(
            controller: casteCtrl,
            decoration: const InputDecoration(labelText: 'Caste', isDense: true),
          );
          final nagarField = TextField(
            controller: nagarCtrl,
            decoration: const InputDecoration(labelText: 'Nagar', isDense: true),
          );
          final societyField = TextField(
            controller: societyCtrl,
            decoration: const InputDecoration(labelText: 'Society', isDense: true),
          );
          final ageFromField = TextField(
            controller: ageFromCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Age From', isDense: true),
          );
          final ageToField = TextField(
            controller: ageToCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Age To', isDense: true),
          );
          final genderField = AppDropdown<String>(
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
          );
          final favourField = AppDropdown<String>(
            value: _favourOptions.contains(selectedFavour) ? selectedFavour : '',
            height: 44,
            prefixIcon: const Icon(Icons.flag_outlined),
            items: _favourOptions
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
              if (v != null) onFavourChanged(v);
            },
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
                      'Multi-Field Filters',
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.inkPrimary,
                      ),
                    ),
                  ),
                ],
              ),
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
              if (isWide)
                Row(
                  children: [
                    Expanded(child: casteField),
                    const SizedBox(width: 8),
                    Expanded(child: nagarField),
                    const SizedBox(width: 8),
                    Expanded(child: societyField),
                  ],
                )
              else ...[
                pairOrStack(casteField, nagarField),
                const SizedBox(height: 8),
                societyField,
              ],
              const SizedBox(height: 8),
              if (isWide)
                Row(
                  children: [
                    Expanded(child: ageFromField),
                    const SizedBox(width: 8),
                    Expanded(child: ageToField),
                    const SizedBox(width: 8),
                    Expanded(flex: 2, child: genderField),
                  ],
                )
              else ...[
                pairOrStack(ageFromField, ageToField),
                const SizedBox(height: 8),
                genderField,
              ],
              const SizedBox(height: 8),
              favourField,
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  OutlinedButton(onPressed: onReset, child: const Text('Reset')),
                  ElevatedButton.icon(
                    onPressed: onApply,
                    icon: const Icon(Icons.search_rounded, size: 17),
                    label: const Text('Apply Filters'),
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
