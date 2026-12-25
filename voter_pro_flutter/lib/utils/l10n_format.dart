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

  static final RegExp _devanagariRe = RegExp(r'[\u0900-\u097F]');

  /// Returns true when [input] contains any Devanagari (Marathi/Hindi) script characters.
  static bool hasDevanagari(String input) =>
      input.isNotEmpty && _devanagariRe.hasMatch(input);

  static const Map<String, String> _addressVocabMap = {
    'सोसायटी': 'Society',
    'अपार्टमेंट': 'Apartment',
    'अॅपार्टमेंट': 'Apartment',
    'बिल्डिंग': 'Building',
    'बिल्डींग': 'Building',
    'इमारत': 'Imarat',
    'कॉम्प्लेक्स': 'Complex',
    'रेसिडेन्सी': 'Residency',
    'रेसीडेन्सी': 'Residency',
    'हाइट्स': 'Heights',
    'हाईट्स': 'Heights',
    'टॉवर': 'Tower',
    'टॉवर्स': 'Towers',
    'एन्क्लेव्ह': 'Enclave',
    'चाळ': 'Chawl',
    'संकुल': 'Sankul',
    'आर्केड': 'Arcade',
    'प्लाझा': 'Plaza',
    'टेरेस': 'Terrace',
    'निवास': 'Niwas',
    'सदन': 'Sadan',
    'भवन': 'Bhavan',
    'विहार': 'Vihar',
    'धाम': 'Dham',
    'कुंज': 'Kunj',
    'निकेतन': 'Niketan',
    'पॅलेस': 'Palace',
    'सहकारी': 'Sahakari',
    'गृहनिर्माण': 'Grihanirman',
    'हाऊसिंग': 'Housing',
    'हौसिंग': 'Housing',
    'को-ऑप': 'Co-op',
    'नगर': 'Nagar',
    'साई': 'Sai',
    'सांई': 'Sai',
    'श्री': 'Shri',
    'संत': 'Sant',
    'स्वामी': 'Swami',
    'शिवाजी': 'Shivaji',
    'छत्रपती': 'Chhatrapati',
    'आंबेडकर': 'Ambedkar',
    'महात्मा': 'Mahatma',
    'लोकमान्य': 'Lokmanya',
    'गणेश': 'Ganesh',
    'शांती': 'Shanti',
    'लक्ष्मी': 'Lakshmi',
    'महालक्ष्मी': 'Mahalaxmi',
    'लक्ष्मीनारायण': 'Laxminarayan',
  };

  static const Map<String, String> _devanagariConsonants = {
    'क': 'k', 'ख': 'kh', 'ग': 'g', 'घ': 'gh', 'ङ': 'n',
    'च': 'ch', 'छ': 'chh', 'ज': 'j', 'झ': 'jh', 'ञ': 'n',
    'ट': 't', 'ठ': 'th', 'ड': 'd', 'ढ': 'dh', 'ण': 'n',
    'त': 't', 'थ': 'th', 'द': 'd', 'ध': 'dh', 'न': 'n',
    'प': 'p', 'फ': 'ph', 'ब': 'b', 'भ': 'bh', 'म': 'm',
    'य': 'y', 'र': 'r', 'ल': 'l', 'ळ': 'l', 'व': 'v',
    'श': 'sh', 'ष': 'sh', 'स': 's', 'ह': 'h',
  };

  static const Map<String, String> _devanagariVowelsMatras = {
    'अ': 'a', 'आ': 'a', 'इ': 'i', 'ई': 'i', 'उ': 'u', 'ऊ': 'u',
    'ऋ': 'ru', 'ए': 'e', 'ऐ': 'ai', 'ओ': 'o', 'औ': 'au', 'ऑ': 'o',
    'ॲ': 'a', 'ऍ': 'a',
    'ा': 'a', 'ि': 'i', 'ी': 'i', 'ु': 'u', 'ू': 'u', 'ृ': 'ru',
    'े': 'e', 'ै': 'ai', 'ो': 'o', 'ौ': 'au', 'ॅ': 'a', 'ॉ': 'o',
    'ं': 'n', 'ः': 'h', 'ँ': 'n', '्': '',
  };

  /// Transliterates Devanagari (Marathi/Hindi) address/group labels into clean
  /// Title-Case Roman/English script so English UI never mixes Devanagari text.
  static String devanagariToEnglish(String input) {
    final asciiDigits = normalizeAsciiDigits(input).trim();
    if (asciiDigits.isEmpty || !hasDevanagari(asciiDigits)) return asciiDigits;

    final outTokens = <String>[];
    final tokens = asciiDigits.split(RegExp(r'\s+'));
    for (final rawTok in tokens) {
      final tok = rawTok.trim();
      if (tok.isEmpty) continue;
      final dict = _addressVocabMap[tok];
      if (dict != null) {
        outTokens.add(dict);
        continue;
      }
      final chars = tok.split('');
      final sb = StringBuffer();
      for (var i = 0; i < chars.length;) {
        final ch = chars[i];
        final code = ch.codeUnitAt(0);
        if (code < 0x0900 || code > 0x097F) {
          sb.write(ch);
          i++;
          continue;
        }
        // Conjuncts क्ष / ज्ञ
        if (i + 2 < chars.length &&
            ch == 'क' &&
            chars[i + 1] == '्' &&
            chars[i + 2] == 'ष') {
          sb.write('ksh');
          i += 3;
          if (i < chars.length) {
            final nc = chars[i].codeUnitAt(0);
            if (!(nc >= 0x093E && nc <= 0x094D)) sb.write('a');
          }
          continue;
        }
        if (i + 2 < chars.length &&
            ch == 'ज' &&
            chars[i + 1] == '्' &&
            chars[i + 2] == 'ञ') {
          sb.write('dny');
          i += 3;
          if (i < chars.length) {
            final nc = chars[i].codeUnitAt(0);
            if (!(nc >= 0x093E && nc <= 0x094D)) sb.write('a');
          }
          continue;
        }

        final cons = _devanagariConsonants[ch];
        if (cons != null) {
          sb.write(cons);
          if (i + 1 < chars.length) {
            final next = chars[i + 1].codeUnitAt(0);
            if (!(next >= 0x093E && next <= 0x094D) &&
                next != 0x0902 &&
                next != 0x0903 &&
                next >= 0x0900 &&
                next <= 0x097F) {
              sb.write('a');
            }
          }
          i++;
          continue;
        }

        sb.write(_devanagariVowelsMatras[ch] ?? '');
        i++;
      }
      var word = sb.toString().trim();
      if (word.isEmpty) continue;
      word = word.replaceFirstMapped(
        RegExp(r'nagar$', caseSensitive: false),
        (_) => ' Nagar',
      );
      final titled = word
          .split(' ')
          .where((p) => p.isNotEmpty)
          .map((p) => p[0].toUpperCase() + p.substring(1).toLowerCase())
          .join(' ');
      outTokens.add(titled);
    }
    return outTokens.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}

