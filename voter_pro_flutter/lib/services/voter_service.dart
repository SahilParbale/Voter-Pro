import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/constants.dart';
import 'package:voter_pro_flutter/services/cache_service.dart';

typedef QueryFilter = dynamic Function(dynamic query);

class AdvancedSearchFilters {
  final String? term;
  final String? lastName;
  final String? firstName;
  final String? middleName;
  final String? cardNo;
  final String? boothNo;
  final String? srNo;
  final int? ageFrom;
  final int? ageTo;
  final String? gender;
  final String? caste;
  final String? society;
  final String? nagar;
  final String? favour;
  final String? address;
  final String? groupColumn;
  final String? groupValue;
  final bool groupIlike;

  const AdvancedSearchFilters({
    this.term,
    this.lastName,
    this.firstName,
    this.middleName,
    this.cardNo,
    this.boothNo,
    this.srNo,
    this.ageFrom,
    this.ageTo,
    this.gender,
    this.caste,
    this.society,
    this.nagar,
    this.favour,
    this.address,
    this.groupColumn,
    this.groupValue,
    this.groupIlike = false,
  });

  AdvancedSearchFilters copyWith({String? term}) {
    return AdvancedSearchFilters(
      term: term ?? this.term,
      lastName: lastName,
      firstName: firstName,
      middleName: middleName,
      cardNo: cardNo,
      boothNo: boothNo,
      srNo: srNo,
      ageFrom: ageFrom,
      ageTo: ageTo,
      gender: gender,
      caste: caste,
      society: society,
      nagar: nagar,
      favour: favour,
      address: address,
      groupColumn: groupColumn,
      groupValue: groupValue,
      groupIlike: groupIlike,
    );
  }

  String cacheKeySignature() {
    return [
      term ?? '',
      lastName ?? '',
      firstName ?? '',
      middleName ?? '',
      cardNo ?? '',
      boothNo ?? '',
      srNo ?? '',
      ageFrom?.toString() ?? '',
      ageTo?.toString() ?? '',
      gender ?? '',
      caste ?? '',
      society ?? '',
      nagar ?? '',
      favour ?? '',
      address ?? '',
      groupColumn ?? '',
      groupValue ?? '',
      groupIlike.toString(),
    ].join('|');
  }

  bool get isEmpty =>
      (term == null || term!.isEmpty) &&
      (lastName == null || lastName!.isEmpty) &&
      (firstName == null || firstName!.isEmpty) &&
      (middleName == null || middleName!.isEmpty) &&
      (cardNo == null || cardNo!.isEmpty) &&
      (boothNo == null || boothNo!.isEmpty) &&
      (srNo == null || srNo!.isEmpty) &&
      ageFrom == null &&
      ageTo == null &&
      (gender == null || gender!.isEmpty || gender == 'Both' || gender == 'all') &&
      (caste == null || caste!.isEmpty) &&
      (society == null || society!.isEmpty) &&
      (nagar == null || nagar!.isEmpty) &&
      (favour == null || favour!.isEmpty) &&
      (address == null || address!.isEmpty) &&
      (groupColumn == null || groupColumn!.isEmpty);
}

class GroupSummaryPage {
  final List<Map<String, dynamic>> items;
  final int totalCount;
  final bool fromPrecomputedTable;
  final int? nextCursorCount;
  final int? nextCursorId;

  const GroupSummaryPage({
    required this.items,
    required this.totalCount,
    this.fromPrecomputedTable = true,
    this.nextCursorCount,
    this.nextCursorId,
  });
}

class DuplicateGroupPage {
  final String status;
  final int summaryVersion;
  final int? nextCursorCount;
  final int? nextCursorId;
  final List<Map<String, dynamic>> groups;

  const DuplicateGroupPage({
    required this.status,
    required this.summaryVersion,
    this.nextCursorCount,
    this.nextCursorId,
    required this.groups,
  });

  bool get isStaleCursor => status == 'CURSOR_STALE_SUMMARY_VERSION';
}

/// Generic keyset-cursor page container used across booth, family, allocation,
/// outreach, and problem list endpoints to avoid expensive SQL OFFSET scans.
class CursorMapPage {
  final List<Map<String, dynamic>> items;
  final int? nextCursorInt;
  final String? nextCursorText;
  final String? nextCursorSubText;
  final dynamic nextCursorId;

  const CursorMapPage({
    required this.items,
    this.nextCursorInt,
    this.nextCursorText,
    this.nextCursorSubText,
    this.nextCursorId,
  });

  bool hasMore(int pageSize) =>
      items.length >= pageSize && (nextCursorId != null || nextCursorText != null);
}

/// Tenant-aware Supabase voter service enforcing strict `tenant_id` scoping,
/// `tenant:{tenant_id}:...` L1/L2 caching with SWR, cursor pagination, and
/// idempotent retries on transient lock contention (`40P01` / `55P03`).
class VoterService {
  static const String listColumns =
      'id,tenant_id,slnoinpart,epic_number,applicant_full_name,applicant_full_name_l1,'
      'relation_full_name,relation_full_name_l1,relation_type,house_number,'
      'age,gender,v_address,v_address_l1,booth_address,booth_address_l1,'
      'ac_no,part_no,mobile_number,party_worker,visited_by,caste,nagar,society,'
      'education,profession,survey_status,favor_status,party,has_voted,'
      'is_dead,is_special,birthday';

  static final Random _rng = Random();

  final String tenantId;
  final SupabaseClient _supabase;
  final CacheService _cache;

  VoterService({
    String? tenantId,
    SupabaseClient? supabase,
    CacheService? cache,
  })  : tenantId = (tenantId == null || tenantId.isEmpty) ? kDefaultTenantId : tenantId,
        _supabase = supabase ?? Supabase.instance.client,
        _cache = cache ?? CacheService.instance;

