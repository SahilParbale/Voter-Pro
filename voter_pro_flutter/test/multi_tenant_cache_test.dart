import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voter_pro_flutter/services/cache_service.dart';
import 'package:voter_pro_flutter/tenant/models/tenant_config.dart';
import 'package:voter_pro_flutter/tenant/tenant_manager.dart';
import 'package:voter_pro_flutter/tenant/tenant_repository.dart';

class _FakeTenantRepository implements TenantRepository {
  List<TenantConfig> tenants;
  String? lastActiveTenantId;
  String? persistedUserId;
  String? persistedTenantId;
  Completer<List<TenantConfig>>? delayedTenants;

  _FakeTenantRepository({
    required this.tenants,
    this.lastActiveTenantId,
  });

  @override
  Future<List<TenantConfig>> fetchMyTenants() async {
    if (delayedTenants != null) {
      return delayedTenants!.future;
    }
    return tenants;
  }

  @override
  Future<String?> fetchLastActiveTenantId(String userId) async {
    return lastActiveTenantId;
  }

  @override
  Future<void> persistLastActiveTenant(String userId, String tenantId) async {
    persistedUserId = userId;
    persistedTenantId = tenantId;
    lastActiveTenantId = tenantId;
  }

  @override
  Future<Map<String, dynamic>?> fetchUserProfile(String userId) async => null;

  @override
  Future<List<Map<String, dynamic>>> listTeamMembers(String tenantId) async =>
      const [];

  @override
  Future<Map<String, dynamic>> createTeamMember({
    required String tenantId,
    required String loginId,
    required String password,
    required String fullName,
    String? mobileNumber,
    required String role,
    List<String>? allowedFeatures,
  }) async =>
      const {};

  @override
  Future<void> updateTeamMember({
    required String tenantId,
    required String targetUserId,
    required String fullName,
    String? mobileNumber,
    required String role,
    required String status,
    List<String>? allowedFeatures,
    String? newPassword,
  }) async {}

