import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';

/// Shared theme-matched Age From/To + Gender filter bar for Age-Wise voter views.
class AgeGenderFilterBar extends StatelessWidget {
  final TextEditingController ageFromController;
  final TextEditingController ageToController;
  final String selectedGender;
  final ValueChanged<String> onGenderChanged;
  final VoidCallback onApply;
  final VoidCallback onReset;
  final bool compact;

  const AgeGenderFilterBar({
    super.key,
    required this.ageFromController,
    required this.ageToController,
    required this.selectedGender,
    required this.onGenderChanged,
    required this.onApply,
    required this.onReset,
    this.compact = false,
  });

  InputDecoration _ageDecoration(String label) {
    return InputDecoration(
      labelText: label,
      isDense: true,
      filled: true,
      fillColor: AppTheme.lightSurface,
      labelStyle: GoogleFonts.inter(fontSize: 12, color: AppTheme.inkMuted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.brand200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.brand200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.primaryDark, width: 1.5),
      ),
    );
  }

  Widget _buildGenderDropdown(AppLocalizations l10n) {
    final options = <MapEntry<String, String>>[
      MapEntry('all', l10n.search_allGenders),
      MapEntry('M', l10n.gender_male),
      MapEntry('F', l10n.gender_female),
      MapEntry('O', l10n.gender_other),
    ];

    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppTheme.lightSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.brand200),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: options.any((e) => e.key == selectedGender) ? selectedGender : 'all',
          isExpanded: true,
          dropdownColor: AppTheme.lightSurface,
          borderRadius: BorderRadius.circular(14),
          elevation: 4,
          icon: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: AppTheme.brand50,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppTheme.primaryDark,
              size: 16,
            ),
          ),
          style: GoogleFonts.inter(
            color: AppTheme.inkPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
          items: options
              .map(
                (entry) => DropdownMenuItem<String>(
                  value: entry.key,
                  child: Row(
                    children: [
                      Icon(
                        entry.key == 'M'
                            ? Icons.male_rounded
                            : entry.key == 'F'
                                ? Icons.female_rounded
                                : Icons.wc_rounded,
                        size: 15,
                        color: entry.key == selectedGender
                            ? AppTheme.primaryDark
                            : AppTheme.primaryColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          entry.value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            color: entry.key == selectedGender
                                ? AppTheme.primaryDark
                                : AppTheme.inkPrimary,
                            fontWeight: entry.key == selectedGender
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
          onChanged: (val) {
            if (val != null) onGenderChanged(val);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final hasActiveFilter = ageFromController.text.trim().isNotEmpty ||
        ageToController.text.trim().isNotEmpty ||
        selectedGender != 'all';

    return Container(
      padding: EdgeInsets.all(compact ? 10 : 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.brand200),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: TextField(
                    controller: ageFromController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: GoogleFonts.inter(fontSize: 13, color: AppTheme.inkPrimary),
                    decoration: _ageDecoration(l10n.search_ageFrom),
                    onSubmitted: (_) => onApply(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: TextField(
                    controller: ageToController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: GoogleFonts.inter(fontSize: 13, color: AppTheme.inkPrimary),
                    decoration: _ageDecoration(l10n.search_ageTo),
                    onSubmitted: (_) => onApply(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _buildGenderDropdown(l10n)),
              const SizedBox(width: 8),
              SizedBox(
                height: 40,
                child: ElevatedButton.icon(
                  onPressed: onApply,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryDark,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.filter_alt_rounded, size: 16),
                  label: Text(
                    l10n.common_apply,
                    style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w500),
                  ),
                ),
              ),
              if (hasActiveFilter) ...[
                const SizedBox(width: 6),
                SizedBox(
                  height: 40,
                  child: OutlinedButton(
                    onPressed: onReset,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.inkSecondary,
                      side: const BorderSide(color: AppTheme.brand200),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Icon(Icons.close_rounded, size: 17),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