  List<Map<String, dynamic>> _decodeList(dynamic raw) {
    return (raw as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  /// Retries strictly on transient deadlock (`40P01`) or lock timeout (`55P03`).
  Future<T> _withTransientRetry<T>(Future<T> Function() fn) async {
    const delays = [100, 300, 700];
    for (var attempt = 0; ; attempt++) {
      try {
        return await fn();
      } on PostgrestException catch (e) {
        final isTransient = e.code == '40P01' || e.code == '55P03';
        if (!isTransient || attempt >= delays.length) rethrow;
        final jitter = _rng.nextInt(60);
        await Future.delayed(Duration(milliseconds: delays[attempt] + jitter));
      }
    }
  }

  Future<List<Map<String, dynamic>>> fetchAllRows({
    String table = kVotersTable,
    String columns = listColumns,
    int pageSize = 1000,
    QueryFilter? filters,
    String? orderBy = 'slnoinpart',
    bool ascending = true,
  }) async {
    final int chunkSize = pageSize > 1000 ? 1000 : pageSize;
    final List<Map<String, dynamic>> allRows = [];
    int from = 0;
    int to = chunkSize - 1;

    while (true) {
      dynamic query = _supabase.from(table).select(columns).eq('tenant_id', tenantId);
      if (orderBy != null) {
        query = query.order(orderBy, ascending: ascending);
      }
      if (filters != null) {
        query = filters(query);
      }
      final response = await query.range(from, to);
      final chunk = List<Map<String, dynamic>>.from(response);
      if (chunk.isEmpty) break;
      allRows.addAll(chunk);
      if (chunk.length < chunkSize) break;
      from += chunkSize;
      to += chunkSize;
    }
    return allRows;
  }

  /// 50-row cursor/page fetch for voters scoped strictly to [tenantId].
  Future<List<Map<String, dynamic>>> fetchPage({
    required int page,
    int pageSize = 50,
    QueryFilter? filters,
    String orderBy = 'slnoinpart',
    bool ascending = true,
    bool forceRefresh = false,
    int? cursorOrderVal,
    String? cursorId,
  }) async {
    Future<List<Map<String, dynamic>>> runFetch() async {
      var query = _supabase.from(kVotersTable).select(listColumns).eq('tenant_id', tenantId);
      if (filters != null) {
        query = filters(query);
      }
      if (orderBy == 'slnoinpart' && ascending && cursorOrderVal != null && cursorId != null) {
        query = query.or(
          'slnoinpart.gt.$cursorOrderVal,and(slnoinpart.eq.$cursorOrderVal,id.gt.$cursorId)',
        );
        final response = await query
            .order('slnoinpart', ascending: true)
            .order('id', ascending: true)
            .limit(pageSize);
        return List<Map<String, dynamic>>.from(response);
      }
      final start = page * pageSize;
      final end = start + pageSize - 1;
      final response = await query
          .order(orderBy, ascending: ascending)
          .order('id', ascending: true)
          .range(start, end);
      return List<Map<String, dynamic>>.from(response);
    }

    if (filters != null) return runFetch();

    final cursorSig = cursorId != null ? 'c:$cursorOrderVal:$cursorId' : 'p:$page:$pageSize:$orderBy:$ascending';
    return _cache.getOrFetch<List<Map<String, dynamic>>>(
      key: CacheService.votersPageKey(tenantId, cursorSig),
      softTtl: const Duration(hours: 6),
      hardTtl: const Duration(days: 7),
      forceRefresh: forceRefresh,
      fetcher: runFetch,
      decode: _decodeList,
    );
  }

  Future<void> prefetchVotersNextPage({
    required int nextPage,
    int pageSize = 50,
    int? cursorOrderVal,
    String? cursorId,
  }) async {
    try {
      await fetchPage(
        page: nextPage,
        pageSize: pageSize,
        cursorOrderVal: cursorOrderVal,
        cursorId: cursorId,
      );
    } catch (_) {}
  }

  Future<List<Map<String, dynamic>>> searchVoters({
    required String searchTerm,
    int pageSize = 50,
    int page = 0,
    String orderBy = 'slnoinpart',
    bool forceRefresh = false,
  }) async {
    final safeSearchTerm = searchTerm.replaceAll(',', '').trim();
    if (safeSearchTerm.isEmpty) {
      return fetchPage(
        page: page,
        pageSize: pageSize,
        orderBy: orderBy,
        forceRefresh: forceRefresh,
      );
    }

    return _cache.getOrFetch<List<Map<String, dynamic>>>(
      key: CacheService.searchKey(
        tenantId,
        'basic:${safeSearchTerm.toLowerCase()}:$page:$pageSize:$orderBy',
      ),
      softTtl: const Duration(hours: 6),
      hardTtl: const Duration(days: 3),
      forceRefresh: forceRefresh,
      decode: _decodeList,
      fetcher: () async {
        final start = page * pageSize;
        final end = start + pageSize - 1;
        final response = await _supabase
            .from(kVotersTable)
            .select(listColumns)
            .eq('tenant_id', tenantId)
            .or(
              'applicant_full_name.ilike.*$safeSearchTerm*,'
              'applicant_full_name_l1.ilike.*$safeSearchTerm*,'
              'epic_number.ilike.*$safeSearchTerm*,'
              'mobile_number.ilike.*$safeSearchTerm*',
            )
            .order(orderBy, ascending: true)
            .order('id', ascending: true)
            .range(start, end);
        return List<Map<String, dynamic>>.from(response);
      },
    );
  }

  Future<List<Map<String, dynamic>>> searchVotersAdvanced({
    required AdvancedSearchFilters filters,
    int pageSize = 50,
    int page = 0,
    String orderBy = 'slnoinpart',
    bool ascending = true,
    bool forceRefresh = false,
  }) async {
    return _cache.getOrFetch<List<Map<String, dynamic>>>(
      key: CacheService.searchKey(
        tenantId,
        'adv:${filters.cacheKeySignature()}:$page:$pageSize:$orderBy:$ascending',
      ),
      softTtl: const Duration(hours: 6),
      hardTtl: const Duration(days: 3),
      forceRefresh: forceRefresh,
      decode: _decodeList,
      fetcher: () async {
        final start = page * pageSize;
        final end = start + pageSize - 1;

        var query = _supabase.from(kVotersTable).select(listColumns).eq('tenant_id', tenantId);

        if (filters.groupColumn != null &&
            filters.groupColumn!.isNotEmpty &&
            filters.groupValue != null) {
          final col = filters.groupColumn!;
          final val = filters.groupValue!;
          if (val == 'Others') {
            query = query.or('$col.is.null,$col.eq.');
          } else if (filters.groupIlike) {
            query = query.ilike(col, '%$val%');
          } else if (col == 'v_address') {
            final escaped = val.replaceAll('"', '\\"');
            query = query.or('v_address.eq."$escaped",v_address_l1.eq."$escaped"');
          } else {
            query = query.eq(col, val);
          }
        }

        if (filters.term != null && filters.term!.isNotEmpty) {
          final st = filters.term!.trim();
          if (st.isNotEmpty) {
            query = query.or(
              'applicant_full_name.ilike.*$st*,'
              'applicant_full_name_l1.ilike.*$st*,'
              'epic_number.ilike.*$st*,'
              'v_address.ilike.*$st*,'
              'v_address_l1.ilike.*$st*,'
              'part_no.ilike.*$st*',
            );
          }
        }

        if (filters.lastName != null && filters.lastName!.isNotEmpty) {
          final ln = filters.lastName!;
          query = query.or(
            'applicant_full_name.ilike.$ln%,applicant_full_name.ilike.% $ln%,'
            'applicant_full_name_l1.ilike.$ln%,applicant_full_name_l1.ilike.% $ln%',
          );
        }

        if (filters.firstName != null && filters.firstName!.isNotEmpty) {
          final fn = filters.firstName!;
          query = query.or(
            'applicant_full_name.ilike.$fn %,applicant_full_name.ilike.$fn,'
            'applicant_full_name_l1.ilike.$fn %,applicant_full_name_l1.ilike.$fn',
          );
        }

        if (filters.middleName != null && filters.middleName!.isNotEmpty) {
          final mn = filters.middleName!;
          query = query.or(
            'applicant_full_name.ilike.*$mn*,applicant_full_name_l1.ilike.*$mn*',
          );
        }

        if (filters.cardNo != null && filters.cardNo!.isNotEmpty) {
          query = query.ilike('epic_number', '%${filters.cardNo}%');
        }

        if (filters.boothNo != null && filters.boothNo!.isNotEmpty) {
          query = query.eq('part_no', filters.boothNo!);
        }

        if (filters.srNo != null && filters.srNo!.isNotEmpty) {
          final srParts = filters.srNo!
              .split(',')
              .map((s) => s.trim())
              .where((s) => int.tryParse(s) != null)
              .toList();
          if (srParts.isNotEmpty) {
            final conditions = srParts.map((sr) => 'slnoinpart.eq.$sr').join(',');
            query = query.or(conditions);
          }
        }

        if (filters.ageFrom != null && filters.ageFrom! > 0) {
          query = query.gte('age', filters.ageFrom!);
        }
        if (filters.ageTo != null && filters.ageTo! > 0) {
          query = query.lte('age', filters.ageTo!);
        }

        if (filters.gender != null &&
            filters.gender!.isNotEmpty &&
            filters.gender != 'Both' &&
            filters.gender != 'all') {
          final g = filters.gender!.trim().toUpperCase();
          if (g == 'M' || g == 'MALE') {
            query = query.or('gender.eq.M,gender.eq.Male');
          } else if (g == 'F' || g == 'FEMALE') {
            query = query.or('gender.eq.F,gender.eq.Female');
          } else if (g == 'O' || g == 'OTHER') {
            query = query.or('gender.eq.O,gender.eq.Other,gender.eq.इतर');
          } else {
            query = query.eq('gender', filters.gender!);
          }
        }

        if (filters.caste != null && filters.caste!.isNotEmpty) {
          query = query.ilike('caste', '%${filters.caste}%');
        }
        if (filters.society != null && filters.society!.isNotEmpty) {
          query = query.ilike('society', '%${filters.society}%');
        }
        if (filters.nagar != null && filters.nagar!.isNotEmpty) {
          query = query.ilike('nagar', '%${filters.nagar}%');
        }
        if (filters.favour != null && filters.favour!.isNotEmpty) {
          query = query.ilike('favor_status', '%${filters.favour}%');
        }
        if (filters.address != null && filters.address!.isNotEmpty) {
          query = query.ilike('v_address', '%${filters.address}%');
        }

        final response = await query
            .order(orderBy, ascending: ascending)
            .order('id', ascending: true)
            .range(start, end);

        return List<Map<String, dynamic>>.from(response);
      },
    );
  }

  Future<List<Map<String, dynamic>>> getSpecialVotersPage({
    required String filterType,
    String searchTerm = '',
    int page = 0,
    int pageSize = 50,
    bool forceRefresh = false,
  }) async {
    final safeTerm = searchTerm.replaceAll(',', '').trim();
    return _cache.getOrFetch<List<Map<String, dynamic>>>(
      key: CacheService.votersPageKey(
        tenantId,
        'special:$filterType:${safeTerm.toLowerCase()}:$page:$pageSize',
      ),
      softTtl: const Duration(minutes: 15),
      hardTtl: const Duration(hours: 24),
      forceRefresh: forceRefresh,
      decode: _decodeList,
      fetcher: () async {
        final start = page * pageSize;
        final end = start + pageSize - 1;
        var query = _supabase.from(kVotersTable).select(listColumns).eq('tenant_id', tenantId);

        switch (filterType) {
          case 'dead':
            query = query.eq('is_dead', true);
            break;
          case 'birthday':
            query = query.not('birthday', 'is', null);
            break;
          case 'visited':
            query = query
                .not('survey_status', 'is', null)
                .neq('survey_status', '')
                .neq('survey_status', 'pending');
            break;
          case 'nonvoters':
            query = query.or('favor_status.is.null,favor_status.neq.voted');
            break;
          case 'partyworker':
            query = query.not('party_worker', 'is', null).neq('party_worker', '');
            break;
          case 'favourwise':
            query = query.not('favor_status', 'is', null).neq('favor_status', '');
            break;
          case 'mobile':
            query = query.not('mobile_number', 'is', null).neq('mobile_number', '');
            break;
          case 'is_special':
            query = query.eq('is_special', true);
            break;
          default:
            return [];
        }

        if (safeTerm.isNotEmpty) {
          query = query.or(
            'applicant_full_name.ilike.*$safeTerm*,'
            'applicant_full_name_l1.ilike.*$safeTerm*,'
            'epic_number.ilike.*$safeTerm*,'
            'mobile_number.ilike.*$safeTerm*',
          );
        }

        final orderCol = filterType == 'is_special' ? 'applicant_full_name' : 'slnoinpart';
        final response = await query
            .order(orderCol, ascending: true)
            .order('id', ascending: true)
            .range(start, end);
        return List<Map<String, dynamic>>.from(response);
      },
    );
  }

  /// Complete duplicate-group cursor pagination bound to `summary_version`
  /// (eliminates boundary splits; cleanly restarts if `summary_version` drifts).
  Future<DuplicateGroupPage> getDuplicateGroupsPage({
    int? expectedSummaryVersion,
    int? cursorCount,
    int? cursorId,
    int limit = 25,
    bool forceRefresh = false,
  }) async {
    final cursorSig = cursorId == null
        ? 'ver:${expectedSummaryVersion ?? 0}:p0:$limit'
        : 'ver:${expectedSummaryVersion ?? 0}:c:$cursorCount:$cursorId:$limit';

    final raw = await _cache.getOrFetch<Map<String, dynamic>>(
      key: CacheService.duplicatesKey(tenantId, cursorSig),
      softTtl: const Duration(minutes: 15),
      hardTtl: const Duration(hours: 24),
      forceRefresh: forceRefresh,
      decode: (cached) => Map<String, dynamic>.from(cached as Map),
      fetcher: () async {
        try {
          final resp = await _supabase.rpc('get_tenant_duplicate_groups_cursor', params: {
            'p_tenant_id': tenantId,
            'p_expected_summary_version': expectedSummaryVersion,
            'p_cursor_count': cursorCount,
            'p_cursor_id': cursorId,
            'p_limit': limit,
          });
          return Map<String, dynamic>.from(resp as Map);
        } on PostgrestException catch (e) {
          final isMissingRpc =
              e.code == 'PGRST202' || e.message.contains('get_tenant_duplicate_groups_cursor');
          if (!isMissingRpc) rethrow;

          // Fallback before M5 deploys get_tenant_duplicate_groups_cursor:
          try {
            var q = _supabase
                .from('voter_duplicate_groups')
                .select('id,duplicate_key,display_name_mr,display_name_en,display_relation_mr,display_relation_en,gender,age_min,age_max,confidence,voter_count')
                .eq('tenant_id', tenantId);
            if (cursorCount != null && cursorId != null) {
              q = q.or('voter_count.lt.$cursorCount,and(voter_count.eq.$cursorCount,id.gt.$cursorId)');
            }
            final groupsRows = List<Map<String, dynamic>>.from(
              await q.order('voter_count', ascending: false).order('id', ascending: true).limit(limit),
            );
            if (groupsRows.isEmpty) {
              return {'status': 'OK', 'summary_version': 1, 'groups': []};
            }
            final gIds = groupsRows.map((g) => g['id']).toList();
            final memberRows = List<Map<String, dynamic>>.from(
              await _supabase
                  .from('voter_duplicate_group_members')
                  .select('group_id,voter_id')
                  .eq('tenant_id', tenantId)
                  .inFilter('group_id', gIds),
            );
            final vIds = memberRows.map((m) => m['voter_id'].toString()).toSet().toList();
            final voterRows = vIds.isEmpty
                ? <Map<String, dynamic>>[]
                : List<Map<String, dynamic>>.from(
                    await _supabase
                        .from(kVotersTable)
                        .select(listColumns)
                        .eq('tenant_id', tenantId)
                        .inFilter('id', vIds),
                  );
            final vById = {for (final v in voterRows) v['id'].toString(): v};
            final mByG = <dynamic, List<Map<String, dynamic>>>{};
            for (final m in memberRows) {
              final vr = vById[m['voter_id'].toString()];
              if (vr != null) mByG.putIfAbsent(m['group_id'], () => []).add(vr);
            }
            final hydrated = groupsRows.map((g) => {
                  ...g,
                  'members': mByG[g['id']] ?? <Map<String, dynamic>>[],
                }).toList();
            final last = groupsRows.last;
            return {
              'status': 'OK',
              'summary_version': 1,
              'next_cursor_count': last['voter_count'],
              'next_cursor_id': last['id'],
              'groups': hydrated,
            };
          } on PostgrestException {
            // Final pre-M3 legacy fallback
            final legacy = await getDuplicateVotersPage(page: 0, pageSize: 50, forceRefresh: forceRefresh);
            return {'status': 'LEGACY', 'summary_version': 1, 'groups': legacy};
          }
        }
      },
    );

    final groupsList = ((raw['groups'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    return DuplicateGroupPage(
      status: (raw['status'] ?? 'OK').toString(),
      summaryVersion: (raw['summary_version'] as num?)?.toInt() ?? 1,
      nextCursorCount: (raw['next_cursor_count'] as num?)?.toInt(),
      nextCursorId: (raw['next_cursor_id'] as num?)?.toInt(),
      groups: groupsList,
    );
  }

  /// Legacy 50-row RPC helper kept only for pre-M3 fallback.
  Future<List<Map<String, dynamic>>> getDuplicateVotersPage({
    int page = 0,
    int pageSize = 50,
    bool forceRefresh = false,
  }) async {
    return _cache.getOrFetch<List<Map<String, dynamic>>>(
      key: CacheService.duplicatesKey(tenantId, 'legacy:$page:$pageSize'),
      softTtl: const Duration(minutes: 15),
      hardTtl: const Duration(hours: 24),
      forceRefresh: forceRefresh,
      decode: _decodeList,
      fetcher: () async {
        final start = page * pageSize;
        final end = start + pageSize - 1;
        final response = await _supabase.rpc('get_duplicate_voters').range(start, end);
        return List<Map<String, dynamic>>.from(response as List);
      },
    );
  }

  Future<int> getVoterCount({
    QueryFilter? filters,
    bool forceRefresh = false,
  }) async {
    if (filters != null) {
      final voters = await fetchAllRows(filters: filters);
      return voters.length;
    }

    final stats = await getVoterStatistics(forceRefresh: forceRefresh);
    final total = (stats['total_voters'] as num?)?.toInt();
    if (total != null && total > 0) return total;

    return _supabase
        .from(kVotersTable)
        .count(CountOption.exact)
        .eq('tenant_id', tenantId);
  }

  /// Voting counts use the short `15s` Network-First / fresh policy (never long-stale!).
  Future<int> getVotedVoterCount({bool forceRefresh = false}) async {
    return _cache.getOrFetch<int>(
      key: CacheService.votersPageKey(tenantId, 'voted_count'),
      softTtl: const Duration(seconds: 15),
      hardTtl: const Duration(minutes: 2),
      forceRefresh: forceRefresh,
      persistToDisk: false,
      decode: (raw) => (raw as num).toInt(),
      fetcher: () async {
        try {
          final stats = await getVoterStatistics(forceRefresh: true);
          final vc = stats['voted_count'];
          if (vc != null) return (vc as num).toInt();
        } catch (_) {}
        return _supabase
            .from(kVotersTable)
            .count(CountOption.exact)
            .eq('tenant_id', tenantId)
            .or('has_voted.eq.true,favor_status.eq.voted');
      },
    );
  }

  /// Polling / survey status update (routes through RPC when M5 is active;
  /// uses retry on transient `40P01`/`55P03`).
  Future<void> markPollStatus(
    String id, {
    bool? hasVoted,
    String? favorStatus,
    String? surveyStatus,
    String? mobileNumber,
    bool? isSpecial,
  }) async {
    await _withTransientRetry(() async {
      try {
        await _supabase.rpc('mark_voter_poll_status', params: {
          'p_tenant_id': tenantId,
          'p_voter_id': id,
          'p_has_voted': hasVoted,
          'p_favor_status': favorStatus,
          'p_survey_status': surveyStatus,
          'p_mobile_number': mobileNumber,
          'p_is_special': isSpecial,
        });
      } on PostgrestException catch (e) {
        final isMissingRpc = e.code == 'PGRST202' || e.message.contains('mark_voter_poll_status');
        if (!isMissingRpc) rethrow;
        final patch = <String, dynamic>{};
        if (hasVoted != null) patch['has_voted'] = hasVoted;
        if (favorStatus != null) patch['favor_status'] = favorStatus;
        if (surveyStatus != null) patch['survey_status'] = surveyStatus;
        if (mobileNumber != null) patch['mobile_number'] = mobileNumber;
        if (isSpecial != null) patch['is_special'] = isSpecial;
        if (patch.isNotEmpty) {
          await _supabase.from(kVotersTable).update(patch).eq('tenant_id', tenantId).eq('id', id);
        }
      }
    });
    await _cache.invalidate(CacheService.voterDetailKey(tenantId, id));
    await _cache.invalidateByPrefix('tenant:$tenantId:dashboard:');
    await _cache.invalidateByPrefix('tenant:$tenantId:voters:');
  }

  Future<void> updateVoter(String id, Map<String, dynamic> data) async {
    await _withTransientRetry(() async {
      try {
        await _supabase.rpc('update_tenant_voter', params: {
          'p_tenant_id': tenantId,
          'p_voter_id': id,
          'p_payload': data,
        });
      } on PostgrestException catch (e) {
        final isMissingRpc = e.code == 'PGRST202' || e.message.contains('update_tenant_voter');
        if (!isMissingRpc) rethrow;
        await _supabase.from(kVotersTable).update(data).eq('tenant_id', tenantId).eq('id', id);
      }
    });
    await _cache.invalidateTenantVoterData(tenantId);
  }

  Future<void> insertVoter(Map<String, dynamic> data) async {
    final payload = Map<String, dynamic>.from(data);
    await _withTransientRetry(() async {
      try {
        await _supabase.rpc('insert_tenant_voter', params: {
          'p_tenant_id': tenantId,
          'p_payload': payload,
        });
      } on PostgrestException catch (e) {
        final isMissingRpc = e.code == 'PGRST202' || e.message.contains('insert_tenant_voter');
        if (!isMissingRpc) rethrow;
        await _supabase.from(kVotersTable).insert({...payload, 'tenant_id': tenantId});
      }
    });
    await _cache.invalidateTenantVoterData(tenantId);
  }

  Future<void> deleteVoter(String id) async {
    await _withTransientRetry(() async {
      try {
        await _supabase.rpc('delete_tenant_voter', params: {
          'p_tenant_id': tenantId,
          'p_voter_id': id,
        });
      } on PostgrestException catch (e) {
        final isMissingRpc = e.code == 'PGRST202' || e.message.contains('delete_tenant_voter');
        if (!isMissingRpc) rethrow;
        await _supabase.from(kVotersTable).delete().eq('tenant_id', tenantId).eq('id', id);
      }
    });
    await _cache.invalidateTenantVoterData(tenantId);
  }

  Future<Map<String, dynamic>?> getVoterById(
    String id, {
    bool forceRefresh = false,
  }) async {
    return _cache.getOrFetch<Map<String, dynamic>?>(
      key: CacheService.voterDetailKey(tenantId, id),
      softTtl: const Duration(hours: 6),
      hardTtl: const Duration(days: 7),
      forceRefresh: forceRefresh,
      fetcher: () async {
        final response = await _supabase
            .from(kVotersTable)
            .select()
            .eq('tenant_id', tenantId)
            .eq('id', id)
            .maybeSingle();
        return response == null ? null : Map<String, dynamic>.from(response);
      },
      decode: (raw) => raw == null ? null : Map<String, dynamic>.from(raw as Map),
    );
  }

  /// Dashboard stats with SWR (`softTtl = 60s`, `hardTtl = 15m`).
  Future<Map<String, dynamic>> getVoterStatistics({
    bool forceRefresh = false,
    void Function(Map<String, dynamic>)? onBackgroundUpdate,
  }) async {
    try {
      return await _cache.getOrFetch<Map<String, dynamic>>(
        key: CacheService.dashboardStatsKey(tenantId),
        softTtl: const Duration(seconds: 60),
        hardTtl: const Duration(minutes: 15),
        forceRefresh: forceRefresh,
        onBackgroundUpdate: onBackgroundUpdate,
        decode: (raw) => Map<String, dynamic>.from(raw as Map),
        fetcher: () async {
          try {
            final res = await _supabase.rpc('get_tenant_dashboard_stats', params: {
              'p_tenant_id': tenantId,
            });
            final m = Map<String, dynamic>.from(res as Map);
            final nested = (m['stats'] is Map)
                ? Map<String, dynamic>.from(m['stats'] as Map)
                : <String, dynamic>{};
            return {
              ...nested,
              'total_voters': m['total_voters'] ?? nested['total_voters'] ?? 0,
              'voted_count': m['voted_count'],
              'special_count': m['special_count'],
              'duplicate_group_count': m['duplicate_group_count'],
              'summary_version': m['summary_version'] ?? 1,
            };
          } on PostgrestException catch (e) {
            final isMissing = e.code == 'PGRST202' || e.message.contains('get_tenant_dashboard_stats');
            if (!isMissing) rethrow;
            final response = await _supabase.rpc('get_voter_statistics');
            return Map<String, dynamic>.from(response as Map);
          }
        },
      );
    } catch (_) {
      return {
        'total_voters': 0,
        'age_groups': <String, int>{},
        'gender_groups': <String, int>{},
      };
    }
  }

  Future<List<dynamic>> getDistinctPartNumbers({bool forceRefresh = false}) async {
    try {
      return await _cache.getOrFetch<List<dynamic>>(
        key: CacheService.boothsKey(tenantId),
        softTtl: const Duration(hours: 6),
        hardTtl: const Duration(days: 7),
        forceRefresh: forceRefresh,
        decode: (raw) => List<dynamic>.from(raw as List),
        fetcher: () async {
          try {
            final response = await _supabase.rpc('get_tenant_part_numbers', params: {
              'p_tenant_id': tenantId,
            });
            return List<dynamic>.from(response as List);
          } on PostgrestException catch (e) {
            final isMissing = e.code == 'PGRST202' || e.message.contains('get_tenant_part_numbers');
            if (!isMissing) rethrow;
            final response = await _supabase.rpc('get_distinct_part_numbers');
            return List<dynamic>.from(response as List);
          }
        },
      );
    } catch (_) {
      return [];
    }
  }

  static String resolveGroupType(String rpcFunction) {
    switch (rpcFunction) {
      case 'get_lastname_counts':
      case 'get_last_names_with_counts':
        return 'last_name';
      case 'get_house_number_counts':
      case 'get_house_number_counts_by_ac':
        return 'house_number';
      case 'get_address_counts':
        return 'address';
      case 'get_part_no_counts':
        return 'part_no';
      case 'get_caste_counts':
      case 'get_caste_with_counts':
        return 'caste';
      case 'get_education_counts':
        return 'education';
      case 'get_nagar_counts':
        return 'nagar';
      case 'get_profession_counts':
        return 'profession';
      case 'get_society_counts':
        return 'society';
      default:
        return rpcFunction.replaceAll('get_', '').replaceAll('_counts', '');
    }
  }

  /// 50-row cursor/paged query on `public.voter_group_summaries` scoped by [tenantId],
  /// with SWR (`15m` soft / `24h` hard).
  Future<GroupSummaryPage> getGroupSummariesPage({
    required String groupType,
    String partNo = 'all',
    String searchQuery = '',
    int page = 0,
    int pageSize = 50,
    int? cursorCount,
    int? cursorId,
    String? fallbackRpcFunction,
    String fallbackItemKey = 'item',
    String fallbackCountKey = 'count',
    bool forceRefresh = false,
  }) async {
    final normalizedPart = (partNo.isEmpty || partNo == 'all') ? 'ALL' : partNo;
    final safeSearch = searchQuery.replaceAll(',', ' ').trim();
    final cursorSig = cursorId != null
        ? '$normalizedPart:${safeSearch.toLowerCase()}:c:$cursorCount:$cursorId:$pageSize'
        : '$normalizedPart:${safeSearch.toLowerCase()}:p:$page:$pageSize';

    final raw = await _cache.getOrFetch<Map<String, dynamic>>(
      key: CacheService.groupsPageKey(tenantId, groupType, cursorSig),
      softTtl: const Duration(minutes: 15),
      hardTtl: const Duration(hours: 24),
      forceRefresh: forceRefresh,
      decode: (cached) => Map<String, dynamic>.from(cached as Map),
      fetcher: () async {
        try {
          var query = _supabase
              .from('voter_group_summaries')
              .select('id, item_key, item_label, item_label_en, voter_count')
              .eq('tenant_id', tenantId)
              .eq('group_type', groupType)
              .eq('part_no', normalizedPart);

          if (safeSearch.isNotEmpty) {
            query = query.or(
              'item_label.ilike.*$safeSearch*,'
              'item_label_en.ilike.*$safeSearch*,'
              'item_key.ilike.*$safeSearch*',
            );
          }

          if (cursorCount != null && cursorId != null) {
            final filtered = query.or(
              'voter_count.lt.$cursorCount,and(voter_count.eq.$cursorCount,id.gt.$cursorId)',
            );
            final rows = List<Map<String, dynamic>>.from(
              await filtered
                  .order('voter_count', ascending: false)
                  .order('id', ascending: true)
                  .limit(pageSize),
            );
            final last = rows.isNotEmpty ? rows.last : null;
            return {
              'items': rows,
              'total_count': null,
              'next_cursor_count': last?['voter_count'],
              'next_cursor_id': last?['id'],
              'from_precomputed': true,
            };
          }

          final start = page * pageSize;
          final end = start + pageSize - 1;
          final response = await query
              .order('voter_count', ascending: false)
              .order('id', ascending: true)
              .range(start, end)
              .count(CountOption.exact);

          final rows = List<Map<String, dynamic>>.from(response.data);
          final last = rows.isNotEmpty ? rows.last : null;
          return {
            'items': rows,
            'total_count': response.count,
            'next_cursor_count': last?['voter_count'],
            'next_cursor_id': last?['id'],
            'from_precomputed': true,
          };
        } on PostgrestException catch (e) {
          final isMissing = e.code == 'PGRST205' ||
              e.code == '42703' ||
              e.message.contains('voter_group_summaries');
          if (!isMissing || fallbackRpcFunction == null) rethrow;

          final rawList = await callCachedRpcList(
            fallbackRpcFunction,
            forceRefresh: forceRefresh,
          );
          final filtered = normalizedPart == 'ALL'
              ? rawList
              : rawList.where((r) => r['part_no']?.toString() == normalizedPart).toList();

          final Map<String, Map<String, dynamic>> aggregate = {};
          for (final row in filtered) {
            var itemKey = (row[fallbackItemKey]?.toString() ?? '').trim();
            if (itemKey.isEmpty) itemKey = 'Others';
            final mrLabel = (row['${fallbackItemKey}_mr']?.toString() ?? '').trim();
            final enLabel = (row['${fallbackItemKey}_en']?.toString() ?? '').trim();
            final count = int.tryParse(
                  row[fallbackCountKey]?.toString() ??
                      row['voter_count']?.toString() ??
                      row['count']?.toString() ??
                      '1',
                ) ??
                1;

            final existing = aggregate[itemKey];
            if (existing == null) {
              aggregate[itemKey] = {
                'item_key': mrLabel.isNotEmpty ? mrLabel : itemKey,
                'item_label': mrLabel.isNotEmpty ? mrLabel : itemKey,
                'item_label_en': enLabel.isNotEmpty ? enLabel : null,
                'voter_count': count,
              };
            } else {
              existing['voter_count'] = (existing['voter_count'] as int) + count;
            }
          }

          var items = aggregate.values.toList()
            ..sort((a, b) => (b['voter_count'] as int).compareTo(a['voter_count'] as int));
          if (safeSearch.isNotEmpty) {
            final q = safeSearch.toLowerCase();
            items = items.where((g) {
              final l = (g['item_label']?.toString() ?? '').toLowerCase();
              final el = (g['item_label_en']?.toString() ?? '').toLowerCase();
              return l.contains(q) || el.contains(q);
            }).toList();
          }

          final total = items.length;
          final start = page * pageSize;
          final end = start + pageSize - 1;
          final paged = start >= total
              ? <Map<String, dynamic>>[]
              : items.sublist(start, (end + 1).clamp(0, total));

          return {
            'items': paged,
            'total_count': total,
            'from_precomputed': false,
          };
        }
      },
    );

    final itemsRaw = (raw['items'] as List?) ?? const [];
    final items = itemsRaw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    return GroupSummaryPage(
      items: items,
      totalCount: (raw['total_count'] as num?)?.toInt() ?? items.length,
      fromPrecomputedTable: raw['from_precomputed'] == true,
      nextCursorCount: (raw['next_cursor_count'] as num?)?.toInt(),
      nextCursorId: (raw['next_cursor_id'] as num?)?.toInt(),
    );
  }

  Future<void> prefetchGroupSummariesNextPage({
    required String groupType,
    String partNo = 'all',
    String searchQuery = '',
    required int nextPage,
    int pageSize = 50,
    int? cursorCount,
    int? cursorId,
  }) async {
    try {
      await getGroupSummariesPage(
        groupType: groupType,
        partNo: partNo,
        searchQuery: searchQuery,
        page: nextPage,
        pageSize: pageSize,
        cursorCount: cursorCount,
        cursorId: cursorId,
      );
    } catch (_) {}
  }

  /// Masked member directory for active tenant (omits personal email & mobile for non-admins).
  Future<List<Map<String, dynamic>>> getTenantMemberDirectory({
    bool forceRefresh = false,
  }) async {
    return _cache.getOrFetch<List<Map<String, dynamic>>>(
      key: 'tenant:$tenantId:members:dir',
      softTtl: const Duration(minutes: 2),
      hardTtl: const Duration(minutes: 15),
      forceRefresh: forceRefresh,
      decode: _decodeList,
      fetcher: () async {
        try {
          final res = await _supabase.rpc('get_tenant_member_directory', params: {
            'p_tenant_id': tenantId,
          });
          return List<Map<String, dynamic>>.from(res as List);
        } on PostgrestException catch (e) {
          final isMissing = e.code == 'PGRST202' || e.message.contains('get_tenant_member_directory');
          if (!isMissing) rethrow;
          return const [];
        }
      },
    );
  }

  /// Fetches tenant support queries using Network-First `15s` cache.
  Future<List<Map<String, dynamic>>> getTenantQueries({
    bool forceRefresh = true,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return [];

    return _cache.getOrFetch<List<Map<String, dynamic>>>(
      key: 'tenant:$tenantId:queries:$userId',
      softTtl: const Duration(seconds: 15),
      hardTtl: const Duration(minutes: 2),
      forceRefresh: forceRefresh,
      persistToDisk: false,
      decode: _decodeList,
      fetcher: () async {
        final rows = await _supabase
            .from('queries')
            .select()
            .eq('tenant_id', tenantId)
            .order('created_at', ascending: false);
        return List<Map<String, dynamic>>.from(rows);
      },
    );
  }

  Future<void> submitTenantQuery({
    required String title,
    required String category,
    required String priority,
    required String description,
    required String userName,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('Authenticated session required.');
    }

    await _supabase.from('queries').insert({
      'tenant_id': tenantId,
      'user_id': userId,
      'user_name': userName,
      'title': title.trim(),
      'category': category,
      'priority': priority,
      'description': description.trim(),
      'status': 'Under Review',
    });
    await _cache.invalidateByPrefix('tenant:$tenantId:queries:');
  }

  Future<List<Map<String, dynamic>>> callCachedRpcList(
    String rpcName, {
    Duration ttl = const Duration(days: 7),
    bool forceRefresh = false,
  }) async {
    return _cache.getOrFetch<List<Map<String, dynamic>>>(
      key: 'tenant:$tenantId:rpc:$rpcName',
      softTtl: const Duration(minutes: 15),
      hardTtl: ttl,
      forceRefresh: forceRefresh,
      decode: _decodeList,
      fetcher: () async {
        const pageSize = 1000;
        final List<Map<String, dynamic>> allRows = [];
        int from = 0;
        while (true) {
          final response = await _supabase
              .rpc(rpcName)
              .range(from, from + pageSize - 1);
          final chunk = List<Map<String, dynamic>>.from(response as List);
          if (chunk.isEmpty) break;
          allRows.addAll(chunk);
          if (chunk.length < pageSize) break;
          from += pageSize;
        }
        return allRows;
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Booth Management (Precomputed Stats + Keyset Cursors + 75% Prefetch)
  // ---------------------------------------------------------------------------

  Future<Map<String, dynamic>> getBoothVotingStats({
    String partNo = 'all',
    bool forceRefresh = false,
  }) async {
    final normPart = (partNo.isEmpty || partNo == 'all') ? 'ALL' : partNo.trim();
    return _cache.getOrFetch<Map<String, dynamic>>(
      key: 'tenant:$tenantId:dashboard:booth_stats:$normPart',
      softTtl: const Duration(seconds: 20),
      hardTtl: const Duration(minutes: 5),
      forceRefresh: forceRefresh,
      decode: (raw) => Map<String, dynamic>.from(raw as Map),
      fetcher: () async {
        final res = await _supabase.rpc('get_tenant_booth_voting_stats', params: {
          'p_tenant_id': tenantId,
          'p_part_no': normPart,
        });
        return Map<String, dynamic>.from(res as Map);
      },
    );
  }

  Future<CursorMapPage> getVotersByVotingStatusPage({
    required bool voted,
    String partNo = 'all',
    String searchTerm = '',
    int? cursorSlno,
    String? cursorId,
    int page = 0,
    int pageSize = 50,
    bool forceRefresh = false,
  }) async {
    final safeTerm = searchTerm.replaceAll(',', '').trim();
    final normPart = (partNo.isEmpty || partNo == 'all') ? 'ALL' : partNo.trim();
    final cursorSig = cursorId != null
        ? 'c:$cursorSlno:$cursorId'
        : 'p:$page:$pageSize';

    final raw = await _cache.getOrFetch<Map<String, dynamic>>(
      key: CacheService.votersPageKey(
        tenantId,
        'voted:$voted:$normPart:${safeTerm.toLowerCase()}:$cursorSig:$pageSize',
      ),
      softTtl: const Duration(seconds: 20),
      hardTtl: const Duration(minutes: 10),
      forceRefresh: forceRefresh,
      decode: (cached) => Map<String, dynamic>.from(cached as Map),
      fetcher: () async {
        try {
          final resp = await _supabase.rpc('get_tenant_booth_voters_cursor', params: {
            'p_tenant_id': tenantId,
            'p_voted': voted,
            'p_part_no': normPart,
            'p_search': safeTerm,
            'p_cursor_slno': cursorSlno,
            'p_cursor_id': cursorId,
            'p_limit': pageSize,
          });
          return Map<String, dynamic>.from(resp as Map);
        } on PostgrestException catch (e) {
          final missingRpc =
              e.code == 'PGRST202' || e.message.contains('get_tenant_booth_voters_cursor');
          if (!missingRpc) rethrow;

          final start = page * pageSize;
          final end = start + pageSize - 1;
          var q = _supabase
              .from(kVotersTable)
              .select(listColumns)
              .eq('tenant_id', tenantId);
          if (voted) {
            q = q.or('has_voted.eq.true,favor_status.eq.voted');
          } else {
            q = q.or('has_voted.is.null,has_voted.eq.false').or('favor_status.is.null,favor_status.neq.voted');
          }
          if (normPart != 'ALL') {
            q = q.eq('part_no', normPart);
          }
          if (safeTerm.isNotEmpty) {
            q = q.or(
              'applicant_full_name.ilike.*$safeTerm*,'
              'applicant_full_name_l1.ilike.*$safeTerm*,'
              'epic_number.ilike.*$safeTerm*,'
              'mobile_number.ilike.*$safeTerm*',
            );
          }
          final rows = List<Map<String, dynamic>>.from(
            await q.order('slnoinpart', ascending: true).order('id', ascending: true).range(start, end),
          );
          final last = rows.isNotEmpty ? rows.last : null;
          return {
            'items': rows,
            'next_cursor_slno': last?['slnoinpart'],
            'next_cursor_id': last?['id'],
          };
        }
      },
    );

    final itemsRaw = (raw['items'] as List?) ?? const [];
    return CursorMapPage(
      items: itemsRaw.map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      nextCursorInt: (raw['next_cursor_slno'] as num?)?.toInt(),
      nextCursorId: raw['next_cursor_id']?.toString(),
    );
  }

  Future<void> prefetchBoothVotersNextPage({
    required bool voted,
    String partNo = 'all',
    String searchTerm = '',
    int? cursorSlno,
    String? cursorId,
    required int nextPage,
    int pageSize = 50,
  }) async {
    try {
      await getVotersByVotingStatusPage(
        voted: voted,
        partNo: partNo,
        searchTerm: searchTerm,
        cursorSlno: cursorSlno,
        cursorId: cursorId,
        page: nextPage,
        pageSize: pageSize,
      );
    } catch (_) {}
  }

  Future<List<Map<String, dynamic>>> getVotersByVotingStatus({
    required bool voted,
    String partNo = 'all',
    String searchTerm = '',
    int page = 0,
    int pageSize = 50,
    bool forceRefresh = false,
  }) async {
    final res = await getVotersByVotingStatusPage(
      voted: voted,
      partNo: partNo,
      searchTerm: searchTerm,
      page: page,
      pageSize: pageSize,
      forceRefresh: forceRefresh,
    );
    return res.items;
  }

  Future<int> bulkMarkVotersVoted(
    List<String> voterIds, {
    bool hasVoted = true,
  }) async {
    if (voterIds.isEmpty) return 0;
    final res = await _withTransientRetry(() async {
      final resp = await _supabase.rpc('bulk_mark_voters_voted', params: {
        'p_tenant_id': tenantId,
        'p_voter_ids': voterIds,
        'p_has_voted': hasVoted,
      });
      return Map<String, dynamic>.from(resp as Map);
    });
    for (final id in voterIds) {
      await _cache.invalidate(CacheService.voterDetailKey(tenantId, id));
    }
    await _cache.invalidateByPrefix('tenant:$tenantId:dashboard:');
    await _cache.invalidateByPrefix('tenant:$tenantId:voters:');
    await _cache.invalidateByPrefix('tenant:$tenantId:family_voting:');
    return (res['updated_count'] as num?)?.toInt() ?? 0;
  }

  Future<CursorMapPage> getFamilyVotingGroupsPage({
    String partNo = 'all',
    String searchQuery = '',
    int? cursorTotal,
    String? cursorPart,
    String? cursorHouse,
    int pageSize = 30,
    bool forceRefresh = false,
  }) async {
    final normPart = (partNo.isEmpty || partNo == 'all') ? 'ALL' : partNo.trim();
    final safeSearch = searchQuery.trim();
    final cursorSig = cursorHouse != null
        ? 'c:$cursorTotal:$cursorPart:$cursorHouse'
        : 'p0:$pageSize';

    final raw = await _cache.getOrFetch<Map<String, dynamic>>(
      key: 'tenant:$tenantId:family_voting:$normPart:${safeSearch.toLowerCase()}:$cursorSig',
      softTtl: const Duration(minutes: 1),
      hardTtl: const Duration(minutes: 15),
      forceRefresh: forceRefresh,
      persistToDisk: !kIsWeb,
      decode: (cached) => Map<String, dynamic>.from(cached as Map),
      fetcher: () async {
        final res = await _supabase.rpc('get_tenant_family_voting_groups', params: {
          'p_tenant_id': tenantId,
          'p_part_no': normPart,
          'p_search': safeSearch,
          'p_cursor_total': cursorTotal,
          'p_cursor_part': cursorPart,
          'p_cursor_house': cursorHouse,
          'p_limit': pageSize,
        });
        return Map<String, dynamic>.from(res as Map);
      },
    );

    final groups = (raw['groups'] as List?) ?? const [];
    return CursorMapPage(
      items: groups.map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      nextCursorInt: (raw['next_cursor_total'] as num?)?.toInt(),
      nextCursorText: raw['next_cursor_part']?.toString(),
      nextCursorSubText: raw['next_cursor_house']?.toString(),
      nextCursorId: raw['next_cursor_house']?.toString(),
    );
  }

  Future<void> prefetchFamilyVotingNextPage({
    String partNo = 'all',
    String searchQuery = '',
    int? cursorTotal,
    String? cursorPart,
    String? cursorHouse,
    int pageSize = 30,
  }) async {
    try {
      await getFamilyVotingGroupsPage(
        partNo: partNo,
        searchQuery: searchQuery,
        cursorTotal: cursorTotal,
        cursorPart: cursorPart,
        cursorHouse: cursorHouse,
        pageSize: pageSize,
      );
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // Election Management (Precomputed First Names + Keyset Cursors + Prefetch)
  // ---------------------------------------------------------------------------

  Future<CursorMapPage> getFirstNameCountsPage({
    String search = '',
    int? cursorCount,
    int? cursorId,
    int limit = 50,
    bool forceRefresh = false,
  }) async {
    final q = search.trim();
    final cursorSig = cursorId != null ? 'c:$cursorCount:$cursorId' : 'p0:$limit';
    final raw = await _cache.getOrFetch<Map<String, dynamic>>(
      key: 'tenant:$tenantId:first_names:${q.toLowerCase()}:$cursorSig:$limit',
      softTtl: const Duration(minutes: 15),
      hardTtl: const Duration(hours: 24),
      forceRefresh: forceRefresh,
      decode: (cached) => Map<String, dynamic>.from(cached as Map),
      fetcher: () async {
        try {
          final res = await _supabase.rpc('get_tenant_first_name_counts_cursor', params: {
            'p_tenant_id': tenantId,
            'p_search': q,
            'p_cursor_count': cursorCount,
            'p_cursor_id': cursorId,
            'p_limit': limit,
          });
          final rows = List<Map<String, dynamic>>.from(res as List);
          final last = rows.isNotEmpty ? rows.last : null;
          return {
            'items': rows,
            'next_cursor_count': last?['voter_count'],
            'next_cursor_id': last?['id'],
          };
        } on PostgrestException catch (e) {
          final missingRpc =
              e.code == 'PGRST202' || e.message.contains('get_tenant_first_name_counts_cursor');
          if (!missingRpc) rethrow;

          final res = await _supabase.rpc('get_tenant_first_name_counts', params: {
            'p_tenant_id': tenantId,
            'p_search': q,
            'p_limit': limit,
          });
          final rows = List<Map<String, dynamic>>.from(res as List);
          return {'items': rows, 'next_cursor_count': null, 'next_cursor_id': null};
        }
      },
    );

    final itemsRaw = (raw['items'] as List?) ?? const [];
    return CursorMapPage(
      items: itemsRaw.map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      nextCursorInt: (raw['next_cursor_count'] as num?)?.toInt(),
      nextCursorId: (raw['next_cursor_id'] as num?)?.toInt(),
    );
  }

  Future<void> prefetchFirstNameCountsNextPage({
    String search = '',
    int? cursorCount,
    int? cursorId,
    int limit = 50,
  }) async {
    try {
      await getFirstNameCountsPage(
        search: search,
        cursorCount: cursorCount,
        cursorId: cursorId,
        limit: limit,
      );
    } catch (_) {}
  }

  Future<CursorMapPage> getVotersMissingFieldPage({
    required String field,
    String partNo = 'all',
    String searchTerm = '',
    String? cursorName,
    String? cursorId,
    int page = 0,
    int pageSize = 50,
    bool forceRefresh = false,
  }) async {
    if (field != 'education' && field != 'profession') {
      throw ArgumentError('Unsupported allocation field: $field');
    }
    final safeTerm = searchTerm.replaceAll(',', '').trim();
    final normPart = (partNo.isEmpty || partNo == 'all') ? 'ALL' : partNo.trim();
    final cursorSig = cursorId != null ? 'c:$cursorName:$cursorId' : 'p:$page';

    final raw = await _cache.getOrFetch<Map<String, dynamic>>(
      key: 'tenant:$tenantId:missing:$field:$normPart:${safeTerm.toLowerCase()}:$cursorSig:$pageSize',
      softTtl: const Duration(minutes: 2),
      hardTtl: const Duration(minutes: 15),
      forceRefresh: forceRefresh,
      decode: (cached) => Map<String, dynamic>.from(cached as Map),
      fetcher: () async {
        try {
          final resp = await _supabase.rpc('get_tenant_voters_missing_field_cursor', params: {
            'p_tenant_id': tenantId,
            'p_field': field,
            'p_part_no': normPart,
            'p_search': safeTerm,
            'p_cursor_name': cursorName,
            'p_cursor_id': cursorId,
            'p_limit': pageSize,
          });
          return Map<String, dynamic>.from(resp as Map);
        } on PostgrestException catch (e) {
          final missingRpc = e.code == 'PGRST202' ||
              e.message.contains('get_tenant_voters_missing_field_cursor');
          if (!missingRpc) rethrow;

          final start = page * pageSize;
          final end = start + pageSize - 1;
          var q = _supabase
              .from(kVotersTable)
              .select(listColumns)
              .eq('tenant_id', tenantId)
              .or('$field.is.null,$field.eq.');
          if (normPart != 'ALL') q = q.eq('part_no', normPart);
          if (safeTerm.isNotEmpty) {
            q = q.or(
              'applicant_full_name.ilike.*$safeTerm*,'
              'applicant_full_name_l1.ilike.*$safeTerm*,'
              'epic_number.ilike.*$safeTerm*',
            );
          }
          final rows = List<Map<String, dynamic>>.from(
            await q.order('applicant_full_name', ascending: true).order('id', ascending: true).range(start, end),
          );
          final last = rows.isNotEmpty ? rows.last : null;
          return {
            'items': rows,
            'next_cursor_name': last?['applicant_full_name'] ?? '',
            'next_cursor_id': last?['id'],
          };
        }
      },
    );

    final itemsRaw = (raw['items'] as List?) ?? const [];
    return CursorMapPage(
      items: itemsRaw.map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      nextCursorText: raw['next_cursor_name']?.toString(),
      nextCursorId: raw['next_cursor_id']?.toString(),
    );
  }

  Future<void> prefetchMissingFieldNextPage({
    required String field,
    String partNo = 'all',
    String searchTerm = '',
    String? cursorName,
    String? cursorId,
    required int nextPage,
    int pageSize = 50,
  }) async {
    try {
      await getVotersMissingFieldPage(
        field: field,
        partNo: partNo,
        searchTerm: searchTerm,
        cursorName: cursorName,
        cursorId: cursorId,
        page: nextPage,
        pageSize: pageSize,
      );
    } catch (_) {}
  }

  Future<CursorMapPage> getMobileVotersPage({
    String partNo = 'all',
    String searchTerm = '',
    bool onlyWithMobile = true,
    int? cursorSlno,
    String? cursorId,
    int page = 0,
    int pageSize = 50,
    bool forceRefresh = false,
  }) async {
    final safeTerm = searchTerm.replaceAll(',', '').trim();
    final normPart = (partNo.isEmpty || partNo == 'all') ? 'ALL' : partNo.trim();
    final cursorSig = cursorId != null ? 'c:$cursorSlno:$cursorId' : 'p:$page';

    final raw = await _cache.getOrFetch<Map<String, dynamic>>(
      key: 'tenant:$tenantId:mobile:$onlyWithMobile:$normPart:${safeTerm.toLowerCase()}:$cursorSig:$pageSize',
      softTtl: const Duration(minutes: 5),
      hardTtl: const Duration(hours: 2),
      forceRefresh: forceRefresh,
      decode: (cached) => Map<String, dynamic>.from(cached as Map),
      fetcher: () async {
        try {
          final resp = await _supabase.rpc('get_tenant_mobile_voters_cursor', params: {
            'p_tenant_id': tenantId,
            'p_part_no': normPart,
            'p_search': safeTerm,
            'p_only_mobile': onlyWithMobile,
            'p_cursor_slno': cursorSlno,
            'p_cursor_id': cursorId,
            'p_limit': pageSize,
          });
          return Map<String, dynamic>.from(resp as Map);
        } on PostgrestException catch (e) {
          final missingRpc =
              e.code == 'PGRST202' || e.message.contains('get_tenant_mobile_voters_cursor');
          if (!missingRpc) rethrow;
          final rows = (onlyWithMobile && safeTerm.isEmpty && normPart == 'ALL')
              ? await getSpecialVotersPage(filterType: 'mobile', page: page, pageSize: pageSize)
              : await searchVotersAdvanced(
                  filters: AdvancedSearchFilters(
                    term: safeTerm.isEmpty ? null : safeTerm,
                    boothNo: normPart == 'ALL' ? null : normPart,
                  ),
                  page: page,
                  pageSize: pageSize,
                );
          final filtered = onlyWithMobile
              ? rows.where((v) => (v['mobile_number']?.toString().trim() ?? '').isNotEmpty).toList()
              : rows;
          final last = filtered.isNotEmpty ? filtered.last : null;
          return {
            'items': filtered,
            'next_cursor_slno': last?['slnoinpart'],
            'next_cursor_id': last?['id'],
          };
        }
      },
    );

    final itemsRaw = (raw['items'] as List?) ?? const [];
    return CursorMapPage(
      items: itemsRaw.map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      nextCursorInt: (raw['next_cursor_slno'] as num?)?.toInt(),
      nextCursorId: raw['next_cursor_id']?.toString(),
    );
  }

  Future<void> prefetchMobileVotersNextPage({
    String partNo = 'all',
    String searchTerm = '',
    bool onlyWithMobile = true,
    int? cursorSlno,
    String? cursorId,
    required int nextPage,
    int pageSize = 50,
  }) async {
    try {
      await getMobileVotersPage(
        partNo: partNo,
        searchTerm: searchTerm,
        onlyWithMobile: onlyWithMobile,
        cursorSlno: cursorSlno,
        cursorId: cursorId,
        page: nextPage,
        pageSize: pageSize,
      );
    } catch (_) {}
  }

  Future<List<Map<String, dynamic>>> getFavourCounts({
    String partNo = 'all',
    bool forceRefresh = false,
  }) async {
    final normPart = (partNo.isEmpty || partNo == 'all') ? 'ALL' : partNo.trim();
    return _cache.getOrFetch<List<Map<String, dynamic>>>(
      key: 'tenant:$tenantId:favour_counts:$normPart',
      softTtl: const Duration(minutes: 2),
      hardTtl: const Duration(minutes: 30),
      forceRefresh: forceRefresh,
      decode: _decodeList,
      fetcher: () async {
        final res = await _supabase.rpc('get_tenant_favour_counts', params: {
          'p_tenant_id': tenantId,
          'p_part_no': normPart,
        });
        return List<Map<String, dynamic>>.from(res as List);
      },
    );
  }

  Future<int> bulkAllocateVoterField({
    required String field,
    required String value,
    List<String>? voterIds,
    List<String>? lastNames,
    List<String>? firstNames,
  }) async {
    final res = await _withTransientRetry(() async {
      final resp = await _supabase.rpc('bulk_allocate_voter_field', params: {
        'p_tenant_id': tenantId,
        'p_field': field,
        'p_value': value.trim(),
        'p_voter_ids': (voterIds == null || voterIds.isEmpty) ? null : voterIds,
        'p_last_names': (lastNames == null || lastNames.isEmpty) ? null : lastNames,
        'p_first_names': (firstNames == null || firstNames.isEmpty) ? null : firstNames,
      });
      return Map<String, dynamic>.from(resp as Map);
    });
    await _cache.invalidateTenantVoterData(tenantId);
    await _cache.invalidateByPrefix('tenant:$tenantId:favour_counts:');
    await _cache.invalidateByPrefix('tenant:$tenantId:first_names:');
    await _cache.invalidateByPrefix('tenant:$tenantId:missing:');
    await _cache.invalidateByPrefix('tenant:$tenantId:mobile:');
    return (res['updated_count'] as num?)?.toInt() ?? 0;
  }

  Future<CursorMapPage> getPrabhagProblemsPage({
    String status = 'ALL',
    String? cursorCreatedAt,
    String? cursorId,
    int pageSize = 30,
    bool forceRefresh = true,
  }) async {
    final normStatus = status.trim().isEmpty ? 'ALL' : status.trim();
    final cursorSig = cursorId != null ? 'c:$cursorCreatedAt:$cursorId' : 'p0:$pageSize';
    final raw = await _cache.getOrFetch<Map<String, dynamic>>(
      key: 'tenant:$tenantId:prabhag_problems:$normStatus:$cursorSig',
      softTtl: const Duration(seconds: 15),
      hardTtl: const Duration(minutes: 5),
      forceRefresh: forceRefresh,
      persistToDisk: false,
      decode: (cached) => Map<String, dynamic>.from(cached as Map),
      fetcher: () async {
        try {
          final resp = await _supabase.rpc('get_tenant_prabhag_problems_cursor', params: {
            'p_tenant_id': tenantId,
            'p_status': normStatus,
            'p_cursor_created_at': cursorCreatedAt,
            'p_cursor_id': cursorId,
            'p_limit': pageSize,
          });
          return Map<String, dynamic>.from(resp as Map);
        } on PostgrestException catch (e) {
          final missingRpc =
              e.code == 'PGRST202' || e.message.contains('get_tenant_prabhag_problems_cursor');
          if (!missingRpc) rethrow;
          var q = _supabase
              .from('prabhag_problems')
              .select()
              .eq('tenant_id', tenantId);
          if (normStatus != 'ALL' && normStatus != 'All') {
            q = q.eq('status', normStatus);
          }
          final rows = List<Map<String, dynamic>>.from(
            await q.order('created_at', ascending: false).limit(pageSize),
          );
          final last = rows.isNotEmpty ? rows.last : null;
          return {
            'items': rows,
            'next_cursor_created_at': last?['created_at'],
            'next_cursor_id': last?['id'],
          };
        }
      },
    );

    final itemsRaw = (raw['items'] as List?) ?? const [];
    return CursorMapPage(
      items: itemsRaw.map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      nextCursorText: raw['next_cursor_created_at']?.toString(),
      nextCursorId: raw['next_cursor_id']?.toString(),
    );
  }

  Future<void> addPrabhagProblem({
    required String prabhag,
    required String description,
    String? title,
    String? reporterName,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    await _supabase.from('prabhag_problems').insert({
      'tenant_id': tenantId,
      'prabhag': prabhag.trim(),
      if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
      'description': description.trim(),
      'status': 'Pending',
      if (userId != null) 'reported_by': userId,
      if (reporterName != null && reporterName.trim().isNotEmpty)
        'reported_by_name': reporterName.trim(),
    });
    await _cache.invalidateByPrefix('tenant:$tenantId:prabhag_problems:');
  }

  Future<void> updatePrabhagProblemStatus({
    required String id,
    required String status,
    String? solvedBy,
  }) async {
    final payload = <String, dynamic>{
      'status': status,
      if (status == 'Solved') ...{
        'solved_by': (solvedBy == null || solvedBy.trim().isEmpty) ? 'Admin' : solvedBy.trim(),
        'solved_at': DateTime.now().toUtc().toIso8601String(),
      } else ...{
        'solved_by': null,
        'solved_at': null,
      },
    };
    await _supabase
        .from('prabhag_problems')
        .update(payload)
        .eq('tenant_id', tenantId)
        .eq('id', id);
    await _cache.invalidateByPrefix('tenant:$tenantId:prabhag_problems:');
  }

  Future<void> deletePrabhagProblem(String id) async {
    await _supabase
        .from('prabhag_problems')
        .delete()
        .eq('tenant_id', tenantId)
        .eq('id', id);
    await _cache.invalidateByPrefix('tenant:$tenantId:prabhag_problems:');
  }

  /// Fetch all members of a household in a booth using the composite `(tenant_id, part_no, house_number)` index.
  Future<List<Map<String, dynamic>>> fetchVotersByHouse({
    required String partNo,
    required String houseNumber,
    bool forceRefresh = false,
  }) async {
    final p = partNo.trim();
    final h = houseNumber.trim();
    if (p.isEmpty || h.isEmpty) return [];
    return _cache.getOrFetch<List<Map<String, dynamic>>>(
      key: 'tenant:$tenantId:house:${Uri.encodeComponent(p)}:${Uri.encodeComponent(h)}',
      softTtl: const Duration(minutes: 5),
      hardTtl: const Duration(hours: 12),
      forceRefresh: forceRefresh,
      decode: _decodeList,
      fetcher: () async {
        final rows = await _supabase
            .from(kVotersTable)
            .select(listColumns)
            .eq('tenant_id', tenantId)
            .eq('part_no', p)
            .eq('house_number', h)
            .order('slnoinpart', ascending: true)
            .order('id', ascending: true)
            .limit(40);
        return List<Map<String, dynamic>>.from(rows);
      },
    );
  }

  /// Fetch booth metadata (`ac_no`, `booth_address`, `booth_address_l1`) ONLY for
  /// the requested [partNos] (usually 1-2 booths), cached per booth in L1/L2.
  Future<Map<String, Map<String, dynamic>>> getBoothAddressesForParts(
    Iterable<String> partNos, {
    bool forceRefresh = false,
  }) async {
    final parts = partNos
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();
    if (parts.isEmpty) return const {};
    final out = <String, Map<String, dynamic>>{};
    await Future.wait(
      parts.map((part) async {
        final row = await _cache.getOrFetch<Map<String, dynamic>?>(
          key: 'tenant:$tenantId:booth_addr:$part',
          softTtl: const Duration(hours: 12),
          hardTtl: const Duration(days: 7),
          forceRefresh: forceRefresh,
          decode: (raw) => raw == null ? null : Map<String, dynamic>.from(raw as Map),
          fetcher: () async {
            final res = await _supabase
                .from(kVotersTable)
                .select('part_no,ac_no,booth_address,booth_address_l1')
                .eq('tenant_id', tenantId)
                .eq('part_no', part)
                .limit(1)
                .maybeSingle();
            return res == null ? null : Map<String, dynamic>.from(res);
          },
        );
        if (row != null) out[part] = row;
      }),
    );
    return out;
  }

  /// Cached booth address & AC lookup (`part_no -> {ac_no, booth_address, booth_address_l1}`)
  /// so printed election slips always include polling station info.
  Future<Map<String, Map<String, dynamic>>> getBoothAddressMap({
    bool forceRefresh = false,
  }) async {
    return _cache.getOrFetch<Map<String, Map<String, dynamic>>>(
      key: 'tenant:$tenantId:booths:addresses',
      softTtl: const Duration(hours: 12),
      hardTtl: const Duration(days: 7),
      forceRefresh: forceRefresh,
      decode: (raw) {
        final out = <String, Map<String, dynamic>>{};
        if (raw is Map) {
          for (final entry in raw.entries) {
            out[entry.key.toString()] = Map<String, dynamic>.from(entry.value as Map);
          }
        }
        return out;
      },
      fetcher: () async {
        final parts = await getDistinctPartNumbers(forceRefresh: forceRefresh);
        return getBoothAddressesForParts(
          parts.map((e) => e.toString()),
          forceRefresh: forceRefresh,
        );
      },
    );
  }

  /// Insert imported voter rows in tenant-scoped chunks and invalidate cached aggregates.
  Future<int> bulkInsertVoters(List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return 0;
    const chunkSize = 200;
    var inserted = 0;
    for (var i = 0; i < rows.length; i += chunkSize) {
      final slice = rows
          .skip(i)
          .take(chunkSize)
          .map((r) => <String, dynamic>{...r, 'tenant_id': tenantId})
          .toList();
      await _withTransientRetry(() async {
        await _supabase.from(kVotersTable).insert(slice);
      });
      inserted += slice.length;
    }
    await _cache.invalidateTenantVoterData(tenantId);
    return inserted;
  }

  /// Tenant-isolated CRUD for `party_workers`.
  Future<List<Map<String, dynamic>>> getPartyWorkers({
    bool forceRefresh = false,
  }) async {
    return _cache.getOrFetch<List<Map<String, dynamic>>>(
      key: 'tenant:$tenantId:workers:list',
      softTtl: const Duration(minutes: 2),
      hardTtl: const Duration(hours: 12),
      forceRefresh: forceRefresh,
      decode: _decodeList,
      fetcher: () async {
        final rows = await _supabase
            .from('party_workers')
            .select()
            .eq('tenant_id', tenantId)
            .order('created_at', ascending: false);
        return List<Map<String, dynamic>>.from(rows);
      },
    );
  }

  Future<void> addPartyWorker({
    required String name,
    required String mobile,
    String? email,
    String? address,
    String? allocationArea,
  }) async {
    await _supabase.from('party_workers').insert({
      'tenant_id': tenantId,
      'name': name.trim(),
      'mobile': mobile.trim(),
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      if (address != null && address.trim().isNotEmpty) 'address': address.trim(),
      if (allocationArea != null && allocationArea.trim().isNotEmpty)
        'allocation_area': allocationArea.trim(),
    });
    await _cache.invalidateByPrefix('tenant:$tenantId:workers:');
  }

  Future<void> deletePartyWorker(String id) async {
    await _supabase
        .from('party_workers')
        .delete()
        .eq('tenant_id', tenantId)
        .eq('id', id);
    await _cache.invalidateByPrefix('tenant:$tenantId:workers:');
  }
}