  @override
  Future<void> deleteTeamMember({
    required String tenantId,
    required String targetUserId,
  }) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final cache = CacheService.instance;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'vp_cache_v3:legacy_voters': '{"val":[]}',
      'voter_connect_user': '{"name":"legacy"}',
    });
    await cache.clearAll();
  });

  group('CacheService multi-tenant isolation & SWR', () {
    test('cleans legacy v1-v3 and insecure auth keys on first disk touch', () async {
      await cache.set(CacheService.dashboardStatsKey('t1'), {'total': 10});
      final prefs = await SharedPreferences.getInstance();

      expect(prefs.containsKey('vp_cache_v3:legacy_voters'), isFalse);
      expect(prefs.containsKey('voter_connect_user'), isFalse);
      expect(
        prefs.containsKey('vp_cache_v4:${CacheService.dashboardStatsKey('t1')}'),
        isTrue,
      );
    });

    test('isolates L1 and L2 entries per tenant namespace', () async {
      final t1Key = CacheService.votersPageKey('tenant-1', 'p:0');
      final t2Key = CacheService.votersPageKey('tenant-2', 'p:0');

      await cache.set(t1Key, [
        {'id': 'v1', 'name': 'Tenant One Voter'}
      ]);
      await cache.set(t2Key, [
        {'id': 'v2', 'name': 'Tenant Two Voter'}
      ]);

      await cache.invalidateTenant('tenant-1');

      final t1Hit = await cache.getWithMeta<List<dynamic>>(
        t1Key,
        (raw) => raw as List<dynamic>,
      );
      final t2Hit = await cache.getWithMeta<List<dynamic>>(
        t2Key,
        (raw) => raw as List<dynamic>,
      );

      expect(t1Hit, isNull);
      expect(t2Hit, isNotNull);
      expect((t2Hit!.value.first as Map)['id'], 'v2');
    });

    test('invalidateTenantVoterData clears voter caches while keeping booths', () async {
      const tid = 'tenant-a';
      await cache.set(CacheService.votersPageKey(tid, 'p:0'), [1]);
      await cache.set(CacheService.groupsPageKey(tid, 'surname', 'p:0'), [2]);
      await cache.set(CacheService.searchKey(tid, 's1'), [3]);
      await cache.set(CacheService.duplicatesKey(tid, 'p0'), {'groups': []});
      await cache.set(CacheService.dashboardStatsKey(tid), {'total_voters': 5});
      await cache.set(CacheService.boothsKey(tid), ['1', '2']);

      await cache.invalidateTenantVoterData(tid);

      expect(await cache.getWithMeta(CacheService.votersPageKey(tid, 'p:0'), (r) => r), isNull);
      expect(await cache.getWithMeta(CacheService.groupsPageKey(tid, 'surname', 'p:0'), (r) => r), isNull);
      expect(await cache.getWithMeta(CacheService.searchKey(tid, 's1'), (r) => r), isNull);
      expect(await cache.getWithMeta(CacheService.duplicatesKey(tid, 'p0'), (r) => r), isNull);
      expect(await cache.getWithMeta(CacheService.dashboardStatsKey(tid), (r) => r), isNull);

      final booths = await cache.getWithMeta<List<dynamic>>(
        CacheService.boothsKey(tid),
        (r) => r as List<dynamic>,
      );
      expect(booths?.value, ['1', '2']);
    });

    test('SWR serves stale value immediately and refreshes in background', () async {
      final key = CacheService.dashboardStatsKey('tenant-swr');
      await cache.set(
        key,
        {'count': 1},
        softTtl: Duration.zero,
        hardTtl: const Duration(minutes: 10),
      );

      final bgCompleter = Completer<Map<String, dynamic>>();
      var fetchCount = 0;

      final immediate = await cache.getOrFetch<Map<String, dynamic>>(
        key: key,
        softTtl: const Duration(minutes: 1),
        hardTtl: const Duration(minutes: 10),
        decode: (raw) => Map<String, dynamic>.from(raw as Map),
        fetcher: () async {
          fetchCount++;
          return {'count': 2};
        },
        onBackgroundUpdate: (fresh) {
          if (!bgCompleter.isCompleted) bgCompleter.complete(fresh);
        },
      );

      expect(immediate['count'], 1);
      final updated = await bgCompleter.future.timeout(const Duration(seconds: 2));
      expect(updated['count'], 2);
      expect(fetchCount, 1);

      final nextHit = await cache.getOrFetch<Map<String, dynamic>>(
        key: key,
        softTtl: const Duration(minutes: 1),
        hardTtl: const Duration(minutes: 10),
        decode: (raw) => Map<String, dynamic>.from(raw as Map),
        fetcher: () async {
          fetchCount++;
          return {'count': 3};
        },
      );
      expect(nextHit['count'], 2);
      expect(fetchCount, 1);
    });

    test('deduplicates concurrent in-flight fetches for same key', () async {
      final key = CacheService.searchKey('tenant-dedup', 'q');
      var fetchCalls = 0;

      Future<List<dynamic>> run() => cache.getOrFetch<List<dynamic>>(
            key: key,
            decode: (raw) => raw as List<dynamic>,
            fetcher: () async {
              fetchCalls++;
              await Future.delayed(const Duration(milliseconds: 30));
              return ['ok'];
            },
          );

      final results = await Future.wait(List.generate(5, (_) => run()));
      expect(fetchCalls, 1);
      for (final r in results) {
        expect(r, ['ok']);
      }
    });

    test('bounds L1 RAM cache to 200 entries via LRU eviction', () async {
      for (var i = 0; i < 230; i++) {
        await cache.set(
          CacheService.voterDetailKey('tenant-lru', 'v$i'),
          {'id': i},
          persistToDisk: false,
        );
      }
      expect(cache.memoryEntryCount, 200);
    });
  });

  group('TenantManager epoch & isolation', () {
    const t1 = TenantConfig(
      tenantId: 't1',
      name: 'Ward 1',
      slug: 'ward-1',
      role: 'TENANT_ADMIN',
    );
    const t2 = TenantConfig(
      tenantId: 't2',
      name: 'Ward 2',
      slug: 'ward-2',
      role: 'VIEWER',
    );
    const suspendedT3 = TenantConfig(
      tenantId: 't3',
      name: 'Ward 3 Suspended',
      slug: 'ward-3',
      status: 'suspended',
      role: 'TENANT_ADMIN',
    );

    test('loads active tenant, switches cleanly, and evicts old tenant L1 RAM', () async {
      final repo = _FakeTenantRepository(
        tenants: const [t1, t2, suspendedT3],
        lastActiveTenantId: 't1',
      );
      final manager = TenantManager(repository: repo, cache: cache);

      await manager.loadForUser('user-1');
      expect(manager.state.tenantId, 't1');
      expect(manager.state.epoch, 1);

      await cache.set(CacheService.votersPageKey('t1', 'p:0'), ['a'], persistToDisk: false);
      await cache.set(CacheService.votersPageKey('t2', 'p:0'), ['b'], persistToDisk: false);

      final switched = await manager.switchTenant('t2');
      expect(switched, isTrue);
      expect(manager.state.tenantId, 't2');
      expect(manager.state.epoch, 2);
      expect(repo.persistedTenantId, 't2');

      // t1 L1 RAM was evicted while t2 L1 RAM stays intact
      expect(await cache.getWithMeta(CacheService.votersPageKey('t1', 'p:0'), (r) => r), isNull);
      expect(await cache.getWithMeta(CacheService.votersPageKey('t2', 'p:0'), (r) => r), isNotNull);

      // Suspended tenant switch is denied without changing active tenant
      final denied = await manager.switchTenant('t3');
      expect(denied, isFalse);
      expect(manager.state.tenantId, 't2');
    });

    test('clear increments epoch and wipes L1 RAM', () async {
      final repo = _FakeTenantRepository(tenants: const [t1]);
      final manager = TenantManager(repository: repo, cache: cache);
      await manager.loadForUser('user-1');
      await cache.set(CacheService.dashboardStatsKey('t1'), {'n': 1}, persistToDisk: false);

      manager.clear();
      expect(manager.state.tenantId, isNull);
      expect(manager.state.epoch, 2);
      expect(cache.memoryEntryCount, 0);
    });
  });
}
