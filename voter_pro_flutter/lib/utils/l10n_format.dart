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
    String marathiKey,
    String englishKey,
  ) {
    final langCode = Localizations.localeOf(context).languageCode;
    final marathi = voter[marathiKey]?.toString().trim() ?? '';
    final english = voter[englishKey]?.toString().trim() ?? '';
    if (langCode == 'mr' || langCode == 'hi') {
      return digits(context, marathi.isNotEmpty ? marathi : english);
    }
    return digits(context, english.isNotEmpty ? english : marathi);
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
    final picked = voterRelationOptional(context, voter);
    return picked.isNotEmpty ? picked : AppLocalizations.of(context)!.users_unknown;
  }

  /// Localized relation name (`relation_full_name` / `relation_full_name_l1`),
  /// returning `''` when absent so detail views can hide empty rows cleanly.
  static String voterRelationOptional(
    BuildContext context,
    Map<String, dynamic> voter,
  ) {
    return _pickLocalizedField(
      context,
      voter,
      'relation_full_name',
      'relation_full_name_l1',
    );
  }

  /// Translates raw Excel/DB relation codes (`FTHR`, `HSBN`, `MTHR`, `WIFE`,
  /// `GRDN`, `OTHER`, etc.) into the active locale.
  static String relationType(BuildContext context, String rawType) {
    final clean = rawType.trim();
    if (clean.isEmpty) return '';
    final l10n = AppLocalizations.of(context)!;
    switch (clean.toUpperCase()) {
      case 'FTHR':
      case 'FATHER':
      case 'F':
        return l10n.voter_relFather;
      case 'HSBN':
      case 'HUSBAND':
      case 'H':
        return l10n.voter_relHusband;
      case 'MTHR':
      case 'MOTHER':
      case 'M':
        return l10n.voter_relMother;
      case 'WIFE':
      case 'W':
        return l10n.voter_relWife;
      case 'GRDN':
      case 'GUARDIAN':
      case 'G':
        return l10n.voter_relGuardian;
      case 'OTHER':
      case 'OTH':
      case 'O':
        return l10n.voter_relOther;
      default:
        return digits(context, clean);
    }
  }

  /// Localized family relationship label from canonical keys produced by
  /// `VoterService.inferFamilyRelationKey` and `buildFamilyTreesFromVoters`.
  static String familyRoleLabel(BuildContext context, String roleKey) {
    final l10n = AppLocalizations.of(context)!;
    switch (roleKey) {
      case 'head':
        return l10n.voter_relHead;
      case 'father':
        return l10n.voter_relFather;
      case 'mother':
        return l10n.voter_relMother;
      case 'husband':
        return l10n.voter_relHusband;
      case 'wife':
        return l10n.voter_relWife;
      case 'son':
        return l10n.voter_relSon;
      case 'daughter':
        return l10n.voter_relDaughter;
      case 'daughter_in_law':
        return l10n.voter_relDaughterInLaw;
      case 'grandson':
        return l10n.voter_relGrandson;
      case 'granddaughter':
        return l10n.voter_relGranddaughter;
      case 'granddaughter_in_law':
        return l10n.voter_relGranddaughterInLaw;
      case 'brother':
        return l10n.voter_relBrother;
      case 'sister':
        return l10n.voter_relSister;
      case 'sister_in_law':
        return l10n.voter_relSisterInLaw;
      case 'nephew':
        return l10n.voter_relNephew;
      case 'niece':
        return l10n.voter_relNiece;
      case 'great_grandson':
        return l10n.voter_relGreatGrandson;
      case 'great_granddaughter':
        return l10n.voter_relGreatGranddaughter;
      default:
        return l10n.voter_relRelative;
    }
  }
}

