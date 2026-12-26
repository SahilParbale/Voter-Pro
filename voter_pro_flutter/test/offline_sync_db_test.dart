import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:voter_pro_flutter/providers/offline_sync_provider.dart';
import 'package:voter_pro_flutter/services/local_voter_db.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';

void main() {
  late Database rawDb;
  const tenantId = '00000000-0000-4000-8000-000000000099';

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    rawDb = await databaseFactory.openDatabase(inMemoryDatabasePath);
    await LocalVoterDb.instance.attachTestDatabase(tenantId, rawDb);
    await LocalVoterDb.instance.beginFullSnapshot(
      tenantId,
      totalVoters: 3,
      summaryVersion: 7,
    );
    await LocalVoterDb.instance.insertVoterChunk(tenantId, [
      {
        'id': 'v1',
        'tenant_id': tenantId,
        'slnoinpart': 1,
        'epic_number': 'ZKL1000001',
        'applicant_full_name': 'अरुण सुरेश पाटील',
        'applicant_full_name_l1': 'Arun Suresh Patil',
        'applicant_first_name': 'अरुण',
        'applicant_first_name_l1': 'Arun',
        'applicant_last_name': 'पाटील',
        'applicant_last_name_l1': 'Patil',
        'house_number': '101',
        'age': 42,
        'gender': 'M',
        'part_no': '12',
        'v_address': 'फ्लॅट १, साई कृपा अपार्टमेंट, गणेश नगर, पुणे',
        'v_address_l1': 'Flat 1, Sai Krupa Apt, Ganesh Nagar, Pune',
        'has_voted': false,
        'is_special': true,
        'birthday': '1984-05-14',
      },
      {
        'id': 'v2',
        'tenant_id': tenantId,
        'slnoinpart': 2,
        'epic_number': 'ZKL1000002',
        'applicant_full_name': 'वरुण अरुण पाटील',
        'applicant_full_name_l1': 'Varun Arun Patil',
        'applicant_first_name': 'वरुण',
        'applicant_first_name_l1': 'Varun',
        'applicant_last_name': 'पाटील',
        'applicant_last_name_l1': 'Patil',
        'house_number': '102',
        'age': 28,
        'gender': 'M',
        'part_no': '12',
        'v_address': 'गणेश नगर, पुणे',
        'v_address_l1': '',
        'has_voted': true,
        'favor_status': 'voted',
        'is_special': false,
      },
      {
        'id': 'v3',
        'tenant_id': tenantId,
        'slnoinpart': 3,
        'epic_number': 'ZKL1000003',
        'applicant_full_name': 'मीरा देशमुख',
        'applicant_full_name_l1': 'Meera Deshmukh',
        'applicant_first_name': 'मीरा',
        'applicant_first_name_l1': 'Meera',
        'applicant_last_name': 'देशमुख',
        'applicant_last_name_l1': 'Deshmukh',
        'house_number': '205',
        'age': 64,
        'gender': 'F',
        'part_no': '15',
        'v_address': 'शिवाजी नगर, पुणे',
        'v_address_l1': 'Shivaji Nagar, Pune',
        'has_voted': false,
        'is_special': false,
      },
    ]);
    await LocalVoterDb.instance.finishFullSnapshot(
      tenantId,
      totalVoters: 3,
      summaryVersion: 7,
      serverNow: DateTime.utc(2026, 12, 25, 10, 0),
    );
  });

  tearDown(() async {
    await LocalVoterDb.instance.deleteTenantDb(tenantId);
  });

  test('LocalVoterDb loads snapshot, computes stats, and executes strict local search', () async {
    expect(await LocalVoterDb.instance.isReadyForTenant(tenantId), isTrue);

    final stats = await LocalVoterDb.instance.getVoterStatistics(tenantId);
    expect(stats['total_voters'], 3);
    expect(stats['voted_count'], 1);
    expect(stats['special_count'], 1);

    // Strict name search matches Arun only, excluding Varun Arun Patil
    final arunResults = await LocalVoterDb.instance.searchVoters(
      tenantId,
      searchTerm: 'Arun',
    );
    expect(arunResults.map((r) => r['id']).toList(), ['v1']);

    // EPIC search
    final epicResults = await LocalVoterDb.instance.searchVoters(
      tenantId,
      searchTerm: 'ZKL1000003',
    );
    expect(epicResults.map((r) => r['id']).toList(), ['v3']);

    // Special & Birthday filters
    final specials = await LocalVoterDb.instance.getSpecialVotersPage(
      tenantId,
      filterType: 'is_special',
    );
    expect(specials.map((r) => r['id']).toList(), ['v1']);

    final birthdays = await LocalVoterDb.instance.getSpecialVotersPage(
      tenantId,
      filterType: 'birthday',
    );
    expect(birthdays.map((r) => r['id']).toList(), ['v1']);
  });

  test('LocalVoterDb aggregates Nagar & Society buckets and queues offline mutations cleanly', () async {
    final nagars = await LocalVoterDb.instance.getBucketGroupsPage(
      tenantId,
      isSociety: false,
    );
    // v1 & v2 merge into ganeshnagar (2 voters), v3 in shivajinagar (1 voter)
    expect(nagars.items.first['nagar_key'], 'ganeshnagar');
    expect(nagars.items.first['voter_count'], 2);
    expect(nagars.items.first['label_en'], 'Ganesh Nagar');

    final societies = await LocalVoterDb.instance.getBucketGroupsPage(
      tenantId,
      isSociety: true,
    );
    expect(societies.items.length, 1);
    expect(societies.items.first['society_key'], 'sai krupa apartment');

    // Local bulk vote update + outbox queue
    await LocalVoterDb.instance.applyLocalBulkVote(tenantId, ['v1'], true);
    await LocalVoterDb.instance.enqueueMutation(
      tenantId: tenantId,
      voterId: 'v1',
      opType: 'bulk_vote',
      payload: {
        'voter_ids': ['v1'],
        'has_voted': true,
      },
    );

    final statsAfter = await LocalVoterDb.instance.getVoterStatistics(tenantId);
    expect(statsAfter['voted_count'], 2);
    final pending = await LocalVoterDb.instance.getPendingMutations(tenantId);
    expect(pending.length, 1);
    expect(pending.first['op_type'], 'bulk_vote');

    // Family candidate query for part 12 surname Patil returns both v1 and v2
    final candidates = await LocalVoterDb.instance.getFamilyCandidateRows(
      tenantId,
      partNo: '12',
      lastNameEn: 'Patil',
    );
    expect(candidates.length, 2);

    // OfflineSyncState defaults to pre-download unready state on native targets
    const zeroState = OfflineSyncState(tenantId: tenantId);
    expect(zeroState.isReady, isFalse);
    expect(zeroState.progress, 0.0);

    // applyDeltaEdits merges patch updates, inserts new voters, and deletes rows
    await LocalVoterDb.instance.applyDeltaEdits(
      tenantId,
      [
        {
          'voter_id': 'v1',
          'op_type': 'upsert',
          'patch': {'mobile_number': '9876543210', 'is_special': false},
          'updated_at': '2026-12-25T11:00:00Z',
        },
        {
          'voter_id': 'v3',
          'op_type': 'delete',
          'patch': <String, dynamic>{},
          'updated_at': '2026-12-25T11:01:00Z',
        },
      ],
      serverNow: DateTime.utc(2026, 12, 25, 11, 2),
    );
    final updatedV1 = await LocalVoterDb.instance.getVoterById(tenantId, 'v1');
    expect(updatedV1?['mobile_number'], '9876543210');
    expect(updatedV1?['is_special'], isFalse);
    expect(await LocalVoterDb.instance.getVoterById(tenantId, 'v3'), isNull);

    // applyLocalBulkField updates by surname locally and returns matched IDs
    final bulkMatched = await LocalVoterDb.instance.applyLocalBulkField(
      tenantId,
      field: 'profession',
      value: 'Engineer',
      lastNames: ['Patil'],
    );
    expect(bulkMatched.toSet(), {'v1', 'v2'});
    final v2AfterBulk = await LocalVoterDb.instance.getVoterById(tenantId, 'v2');
    expect(v2AfterBulk?['profession'], 'Engineer');

    // Local family voting & duplicate queries run without server calls
    final famPage = await LocalVoterDb.instance.getFamilyVotingGroupsPage(
      tenantId,
      partNo: '12',
    );
    expect(famPage.items, isA<List<Map<String, dynamic>>>());

    final dupPage = await LocalVoterDb.instance.getDuplicateGroupsPage(tenantId);
    expect(dupPage['status'], 'OK');

    // Editing full name updates indexed first/last search tokens immediately
    await LocalVoterDb.instance.applyLocalVoterPatch(tenantId, 'v1', {
      'applicant_full_name': 'श्वेता सुरेश पाटील',
      'applicant_full_name_l1': 'Shweta Suresh Patil',
    });
    final byNewName = await LocalVoterDb.instance.searchVoters(
      tenantId,
      searchTerm: 'Shweta Suresh Patil',
    );
    expect(byNewName.map((r) => r['id']).toList(), ['v1']);
    final byOldName = await LocalVoterDb.instance.searchVoters(
      tenantId,
      searchTerm: 'Arun Suresh Patil',
    );
    expect(byOldName, isEmpty);

    // High-serial exact short token ("Ira Hemant Patil") is never truncated by
    // lower-serial substring noise ("Kiran" / "Hira") across any search API.
    final noiseRows = List.generate(1300, (idx) => {
          'id': 'noise_$idx',
          'tenant_id': tenantId,
          'slnoinpart': 100 + idx,
          'epic_number': 'NOISE$idx',
          'applicant_full_name': 'किरण पाटील',
          'applicant_full_name_l1': 'Kiran Patil',
          'applicant_first_name': 'किरण',
          'applicant_first_name_l1': 'Kiran',
          'applicant_last_name': 'पाटील',
          'applicant_last_name_l1': 'Patil',
          'part_no': '10',
          'mobile_number': '9000000000',
          'has_voted': false,
        });
    await LocalVoterDb.instance.insertVoterChunk(tenantId, [
      ...noiseRows,
      {
        'id': 'v_ira',
        'tenant_id': tenantId,
        'slnoinpart': 64927,
        'epic_number': 'UXT8814089',
        'applicant_full_name': 'इरा हेमंत पाटील',
        'applicant_full_name_l1': 'Ira Hemant Patil',
        'applicant_first_name': 'इरा',
        'applicant_first_name_l1': 'Ira',
        'applicant_last_name': 'पाटील',
        'applicant_last_name_l1': 'Patil',
        'part_no': '164',
        'mobile_number': '9811111111',
        'has_voted': false,
      },
    ]);

    final basicIra = await LocalVoterDb.instance.searchVoters(
      tenantId,
      searchTerm: 'ira hemant patil',
    );
    expect(basicIra.map((r) => r['id']).toList(), ['v_ira']);

    final advIra = await LocalVoterDb.instance.searchVotersAdvanced(
      tenantId,
      filters: const AdvancedSearchFilters(term: 'ira hemant patil'),
    );
    expect(advIra.map((r) => r['id']).toList(), ['v_ira']);

    final pendingIra = await LocalVoterDb.instance.getVotersByVotingStatusPage(
      tenantId,
      voted: false,
      searchTerm: 'ira hemant patil',
    );
    expect(pendingIra.items.map((r) => r['id']).toList(), ['v_ira']);

    final missingEduIra = await LocalVoterDb.instance.getVotersMissingFieldPage(
      tenantId,
      field: 'education',
      searchTerm: 'ira hemant patil',
    );
    expect(missingEduIra.items.map((r) => r['id']).toList(), ['v_ira']);

    final mobileIra = await LocalVoterDb.instance.getMobileVotersPage(
      tenantId,
      searchTerm: 'ira hemant patil',
    );
    expect(mobileIra.items.map((r) => r['id']).toList(), ['v_ira']);
  });
}

