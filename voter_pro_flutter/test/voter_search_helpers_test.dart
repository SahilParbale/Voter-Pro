import 'package:flutter_test/flutter_test.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';
import 'package:voter_pro_flutter/widgets/advanced_filter_card.dart';

void main() {
  group('VoterService search sanitization & quoting', () {
    test('normalizes Devanagari & Tamil digits and strips PostgREST metacharacters', () {
      expect(VoterService.sanitizeFilterTermForTest('  १२३४  '), '1234');
      expect(VoterService.sanitizeFilterTermForTest('௫௬௭௮'), '5678');
      expect(
        VoterService.sanitizeFilterTermForTest('Patil, (Ward "5")'),
        'Patil Ward 5',
      );
      expect(
        VoterService.sanitizeFilterTermForTest('१, २, ३', keepComma: true),
        '1, 2, 3',
      );
    });

    test('quotes values safely for PostgREST .or() filters', () {
      expect(
        VoterService.quotePostgrestValForTest('*Hemant Vishnu*'),
        '"*Hemant Vishnu*"',
      );
      expect(
        VoterService.quotePostgrestValForTest('Ward "A"\\1'),
        '"Ward \\"A\\"\\\\1"',
      );
    });

    test('buildTermOrClauseForTest splits numeric, EPIC, and text queries like ComplaintForm', () {
      final numClause = VoterService.buildTermOrClauseForTest('९८२३');
      expect(numClause, contains('mobile_number.ilike."*9823*"'));
      expect(numClause, contains('slnoinpart.eq.9823'));
      expect(numClause, isNot(contains('applicant_full_name.ilike')));

      final epicClause = VoterService.buildTermOrClauseForTest('zkl1234567');
      expect(epicClause, 'epic_number.eq."ZKL1234567"');

      final textClause = VoterService.buildTermOrClauseForTest('Arun');
      expect(textClause, contains('applicant_first_name.ilike."Arun"'));
      expect(textClause, contains('applicant_first_name_l1.ilike."Arun"'));
      expect(textClause, contains('applicant_last_name.ilike."Arun"'));
      expect(textClause, contains('applicant_last_name_l1.ilike."Arun"'));
      expect(textClause, isNot(contains('*Arun*')));
      expect(textClause, isNot(contains('* Arun *')));
      expect(textClause, isNot(contains('mobile_number.ilike')));
    });

    test('matchesLocalSearchQuery matches only exact respective name and excludes middle names', () {
      final arunFirst = {
        'applicant_first_name': 'Arun',
        'applicant_last_name': 'Patil',
        'applicant_full_name': 'Arun Suresh Patil',
        'relation_full_name': 'Suresh Patil',
      };
      final varunFirst = {
        'applicant_first_name': 'Varun',
        'applicant_last_name': 'Patil',
        'applicant_full_name': 'Varun Suresh Patil',
      };
      final varunaFirst = {
        'applicant_first_name': 'Varuna',
        'applicant_last_name': 'Patil',
        'applicant_full_name': 'Varuna Arun Patil',
      };
      final middleOnly = {
        'applicant_first_name': 'Suresh',
        'applicant_last_name': 'Patil',
        'applicant_full_name': 'Suresh Arun Patil',
        'relation_full_name': 'Arun Patil',
      };
      final legacyFirstOnly = {
        'applicant_first_name': null,
        'applicant_full_name': 'Arun Patil',
      };

      expect(VoterService.matchesLocalSearchQuery(arunFirst, 'arun'), isTrue);
      expect(VoterService.matchesLocalSearchQuery(legacyFirstOnly, 'arun'), isTrue);
      expect(VoterService.matchesLocalSearchQuery(varunFirst, 'arun'), isFalse);
      expect(VoterService.matchesLocalSearchQuery(varunaFirst, 'arun'), isFalse);
      expect(VoterService.matchesLocalSearchQuery(middleOnly, 'arun'), isFalse);

      // 3-word explicit query allows middle token match as whole word only
      expect(VoterService.matchesLocalSearchQuery(arunFirst, 'arun suresh patil'), isTrue);
      expect(VoterService.matchesLocalSearchQuery(varunFirst, 'arun suresh patil'), isFalse);
    });
  });

  group('VoterService row comparator', () {
    test('sorts slnoinpart numerically with NULLS LAST and id tie-breaking', () {
      final rows = [
        {'id': 'b', 'slnoinpart': null},
        {'id': 'c', 'slnoinpart': '10'},
        {'id': 'a', 'slnoinpart': 2},
        {'id': 'd', 'slnoinpart': 10},
      ];
      rows.sort((a, b) => VoterService.compareVoterRowsForTest(a, b, 'slnoinpart', true));
      expect(rows.map((r) => r['id']).toList(), ['a', 'c', 'd', 'b']);
    });

    test('sorts applicant_full_name case-insensitively and supports descending', () {
      final rows = [
        {'id': '1', 'applicant_full_name': 'charlie'},
        {'id': '2', 'applicant_full_name': 'Alpha'},
        {'id': '3', 'applicant_full_name': 'bravo'},
      ];
      rows.sort(
        (a, b) => VoterService.compareVoterRowsForTest(a, b, 'applicant_full_name', false),
      );
      expect(rows.map((r) => r['id']).toList(), ['1', '3', '2']);
    });
  });

  group('AdvancedSearchFilters', () {
    test('reports emptiness, copyWith, and deterministic cacheKeySignature', () {
      const empty = AdvancedSearchFilters();
      expect(empty.isEmpty, isTrue);

      final withGenderBoth = const AdvancedSearchFilters(gender: 'Both');
      expect(withGenderBoth.isEmpty, isTrue);

      final filtered = empty.copyWith(term: 'Joshi');
      expect(filtered.isEmpty, isFalse);
      expect(filtered.cacheKeySignature(), isNot(empty.cacheKeySignature()));
    });

    test('AdvancedFilterCard.parseAgeRange parses single and hyphenated localized ages', () {
      final single = AdvancedFilterCard.parseAgeRange('२५');
      expect(single.from, 25);
      expect(single.to, 25);

      final range = AdvancedFilterCard.parseAgeRange('२५ - ३०');
      expect(range.from, 25);
      expect(range.to, 30);

      final fallback = AdvancedFilterCard.parseAgeRange('', rawFrom: '18', rawTo: '௬௦');
      expect(fallback.from, 18);
      expect(fallback.to, 60);
    });
  });
}

