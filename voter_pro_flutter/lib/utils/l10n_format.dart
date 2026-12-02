import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';

/// Utilities for end-to-end localization including script-specific numerals
/// (Western Arabic for English, Devanagari for Marathi, Tamil numerals for Tamil),
/// dates, gender codes, and localized voter record fields.
class L10nFormat {
  L10nFormat._();

  static const List<String> _devanagariDigits = [
    '०', '१', '२', '३', '४', '५', '६', '७', '८', '९',
  ];

  static const List<String> _tamilDigits = [
    '௦', '௧', '௨', '௩', '௪', '௫', '௬', '௭', '௮', '௯',
  ];

  /// Converts ASCII digits `0`-`9` in [input] to the active locale's numerals.
  static String digits(BuildContext context, String input) {
    final langCode = Localizations.localeOf(context).languageCode;
    return digitsForLang(langCode, input);
  }

  /// Converts ASCII digits `0`-`9` in [input] for [langCode] (`en`, `hi`, `mr`, `ta`).
  static String digitsForLang(String langCode, String input) {
    if (input.isEmpty) return input;
    if (langCode != 'mr' && langCode != 'hi' && langCode != 'ta') return input;

    final map = (langCode == 'mr' || langCode == 'hi')
        ? _devanagariDigits
        : _tamilDigits;
    final buffer = StringBuffer();
    for (final codeUnit in input.codeUnits) {
      if (codeUnit >= 48 && codeUnit <= 57) {
        buffer.write(map[codeUnit - 48]);
      } else {
        buffer.writeCharCode(codeUnit);
      }
    }
    return buffer.toString();
  }

  /// Normalizes Marathi or Tamil numerals back to ASCII digits `0`-`9`.
  static String normalizeAsciiDigits(String input) {
    if (input.isEmpty) return input;
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      if (rune >= 0x0966 && rune <= 0x096F) {
        buffer.writeCharCode(48 + (rune - 0x0966));
      } else if (rune >= 0x0BE6 && rune <= 0x0BEF) {
        buffer.writeCharCode(48 + (rune - 0x0BE6));
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }

  /// Formats an integer or double with optional grouping and localized numerals.
  static String number(
    BuildContext context,
    num value, {
    bool groupThousands = true,
  }) {
    final formatted = groupThousands
        ? NumberFormat.decimalPattern('en_US').format(value)
        : value.toString();
    return digits(context, formatted);
  }

  /// Formats a [DateTime] as `dd/MM/yyyy` with localized numerals.
  static String date(BuildContext context, DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString();
    return digits(context, '$d/$m/$y');
  }

  /// Translates raw gender values (`M`, `F`, `O`, `Male`, `Female`, `Other`, etc.).
  static String gender(BuildContext context, String rawGender) {
    final l10n = AppLocalizations.of(context)!;
    final norm = rawGender.trim().toLowerCase();
    if (norm == 'm' || norm == 'male' || norm == 'पुरुष' || norm == 'ஆண்') {
      return l10n.gender_male;
    }
    if (norm == 'f' ||
        norm == 'female' ||
        norm == 'स्त्री' ||
        norm == 'महिला' ||
        norm == 'பெண்') {
      return l10n.gender_female;
    }
    if (norm == 'o' ||
        norm == 'other' ||
        norm == 'transgender' ||
        norm == 'इतर' ||
        norm == 'अन्य' ||
        norm == 'மற்றவை') {
      return l10n.gender_other;
    }
    return digits(context, rawGender);
  }

  static String _pickLocalizedField(
    BuildContext context,
    Map<String, dynamic> voter,
    String primaryKey,
    String localKey,
  ) {
    final langCode = Localizations.localeOf(context).languageCode;
    final primary = voter[primaryKey]?.toString().trim() ?? '';
    final local = voter[localKey]?.toString().trim() ?? '';
    if ((langCode == 'mr' || langCode == 'hi') && local.isNotEmpty) {
      return digits(context, local);
    }
    if (primary.isNotEmpty) {
      return digits(context, primary);
    }
    return digits(context, local);
  }

  static String voterName(BuildContext context, Map<String, dynamic> voter) {
    final picked = _pickLocalizedField(
      context,
      voter,
      'applicant_full_name',
      'applicant_full_name_l1',
    );
    return picked.isNotEmpty ? picked : AppLocalizations.of(context)!.users_unknown;
  }

  static String voterAddress(BuildContext context, Map<String, dynamic> voter) {
    return _pickLocalizedField(context, voter, 'v_address', 'v_address_l1');
  }

  static String voterBoothAddress(
    BuildContext context,
    Map<String, dynamic> voter,
  ) {
    return _pickLocalizedField(
      context,
      voter,
      'booth_address',
      'booth_address_l1',
    );
  }

  static String voterRelationName(
    BuildContext context,
    Map<String, dynamic> voter,
  ) {
    final picked = _pickLocalizedField(
      context,
      voter,
      'relation_full_name',
      'relation_full_name_l1',
    );
    return picked.isNotEmpty ? picked : AppLocalizations.of(context)!.users_unknown;
  }
}

