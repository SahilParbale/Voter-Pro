import 'package:flutter_test/flutter_test.dart';
import 'package:voter_pro_flutter/core/app_features.dart';
import 'package:voter_pro_flutter/core/routes.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';
import 'package:voter_pro_flutter/tenant/models/tenant_config.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/advanced_filter_card.dart';
import 'package:voter_pro_flutter/widgets/voter_action_panel.dart';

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

  group('VoterService family grouping & relationship inference', () {
    test('links flat/house variants and excludes unrelated chawl neighbors', () {
      final ishit = {
        'id': '1',
        'epic_number': 'UXT8814329',
        'part_no': '164',
        'slnoinpart': 64928,
        'applicant_full_name_l1': 'Ishit Hemant Patil',
        'applicant_last_name_l1': 'Patil',
        'relation_full_name_l1': 'Shweta Patil',
        'house_number': 'BULD NO.35 FL.NO.526',
        'age': 18,
        'gender': 'M',
      };
      final ira = {
        'id': '2',
        'epic_number': 'UXT8814320',
        'part_no': '164',
        'slnoinpart': 64927,
        'applicant_full_name_l1': 'Ira Hemant Patil',
        'applicant_last_name_l1': 'Patil',
        'relation_full_name_l1': 'Hemant Patil',
        'relation_type': 'FTHR',
        'house_number': 'Flat 526, Budg no 35',
        'age': 18,
        'gender': 'F',
      };
      final iveta = {
        'id': '3',
        'epic_number': 'UXT8810001',
        'part_no': '164',
        'slnoinpart': 64119,
        'applicant_full_name_l1': 'Iveta Hemant Patil',
        'applicant_last_name_l1': 'Patil',
        'relation_full_name_l1': 'Hemant Patil',
        'relation_type': 'HSBN',
        'house_number': '',
        'age': 48,
        'gender': 'F',
      };
      final unrelatedFlat526 = {
        'id': '4',
        'epic_number': 'UXT8814999',
        'part_no': '164',
        'slnoinpart': 64889,
        'applicant_full_name_l1': 'Sudha Gangadhar Bokil',
        'applicant_last_name_l1': 'Bokil',
        'relation_full_name_l1': 'Gangadhar Bokil',
        'relation_type': 'HSBN',
        'house_number': '526',
        'age': 92,
        'gender': 'F',
      };

      final ishitFam = VoterService.extractFamilyMembersForVoter(
        ishit,
        [ishit, ira, iveta, unrelatedFlat526],
      );
      expect(ishitFam.map((m) => m['id']).toSet(), {'2', '3'});
      expect(VoterService.inferFamilyRelationKey(ishit, ira), 'sister');
      expect(VoterService.inferFamilyRelationKey(ishit, iveta), 'mother');

      // Chawl house '214' with unrelated surnames: only matching family links stay
      final sarubai = {
        'id': '10',
        'epic_number': 'AAA1',
        'part_no': '170',
        'slnoinpart': 65751,
        'applicant_full_name_l1': 'Sarubai Gunaji Adagale',
        'applicant_last_name_l1': 'Adagale',
        'relation_full_name_l1': 'Gunaji Adagale',
        'relation_type': 'HSBN',
        'house_number': '214',
        'age': 75,
        'gender': 'F',
      };
      final pramod = {
        'id': '11',
        'epic_number': 'AAA2',
        'part_no': '170',
        'slnoinpart': 65752,
        'applicant_full_name_l1': 'Pramod Gunaji Adagale',
        'applicant_last_name_l1': 'Adagale',
        'relation_full_name_l1': 'Gunaji Adagale',
        'relation_type': 'FTHR',
        'house_number': '214',
        'age': 48,
        'gender': 'M',
      };
      final strangerIn214 = {
        'id': '12',
        'epic_number': 'AAA3',
        'part_no': '170',
        'slnoinpart': 65900,
        'applicant_full_name_l1': 'Ramesh Tukaram Londhe',
        'applicant_last_name_l1': 'Londhe',
        'relation_full_name_l1': 'Tukaram Londhe',
        'relation_type': 'FTHR',
        'house_number': '214',
        'age': 45,
        'gender': 'M',
      };
      final chawlFam = VoterService.extractFamilyMembersForVoter(
        sarubai,
        [sarubai, pramod, strangerIn214],
      );
      expect(chawlFam.map((m) => m['id']).toList(), ['11']);
      expect(VoterService.inferFamilyRelationKey(sarubai, pramod), 'son');
    });

    test('builds 3-generation FAM-001 tree in DFS order matching Steps 1-6', () {
      final padekar = [
        {
          'id': 'p1', 'part_no': '2', 'slnoinpart': 1, 'house_number': '1004',
          'applicant_full_name_l1': 'Vishnu Shankar Padekar', 'age': 72, 'gender': 'M',
          'relation_full_name_l1': 'Shankar Padekar', 'relation_type': 'FTHR',
        },
        {
          'id': 'p2', 'part_no': '2', 'slnoinpart': 2, 'house_number': '1004',
          'applicant_full_name_l1': 'Kamalabai Vishnu Padekar', 'age': 67, 'gender': 'F',
          'relation_full_name_l1': 'Vishnu Padekar', 'relation_type': 'HSBN',
        },
        {
          'id': 'p3', 'part_no': '2', 'slnoinpart': 3, 'house_number': '1004',
          'applicant_full_name_l1': 'Narayan Vishnu Padekar', 'age': 47, 'gender': 'M',
          'relation_full_name_l1': 'Vishnu Padekar', 'relation_type': 'FTHR',
        },
        {
          'id': 'p4', 'part_no': '2', 'slnoinpart': 4, 'house_number': '1004',
          'applicant_full_name_l1': 'Sunita Narayan Padekar', 'age': 42, 'gender': 'F',
          'relation_full_name_l1': 'Narayan Padekar', 'relation_type': 'HSBN',
        },
        {
          'id': 'p5', 'part_no': '2', 'slnoinpart': 5, 'house_number': '1004',
          'applicant_full_name_l1': 'Rohan Narayan Padekar', 'age': 21, 'gender': 'M',
          'relation_full_name_l1': 'Narayan Padekar', 'relation_type': 'FTHR',
        },
        {
          'id': 'p6', 'part_no': '2', 'slnoinpart': 6, 'house_number': '1004',
          'applicant_full_name_l1': 'Pooja Narayan Padekar', 'age': 19, 'gender': 'F',
          'relation_full_name_l1': 'Narayan Padekar', 'relation_type': 'FTHR',
        },
        {
          'id': 'p7', 'part_no': '2', 'slnoinpart': 7, 'house_number': '1004',
          'applicant_full_name_l1': 'Ramesh Vishnu Padekar', 'age': 43, 'gender': 'M',
          'relation_full_name_l1': 'Vishnu Padekar', 'relation_type': 'FTHR',
        },
        {
          'id': 'p8', 'part_no': '2', 'slnoinpart': 8, 'house_number': '1004',
          'applicant_full_name_l1': 'Anita Ramesh Padekar', 'age': 38, 'gender': 'F',
          'relation_full_name_l1': 'Ramesh Padekar', 'relation_type': 'HSBN',
        },
      ];

      final trees = VoterService.buildFamilyTreesFromVoters(padekar);
      expect(trees.length, 1);
      expect(trees.first['family_code'], 'FAM-001');
      final members = List<Map<String, dynamic>>.from(trees.first['members'] as List);
      expect(members.map((m) => m['id']).toList(), [
        'p1', 'p2', 'p3', 'p4', 'p5', 'p6', 'p7', 'p8',
      ]);
      expect(members.map((m) => m['role_key']).toList(), [
        'head',
        'wife',
        'son',
        'daughter_in_law',
        'grandson',
        'granddaughter',
        'son',
        'daughter_in_law',
      ]);
      expect(members.map((m) => m['tree_level']).toList(), [1, 1, 2, 2, 3, 3, 2, 2]);
    });

    test('handles missing father (widow as Head) and both parents absent (eldest sibling as Head)', () {
      final base = <Map<String, dynamic>>[
        {
          'id': 'p2', 'part_no': '2', 'slnoinpart': 2, 'house_number': '1004',
          'applicant_full_name_l1': 'Kamalabai Vishnu Padekar', 'age': 67, 'gender': 'F',
          'relation_full_name_l1': 'Vishnu Padekar', 'relation_type': 'HSBN',
        },
        {
          'id': 'p3', 'part_no': '2', 'slnoinpart': 3, 'house_number': '1004',
          'applicant_full_name_l1': 'Narayan Vishnu Padekar', 'age': 47, 'gender': 'M',
          'relation_full_name_l1': 'Vishnu Padekar', 'relation_type': 'FTHR',
        },
        {
          'id': 'p4', 'part_no': '2', 'slnoinpart': 4, 'house_number': '1004',
          'applicant_full_name_l1': 'Sunita Narayan Padekar', 'age': 42, 'gender': 'F',
          'relation_full_name_l1': 'Narayan Padekar', 'relation_type': 'HSBN',
        },
        {
          'id': 'p5', 'part_no': '2', 'slnoinpart': 5, 'house_number': '1004',
          'applicant_full_name_l1': 'Rohan Narayan Padekar', 'age': 21, 'gender': 'M',
          'relation_full_name_l1': 'Narayan Padekar', 'relation_type': 'FTHR',
        },
        {
          'id': 'p7', 'part_no': '2', 'slnoinpart': 7, 'house_number': '1004',
          'applicant_full_name_l1': 'Ramesh Vishnu Padekar', 'age': 43, 'gender': 'M',
          'relation_full_name_l1': 'Vishnu Padekar', 'relation_type': 'FTHR',
        },
        {
          'id': 'p8', 'part_no': '2', 'slnoinpart': 8, 'house_number': '1004',
          'applicant_full_name_l1': 'Anita Ramesh Padekar', 'age': 38, 'gender': 'F',
          'relation_full_name_l1': 'Ramesh Padekar', 'relation_type': 'HSBN',
        },
      ];

      // Case 1: Father passed away -> Kamalabai is Head, Narayan & Ramesh are Sons
      final case1 = VoterService.buildFamilyTreesFromVoters(base);
      expect(case1.length, 1);
      final m1 = List<Map<String, dynamic>>.from(case1.first['members'] as List);
      expect(m1.first['id'], 'p2');
      expect(m1.first['role_key'], 'head');
      expect(
        {for (final m in m1) m['id']: m['role_key']},
        {
          'p2': 'head',
          'p3': 'son',
          'p4': 'daughter_in_law',
          'p5': 'grandson',
          'p7': 'son',
          'p8': 'daughter_in_law',
        },
      );

      // Case 2: Mother also absent -> Narayan is Head, Ramesh is Brother, Anita is Sister-in-Law
      final case2 = VoterService.buildFamilyTreesFromVoters(base.sublist(1));
      expect(case2.length, 1);
      final m2 = List<Map<String, dynamic>>.from(case2.first['members'] as List);
      expect(m2.first['id'], 'p3');
      expect(m2.first['role_key'], 'head');
      expect(
        {for (final m in m2) m['id']: m['role_key']},
        {
          'p3': 'head',
          'p4': 'wife',
          'p5': 'son',
          'p7': 'brother',
          'p8': 'sister_in_law',
        },
      );
    });

    test('familyGroupMatchesStrictSearch matches only exact Arun and excludes Varuna/Karuna', () {
      final arunFam = {
        'group_key': '1::patil::1',
        'members': [
          {
            'applicant_first_name_l1': 'Arun',
            'applicant_last_name_l1': 'Patil',
            'applicant_full_name_l1': 'Arun Ramesh Patil',
          },
        ],
      };
      final varunaFam = {
        'group_key': '1::patil::2',
        'members': [
          {
            'applicant_first_name_l1': 'Varuna',
            'applicant_last_name_l1': 'Patil',
            'applicant_full_name_l1': 'Varuna Arun Patil',
          },
        ],
      };
      final karunaFam = {
        'group_key': '1::deshmukh::1',
        'members': [
          {
            'applicant_first_name_l1': 'Karuna',
            'applicant_last_name_l1': 'Deshmukh',
            'applicant_full_name_l1': 'Karuna Vijay Deshmukh',
          },
        ],
      };

      expect(VoterService.familyGroupMatchesStrictSearch(arunFam, 'arun'), isTrue);
      expect(VoterService.familyGroupMatchesStrictSearch(varunaFam, 'arun'), isFalse);
      expect(VoterService.familyGroupMatchesStrictSearch(karunaFam, 'arun'), isFalse);
    });
  });

  group('Team RBAC & AppFeatureCatalog', () {
    test('normalizes team login IDs and strips internal suffix for display', () {
      expect(
        AppFeatureCatalog.normalizeLoginEmail('  Booth_01 '),
        'booth_01@team.voterpro.local',
      );
      expect(
        AppFeatureCatalog.normalizeLoginEmail('Agent@Example.com'),
        'agent@example.com',
      );
      expect(
        AppFeatureCatalog.displayLoginId('booth_01@team.voterpro.local'),
        'booth_01',
      );
      expect(
        AppFeatureCatalog.displayLoginId('admin@example.com'),
        'admin@example.com',
      );
      expect(
        AppFeatureCatalog.featureKeyForMobileRoute('tab:1:${AppRoutes.reports}'),
        'reports',
      );
      expect(
        AppFeatureCatalog.featureKeyForMobileRoute(AppRoutes.familyWise),
        'family_wise',
      );
    });

    test('enforces feature visibility from TenantConfig.allowedFeatures', () {
      final unrestricted = TenantConfig.fromRpcMap({
        'tenant_id': 't1',
        'name': 'Ward 27',
        'slug': 'ward-27',
        'role': 'TENANT_ADMIN',
        'allowed_features': null,
      });
      expect(unrestricted.hasFeature('dashboard'), isTrue);
      expect(unrestricted.hasFeature('family_wise'), isTrue);
      expect(unrestricted.canManageMembers, isTrue);

      final restricted = TenantConfig.fromRpcMap({
        'tenant_id': 't1',
        'name': 'Ward 27',
        'slug': 'ward-27',
        'role': 'OPERATOR',
        'allowed_features': ['search', 'family_wise'],
      });
      expect(restricted.canManageMembers, isFalse);
      expect(restricted.hasFeature('search'), isTrue);
      expect(restricted.hasFeature('family_wise'), isTrue);
      expect(restricted.hasFeature('dashboard'), isFalse);
      expect(restricted.hasFeature('booth_management'), isFalse);
      expect(restricted.firstAllowedFeatureKey(), 'search');

      final restrictedAdmin = TenantConfig.fromRpcMap({
        'tenant_id': 't1',
        'name': 'Ward 27',
        'slug': 'ward-27',
        'role': 'TENANT_ADMIN',
        'allowed_features': ['search'],
      });
      expect(restrictedAdmin.canManageMembers, isFalse);

      final manager = TenantConfig.fromRpcMap({
        'tenant_id': 't1',
        'name': 'Ward 27',
        'slug': 'ward-27',
        'role': 'MANAGER',
        'allowed_features': null,
      });
      expect(manager.canManageMembers, isFalse);

      final superAdmin = TenantConfig.fromRpcMap({
        'tenant_id': 't1',
        'name': 'Ward 27',
        'slug': 'ward-27',
        'role': 'SUPER_ADMIN',
        'allowed_features': ['search'],
      });
      expect(superAdmin.hasFeature('dashboard'), isTrue);
      expect(superAdmin.hasFeature('booth_management'), isTrue);
    });
  });

  group('Nagar bucket extraction from voter addresses', () {
    test('extracts English and Marathi Nagars cleanly and excludes municipal/road terms', () {
      final b1 = VoterService.extractNagarBucketFromRow({
        'v_address_l1': 'Flat 102, Sai Krupa Apt, Ganesh Nagar, Wadgaon Sheri, Pune',
        'v_address': 'फ्लॅट १०२, साई कृपा अपार्टमेंट, गणेश नगर, वडगाव शेरी, पुणे',
      });
      expect(b1, isNotNull);
      expect(b1!.key, 'ganeshnagar');
      expect(b1.labelEn, 'Ganesh Nagar');
      expect(b1.labelMr, 'गणेश नगर');

      final b2 = VoterService.extractNagarBucketFromRow({
        'v_address_l1': 'Plot 12, Ganeshnagar, Pune',
        'v_address': 'गणेशनगर, पुणे',
      });
      expect(b2, isNotNull);
      expect(b2!.key, 'ganeshnagar');

      final b3 = VoterService.extractNagarBucketFromRow({
        'v_address_l1': 'S.No 45/2 Behind Vitthal Mandir Shivaji Nagar Pune 411014',
        'v_address': 'स.नं. ४५/२ विठ्ठल मंदिर मागे शिवाजी नगर पुणे',
      });
      expect(b3, isNotNull);
      expect(b3!.key, 'shivajinagar');
      expect(b3.labelEn, 'Shivaji Nagar');
      expect(b3.labelMr, 'शिवाजी नगर');

      final b4 = VoterService.extractNagarBucketFromRow({
        'v_address_l1': 'Near Nagar Road, Kalyani Nagar, Pune',
      });
      expect(b4, isNotNull);
      expect(b4!.key, 'kalyaninagar');
      expect(b4.labelEn, 'Kalyani Nagar');

      final bNone = VoterService.extractNagarBucketFromRow({
        'v_address_l1': 'Mahanagar Palika Building, Nagar Road, Pune',
        'v_address': 'महानगरपालिका इमारत, नगर रोड, पुणे',
      });
      expect(bNone, isNull);
    });
  });

  group('Society / Building / Imarat bucket extraction from voter addresses', () {
    test('extracts English and Marathi societies, buildings, imarats and merges aliases', () {
      final s1 = VoterService.extractSocietyBucketFromRow({
        'v_address_l1': 'Flat 102, Sai Krupa Apt, Ganesh Nagar, Pune',
        'v_address': 'फ्लॅट १०२, साई कृपा अपार्टमेंट, गणेश नगर, पुणे',
      });
      expect(s1, isNotNull);
      expect(s1!.key, 'sai krupa apartment');
      expect(s1.labelEn, 'Sai Krupa Apt');
      expect(s1.labelMr, 'साई कृपा अपार्टमेंट');

      final s2 = VoterService.extractSocietyBucketFromRow({
        'v_address_l1': 'Flat 14, Sai Krupa Apartment Wing B, Pune',
      });
      expect(s2, isNotNull);
      expect(s2!.key, 'sai krupa apartment');

      final s3 = VoterService.extractSocietyBucketFromRow({
        'v_address_l1': 'Imarat No 4, Mahalaxmi Imarat, Kasba Peth',
        'v_address': 'इमारत क्र. ४, महालक्ष्मी इमारत, कसबा पेठ',
      });
      expect(s3, isNotNull);
      expect(s3!.key, 'mahalaxmi imarat');
      expect(s3.labelEn, 'Mahalaxmi Imarat');
      expect(s3.labelMr, 'महालक्ष्मी इमारत');

      final s4 = VoterService.extractSocietyBucketFromRow({
        'v_address_l1': 'Room 4, Shanti Niwas Chawl, Shivaji Nagar',
      });
      expect(s4, isNotNull);
      expect(s4!.key, 'shanti niwas chawl');

      final s5 = VoterService.extractSocietyBucketFromRow({
        'v_address_l1': 'No 12, Suraj Building No 2, Kothrud',
      });
      expect(s5, isNotNull);
      expect(s5!.key, 'suraj building');

      final sNone = VoterService.extractSocietyBucketFromRow({
        'v_address_l1': 'Bldg No 5, Lokmanya Nagar',
      });
      expect(sNone, isNull);

      // Marathi-only Nagar & Society addresses produce pure English labelEn & merge into English keys
      final mrOnlyNagar = VoterService.extractNagarBucketFromRow({
        'v_address': 'फ्लॅट १, गणेश नगर, पुणे',
        'v_address_l1': '',
      });
      expect(mrOnlyNagar, isNotNull);
      expect(mrOnlyNagar!.key, 'ganeshnagar');
      expect(L10nFormat.hasDevanagari(mrOnlyNagar.labelEn), isFalse);
      expect(mrOnlyNagar.labelEn, 'Ganesh Nagar');

      final mrOnlySoc = VoterService.extractSocietyBucketFromRow({
        'v_address': 'फ्लॅट १, साई कृपा अपार्टमेंट, पुणे',
        'v_address_l1': '',
      });
      expect(mrOnlySoc, isNotNull);
      expect(mrOnlySoc!.key, 'sai krupa apartment');
      expect(L10nFormat.hasDevanagari(mrOnlySoc.labelEn), isFalse);
      expect(mrOnlySoc.labelEn, 'Sai Krupa Apartment');
    });
  });

  group('VoterActionAndEditPanel.normalizeBirthdayIso', () {
    test('normalizes ISO, DMY, and Devanagari digits cleanly and rejects invalid dates', () {
      expect(VoterActionAndEditPanel.normalizeBirthdayIso(''), '');
      expect(VoterActionAndEditPanel.normalizeBirthdayIso('null'), '');
      expect(VoterActionAndEditPanel.normalizeBirthdayIso('1990-05-14'), '1990-05-14');
      expect(VoterActionAndEditPanel.normalizeBirthdayIso('14/05/1990'), '1990-05-14');
      expect(VoterActionAndEditPanel.normalizeBirthdayIso('5-9-1985'), '1985-09-05');
      expect(VoterActionAndEditPanel.normalizeBirthdayIso('१४/०५/१९९०'), '1990-05-14');

      expect(VoterActionAndEditPanel.normalizeBirthdayIso('31/02/1990'), isNull);
      expect(VoterActionAndEditPanel.normalizeBirthdayIso('1850-01-01'), isNull);
      expect(VoterActionAndEditPanel.normalizeBirthdayIso('not-a-date'), isNull);
    });
  });
}

