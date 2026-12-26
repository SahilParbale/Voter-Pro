import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/constants.dart';
import 'package:voter_pro_flutter/services/cache_service.dart';
import 'package:voter_pro_flutter/services/local_voter_db.dart';
import 'package:voter_pro_flutter/services/offline_sync_service.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';

typedef QueryFilter = dynamic Function(dynamic query);

class AdvancedSearchFilters {
  final String? term;
  final String? lastName;
  final String? firstName;
  final String? middleName;
  final String? cardNo;
  final String? boothNo;
  final String? srNo;
  final String? houseNo;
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
    this.houseNo,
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
      houseNo: houseNo,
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
      houseNo ?? '',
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
      (houseNo == null || houseNo!.isEmpty) &&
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

class NagarBucketPage {
  final List<Map<String, dynamic>> items;
  final int totalCount;
  final int? nextCursorCount;
  final String? nextCursorKey;

  const NagarBucketPage({
    required this.items,
    required this.totalCount,
    this.nextCursorCount,
    this.nextCursorKey,
  });

  bool hasMore(int pageSize) =>
      items.length >= pageSize && nextCursorKey != null;
}

/// Tenant-aware Supabase voter service enforcing strict `tenant_id` scoping,
/// `tenant:{tenant_id}:...` L1/L2 caching with SWR, cursor pagination, and
/// idempotent retries on transient lock contention (`40P01` / `55P03`).
class VoterService {
  static const String listColumns =
      'id,tenant_id,slnoinpart,epic_number,applicant_full_name,applicant_full_name_l1,'
      'applicant_first_name,applicant_first_name_l1,'
      'applicant_last_name,applicant_last_name_l1,'
      'relation_full_name,relation_full_name_l1,relation_type,house_number,'
      'age,gender,v_address,v_address_l1,booth_address,booth_address_l1,'
      'ac_no,part_no,mobile_number,party_worker,visited_by,caste,nagar,society,'
      'education,profession,survey_status,favor_status,party,has_voted,'
      'is_dead,is_special,birthday';

  static final Random _rng = Random();

  final String tenantId;
  final SupabaseClient _supabase;
  final CacheService _cache;
  final LocalVoterDb _localDb = LocalVoterDb.instance;

  static String sanitizeFilterTermForDb(String input) => _sanitizeFilterTerm(input);

  /// Splits [fullName] into `(first, last)` tokens (or `(null, null)` if empty).
  static ({String? first, String? last}) splitNameParts(String? fullName) {
    final clean = (fullName ?? '').trim();
    if (clean.isEmpty) return (first: null, last: null);
    final parts = clean.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return (first: null, last: null);
    if (parts.length == 1) return (first: parts.first, last: parts.first);
    return (first: parts.first, last: parts.last);
  }

  /// Ensures `applicant_first_name*` and `applicant_last_name*` stay in sync
  /// whenever `applicant_full_name` or `applicant_full_name_l1` is edited/inserted.
  static Map<String, dynamic> withDerivedNameParts(Map<String, dynamic> input) {
    final out = Map<String, dynamic>.from(input);
    if (out.containsKey('applicant_full_name') &&
        !out.containsKey('applicant_first_name')) {
      final parts = splitNameParts(out['applicant_full_name']?.toString());
      out['applicant_first_name'] = parts.first ?? '';
      out['applicant_last_name'] = parts.last ?? '';
    }
    if (out.containsKey('applicant_full_name_l1') &&
        !out.containsKey('applicant_first_name_l1')) {
      final parts = splitNameParts(out['applicant_full_name_l1']?.toString());
      out['applicant_first_name_l1'] = parts.first ?? '';
      out['applicant_last_name_l1'] = parts.last ?? '';
    }
    return out;
  }

  Future<bool> _hasLocalDb() => _localDb.isReadyForTenant(tenantId);

  /// True before the tenant's local SQLite snapshot is downloaded; keeps all
  /// voter-data reads in 0-state until the `.db` is downloaded on the device/browser.
  Future<bool> _mustStayZeroState() async =>
      !await _localDb.isReadyForTenant(tenantId);

  Future<bool> _isStorageDbMode() async =>
      await _localDb.getSyncMode(tenantId) == 'storage_db';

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
    if (table == kVotersTable && await _mustStayZeroState()) return [];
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
    if (await _mustStayZeroState()) return [];
    Future<List<Map<String, dynamic>>> runFetch() async {
      if (filters == null && await _hasLocalDb()) {
        return _localDb.fetchPage(
          tenantId,
          page: page,
          pageSize: pageSize,
          orderBy: orderBy,
          ascending: ascending,
          cursorOrderVal: cursorOrderVal,
          cursorId: cursorId,
        );
      }
      var query = _supabase.from(kVotersTable).select(listColumns).eq('tenant_id', tenantId);
      if (filters != null) {
        query = filters(query);
      }
      if (orderBy == 'slnoinpart' && ascending && cursorOrderVal != null && cursorId != null) {
        try {
          query = query.or(
            'slnoinpart.gt.$cursorOrderVal,and(slnoinpart.eq.$cursorOrderVal,id.gt.$cursorId)',
          );
          final response = await query
              .order('slnoinpart', ascending: true)
              .order('id', ascending: true)
              .limit(pageSize)
              .timeout(const Duration(seconds: 4));
          return List<Map<String, dynamic>>.from(response);
        } on TimeoutException {
          return _runPartitionedVoterQuery(
            page: page,
            pageSize: pageSize,
            orderBy: orderBy,
            ascending: ascending,
            forcePartitioned: true,
            stopEarlyOnFirstPage: true,
            applyFilters: (q) => filters != null ? filters(q) : q,
          );
        } on PostgrestException catch (e) {
          if (!_isStatementTimeout(e)) rethrow;
          return _runPartitionedVoterQuery(
            page: page,
            pageSize: pageSize,
            orderBy: orderBy,
            ascending: ascending,
            forcePartitioned: true,
            stopEarlyOnFirstPage: true,
            applyFilters: (q) => filters != null ? filters(q) : q,
          );
        }
      }
      final start = page * pageSize;
      final end = start + pageSize - 1;
      try {
        final response = await query
            .order(orderBy, ascending: ascending)
            .order('id', ascending: true)
            .range(start, end)
            .timeout(const Duration(seconds: 4));
        return List<Map<String, dynamic>>.from(response);
      } on TimeoutException {
        return _runPartitionedVoterQuery(
          page: page,
          pageSize: pageSize,
          orderBy: orderBy,
          ascending: ascending,
          forcePartitioned: true,
          stopEarlyOnFirstPage: true,
          applyFilters: (q) => filters != null ? filters(q) : q,
        );
      } on PostgrestException catch (e) {
        if (!_isStatementTimeout(e)) rethrow;
        return _runPartitionedVoterQuery(
          page: page,
          pageSize: pageSize,
          orderBy: orderBy,
          ascending: ascending,
          forcePartitioned: true,
          stopEarlyOnFirstPage: true,
          applyFilters: (q) => filters != null ? filters(q) : q,
        );
      }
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

  static String _sanitizeFilterTerm(String raw, {bool keepComma = false}) {
    var normalized = L10nFormat.normalizeAsciiDigits(raw);
    normalized = normalized.replaceAll(
      keepComma ? RegExp(r'[()"]+') : RegExp(r'[,()"]+'),
      ' ',
    );
    return normalized.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  @visibleForTesting
  static String sanitizeFilterTermForTest(String raw, {bool keepComma = false}) =>
      _sanitizeFilterTerm(raw, keepComma: keepComma);

  static String _quotePostgrestVal(String val) {
    final escaped = val.replaceAll('\\', '\\\\').replaceAll('"', '\\"');
    return '"$escaped"';
  }

  @visibleForTesting
  static String quotePostgrestValForTest(String val) => _quotePostgrestVal(val);

  static bool _isStatementTimeout(Object e) {
    if (e is PostgrestException) {
      return e.code == '57014' ||
          e.message.toLowerCase().contains('statement timeout');
    }
    return e.toString().contains('57014');
  }

  @visibleForTesting
  static int compareVoterRowsForTest(
    Map<String, dynamic> a,
    Map<String, dynamic> b,
    String orderBy,
    bool ascending,
  ) =>
      _compareVoterRows(a, b, orderBy, ascending);

  static int _compareVoterRows(
    Map<String, dynamic> a,
    Map<String, dynamic> b,
    String orderBy,
    bool ascending,
  ) {
    int cmp;
    if (orderBy == 'slnoinpart' || orderBy == 'age') {
      final av = int.tryParse(a[orderBy]?.toString() ?? '');
      final bv = int.tryParse(b[orderBy]?.toString() ?? '');
      if (av == null && bv == null) {
        cmp = 0;
      } else if (av == null) {
        cmp = 1;
      } else if (bv == null) {
        cmp = -1;
      } else {
        cmp = av.compareTo(bv);
      }
    } else {
      final av = (a[orderBy]?.toString() ?? '').toLowerCase();
      final bv = (b[orderBy]?.toString() ?? '').toLowerCase();
      cmp = av.compareTo(bv);
    }
    if (!ascending) cmp = -cmp;
    if (cmp != 0) return cmp;
    return (a['id']?.toString() ?? '').compareTo(b['id']?.toString() ?? '');
  }

  Future<List<Map<String, dynamic>>> _runPartitionedVoterQuery({
    required dynamic Function(dynamic query) applyFilters,
    int page = 0,
    int pageSize = 50,
    String orderBy = 'slnoinpart',
    bool ascending = true,
    bool alreadySinglePart = false,
    bool forcePartitioned = false,
    bool omitDbOrderOnScan = false,
    bool stopEarlyOnFirstPage = false,
  }) async {
    final start = page * pageSize;
    final end = start + pageSize - 1;
    final needed = (page + 1) * pageSize;

    if (!forcePartitioned || alreadySinglePart) {
      try {
        final q = applyFilters(
          _supabase.from(kVotersTable).select(listColumns).eq('tenant_id', tenantId),
        );
        if (omitDbOrderOnScan) {
          final response = await q
              .limit(needed)
              .timeout(Duration(seconds: alreadySinglePart ? 7 : 4));
          final rows = List<Map<String, dynamic>>.from(response);
          final slice = start == 0
              ? rows
              : (start >= rows.length
                  ? <Map<String, dynamic>>[]
                  : rows.sublist(start, min(end + 1, rows.length)));
          slice.sort((a, b) => _compareVoterRows(a, b, orderBy, ascending));
          return slice;
        }
        final response = await q
            .order(orderBy, ascending: ascending)
            .order('id', ascending: true)
            .range(start, end)
            .timeout(Duration(seconds: alreadySinglePart ? 7 : 4));
        return List<Map<String, dynamic>>.from(response);
      } on TimeoutException {
        if (alreadySinglePart && omitDbOrderOnScan) return const [];
      } on PostgrestException catch (e) {
        if (!_isStatementTimeout(e)) rethrow;
        if (alreadySinglePart && omitDbOrderOnScan) return const [];
      }
      if (alreadySinglePart) {
        // Fallback for a single large booth where `.order(...)` timed out:
        // retry that same query unordered so Postgres returns immediately.
        final q = applyFilters(
          _supabase.from(kVotersTable).select(listColumns).eq('tenant_id', tenantId),
        );
        final response = await q.limit(needed);
        final rows = List<Map<String, dynamic>>.from(response);
        final slice = start == 0
            ? rows
            : (start >= rows.length
                ? <Map<String, dynamic>>[]
                : rows.sublist(start, min(end + 1, rows.length)));
        slice.sort((a, b) => _compareVoterRows(a, b, orderBy, ascending));
        return slice;
      }
    }

    final rawParts = await getDistinctPartNumbers();
    final parts = _normalizePartList(rawParts);
    if (parts.isEmpty) return [];

    // Smaller batches & gentler concurrency keep Supabase Postgres CPU well
    // below the 8s statement_timeout, and any timed-out chunk recursively
    // splits down to a single booth without DB `.order()`.
    final batches = <List<String>>[];
    const batchSize = 4;
    for (var i = 0; i < parts.length; i += batchSize) {
      batches.add(parts.sublist(i, min(i + batchSize, parts.length)));
    }

    Future<List<Map<String, dynamic>>> fetchChunk(
      List<String> chunk, {
      required bool unordered,
    }) async {
      final q = applyFilters(
        _supabase
            .from(kVotersTable)
            .select(listColumns)
            .eq('tenant_id', tenantId)
            .inFilter('part_no', chunk),
      );
      try {
        final resp = unordered
            ? await q.limit(needed).timeout(const Duration(seconds: 5))
            : await q
                .order(orderBy, ascending: ascending)
                .order('id', ascending: true)
                .limit(needed)
                .timeout(const Duration(seconds: 5));
        return List<Map<String, dynamic>>.from(resp);
      } on TimeoutException {
        if (chunk.length > 1) {
          final mid = chunk.length ~/ 2;
          final left = await fetchChunk(chunk.sublist(0, mid), unordered: true);
          if (stopEarlyOnFirstPage && page == 0 && left.length >= pageSize) {
            return left;
          }
          final right = await fetchChunk(chunk.sublist(mid), unordered: true);
          return [...left, ...right];
        }
        if (!unordered) {
          return fetchChunk(chunk, unordered: true);
        }
        return const [];
      } on PostgrestException catch (e) {
        if (!_isStatementTimeout(e)) rethrow;
        if (chunk.length > 1) {
          final mid = chunk.length ~/ 2;
          final left = await fetchChunk(chunk.sublist(0, mid), unordered: true);
          if (stopEarlyOnFirstPage && page == 0 && left.length >= pageSize) {
            return left;
          }
          final right = await fetchChunk(chunk.sublist(mid), unordered: true);
          return [...left, ...right];
        }
        if (!unordered) {
          return fetchChunk(chunk, unordered: true);
        }
        return const [];
      }
    }

    final merged = <Map<String, dynamic>>[];
    final seenIds = <String>{};

    const maxConcurrency = 2;
    for (var i = 0; i < batches.length; i += maxConcurrency) {
      final wave = batches.sublist(i, min(i + maxConcurrency, batches.length));
      final waveResults = await Future.wait(
        wave.map((chunk) => fetchChunk(chunk, unordered: omitDbOrderOnScan)),
      );
      for (final rows in waveResults) {
        for (final row in rows) {
          final id = row['id']?.toString() ?? '';
          if (id.isEmpty || seenIds.add(id)) {
            merged.add(row);
          }
        }
      }
      if (stopEarlyOnFirstPage && page == 0 && merged.length >= pageSize) {
        break;
      }
    }

    if (omitDbOrderOnScan) {
      if (start >= merged.length) return [];
      final slice = merged.sublist(start, min(end + 1, merged.length));
      slice.sort((a, b) => _compareVoterRows(a, b, orderBy, ascending));
      return slice;
    }
    merged.sort((a, b) => _compareVoterRows(a, b, orderBy, ascending));
    if (start >= merged.length) return [];
    return merged.sublist(start, min(end + 1, merged.length));
  }

  static final RegExp _tokenSplitRe = RegExp(r'[\s,./()\-]+');

  static bool _containsExactNameToken(String fieldValue, String word) {
    final w = word.trim().toLowerCase();
    if (w.isEmpty) return false;
    final clean = fieldValue.trim().toLowerCase();
    if (clean.isEmpty) return false;
    final tokens = clean.split(_tokenSplitRe).where((t) => t.isNotEmpty);
    return tokens.any((t) => t == w);
  }

  Future<({List<String> keys, List<String> enKeys, bool truncated})?> _resolveSummaryKeys(
    String groupType,
    String rawTerm, {
    bool exactOnly = false,
  }) async {
    final clean = _sanitizeFilterTerm(rawTerm);
    if (clean.isEmpty) return null;
    try {
      final cached = await _cache.getOrFetch<Map<String, dynamic>>(
        key: 'tenant:$tenantId:summary_resolve:v2:${exactOnly ? 'eq' : 'sub'}:$groupType:${clean.toLowerCase()}',
        softTtl: const Duration(minutes: 5),
        hardTtl: const Duration(minutes: 30),
        decode: (raw) => Map<String, dynamic>.from(raw as Map),
        fetcher: () async {
          final query = _supabase
              .from('voter_group_summaries')
              .select('item_key, item_label, item_label_en')
              .eq('tenant_id', tenantId)
              .eq('group_type', groupType)
              .eq('part_no', 'ALL');
          final orFilter = exactOnly
              ? (() {
                  final qExact = _quotePostgrestVal(clean);
                  final qPrefix = _quotePostgrestVal('$clean *');
                  return 'item_label.ilike.$qExact,item_label_en.ilike.$qExact,item_key.ilike.$qExact,'
                      'item_label.ilike.$qPrefix,item_label_en.ilike.$qPrefix,item_key.ilike.$qPrefix';
                })()
              : (() {
                  final qVal = _quotePostgrestVal('*$clean*');
                  return 'item_label.ilike.$qVal,item_label_en.ilike.$qVal,item_key.ilike.$qVal';
                })();
          final rows = List<Map<String, dynamic>>.from(
            await query.or(orFilter).limit(30),
          );
          final keys = <String>{};
          final enKeys = <String>{};
          for (final r in rows) {
            final k = (r['item_key']?.toString() ?? '').trim();
            final lbl = (r['item_label']?.toString() ?? '').trim();
            final en = (r['item_label_en']?.toString() ?? '').trim();
            if (exactOnly) {
              final kMatch = _containsExactNameToken(k, clean) ||
                  _containsExactNameToken(lbl, clean);
              final enMatch = _containsExactNameToken(en, clean);
              if (kMatch && k.isNotEmpty && k != 'Others') keys.add(k);
              if (enMatch && en.isNotEmpty) enKeys.add(en);
            } else {
              if (k.isNotEmpty && k != 'Others') keys.add(k);
              if (en.isNotEmpty) enKeys.add(en);
            }
          }
          return {
            'keys': keys.toList(),
            'enKeys': enKeys.toList(),
            'truncated': rows.length >= 30,
          };
        },
      );
      return (
        keys: List<String>.from((cached['keys'] as List?) ?? const []),
        enKeys: List<String>.from((cached['enKeys'] as List?) ?? const []),
        truncated: cached['truncated'] == true,
      );
    } catch (_) {
      return null;
    }
  }

  /// Fetches top precomputed filter autocomplete suggestions (`item_key`, `item_label`,
  /// `item_label_en`, `voter_count`) for Nagarsevak-style instant filter dropdowns.
  Future<List<Map<String, dynamic>>> getFilterSuggestions({
    required String groupType,
    int limit = 80,
  }) async {
    try {
      if (await _hasLocalDb()) {
        final localPage = await _localDb.getGroupSummariesPage(
          tenantId,
          groupType: groupType,
          pageSize: limit,
        );
        return localPage.items
            .where((e) => (e['item_key'] ?? '') != 'Others')
            .toList();
      }
      if (await _mustStayZeroState()) return [];
      return await _cache.getOrFetch<List<Map<String, dynamic>>>(
        key: 'tenant:$tenantId:suggestions:$groupType:$limit',
        softTtl: const Duration(minutes: 15),
        hardTtl: const Duration(hours: 24),
        decode: _decodeList,
        fetcher: () async {
          final rows = await _supabase
              .from('voter_group_summaries')
              .select('item_key, item_label, item_label_en, voter_count')
              .eq('tenant_id', tenantId)
              .eq('group_type', groupType)
              .eq('part_no', 'ALL')
              .neq('item_key', 'Others')
              .order('voter_count', ascending: false)
              .limit(limit);
          return List<Map<String, dynamic>>.from(rows);
        },
      );
    } catch (_) {
      return const [];
    }
  }

  static final RegExp _digitsOnlyRe = RegExp(r'^\d+$');
  static final RegExp _exactEpicRe = RegExp(r'^[A-Za-z]{2,5}\d{4,}$');
  static final RegExp _alnumWithDigitsRe = RegExp(r'^(?=.*[A-Za-z])(?=.*\d)[A-Za-z0-9]+$');

  /// Builds a PostgREST `.or(...)` filter matching `Nagarsevak-Managment`'s
  /// `ComplaintForm.tsx` query speed while enforcing strict whole-word name
  /// boundaries and excluding middle/father names for first/last name queries:
  /// - Digits (`^\d+$`): targets `mobile_number` substring + exact `part_no`,
  ///   `house_number`, `slnoinpart`.
  /// - Full EPIC IDs / alphanumeric IDs: targets `epic_number`.
  /// - Name tokens: targets exact whole-word matches on `applicant_first_name`,
  ///   `applicant_first_name_l1`, `applicant_last_name`, `applicant_last_name_l1`
  ///   (plus full-name first token fallback when first name is null) so `"arun"`
  ///   never matches `"varun"`, `"varuna"`, or a middle name like `"Suresh Arun Patil"`.
  @visibleForTesting
  static String buildTermOrClauseForTest(
    String rawTerm, {
    bool includeMiddleWords = false,
  }) =>
      _buildTermOrClause(
        _sanitizeFilterTerm(rawTerm),
        includeMiddleWords: includeMiddleWords,
      );

  static String _buildTermOrClause(
    String sanitizedTerm, {
    bool includeMiddleWords = false,
  }) {
    if (_digitsOnlyRe.hasMatch(sanitizedTerm)) {
      final qSub = _quotePostgrestVal('*$sanitizedTerm*');
      final qExact = _quotePostgrestVal(sanitizedTerm);
      final clauses = <String>[
        'mobile_number.ilike.$qSub',
        'part_no.eq.$qExact',
        'house_number.eq.$qExact',
      ];
      final asInt = int.tryParse(sanitizedTerm);
      if (asInt != null) {
        clauses.add('slnoinpart.eq.$asInt');
      }
      return clauses.join(',');
    }
    if (_exactEpicRe.hasMatch(sanitizedTerm)) {
      final qEpic = _quotePostgrestVal(sanitizedTerm.toUpperCase());
      return 'epic_number.eq.$qEpic';
    }
    if (_alnumWithDigitsRe.hasMatch(sanitizedTerm)) {
      final qSub = _quotePostgrestVal('*$sanitizedTerm*');
      return 'epic_number.ilike.$qSub';
    }

    final qExact = _quotePostgrestVal(sanitizedTerm);
    final qPrefix = _quotePostgrestVal('$sanitizedTerm *');
    if (includeMiddleWords) {
      final qSuffix = _quotePostgrestVal('* $sanitizedTerm');
      final qMid = _quotePostgrestVal('* $sanitizedTerm *');
      return <String>[
        'applicant_full_name.ilike.$qExact',
        'applicant_full_name.ilike.$qPrefix',
        'applicant_full_name.ilike.$qSuffix',
        'applicant_full_name.ilike.$qMid',
        'applicant_full_name_l1.ilike.$qExact',
        'applicant_full_name_l1.ilike.$qPrefix',
        'applicant_full_name_l1.ilike.$qSuffix',
        'applicant_full_name_l1.ilike.$qMid',
        'epic_number.ilike.$qExact',
      ].join(',');
    }

    return <String>[
      'applicant_first_name.ilike.$qExact',
      'applicant_first_name.ilike.$qPrefix',
      'applicant_first_name_l1.ilike.$qExact',
      'applicant_first_name_l1.ilike.$qPrefix',
      'applicant_last_name.ilike.$qExact',
      'applicant_last_name_l1.ilike.$qExact',
      'and(applicant_first_name.is.null,applicant_full_name.ilike.$qExact)',
      'and(applicant_first_name.is.null,applicant_full_name.ilike.$qPrefix)',
      'and(applicant_first_name_l1.is.null,applicant_full_name_l1.ilike.$qExact)',
      'and(applicant_first_name_l1.is.null,applicant_full_name_l1.ilike.$qPrefix)',
      'epic_number.ilike.$qExact',
    ].join(',');
  }

  static dynamic _applyComplaintTermFilter(dynamic query, String sanitizedTerm) {
    final words = sanitizedTerm
        .split(' ')
        .map((w) => w.trim())
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return query;
    // If 3+ tokens are explicitly typed (First + Middle + Last), allow
    // middle whole-word matching on intermediate tokens; for 1-2 tokens,
    // restrict to first/last names only so middle/father names are excluded.
    for (var i = 0; i < words.length; i++) {
      final isMiddleToken = words.length >= 3 && i > 0 && i < words.length - 1;
      query = query.or(
        _buildTermOrClause(words[i], includeMiddleWords: isMiddleToken),
      );
    }
    return query;
  }

  static bool _matchesVoterWord(
    Map<String, dynamic> v,
    String word, {
    bool allowMiddleToken = false,
  }) {
    if (_digitsOnlyRe.hasMatch(word)) {
      final mobile = (v['mobile_number']?.toString() ?? v['mobile_no']?.toString() ?? '').toLowerCase();
      final part = (v['part_no']?.toString() ?? '').trim();
      final house = (v['house_number']?.toString() ?? '').trim();
      final sr = (v['slnoinpart']?.toString() ?? '').trim();
      return mobile.contains(word) || part == word || house == word || sr == word;
    }
    if (_exactEpicRe.hasMatch(word) || _alnumWithDigitsRe.hasMatch(word)) {
      final epic = (v['epic_number']?.toString() ?? v['voter_id']?.toString() ?? '').toLowerCase();
      return epic.contains(word.toLowerCase());
    }

    final firstEn = (v['applicant_first_name']?.toString() ?? '').trim();
    final firstL1 = (v['applicant_first_name_l1']?.toString() ?? '').trim();
    final lastEn = (v['applicant_last_name']?.toString() ?? '').trim();
    final lastL1 = (v['applicant_last_name_l1']?.toString() ?? '').trim();
    final epic = (v['epic_number']?.toString() ?? v['voter_id']?.toString() ?? '').trim();

    if (_containsExactNameToken(firstEn, word) ||
        _containsExactNameToken(firstL1, word) ||
        _containsExactNameToken(lastEn, word) ||
        _containsExactNameToken(lastL1, word) ||
        epic.toLowerCase() == word.toLowerCase()) {
      return true;
    }

    final fullEn = (v['applicant_full_name']?.toString() ?? '').trim();
    final fullL1 = (v['applicant_full_name_l1']?.toString() ?? '').trim();

    if (allowMiddleToken) {
      return _containsExactNameToken(fullEn, word) ||
          _containsExactNameToken(fullL1, word);
    }

    // Legacy fallback: only if first/last columns aren't populated on the row,
    // check ONLY the first token of full_name (never middle tokens).
    if (firstEn.isEmpty && fullEn.isNotEmpty) {
      final firstToken = fullEn.split(_tokenSplitRe).firstWhere(
            (t) => t.isNotEmpty,
            orElse: () => '',
          );
      if (firstToken.toLowerCase() == word.toLowerCase()) return true;
    }
    if (firstL1.isEmpty && fullL1.isNotEmpty) {
      final firstToken = fullL1.split(_tokenSplitRe).firstWhere(
            (t) => t.isNotEmpty,
            orElse: () => '',
          );
      if (firstToken.toLowerCase() == word.toLowerCase()) return true;
    }
    return false;
  }

  /// Client-side matcher mirroring server search semantics for preloaded voter
  /// lists (`widget.voters != null` in SearchScreen / DesktopSearchView):
  /// whole-word exact matching (no substring `"varun"`/`"varuna"` for `"arun"`),
  /// and no middle/father name matching for 1–2 word queries.
  static bool matchesLocalSearchQuery(Map<String, dynamic> voter, String rawQuery) {
    final clean = _sanitizeFilterTerm(rawQuery);
    if (clean.isEmpty) return true;
    final words = clean.split(' ').where((w) => w.trim().isNotEmpty).toList();
    if (words.isEmpty) return true;
    for (var i = 0; i < words.length; i++) {
      final isMiddleToken = words.length >= 3 && i > 0 && i < words.length - 1;
      if (!_matchesVoterWord(voter, words[i], allowMiddleToken: isMiddleToken)) {
        return false;
      }
    }
    return true;
  }

  Future<List<Map<String, dynamic>>> _tryMultiWordSummarySearch(
    List<String> words, {
    required int pageSize,
    required String orderBy,
    bool ascending = true,
    String? boothNo,
  }) async {
    bool matchesAllWords(Map<String, dynamic> row) {
      for (var i = 0; i < words.length; i++) {
        final isMiddleToken = words.length >= 3 && i > 0 && i < words.length - 1;
        if (!_matchesVoterWord(row, words[i], allowMiddleToken: isMiddleToken)) {
          return false;
        }
      }
      return true;
    }

    Future<List<Map<String, dynamic>>> fetchNarrowed(
      String summaryType,
      String mrCol,
      String enCol,
      String token,
    ) async {
      final res = await _resolveSummaryKeys(
        summaryType,
        token,
        exactOnly: true,
      );
      if (res == null || res.truncated) return const [];
      final parts = <String>[
        if (res.keys.isNotEmpty)
          '$mrCol.in.(${res.keys.map(_quotePostgrestVal).join(',')})',
        if (res.enKeys.isNotEmpty)
          '$enCol.in.(${res.enKeys.map(_quotePostgrestVal).join(',')})',
      ];
      if (parts.isEmpty) return const [];
      var q = _supabase
          .from(kVotersTable)
          .select(listColumns)
          .eq('tenant_id', tenantId);
      if (boothNo != null && boothNo.trim().isNotEmpty) {
        q = q.eq('part_no', L10nFormat.normalizeAsciiDigits(boothNo).trim());
      }
      try {
        final rows = List<Map<String, dynamic>>.from(
          await q.or(parts.join(',')).limit(300).timeout(const Duration(seconds: 4)),
        );
        final filtered = rows.where(matchesAllWords).toList()
          ..sort((a, b) => _compareVoterRows(a, b, orderBy, ascending));
        return filtered.length > pageSize
            ? filtered.sublist(0, pageSize)
            : filtered;
      } on TimeoutException {
        return const [];
      } on PostgrestException catch (e) {
        if (!_isStatementTimeout(e)) rethrow;
        return const [];
      }
    }

    final byFirst = await fetchNarrowed(
      'first_name',
      'applicant_first_name',
      'applicant_first_name_l1',
      words.first,
    );
    if (byFirst.isNotEmpty) return byFirst;

    return fetchNarrowed(
      'last_name',
      'applicant_last_name',
      'applicant_last_name_l1',
      words.last,
    );
  }

  Future<List<Map<String, dynamic>>> _tryFastExactTermSearch(
    String sanitizedTerm, {
    required int pageSize,
    required String orderBy,
  }) async {
    try {
      if (_digitsOnlyRe.hasMatch(sanitizedTerm) && sanitizedTerm.length <= 5) {
        final qVal = _quotePostgrestVal(sanitizedTerm);
        final clauses = <String>[
          'part_no.eq.$qVal',
          'house_number.eq.$qVal',
          'mobile_number.eq.$qVal',
        ];
        final asInt = int.tryParse(sanitizedTerm);
        if (asInt != null) {
          clauses.add('slnoinpart.eq.$asInt');
        }
        final resp = await _supabase
            .from(kVotersTable)
            .select(listColumns)
            .eq('tenant_id', tenantId)
            .or(clauses.join(','))
            .limit(pageSize)
            .timeout(const Duration(seconds: 3));
        final rows = List<Map<String, dynamic>>.from(resp);
        rows.sort((a, b) => _compareVoterRows(a, b, orderBy, true));
        return rows;
      }

      if (_exactEpicRe.hasMatch(sanitizedTerm)) {
        final resp = await _supabase
            .from(kVotersTable)
            .select(listColumns)
            .eq('tenant_id', tenantId)
            .eq('epic_number', sanitizedTerm.toUpperCase())
            .limit(pageSize)
            .timeout(const Duration(seconds: 3));
        final rows = List<Map<String, dynamic>>.from(resp);
        rows.sort((a, b) => _compareVoterRows(a, b, orderBy, true));
        return rows;
      }
    } on TimeoutException {
      return const [];
    } on PostgrestException catch (e) {
      if (!_isStatementTimeout(e)) rethrow;
    }

    return const [];
  }

  Future<List<Map<String, dynamic>>> searchVoters({
    required String searchTerm,
    int pageSize = 20,
    int page = 0,
    String orderBy = 'slnoinpart',
    bool forceRefresh = false,
  }) async {
    if (await _mustStayZeroState()) return [];
    final safeSearchTerm = _sanitizeFilterTerm(searchTerm);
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
        if (await _hasLocalDb()) {
          return _localDb.searchVoters(
            tenantId,
            searchTerm: safeSearchTerm,
            pageSize: pageSize,
            page: page,
            orderBy: orderBy,
          );
        }
        if (page == 0) {
          final exact = await _tryFastExactTermSearch(
            safeSearchTerm,
            pageSize: pageSize,
            orderBy: orderBy,
          );
          if (exact.isNotEmpty) return exact;
        }
        final words = safeSearchTerm
            .split(' ')
            .where((w) => w.trim().isNotEmpty)
            .toList();
        if (page == 0 && words.length >= 2) {
          final narrowed = await _tryMultiWordSummarySearch(
            words,
            pageSize: pageSize,
            orderBy: orderBy,
          );
          if (narrowed.isNotEmpty) return narrowed;
        }

        return _runPartitionedVoterQuery(
          page: page,
          pageSize: pageSize,
          orderBy: orderBy,
          forcePartitioned: false,
          omitDbOrderOnScan: true,
          stopEarlyOnFirstPage: true,
          applyFilters: (q) => _applyComplaintTermFilter(q, safeSearchTerm),
        );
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
    if (await _mustStayZeroState()) return [];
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
        if (await _hasLocalDb()) {
          if ((filters.groupColumn == 'nagar_bucket' ||
                  filters.groupColumn == 'society_bucket') &&
              filters.groupValue != null &&
              filters.groupValue!.trim().isNotEmpty) {
            final bucketRes = await _localDb.getBucketVotersPage(
              tenantId,
              isSociety: filters.groupColumn == 'society_bucket',
              bucketKey: filters.groupValue!.trim(),
              partNo: filters.boothNo ?? 'all',
              searchQuery: filters.term ?? '',
              page: page,
              pageSize: pageSize,
            );
            return bucketRes.items;
          }
          return _localDb.searchVotersAdvanced(
            tenantId,
            filters: filters,
            pageSize: pageSize,
            page: page,
            orderBy: orderBy,
            ascending: ascending,
          );
        }
        if ((filters.groupColumn == 'nagar_bucket' ||
                filters.groupColumn == 'society_bucket') &&
            filters.groupValue != null &&
            filters.groupValue!.trim().isNotEmpty) {
          final bucketRes = filters.groupColumn == 'society_bucket'
              ? await getSocietyBucketVotersPage(
                  societyKey: filters.groupValue!.trim(),
                  partNo: filters.boothNo ?? 'all',
                  searchQuery: filters.term ?? '',
                  page: page,
                  pageSize: pageSize,
                  forceRefresh: forceRefresh,
                )
              : await getNagarBucketVotersPage(
                  nagarKey: filters.groupValue!.trim(),
                  partNo: filters.boothNo ?? 'all',
                  searchQuery: filters.term ?? '',
                  page: page,
                  pageSize: pageSize,
                  forceRefresh: forceRefresh,
                );
          return bucketRes.items;
        }

        final hasSinglePart =
            (filters.boothNo != null && filters.boothNo!.trim().isNotEmpty) ||
                (filters.groupColumn == 'part_no' &&
                    filters.groupValue != null &&
                    filters.groupValue != 'Others');

        // Pre-resolve indexed exact keys via precomputed `voter_group_summaries`
        // & `getFavourCounts` so non-matching filters return `[]` in <0.5s
        // instead of scanning 64k+ rows.
        List<String>? resolvedFirstKeys;
        List<String>? resolvedFirstEnKeys;
        var needFirstIlike = false;
        if (filters.firstName != null && filters.firstName!.trim().isNotEmpty) {
          final res = await _resolveSummaryKeys(
            'first_name',
            filters.firstName!,
            exactOnly: true,
          );
          if (res != null && !res.truncated) {
            if (res.keys.isEmpty && res.enKeys.isEmpty) return [];
            resolvedFirstKeys = res.keys;
            resolvedFirstEnKeys = res.enKeys;
          } else {
            needFirstIlike = true;
          }
        }

        List<String>? resolvedLastKeys;
        List<String>? resolvedLastEnKeys;
        var needLastIlike = false;
        if (filters.lastName != null && filters.lastName!.trim().isNotEmpty) {
          final res = await _resolveSummaryKeys(
            'last_name',
            filters.lastName!,
            exactOnly: true,
          );
          if (res != null && !res.truncated) {
            if (res.keys.isEmpty && res.enKeys.isEmpty) return [];
            resolvedLastKeys = res.keys;
            resolvedLastEnKeys = res.enKeys;
          } else {
            needLastIlike = true;
          }
        }

        List<String>? resolvedCasteKeys;
        var needCasteIlike = false;
        if (filters.caste != null && filters.caste!.trim().isNotEmpty) {
          final res = await _resolveSummaryKeys('caste', filters.caste!);
          if (res != null && !res.truncated) {
            if (res.keys.isEmpty && res.enKeys.isEmpty) return [];
            resolvedCasteKeys = {...res.keys, ...res.enKeys}.toList();
          } else {
            needCasteIlike = true;
          }
        }

        List<String>? resolvedSocietyKeys;
        List<String>? resolvedSocietyEnKeys;
        var needSocietyIlike = false;
        if (filters.society != null && filters.society!.trim().isNotEmpty) {
          final res = await _resolveSummaryKeys('society', filters.society!);
          if (res != null && !res.truncated) {
            if (res.keys.isNotEmpty || res.enKeys.isNotEmpty) {
              resolvedSocietyKeys = res.keys;
              resolvedSocietyEnKeys = res.enKeys;
            } else {
              needSocietyIlike = true;
            }
          } else {
            needSocietyIlike = true;
          }
        }

        List<String>? resolvedNagarKeys;
        List<String>? resolvedNagarEnKeys;
        var needNagarIlike = false;
        if (filters.nagar != null && filters.nagar!.trim().isNotEmpty) {
          final res = await _resolveSummaryKeys('nagar', filters.nagar!);
          if (res != null && !res.truncated) {
            if (res.keys.isNotEmpty || res.enKeys.isNotEmpty) {
              resolvedNagarKeys = res.keys;
              resolvedNagarEnKeys = res.enKeys;
            } else {
              needNagarIlike = true;
            }
          } else {
            needNagarIlike = true;
          }
        }

        List<String>? resolvedAddrKeys;
        List<String>? resolvedAddrEnKeys;
        var needAddrIlike = false;
        if (filters.address != null && filters.address!.trim().isNotEmpty) {
          final res = await _resolveSummaryKeys('address', filters.address!);
          if (res != null && !res.truncated) {
            if (res.keys.isEmpty && res.enKeys.isEmpty) return [];
            resolvedAddrKeys = res.keys;
            resolvedAddrEnKeys = res.enKeys;
          } else {
            needAddrIlike = true;
          }
        }

        List<String>? resolvedHouseKeys;
        var needHouseIlike = false;
        if (filters.houseNo != null && filters.houseNo!.trim().isNotEmpty) {
          final res = await _resolveSummaryKeys('house_number', filters.houseNo!);
          if (res != null && !res.truncated) {
            if (res.keys.isEmpty && res.enKeys.isEmpty) return [];
            resolvedHouseKeys = {...res.keys, ...res.enKeys}.toList();
          } else {
            needHouseIlike = true;
          }
        }

        List<String>? resolvedFavourStatuses;
        var isVotedFavour = false;
        if (filters.favour != null && filters.favour!.trim().isNotEmpty) {
          final low = filters.favour!.trim().toLowerCase();
          if (low == 'voted') {
            isVotedFavour = true;
          } else {
            final favCounts = await getFavourCounts(
              partNo: filters.boothNo ?? 'all',
            );
            final matched = <String>[];
            for (final row in favCounts) {
              final st = (row['favor_status']?.toString() ?? '').trim();
              if (st.isEmpty || st == 'Unassigned') continue;
              final stLow = st.toLowerCase();
              final hits = switch (low) {
                'neutral / swing' => stLow.contains('neutral'),
                'favour (our party)' =>
                  stLow.contains('favour') || stLow.contains('supporter'),
                'undecided' =>
                  stLow.contains('undecided') || stLow.contains('doubtful'),
                _ => stLow.contains(low),
              };
              if (hits) matched.add(st);
            }
            if (matched.isEmpty) return [];
            resolvedFavourStatuses = matched;
          }
        }

        String buildInClause(String col, List<String> vals) {
          final quoted = vals.map(_quotePostgrestVal).join(',');
          return '$col.in.($quoted)';
        }

        dynamic applyAdvancedFilters(dynamic query) {
          if (filters.groupColumn != null &&
              filters.groupColumn!.isNotEmpty &&
              filters.groupValue != null) {
            final col = filters.groupColumn!;
            final val = L10nFormat.normalizeAsciiDigits(filters.groupValue!).trim();
            if (val == 'Others') {
              query = query.or('$col.is.null,$col.eq.');
            } else if (filters.groupIlike) {
              query = query.ilike(col, '%$val%');
            } else if (col == 'v_address') {
              final qVal = _quotePostgrestVal(val);
              query = query.or('v_address.eq.$qVal,v_address_l1.eq.$qVal');
            } else if (col == 'booth_address') {
              final qVal = _quotePostgrestVal(val);
              query = query.or('booth_address.eq.$qVal,booth_address_l1.eq.$qVal');
            } else if (col == 'applicant_last_name') {
              final qVal = _quotePostgrestVal(val);
              query = query.or(
                'applicant_last_name.eq.$qVal,applicant_last_name_l1.eq.$qVal',
              );
            } else if (col == 'applicant_first_name') {
              final qVal = _quotePostgrestVal(val);
              query = query.or(
                'applicant_first_name.eq.$qVal,applicant_first_name_l1.eq.$qVal',
              );
            } else {
              query = query.eq(col, val);
            }
          }

          if (filters.term != null && filters.term!.isNotEmpty) {
            final st = _sanitizeFilterTerm(filters.term!);
            if (st.isNotEmpty) {
              query = _applyComplaintTermFilter(query, st);
            }
          }

          if (resolvedLastKeys != null || resolvedLastEnKeys != null) {
            final parts = <String>[
              if (resolvedLastKeys != null && resolvedLastKeys.isNotEmpty)
                buildInClause('applicant_last_name', resolvedLastKeys),
              if (resolvedLastEnKeys != null && resolvedLastEnKeys.isNotEmpty)
                buildInClause('applicant_last_name_l1', resolvedLastEnKeys),
            ];
            if (parts.isNotEmpty) query = query.or(parts.join(','));
          } else if (needLastIlike && filters.lastName != null) {
            final ln = _sanitizeFilterTerm(filters.lastName!);
            if (ln.isNotEmpty) {
              final qExact = _quotePostgrestVal(ln);
              query = query.or(
                'applicant_last_name.ilike.$qExact,applicant_last_name_l1.ilike.$qExact',
              );
            }
          }

          if (resolvedFirstKeys != null || resolvedFirstEnKeys != null) {
            final parts = <String>[
              if (resolvedFirstKeys != null && resolvedFirstKeys.isNotEmpty)
                buildInClause('applicant_first_name', resolvedFirstKeys),
              if (resolvedFirstEnKeys != null && resolvedFirstEnKeys.isNotEmpty)
                buildInClause('applicant_first_name_l1', resolvedFirstEnKeys),
            ];
            if (parts.isNotEmpty) query = query.or(parts.join(','));
          } else if (needFirstIlike && filters.firstName != null) {
            final fn = _sanitizeFilterTerm(filters.firstName!);
            if (fn.isNotEmpty) {
              final qExact = _quotePostgrestVal(fn);
              final qPrefix = _quotePostgrestVal('$fn *');
              query = query.or(
                'applicant_first_name.ilike.$qExact,applicant_first_name.ilike.$qPrefix,'
                'applicant_first_name_l1.ilike.$qExact,applicant_first_name_l1.ilike.$qPrefix',
              );
            }
          }

          if (filters.middleName != null && filters.middleName!.isNotEmpty) {
            final mn = _sanitizeFilterTerm(filters.middleName!);
            if (mn.isNotEmpty) {
              final qAny = _quotePostgrestVal('*$mn*');
              query = query.or(
                'applicant_full_name.ilike.$qAny,'
                'applicant_full_name_l1.ilike.$qAny,'
                'relation_full_name.ilike.$qAny',
              );
            }
          }

          if (filters.cardNo != null && filters.cardNo!.isNotEmpty) {
            final card = L10nFormat.normalizeAsciiDigits(filters.cardNo!).trim();
            if (card.isNotEmpty) {
              if (RegExp(r'^[A-Za-z]{2,5}\d{4,}$').hasMatch(card)) {
                query = query.eq('epic_number', card.toUpperCase());
              } else {
                query = query.ilike('epic_number', '%$card%');
              }
            }
          }

          if (filters.boothNo != null && filters.boothNo!.isNotEmpty) {
            final booth = L10nFormat.normalizeAsciiDigits(filters.boothNo!).trim();
            if (booth.isNotEmpty) {
              query = query.eq('part_no', booth);
            }
          }

          if (filters.srNo != null && filters.srNo!.isNotEmpty) {
            final srNormalized = L10nFormat.normalizeAsciiDigits(filters.srNo!);
            final srParts = srNormalized
                .split(',')
                .map((s) => s.trim())
                .where((s) => int.tryParse(s) != null)
                .toList();
            if (srParts.isNotEmpty) {
              final conditions = srParts.map((sr) => 'slnoinpart.eq.$sr').join(',');
              query = query.or(conditions);
            }
          }

          if (resolvedHouseKeys != null && resolvedHouseKeys.isNotEmpty) {
            query = query.inFilter('house_number', resolvedHouseKeys);
          } else if (needHouseIlike && filters.houseNo != null) {
            final hn = L10nFormat.normalizeAsciiDigits(filters.houseNo!).trim();
            if (hn.isNotEmpty) {
              query = query.ilike('house_number', '%$hn%');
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

          if (resolvedCasteKeys != null && resolvedCasteKeys.isNotEmpty) {
            query = query.inFilter('caste', resolvedCasteKeys);
          } else if (needCasteIlike && filters.caste != null) {
            query = query.ilike('caste', '%${filters.caste!.trim()}%');
          }

          if (resolvedSocietyKeys != null || resolvedSocietyEnKeys != null) {
            final terms = <String>{
              if (filters.society != null && filters.society!.trim().isNotEmpty)
                _sanitizeFilterTerm(filters.society!.trim()),
              ...?resolvedSocietyEnKeys,
            }.where((s) => s.isNotEmpty).take(4).toList();
            final clauses = <String>[
              if (resolvedSocietyKeys != null && resolvedSocietyKeys.isNotEmpty)
                buildInClause('society', resolvedSocietyKeys),
              for (final t in terms) ...[
                'v_address_l1.ilike.${_quotePostgrestVal('*$t*')}',
                'v_address.ilike.${_quotePostgrestVal('*$t*')}',
              ],
            ];
            if (clauses.isNotEmpty) {
              query = query.or(clauses.join(','));
            }
          } else if (needSocietyIlike && filters.society != null) {
            final s = _sanitizeFilterTerm(filters.society!);
            if (s.isNotEmpty) {
              final qS = _quotePostgrestVal('*$s*');
              query = query.or('society.ilike.$qS,v_address_l1.ilike.$qS,v_address.ilike.$qS');
            }
          }

          if (resolvedNagarKeys != null || resolvedNagarEnKeys != null) {
            final terms = <String>{
              if (filters.nagar != null && filters.nagar!.trim().isNotEmpty)
                _sanitizeFilterTerm(filters.nagar!.trim()),
              ...?resolvedNagarEnKeys,
            }.where((s) => s.isNotEmpty).take(4).toList();
            final clauses = <String>[
              if (resolvedNagarKeys != null && resolvedNagarKeys.isNotEmpty)
                buildInClause('nagar', resolvedNagarKeys),
              for (final t in terms) ...[
                'v_address_l1.ilike.${_quotePostgrestVal('*$t*')}',
                'v_address.ilike.${_quotePostgrestVal('*$t*')}',
              ],
            ];
            if (clauses.isNotEmpty) {
              query = query.or(clauses.join(','));
            }
          } else if (needNagarIlike && filters.nagar != null) {
            final n = _sanitizeFilterTerm(filters.nagar!);
            if (n.isNotEmpty) {
              final qN = _quotePostgrestVal('*$n*');
              query = query.or('nagar.ilike.$qN,v_address_l1.ilike.$qN,v_address.ilike.$qN');
            }
          }

          if (isVotedFavour) {
            query = query.or('has_voted.eq.true,favor_status.eq.voted');
          } else if (resolvedFavourStatuses != null &&
              resolvedFavourStatuses.isNotEmpty) {
            query = query.inFilter('favor_status', resolvedFavourStatuses);
          }

          if (resolvedAddrKeys != null || resolvedAddrEnKeys != null) {
            final parts = <String>[
              if (resolvedAddrKeys != null && resolvedAddrKeys.isNotEmpty)
                buildInClause('v_address', resolvedAddrKeys),
              if (resolvedAddrEnKeys != null && resolvedAddrEnKeys.isNotEmpty)
                buildInClause('v_address_l1', resolvedAddrEnKeys),
            ];
            if (parts.isNotEmpty) query = query.or(parts.join(','));
          } else if (needAddrIlike && filters.address != null) {
            final addr = _sanitizeFilterTerm(filters.address!);
            if (addr.isNotEmpty) {
              final qAddr = _quotePostgrestVal('*$addr*');
              query = query.or('v_address.ilike.$qAddr,v_address_l1.ilike.$qAddr');
            }
          }
          return query;
        }

        final cleanTerm =
            filters.term != null ? _sanitizeFilterTerm(filters.term!) : '';
        final termWords = cleanTerm
            .split(' ')
            .where((w) => w.trim().isNotEmpty)
            .toList();
        final onlyTermAndOptionalBooth = cleanTerm.isNotEmpty &&
            filters.lastName == null &&
            filters.firstName == null &&
            filters.middleName == null &&
            filters.cardNo == null &&
            filters.srNo == null &&
            filters.houseNo == null &&
            filters.ageFrom == null &&
            filters.ageTo == null &&
            (filters.gender == null ||
                filters.gender!.isEmpty ||
                filters.gender == 'Both' ||
                filters.gender == 'all') &&
            filters.caste == null &&
            filters.society == null &&
            filters.nagar == null &&
            filters.favour == null &&
            filters.address == null &&
            filters.groupColumn == null;
        if (page == 0 && onlyTermAndOptionalBooth && termWords.length >= 2) {
          final narrowed = await _tryMultiWordSummarySearch(
            termWords,
            pageSize: pageSize,
            orderBy: orderBy,
            ascending: ascending,
            boothNo: filters.boothNo,
          );
          if (narrowed.isNotEmpty) return narrowed;
        }

        return _runPartitionedVoterQuery(
          page: page,
          pageSize: pageSize,
          orderBy: orderBy,
          ascending: ascending,
          alreadySinglePart: hasSinglePart,
          forcePartitioned: false,
          omitDbOrderOnScan: true,
          stopEarlyOnFirstPage: true,
          applyFilters: applyAdvancedFilters,
        );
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
    if (await _mustStayZeroState()) return [];
    final safeTerm = _sanitizeFilterTerm(searchTerm);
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
        if (await _hasLocalDb()) {
          return _localDb.getSpecialVotersPage(
            tenantId,
            filterType: filterType,
            searchTerm: safeTerm,
            page: page,
            pageSize: pageSize,
          );
        }
        const supported = {
          'dead',
          'birthday',
          'visited',
          'nonvoters',
          'partyworker',
          'favourwise',
          'mobile',
          'is_special',
        };
        if (!supported.contains(filterType)) return [];

        final orderCol = filterType == 'is_special' ? 'applicant_full_name' : 'slnoinpart';
        return _runPartitionedVoterQuery(
          page: page,
          pageSize: pageSize,
          orderBy: orderCol,
          forcePartitioned: false,
          omitDbOrderOnScan: true,
          stopEarlyOnFirstPage: true,
          applyFilters: (query) {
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
                query = query
                    .or('has_voted.is.null,has_voted.eq.false')
                    .or('favor_status.is.null,favor_status.neq.voted');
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
            }
            if (safeTerm.isNotEmpty) {
              query = _applyComplaintTermFilter(query, safeTerm);
            }
            return query;
          },
        );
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
    if (await _mustStayZeroState()) {
      return const DuplicateGroupPage(
        status: 'OK',
        summaryVersion: 1,
        groups: [],
      );
    }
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
        if (await _hasLocalDb()) {
          return _localDb.getDuplicateGroupsPage(
            tenantId,
            offset: cursorId ?? 0,
            limit: limit,
          );
        }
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
    if (await _mustStayZeroState()) return [];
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
    if (await _mustStayZeroState()) return 0;
    if (filters != null) {
      final voters = await fetchAllRows(filters: filters);
      return voters.length;
    }

    final stats = await getVoterStatistics(forceRefresh: forceRefresh);
    final total = (stats['total_voters'] as num?)?.toInt();
    if (total != null && (total > 0 || await _hasLocalDb())) return total;

    return _supabase
        .from(kVotersTable)
        .count(CountOption.exact)
        .eq('tenant_id', tenantId);
  }

  /// Voting counts use the short `15s` Network-First / fresh policy (never long-stale!).
  Future<int> getVotedVoterCount({bool forceRefresh = false}) async {
    if (await _mustStayZeroState()) return 0;
    if (await _hasLocalDb()) {
      final stats = await _localDb.getVoterStatistics(tenantId);
      return (stats['voted_count'] as num?)?.toInt() ?? 0;
    }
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
    final localPatch = <String, dynamic>{};
    if (hasVoted != null) {
      localPatch['has_voted'] = hasVoted;
      if (hasVoted) localPatch['favor_status'] = favorStatus ?? 'voted';
    }
    if (favorStatus != null) localPatch['favor_status'] = favorStatus;
    if (surveyStatus != null) localPatch['survey_status'] = surveyStatus;
    if (mobileNumber != null) localPatch['mobile_number'] = mobileNumber;
    if (isSpecial != null) localPatch['is_special'] = isSpecial;

    final hasLocal = await _hasLocalDb();
    final storageMode = hasLocal && await _isStorageDbMode();
    if (hasLocal && localPatch.isNotEmpty) {
      await _localDb.applyLocalVoterPatch(tenantId, id, localPatch);
    }

    try {
      await _withTransientRetry(() async {
        if (storageMode) {
          await _supabase.rpc('upsert_tenant_voter_edit', params: {
            'p_tenant_id': tenantId,
            'p_voter_id': id,
            'p_op_type': 'upsert',
            'p_patch': localPatch,
          });
          return;
        }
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
    } catch (e) {
      if (hasLocal && OfflineSyncService.isNetworkUnavailable(e)) {
        await _localDb.enqueueMutation(
          tenantId: tenantId,
          voterId: id,
          opType: 'mark_poll',
          payload: {
            'has_voted': hasVoted,
            'favor_status': favorStatus,
            'survey_status': surveyStatus,
            'mobile_number': mobileNumber,
            'is_special': isSpecial,
          },
        );
      } else {
        rethrow;
      }
    }
    await _cache.invalidate(CacheService.voterDetailKey(tenantId, id));
    await _cache.invalidateByPrefix('tenant:$tenantId:dashboard:');
    await _cache.invalidateByPrefix('tenant:$tenantId:voters:');
  }

  Future<void> updateVoter(String id, Map<String, dynamic> data) async {
    final normalizedData = withDerivedNameParts(data);
    final hasLocal = await _hasLocalDb();
    final storageMode = hasLocal && await _isStorageDbMode();
    if (hasLocal) {
      await _localDb.applyLocalVoterPatch(tenantId, id, normalizedData);
    }
    try {
      await _withTransientRetry(() async {
        if (storageMode) {
          await _supabase.rpc('upsert_tenant_voter_edit', params: {
            'p_tenant_id': tenantId,
            'p_voter_id': id,
            'p_op_type': 'upsert',
            'p_patch': normalizedData,
          });
          return;
        }
        try {
          await _supabase.rpc('update_tenant_voter', params: {
            'p_tenant_id': tenantId,
            'p_voter_id': id,
            'p_payload': normalizedData,
          });
        } on PostgrestException catch (e) {
          final isMissingRpc = e.code == 'PGRST202' || e.message.contains('update_tenant_voter');
          if (!isMissingRpc) rethrow;
          await _supabase.from(kVotersTable).update(normalizedData).eq('tenant_id', tenantId).eq('id', id);
        }
      });
    } catch (e) {
      if (hasLocal && OfflineSyncService.isNetworkUnavailable(e)) {
        await _localDb.enqueueMutation(
          tenantId: tenantId,
          voterId: id,
          opType: 'update_voter',
          payload: normalizedData,
        );
      } else {
        rethrow;
      }
    }
    await _cache.invalidateTenantVoterData(tenantId);
  }

  Future<void> insertVoter(Map<String, dynamic> data) async {
    final payload = withDerivedNameParts(data);
    final hasLocal = await _hasLocalDb();
    final storageMode = hasLocal && await _isStorageDbMode();
    try {
      if (storageMode) {
        final newId = (payload['id'] ?? 'v_${DateTime.now().microsecondsSinceEpoch}').toString();
        final fullRow = <String, dynamic>{...payload, 'id': newId, 'tenant_id': tenantId};
        await _localDb.applyLocalInsert(tenantId, fullRow);
        await _withTransientRetry(() async {
          await _supabase.rpc('upsert_tenant_voter_edit', params: {
            'p_tenant_id': tenantId,
            'p_voter_id': newId,
            'p_op_type': 'upsert',
            'p_patch': fullRow,
          });
        });
      } else {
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
        if (hasLocal) {
          unawaited(OfflineSyncService.instance.syncDelta(tenantId));
        }
      }
    } catch (e) {
      if (hasLocal && OfflineSyncService.isNetworkUnavailable(e)) {
        final tempId = (payload['id'] ?? 'v_${DateTime.now().microsecondsSinceEpoch}').toString();
        await _localDb.applyLocalInsert(tenantId, {...payload, 'id': tempId});
        await _localDb.enqueueMutation(
          tenantId: tenantId,
          voterId: tempId,
          opType: 'insert_voter',
          payload: {...payload, 'id': tempId},
        );
      } else {
        rethrow;
      }
    }
    await _cache.invalidateTenantVoterData(tenantId);
  }

  Future<void> deleteVoter(String id) async {
    final hasLocal = await _hasLocalDb();
    final storageMode = hasLocal && await _isStorageDbMode();
    if (hasLocal) {
      await _localDb.applyLocalDelete(tenantId, id);
    }
    try {
      await _withTransientRetry(() async {
        if (storageMode) {
          await _supabase.rpc('upsert_tenant_voter_edit', params: {
            'p_tenant_id': tenantId,
            'p_voter_id': id,
            'p_op_type': 'delete',
            'p_patch': const {},
          });
          return;
        }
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
    } catch (e) {
      if (hasLocal && OfflineSyncService.isNetworkUnavailable(e)) {
        await _localDb.enqueueMutation(
          tenantId: tenantId,
          voterId: id,
          opType: 'delete_voter',
          payload: const {},
        );
      } else {
        rethrow;
      }
    }
    await _cache.invalidateTenantVoterData(tenantId);
  }

  Future<Map<String, dynamic>?> getVoterById(
    String id, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && await _hasLocalDb()) {
      final local = await _localDb.getVoterById(tenantId, id);
      if (local != null) return local;
    }
    if (await _mustStayZeroState()) return null;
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
    if (await _mustStayZeroState()) {
      return {
        'total_voters': 0,
        'voted_count': 0,
        'special_count': 0,
        'duplicate_group_count': 0,
        'age_groups': <String, int>{},
        'gender_groups': <String, int>{},
      };
    }
    try {
      return await _cache.getOrFetch<Map<String, dynamic>>(
        key: CacheService.dashboardStatsKey(tenantId),
        softTtl: const Duration(seconds: 60),
        hardTtl: const Duration(minutes: 15),
        forceRefresh: forceRefresh,
        onBackgroundUpdate: onBackgroundUpdate,
        decode: (raw) => Map<String, dynamic>.from(raw as Map),
        fetcher: () async {
          if (await _hasLocalDb()) {
            return _localDb.getVoterStatistics(tenantId);
          }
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

  static List<String> _normalizePartList(List raw) {
    final set = <String>{};
    for (final e in raw) {
      final val = e is Map
          ? (e['part_no'] ?? e['item_key'] ?? '').toString().trim()
          : e.toString().trim();
      if (val.isNotEmpty) set.add(val);
    }
    final list = set.toList();
    list.sort((a, b) {
      final ai = int.tryParse(a);
      final bi = int.tryParse(b);
      if (ai != null && bi != null) return ai.compareTo(bi);
      return a.compareTo(b);
    });
    return list;
  }

  Future<List<dynamic>> getDistinctPartNumbers({bool forceRefresh = false}) async {
    if (await _mustStayZeroState()) return [];
    try {
      return await _cache.getOrFetch<List<dynamic>>(
        key: CacheService.boothsKey(tenantId),
        softTtl: const Duration(hours: 6),
        hardTtl: const Duration(days: 7),
        forceRefresh: forceRefresh,
        decode: (raw) => _normalizePartList(raw as List),
        fetcher: () async {
          if (await _hasLocalDb()) {
            return _localDb.getDistinctPartNumbers(tenantId);
          }
          try {
            final response = await _supabase.rpc('get_tenant_part_numbers', params: {
              'p_tenant_id': tenantId,
            });
            return _normalizePartList(response as List);
          } on PostgrestException catch (e) {
            final isMissing = e.code == 'PGRST202' || e.message.contains('get_tenant_part_numbers');
            if (!isMissing) rethrow;
            final response = await _supabase.rpc('get_distinct_part_numbers');
            return _normalizePartList(response as List);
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
    if (await _mustStayZeroState()) {
      return const GroupSummaryPage(
        items: [],
        totalCount: 0,
        fromPrecomputedTable: true,
      );
    }
    final normalizedPart = (partNo.isEmpty || partNo == 'all')
        ? 'ALL'
        : L10nFormat.normalizeAsciiDigits(partNo).trim();
    final safeSearch = _sanitizeFilterTerm(searchQuery);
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
        if (await _hasLocalDb()) {
          final localRes = await _localDb.getGroupSummariesPage(
            tenantId,
            groupType: groupType,
            partNo: partNo,
            searchQuery: safeSearch,
            page: page,
            pageSize: pageSize,
          );
          return {
            'items': localRes.items,
            'total_count': localRes.totalCount,
            'next_cursor_count': null,
            'next_cursor_id': null,
            'from_precomputed': true,
          };
        }
        try {
          var query = _supabase
              .from('voter_group_summaries')
              .select('id, item_key, item_label, item_label_en, voter_count')
              .eq('tenant_id', tenantId)
              .eq('group_type', groupType)
              .eq('part_no', normalizedPart);

          if (safeSearch.isNotEmpty) {
            final qVal = _quotePostgrestVal('*$safeSearch*');
            query = query.or(
              'item_label.ilike.$qVal,'
              'item_label_en.ilike.$qVal,'
              'item_key.ilike.$qVal',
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
    if (await _mustStayZeroState()) return [];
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
    if (await _mustStayZeroState()) {
      return {
        'total_voters': 0,
        'voted_count': 0,
        'pending_count': 0,
        'male_voters': 0,
        'female_voters': 0,
      };
    }
    final normPart = (partNo.isEmpty || partNo == 'all') ? 'ALL' : partNo.trim();
    return _cache.getOrFetch<Map<String, dynamic>>(
      key: 'tenant:$tenantId:dashboard:booth_stats:$normPart',
      softTtl: const Duration(seconds: 20),
      hardTtl: const Duration(minutes: 5),
      forceRefresh: forceRefresh,
      decode: (raw) => Map<String, dynamic>.from(raw as Map),
      fetcher: () async {
        if (await _hasLocalDb()) {
          return _localDb.getBoothVotingStats(tenantId, partNo: partNo);
        }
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
    if (await _mustStayZeroState()) return const CursorMapPage(items: []);
    final safeTerm = _sanitizeFilterTerm(searchTerm);
    final normPart = (partNo.isEmpty || partNo == 'all')
        ? 'ALL'
        : L10nFormat.normalizeAsciiDigits(partNo).trim();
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
        if (await _hasLocalDb()) {
          final localPage = await _localDb.getVotersByVotingStatusPage(
            tenantId,
            voted: voted,
            partNo: partNo,
            searchTerm: searchTerm,
            cursorSlno: cursorSlno,
            cursorId: cursorId,
            page: page,
            pageSize: pageSize,
          );
          return {
            'items': localPage.items,
            'next_cursor_slno': localPage.nextCursorInt,
            'next_cursor_id': localPage.nextCursorId,
          };
        }
        Future<Map<String, dynamic>> runDirectSearch() async {
          final rows = await _runPartitionedVoterQuery(
            page: page,
            pageSize: pageSize,
            alreadySinglePart: normPart != 'ALL',
            omitDbOrderOnScan: true,
            stopEarlyOnFirstPage: true,
            applyFilters: (q) {
              if (voted) {
                q = q.or('has_voted.eq.true,favor_status.eq.voted');
              } else {
                q = q
                    .or('has_voted.is.null,has_voted.eq.false')
                    .or('favor_status.is.null,favor_status.neq.voted');
              }
              if (normPart != 'ALL') {
                q = q.eq('part_no', normPart);
              }
              if (safeTerm.isNotEmpty) {
                q = _applyComplaintTermFilter(q, safeTerm);
              }
              return q;
            },
          );
          final last = rows.isNotEmpty ? rows.last : null;
          return {
            'items': rows,
            'next_cursor_slno': last?['slnoinpart'],
            'next_cursor_id': last?['id'],
          };
        }

        // Bypass cursor RPC when searching so Postgres never times out sorting matching rows.
        if (safeTerm.isNotEmpty) {
          return runDirectSearch();
        }
        try {
          final resp = await _supabase
              .rpc('get_tenant_booth_voters_cursor', params: {
                'p_tenant_id': tenantId,
                'p_voted': voted,
                'p_part_no': normPart,
                'p_search': safeTerm,
                'p_cursor_slno': cursorSlno,
                'p_cursor_id': cursorId,
                'p_limit': pageSize,
              })
              .timeout(const Duration(seconds: 5));
          return Map<String, dynamic>.from(resp as Map);
        } on TimeoutException {
          return runDirectSearch();
        } on PostgrestException catch (e) {
          final missingRpc =
              e.code == 'PGRST202' || e.message.contains('get_tenant_booth_voters_cursor');
          if (!missingRpc && !_isStatementTimeout(e)) rethrow;
          return runDirectSearch();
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
    final hasLocal = await _hasLocalDb();
    final storageMode = hasLocal && await _isStorageDbMode();
    if (hasLocal) {
      await _localDb.applyLocalBulkVote(tenantId, voterIds, hasVoted);
    }
    var updatedCount = voterIds.length;
    try {
      if (storageMode) {
        final res = await _withTransientRetry(() async {
          final resp = await _supabase.rpc('bulk_upsert_tenant_voter_edits', params: {
            'p_tenant_id': tenantId,
            'p_voter_ids': voterIds,
            'p_patch': {
              'has_voted': hasVoted,
              'favor_status': hasVoted ? 'voted' : '',
            },
          });
          return Map<String, dynamic>.from(resp as Map);
        });
        updatedCount = (res['updated_count'] as num?)?.toInt() ?? voterIds.length;
      } else {
        final res = await _withTransientRetry(() async {
          final resp = await _supabase.rpc('bulk_mark_voters_voted', params: {
            'p_tenant_id': tenantId,
            'p_voter_ids': voterIds,
            'p_has_voted': hasVoted,
          });
          return Map<String, dynamic>.from(resp as Map);
        });
        updatedCount = (res['updated_count'] as num?)?.toInt() ?? voterIds.length;
      }
    } catch (e) {
      if (hasLocal && OfflineSyncService.isNetworkUnavailable(e)) {
        await _localDb.enqueueMutation(
          tenantId: tenantId,
          voterId: voterIds.first,
          opType: 'bulk_vote',
          payload: {'voter_ids': voterIds, 'has_voted': hasVoted},
        );
      } else {
        rethrow;
      }
    }
    for (final id in voterIds) {
      await _cache.invalidate(CacheService.voterDetailKey(tenantId, id));
    }
    await _cache.invalidateByPrefix('tenant:$tenantId:dashboard:');
    await _cache.invalidateByPrefix('tenant:$tenantId:voters:');
    await _cache.invalidateByPrefix('tenant:$tenantId:family_voting:');
    return updatedCount;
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
    if (await _mustStayZeroState()) return const CursorMapPage(items: []);
    final normPart = (partNo.isEmpty || partNo == 'all')
        ? 'ALL'
        : L10nFormat.normalizeAsciiDigits(partNo).trim();
    final safeSearch = _sanitizeFilterTerm(searchQuery);
    final cursorSig = cursorHouse != null
        ? 'c:$cursorTotal:$cursorPart:$cursorHouse'
        : 'p0:$pageSize';

    final raw = await _cache.getOrFetch<Map<String, dynamic>>(
      key: 'tenant:$tenantId:family_voting:v5:$normPart:${safeSearch.toLowerCase()}:$cursorSig',
      softTtl: const Duration(minutes: 1),
      hardTtl: const Duration(minutes: 15),
      forceRefresh: forceRefresh,
      persistToDisk: !kIsWeb,
      decode: (cached) => Map<String, dynamic>.from(cached as Map),
      fetcher: () async {
        if (await _hasLocalDb()) {
          final localRes = await _localDb.getFamilyVotingGroupsPage(
            tenantId,
            partNo: partNo,
            searchQuery: searchQuery,
            cursorOffset: cursorTotal,
            pageSize: pageSize,
          );
          return {
            'groups': localRes.items,
            'next_cursor_total': localRes.nextCursorInt,
            'next_cursor_part': 'LOCAL',
            'next_cursor_house': localRes.nextCursorId,
          };
        }
        try {
          final res = await _supabase
              .rpc('get_tenant_family_voting_groups', params: {
                'p_tenant_id': tenantId,
                'p_part_no': normPart,
                'p_search': safeSearch,
                'p_cursor_total': cursorTotal,
                'p_cursor_part': cursorPart,
                'p_cursor_house': cursorHouse,
                'p_limit': pageSize,
              })
              .timeout(const Duration(seconds: 8));
          final parsed = Map<String, dynamic>.from(res as Map);
          // Only apply the old >20 chawl-crowd guard if the backend is still
          // running the legacy un-migrated house-number RPC (without `family_code`).
          if (safeSearch.isEmpty && pageSize > 0) {
            final groups = List<Map<String, dynamic>>.from(
              (parsed['groups'] as List?) ?? const [],
            );
            final hasTreeSchema = groups.any((g) => g.containsKey('family_code'));
            if (!hasTreeSchema) {
              final sanitized = groups.where((g) {
                final cnt = (g['total_members'] as num?)?.toInt() ?? 0;
                return cnt >= 2 && cnt <= 20;
              }).toList();
              if (sanitized.length != groups.length && sanitized.isNotEmpty) {
                parsed['groups'] = sanitized;
              }
            }
          }
          return parsed;
        } on TimeoutException {
          return _fallbackFamilyVotingGroups(
            normPart: normPart,
            safeSearch: safeSearch,
            pageSize: pageSize,
          );
        } on PostgrestException catch (e) {
          if (!_isStatementTimeout(e) || safeSearch.isEmpty) rethrow;
          return _fallbackFamilyVotingGroups(
            normPart: normPart,
            safeSearch: safeSearch,
            pageSize: pageSize,
          );
        }
      },
    );

    final groups = ((raw['groups'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .where(
          (g) => safeSearch.isEmpty || familyGroupMatchesStrictSearch(g, safeSearch),
        )
        .toList();
    return CursorMapPage(
      items: groups,
      nextCursorInt: (raw['next_cursor_total'] as num?)?.toInt(),
      nextCursorText: raw['next_cursor_part']?.toString(),
      nextCursorSubText: raw['next_cursor_house']?.toString(),
      nextCursorId: raw['next_cursor_house']?.toString(),
    );
  }

  // ---------------------------------------------------------------------------
  // Nagar-Wise Address Bucketing (`voter_nagar_groups` + pure-Dart fallback)
  // ---------------------------------------------------------------------------

  static const Set<String> _nagarStopWordsEn = {
    'near', 'opp', 'opposite', 'behind', 'bhd', 'beside', 'front', 'infront',
    'at', 'post', 'tal', 'taluka', 'dist', 'district', 'pin', 'pincode', 'no',
    'num', 'number', 'sr', 'sno', 'hno', 'house', 'flat', 'room', 'plot',
    'survey', 'door', 'ward', 'booth', 'part', 'sec', 'sector', 'block', 'phase',
    'lane', 'gali', 'galli', 'road', 'rd', 'marg', 'street', 'st', 'chowk',
    'chawk', 'mandir', 'temple', 'masjid', 'church', 'school', 'college',
    'hospital', 'society', 'soc', 'apt', 'apartment', 'bldg', 'building',
    'chawl', 'niwas', 'sadan', 'bhavan', 'tower', 'complex', 'colony', 'area',
    'layout', 'extension', 'ext', 'extn', 'pune', 'mumbai', 'thane', 'nashik',
    'nagpur', 'goa', 'maharashtra', 'india', 'of', 'the', 'and', 'in',
    'palika', 'parishad', 'nigam', 'panchayat', 'sevak', 'mahanagar', 'upnagar',
    'zopadpatti',
  };

  static const Set<String> _nagarMultiPrefixEn = {
    'sai', 'sri', 'shri', 'shree', 'sant', 'sadguru', 'swami', 'dr', 'late',
    'chhatrapati', 'mahatma', 'sardar', 'netaji', 'veer', 'lokmanya',
    'babasaheb', 'pandit', 'indira', 'rajiv', 'sanjay', 'subhash', 'lal',
    'bahadur', 'bhagat', 'chandra', 'ram', 'krishna', 'shiv', 'shiva', 'jai',
    'om', 'new', 'old', 'nav', 'nava', 'east', 'west', 'north', 'south',
    'upper', 'lower', 'bal', 'baba', 'mata', 'mauli', 'gautam', 'ambedkar',
    'mahavir', 'gyaneshwar', 'dnyaneshwar', 'tukaram', 'namdeo', 'jyotiba',
    'phule', 'vidya', 'shanti', 'anand', 'prem', 'azad', 'tilak', 'gandhi',
    'nehru', 'patel', 'bose', 'shivaji',
  };

  static const Set<String> _nagarStopWordsMr = {
    'जवळ', 'मागे', 'समोर', 'पाशी', 'जवळच', 'रोड', 'रस्ता', 'मार्ग', 'गल्ली',
    'लेन', 'चौक', 'मंदीर', 'मंदिर', 'शाळा', 'विद्यालय', 'कॉलेज', 'हॉस्पिटल',
    'रुग्णालय', 'सोसायटी', 'अपार्टमेंट', 'इमारत', 'चाळ', 'निवास', 'सदन', 'भवन',
    'टॉवर', 'कॉम्प्लेक्स', 'कॉलनी', 'भाग', 'वॉर्ड', 'प्रभाग', 'बूथ', 'घर', 'फ्लॅट',
    'रूम', 'खोली', 'प्लॉट', 'क्र', 'नं', 'नंबर', 'स', 'पुणे', 'मुंबई', 'ठाणे',
    'नाशिक', 'नागपूर', 'गोवा', 'महाराष्ट्र', 'पालिका', 'परिषद', 'निगम',
    'पंचायत', 'सेवक', 'महानगर', 'उपनगर', 'झोपडपट्टी', 'आणि', 'व', 'मध्ये',
    'येथे', 'पास', 'के', 'सामने', 'पीछे', 'गली',
  };

  static const Set<String> _nagarMultiPrefixMr = {
    'साई', 'सांई', 'श्री', 'संत', 'सद्गुरू', 'स्वामी', 'डॉ', 'कै', 'छत्रपती',
    'महात्मा', 'सरदार', 'नेताजी', 'वीर', 'लोकमान्य', 'बाबासाहेब', 'पंडित',
    'इंदिरा', 'राजीव', 'संजय', 'सुभाष', 'लाल', 'बहादूर', 'भगत', 'चंद्र', 'राम',
    'कृष्ण', 'शिव', 'शिवा', 'जय', 'ओम', 'नवीन', 'जुने', 'नव', 'पूर्व', 'पश्चिम',
    'उत्तर', 'दक्षिण', 'बाबा', 'माता', 'माऊली', 'गौतम', 'आंबेडकर', 'महावीर',
    'ज्ञानेश्वर', 'तुकाराम', 'नामदेव', 'ज्योतिबा', 'फुले', 'विद्या', 'शांती',
    'आनंद', 'प्रेम', 'आझाद', 'टिळक', 'गांधी', 'नेहरू', 'पटेल', 'बोस', 'शिवाजी',
  };

  static String _toTitleCase(String input) {
    return input
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');
  }

  static String? _extractNagarEn(String? addr) {
    final raw = addr?.trim() ?? '';
    if (raw.isEmpty) return null;
    final segs = raw.split(RegExp(r'[,;\|\r\n]+')).map((s) => s.trim()).where((s) => s.isNotEmpty);
    final municipalRe = RegExp(
      r'\b(maha\s*nagar|up\s*nagar|nagar\s+(road|rd|marg|palika|parishad|nigam|panchayat|sevak|bhavan))\b',
      caseSensitive: false,
    );
    final uptoRe = RegExp(r'^(.*?\b[A-Za-z]*nagar)\b', caseSensitive: false);
    final tokRe = RegExp(r"[A-Za-z0-9./'-]+");
    for (final seg in segs) {
      final clean = seg.replaceAll(municipalRe, ' ');
      final m = uptoRe.firstMatch(clean);
      if (m == null) continue;
      final toks = tokRe.allMatches(m.group(1)!).map((e) => e.group(0)!).toList();
      if (toks.isEmpty) continue;
      final last = toks.last;
      if (last.toLowerCase() == 'nagar') {
        final chosen = <String>[];
        for (int j = toks.length - 2; j >= 0; j--) {
          final tok = toks[j];
          final tl = tok.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
          if (tl.isEmpty || RegExp(r'[0-9]').hasMatch(tok) || tok.contains('/') || tok.contains('.')) {
            break;
          }
          if (_nagarStopWordsEn.contains(tl)) break;
          chosen.insert(0, tok);
          if (chosen.length >= 3) break;
          if (chosen.length >= 2 && !_nagarMultiPrefixEn.contains(tl)) break;
        }
        if (chosen.isNotEmpty) {
          return _toTitleCase('${chosen.join(' ')} Nagar');
        }
      } else {
        final stem = last.toLowerCase().replaceFirst(RegExp(r'nagar$'), '');
        if (stem.length >= 2 && !_nagarStopWordsEn.contains(stem)) {
          return _toTitleCase(last);
        }
      }
    }
    return null;
  }

  static String? _extractNagarMr(String? addr) {
    final raw = addr?.trim() ?? '';
    if (raw.isEmpty) return null;
    final segs = raw.split(RegExp(r'[,;\|\r\n]+')).map((s) => s.trim()).where((s) => s.isNotEmpty);
    final municipalRe = RegExp(r'(महानगर|महानगरपालिका|उपनगर|नगर\s*(रोड|रस्ता|मार्ग|पालिका|परिषद|निगम|पंचायत|सेवक|भवन))');
    for (final seg in segs) {
      final clean = seg.replaceAll(municipalRe, ' ');
      final pos = clean.indexOf('नगर');
      if (pos < 0) continue;
      final upto = clean.substring(0, pos + 3).trim();
      final toks = upto.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
      if (toks.isEmpty) continue;
      final last = toks.last.replaceAll(RegExp(r'^[ .,\-/]+|[ .,\-/]+$'), '');
      if (last == 'नगर') {
        final chosen = <String>[];
        for (int j = toks.length - 2; j >= 0; j--) {
          final tok = toks[j].replaceAll(RegExp(r'^[ .,\-/]+|[ .,\-/]+$'), '');
          if (tok.isEmpty || RegExp(r'[0-9०-९]').hasMatch(tok) || tok.contains('/')) {
            break;
          }
          if (_nagarStopWordsMr.contains(tok)) break;
          chosen.insert(0, tok);
          if (chosen.length >= 3) break;
          if (chosen.length >= 2 && !_nagarMultiPrefixMr.contains(tok)) break;
        }
        if (chosen.isNotEmpty) return '${chosen.join(' ')} नगर';
      } else if (last.endsWith('नगर')) {
        final stem = last.substring(0, last.length - 3);
        if (stem.length >= 2 && !_nagarStopWordsMr.contains(stem)) return last;
      }
    }
    return null;
  }

  /// Extracts canonical `(nagar_key, label_mr, label_en)` bucket from a voter's
  /// explicit `nagar` or address fields (`v_address`, `v_address_l1`), matching
  /// SQL `_resolve_voter_nagar_bucket`.
  static ({String key, String labelMr, String labelEn})? extractNagarBucketFromRow(
    Map<String, dynamic> row,
  ) {
    final explicit = (row['nagar'] ?? '').toString().trim();
    final addrMr = (row['v_address'] ?? '').toString();
    final addrEn = (row['v_address_l1'] ?? '').toString();
    String? en;
    String? mr;

    if (explicit.isNotEmpty &&
        !const {'others', 'na', 'n/a', 'nil', 'none', '-'}.contains(explicit.toLowerCase())) {
      if (L10nFormat.hasDevanagari(explicit)) {
        mr = _extractNagarMr(addrMr) ?? explicit;
        en = _extractNagarEn(addrEn) ?? L10nFormat.devanagariToEnglish(mr);
      } else {
        en = _toTitleCase(explicit);
        mr = _extractNagarMr(addrMr) ?? en;
      }
    } else {
      en = _extractNagarEn(addrEn) ?? _extractNagarEn(addrMr);
      mr = _extractNagarMr(addrMr);
      if (en == null && mr != null) {
        en = L10nFormat.devanagariToEnglish(mr);
      }
    }
    if (en != null && L10nFormat.hasDevanagari(en)) {
      en = L10nFormat.devanagariToEnglish(en);
    }

    final base = (en ?? mr ?? '').trim();
    if (base.isEmpty) return null;

    final key = base
        .toLowerCase()
        .replaceFirstMapped(RegExp(r'\s+(nagar|नगर)$'), (m) => m.group(1)!)
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (key.isEmpty || const {'nagar', 'नगर', 'others'}.contains(key)) {
      return null;
    }
    final cleanEn = (en != null && en.trim().isNotEmpty) ? en.trim() : base;
    return (key: key, labelMr: mr ?? cleanEn, labelEn: cleanEn);
  }

  static const Set<String> _societyStopWordsEn = {
    'near', 'opp', 'opposite', 'behind', 'bhd', 'beside', 'front', 'infront',
    'at', 'post', 'tal', 'taluka', 'dist', 'district', 'pin', 'pincode', 'no',
    'num', 'number', 'sr', 'sno', 'hno', 'house', 'flat', 'room', 'plot',
    'survey', 'door', 'ward', 'booth', 'part', 'sec', 'sector', 'block', 'phase',
    'wing', 'floor', 'flr', 'lane', 'gali', 'galli', 'road', 'rd', 'marg',
    'street', 'st', 'chowk', 'chawk', 'mandir', 'temple', 'masjid', 'church',
    'school', 'college', 'hospital', 'pune', 'mumbai', 'thane', 'nashik',
    'nagpur', 'goa', 'maharashtra', 'india', 'of', 'the', 'and', 'in',
    'bldg', 'building', 'society', 'soc', 'apt', 'apartment', 'imarat',
  };

  static const Set<String> _societyModsEn = {
    'co', 'op', 'coop', 'co-op', 'hsg', 'housing', 'cooperative', 'co-operative',
  };

  static final RegExp _societyPriEnRe = RegExp(
    r'\b(society|soc|chs|building|bldg|imarat|apartments?|apts?|towers?|complex|residency|heights|enclave|chawl|arcade|plaza|villas?|terraces?|greens|mansion|crest|regency|avenue|estates?|sankul)\b',
    caseSensitive: false,
  );
  static final RegExp _societySecEnRe = RegExp(
    r'\b(niwas|sadan|bhavan|vihar|dham|kunj|niketan|palace)\b',
    caseSensitive: false,
  );

  static const Set<String> _societyStopWordsMr = {
    'जवळ', 'मागे', 'समोर', 'पाशी', 'जवळच', 'रोड', 'रस्ता', 'मार्ग', 'गल्ली',
    'लेन', 'चौक', 'मंदीर', 'मंदिर', 'शाळा', 'विद्यालय', 'कॉलेज', 'हॉस्पिटल',
    'रुग्णालय', 'भाग', 'वॉर्ड', 'प्रभाग', 'बूथ', 'घर', 'फ्लॅट', 'रूम', 'खोली',
    'प्लॉट', 'विंग', 'मजला', 'क्र', 'नं', 'नंबर', 'स', 'पुणे', 'मुंबई', 'ठाणे',
    'नाशिक', 'नागपूर', 'गोवा', 'महाराष्ट्र', 'आणि', 'व', 'मध्ये', 'येथे', 'पास',
    'के', 'सामने', 'पीछे', 'गली', 'सोसायटी', 'इमारत', 'बिल्डिंग', 'बिल्डींग',
    'अपार्टमेंट', 'अॅपार्टमेंट',
  };

  static const Set<String> _societyModsMr = {
    'को', 'ऑप', 'को-ऑप', 'गृहनिर्माण', 'सहकारी', 'हाऊसिंग', 'हौसिंग',
  };

  static final RegExp _societyPriMrRe = RegExp(
    r'(सोसायटी|संस्था|इमारत|बिल्डिंग|बिल्डींग|अपार्टमेंट|अॅपार्टमेंट|एन्क्लेव्ह|कॉम्प्लेक्स|रेसिडेन्सी|रेसीडेन्सी|हाइट्स|हाईट्स|टॉवर|टॉवर्स|चाळ|संकुल|आर्केड|प्लाझा|टेरेस|मॅन्शन)',
  );
  static final RegExp _societySecMrRe = RegExp(
    r'(निवास|सदन|भवन|विहार|धाम|कुंज|निकेतन|पॅलेस)',
  );

  static String? _extractSocietyEn(String? addr) {
    final raw = addr?.trim() ?? '';
    if (raw.isEmpty) return null;
    final segs = raw.split(RegExp(r'[,;\|\r\n]+')).map((s) => s.trim()).where((s) => s.isNotEmpty);
    final tokRe = RegExp(r"[A-Za-z0-9./'-]+");
    for (final seg in segs) {
      final m = _societyPriEnRe.firstMatch(seg) ?? _societySecEnRe.firstMatch(seg);
      if (m == null) continue;
      final upto = seg.substring(0, m.end).trim();
      final toks = tokRe.allMatches(upto).map((e) => e.group(0)!).toList();
      if (toks.length < 2) continue;
      final marker = toks.last;
      final chosen = <String>[];
      var realWords = 0;
      for (int j = toks.length - 2; j >= 0; j--) {
        final tok = toks[j];
        final tl = tok.toLowerCase().replaceAll(RegExp(r'[^a-z-]'), '');
        if (tl.isEmpty || RegExp(r'[0-9]').hasMatch(tok) || tok.contains('/') || tok.contains('.')) {
          break;
        }
        if (_societyStopWordsEn.contains(tl)) break;
        chosen.insert(0, tok);
        if (!_societyModsEn.contains(tl)) realWords++;
        if (realWords >= 3 || chosen.length >= 5) break;
      }
      if (realWords > 0) {
        if (marker.toUpperCase() == 'CHS') {
          return '${_toTitleCase(chosen.join(' '))} CHS';
        }
        return _toTitleCase('${chosen.join(' ')} $marker');
      }
    }
    return null;
  }

  static String? _extractSocietyMr(String? addr) {
    final raw = addr?.trim() ?? '';
    if (raw.isEmpty) return null;
    final segs = raw.split(RegExp(r'[,;\|\r\n]+')).map((s) => s.trim()).where((s) => s.isNotEmpty);
    for (final seg in segs) {
      final m = _societyPriMrRe.firstMatch(seg) ?? _societySecMrRe.firstMatch(seg);
      if (m == null) continue;
      final upto = seg.substring(0, m.end).trim();
      final toks = upto.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
      if (toks.length < 2) continue;
      final marker = toks.last.replaceAll(RegExp(r'^[ .,\-/]+|[ .,\-/]+$'), '');
      final chosen = <String>[];
      var realWords = 0;
      for (int j = toks.length - 2; j >= 0; j--) {
        final tok = toks[j].replaceAll(RegExp(r'^[ .,\-/]+|[ .,\-/]+$'), '');
        if (tok.isEmpty || RegExp(r'[0-9०-९]').hasMatch(tok) || tok.contains('/')) {
          break;
        }
        if (_societyStopWordsMr.contains(tok)) break;
        chosen.insert(0, tok);
        if (!_societyModsMr.contains(tok)) realWords++;
        if (realWords >= 3 || chosen.length >= 5) break;
      }
      if (realWords > 0) return '${chosen.join(' ')} $marker';
    }
    return null;
  }

  /// Extracts canonical `(key, labelMr, labelEn)` bucket for a voter's Society,
  /// Building, or Imarat name from `society` + address fields, matching SQL
  /// `_resolve_voter_society_bucket`.
  static ({String key, String labelMr, String labelEn})? extractSocietyBucketFromRow(
    Map<String, dynamic> row,
  ) {
    final explicit = (row['society'] ?? '').toString().trim();
    final addrMr = (row['v_address'] ?? '').toString();
    final addrEn = (row['v_address_l1'] ?? '').toString();
    String? en;
    String? mr;

    if (explicit.isNotEmpty &&
        !const {'others', 'na', 'n/a', 'nil', 'none', '-'}.contains(explicit.toLowerCase())) {
      if (L10nFormat.hasDevanagari(explicit)) {
        mr = _extractSocietyMr(addrMr) ?? explicit;
        en = _extractSocietyEn(addrEn) ?? L10nFormat.devanagariToEnglish(mr);
      } else {
        en = _toTitleCase(explicit);
        mr = _extractSocietyMr(addrMr) ?? en;
      }
    } else {
      en = _extractSocietyEn(addrEn) ?? _extractSocietyEn(addrMr);
      mr = _extractSocietyMr(addrMr);
      if (en == null && mr != null) {
        en = L10nFormat.devanagariToEnglish(mr);
      }
    }
    if (en != null && L10nFormat.hasDevanagari(en)) {
      en = L10nFormat.devanagariToEnglish(en);
    }

    final base = (en ?? mr ?? '').trim();
    if (base.isEmpty) return null;

    var key = base
        .toLowerCase()
        .replaceAll(RegExp(r'[.,/\-]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    key = key
        .replaceAll(RegExp(r'\bbldg\b'), 'building')
        .replaceAll(RegExp(r'\b(apts?|apartments)\b'), 'apartment')
        .replaceAll(RegExp(r'\bsoc\b'), 'society')
        .replaceAll(RegExp(r'\btowers\b'), 'tower');

    if (key.isEmpty ||
        const {
          'others',
          'society',
          'building',
          'apartment',
          'imarat',
        }.contains(key)) {
      return null;
    }
    final cleanEn = (en != null && en.trim().isNotEmpty) ? en.trim() : base;
    return (key: key, labelMr: mr ?? cleanEn, labelEn: cleanEn);
  }

  Future<NagarBucketPage> getNagarBucketGroupsPage({
    String partNo = 'all',
    String searchQuery = '',
    int? cursorCount,
    String? cursorKey,
    int pageSize = 30,
    bool forceRefresh = false,
  }) =>
      _getAddressBucketGroupsPage(
        isSociety: false,
        partNo: partNo,
        searchQuery: searchQuery,
        cursorCount: cursorCount,
        cursorKey: cursorKey,
        pageSize: pageSize,
        forceRefresh: forceRefresh,
      );

  Future<NagarBucketPage> getSocietyBucketGroupsPage({
    String partNo = 'all',
    String searchQuery = '',
    int? cursorCount,
    String? cursorKey,
    int pageSize = 30,
    bool forceRefresh = false,
  }) =>
      _getAddressBucketGroupsPage(
        isSociety: true,
        partNo: partNo,
        searchQuery: searchQuery,
        cursorCount: cursorCount,
        cursorKey: cursorKey,
        pageSize: pageSize,
        forceRefresh: forceRefresh,
      );

  Future<NagarBucketPage> _getAddressBucketGroupsPage({
    required bool isSociety,
    String partNo = 'all',
    String searchQuery = '',
    int? cursorCount,
    String? cursorKey,
    int pageSize = 30,
    bool forceRefresh = false,
  }) async {
    if (await _mustStayZeroState()) {
      return const NagarBucketPage(items: [], totalCount: 0);
    }
    final normPart = (partNo.isEmpty || partNo == 'all')
        ? 'ALL'
        : L10nFormat.normalizeAsciiDigits(partNo).trim();
    final safeSearch = _sanitizeFilterTerm(searchQuery);
    final cursorSig = cursorKey != null ? 'c:$cursorCount:$cursorKey' : 'p0:$pageSize';
    final kind = isSociety ? 'society' : 'nagar';
    final rpcName = isSociety ? 'get_tenant_society_groups' : 'get_tenant_nagar_groups';

    final raw = await _cache.getOrFetch<Map<String, dynamic>>(
      key: 'tenant:$tenantId:${kind}_buckets:v2:$normPart:${safeSearch.toLowerCase()}:$cursorSig',
      softTtl: const Duration(minutes: 5),
      hardTtl: const Duration(hours: 2),
      forceRefresh: forceRefresh,
      persistToDisk: !kIsWeb,
      decode: (cached) => Map<String, dynamic>.from(cached as Map),
      fetcher: () async {
        if (await _hasLocalDb()) {
          final localBuckets = await _localDb.getBucketGroupsPage(
            tenantId,
            isSociety: isSociety,
            partNo: partNo,
            searchQuery: searchQuery,
            cursorCount: cursorCount,
            cursorKey: cursorKey,
            pageSize: pageSize,
          );
          return {
            'items': localBuckets.items,
            'total_count': localBuckets.totalCount,
            'next_cursor_count': localBuckets.nextCursorCount,
            'next_cursor_key': localBuckets.nextCursorKey,
          };
        }
        try {
          final res = await _supabase
              .rpc(rpcName, params: {
                'p_tenant_id': tenantId,
                'p_part_no': normPart,
                'p_search': safeSearch,
                'p_cursor_count': cursorCount,
                'p_cursor_key': cursorKey,
                'p_limit': pageSize,
              })
              .timeout(const Duration(seconds: 8));
          return Map<String, dynamic>.from(res as Map);
        } on TimeoutException {
          return _fallbackAddressBucketGroups(
            isSociety: isSociety,
            normPart: normPart,
            safeSearch: safeSearch,
            pageSize: pageSize,
          );
        } on PostgrestException catch (e) {
          final isMissingRpc = e.code == 'PGRST202' || e.message.contains(rpcName);
          if (!isMissingRpc && !_isStatementTimeout(e)) rethrow;
          return _fallbackAddressBucketGroups(
            isSociety: isSociety,
            normPart: normPart,
            safeSearch: safeSearch,
            pageSize: pageSize,
          );
        }
      },
    );

    final items = ((raw['items'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    return NagarBucketPage(
      items: items,
      totalCount: (raw['total_count'] as num?)?.toInt() ?? items.length,
      nextCursorCount: (raw['next_cursor_count'] as num?)?.toInt(),
      nextCursorKey: raw['next_cursor_key']?.toString(),
    );
  }

  Future<void> prefetchNagarBucketGroupsNextPage({
    required String partNo,
    required String searchQuery,
    int? cursorCount,
    String? cursorKey,
    int pageSize = 30,
  }) async {
    try {
      await getNagarBucketGroupsPage(
        partNo: partNo,
        searchQuery: searchQuery,
        cursorCount: cursorCount,
        cursorKey: cursorKey,
        pageSize: pageSize,
      );
    } catch (_) {}
  }

  Future<void> prefetchSocietyBucketGroupsNextPage({
    required String partNo,
    required String searchQuery,
    int? cursorCount,
    String? cursorKey,
    int pageSize = 30,
  }) async {
    try {
      await getSocietyBucketGroupsPage(
        partNo: partNo,
        searchQuery: searchQuery,
        cursorCount: cursorCount,
        cursorKey: cursorKey,
        pageSize: pageSize,
      );
    } catch (_) {}
  }

  Future<GroupSummaryPage> getNagarBucketVotersPage({
    required String nagarKey,
    String partNo = 'all',
    String searchQuery = '',
    int page = 0,
    int pageSize = 50,
    bool forceRefresh = false,
  }) =>
      _getAddressBucketVotersPage(
        isSociety: false,
        bucketKey: nagarKey,
        partNo: partNo,
        searchQuery: searchQuery,
        page: page,
        pageSize: pageSize,
        forceRefresh: forceRefresh,
      );

  Future<GroupSummaryPage> getSocietyBucketVotersPage({
    required String societyKey,
    String partNo = 'all',
    String searchQuery = '',
    int page = 0,
    int pageSize = 50,
    bool forceRefresh = false,
  }) =>
      _getAddressBucketVotersPage(
        isSociety: true,
        bucketKey: societyKey,
        partNo: partNo,
        searchQuery: searchQuery,
        page: page,
        pageSize: pageSize,
        forceRefresh: forceRefresh,
      );

  Future<GroupSummaryPage> _getAddressBucketVotersPage({
    required bool isSociety,
    required String bucketKey,
    String partNo = 'all',
    String searchQuery = '',
    int page = 0,
    int pageSize = 50,
    bool forceRefresh = false,
  }) async {
    if (await _mustStayZeroState()) {
      return const GroupSummaryPage(
        items: [],
        totalCount: 0,
        fromPrecomputedTable: true,
      );
    }
    final normPart = (partNo.isEmpty || partNo == 'all')
        ? 'ALL'
        : L10nFormat.normalizeAsciiDigits(partNo).trim();
    final safeSearch = _sanitizeFilterTerm(searchQuery);
    final kind = isSociety ? 'society' : 'nagar';
    final rpcName = isSociety ? 'get_tenant_society_voters' : 'get_tenant_nagar_voters';
    final keyParam = isSociety ? 'p_society_key' : 'p_nagar_key';

    final raw = await _cache.getOrFetch<Map<String, dynamic>>(
      key: 'tenant:$tenantId:${kind}_voters:v1:$bucketKey:$normPart:${safeSearch.toLowerCase()}:$page:$pageSize',
      softTtl: const Duration(minutes: 3),
      hardTtl: const Duration(hours: 1),
      forceRefresh: forceRefresh,
      persistToDisk: !kIsWeb,
      decode: (cached) => Map<String, dynamic>.from(cached as Map),
      fetcher: () async {
        if (await _hasLocalDb()) {
          final localPage = await _localDb.getBucketVotersPage(
            tenantId,
            isSociety: isSociety,
            bucketKey: bucketKey,
            partNo: partNo,
            searchQuery: searchQuery,
            page: page,
            pageSize: pageSize,
          );
          return {'items': localPage.items, 'total_count': localPage.totalCount};
        }
        try {
          final res = await _supabase
              .rpc(rpcName, params: {
                'p_tenant_id': tenantId,
                keyParam: bucketKey,
                'p_part_no': normPart,
                'p_search': safeSearch,
                'p_offset': page * pageSize,
                'p_limit': pageSize,
              })
              .timeout(const Duration(seconds: 8));
          return Map<String, dynamic>.from(res as Map);
        } on TimeoutException {
          return _fallbackAddressBucketVoters(
            isSociety: isSociety,
            bucketKey: bucketKey,
            normPart: normPart,
            safeSearch: safeSearch,
            page: page,
            pageSize: pageSize,
          );
        } on PostgrestException catch (e) {
          final isMissingRpc = e.code == 'PGRST202' || e.message.contains(rpcName);
          if (!isMissingRpc && !_isStatementTimeout(e)) rethrow;
          return _fallbackAddressBucketVoters(
            isSociety: isSociety,
            bucketKey: bucketKey,
            normPart: normPart,
            safeSearch: safeSearch,
            page: page,
            pageSize: pageSize,
          );
        }
      },
    );

    final items = ((raw['items'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    return GroupSummaryPage(
      items: items,
      totalCount: (raw['total_count'] as num?)?.toInt() ?? items.length,
    );
  }

  Future<Map<String, dynamic>> _fallbackAddressBucketGroups({
    required bool isSociety,
    required String normPart,
    required String safeSearch,
    required int pageSize,
  }) async {
    final keyField = isSociety ? 'society_key' : 'nagar_key';
    var query = _supabase
        .from(kVotersTable)
        .select('id,part_no,nagar,society,v_address,v_address_l1,has_voted,favor_status')
        .eq('tenant_id', tenantId);
    if (normPart != 'ALL') {
      query = query.eq('part_no', normPart);
    }
    if (!isSociety) {
      query = query.or('v_address_l1.ilike.*nagar*,v_address.ilike.*नगर*,nagar.not.is.null');
    } else {
      query = query.or('v_address_l1.not.is.null,v_address.not.is.null,society.not.is.null');
    }
    final rows = List<Map<String, dynamic>>.from(
      await query.limit(4000).timeout(const Duration(seconds: 8)),
    );

    final buckets = <String, Map<String, dynamic>>{};
    final boothSets = <String, Set<String>>{};
    for (final r in rows) {
      final resolved =
          isSociety ? extractSocietyBucketFromRow(r) : extractNagarBucketFromRow(r);
      if (resolved == null) continue;
      final qLow = safeSearch.toLowerCase();
      if (qLow.isNotEmpty &&
          !resolved.labelEn.toLowerCase().contains(qLow) &&
          !resolved.labelMr.toLowerCase().contains(qLow) &&
          !resolved.key.contains(qLow)) {
        continue;
      }
      final part = (r['part_no'] ?? '').toString().trim();
      final voted = r['has_voted'] == true || r['favor_status'] == 'voted';
      final b = buckets.putIfAbsent(
        resolved.key,
        () => {
          keyField: resolved.key,
          'part_no': normPart,
          'label_mr': resolved.labelMr,
          'label_en': resolved.labelEn,
          'voter_count': 0,
          'voted_count': 0,
          'booth_count': 0,
        },
      );
      b['voter_count'] = (b['voter_count'] as int) + 1;
      if (voted) b['voted_count'] = (b['voted_count'] as int) + 1;
      if (part.isNotEmpty) {
        boothSets.putIfAbsent(resolved.key, () => <String>{}).add(part);
      }
    }
    for (final e in buckets.entries) {
      e.value['booth_count'] = boothSets[e.key]?.length ?? 1;
    }
    final list = buckets.values.toList()
      ..sort((a, b) {
        final cmp = (b['voter_count'] as int).compareTo(a['voter_count'] as int);
        if (cmp != 0) return cmp;
        return (a[keyField] as String).compareTo(b[keyField] as String);
      });
    return {
      'items': list.take(pageSize).toList(),
      'total_count': list.length,
    };
  }

  Future<Map<String, dynamic>> _fallbackAddressBucketVoters({
    required bool isSociety,
    required String bucketKey,
    required String normPart,
    required String safeSearch,
    required int page,
    required int pageSize,
  }) async {
    final stem = isSociety
        ? (bucketKey.split(' ').firstOrNull ?? bucketKey)
        : bucketKey.replaceFirst(RegExp(r'(nagar|नगर)$'), '').trim();
    final filterStem = stem.isNotEmpty ? stem : bucketKey;
    final col = isSociety ? 'society' : 'nagar';
    var query = _supabase
        .from(kVotersTable)
        .select(listColumns)
        .eq('tenant_id', tenantId);
    if (normPart != 'ALL') query = query.eq('part_no', normPart);
    final qStem = _quotePostgrestVal('*$filterStem*');
    query = query.or('$col.ilike.$qStem,v_address_l1.ilike.$qStem,v_address.ilike.$qStem');
    final rows = List<Map<String, dynamic>>.from(
      await query.limit(1500).timeout(const Duration(seconds: 8)),
    );
    final filtered = rows.where((r) {
      final b =
          isSociety ? extractSocietyBucketFromRow(r) : extractNagarBucketFromRow(r);
      if (b == null || b.key != bucketKey) return false;
      return safeSearch.isEmpty || matchesLocalSearchQuery(r, safeSearch);
    }).toList();
    final start = page * pageSize;
    final slice = start < filtered.length
        ? filtered.skip(start).take(pageSize).toList()
        : const <Map<String, dynamic>>[];
    return {
      'items': slice,
      'total_count': filtered.length,
    };
  }

  /// Enforces strict whole-word first/last name matching on family search results
  /// so searching `"arun"` never surfaces `"Varun"`, `"Varuna"`, `"Karuna"`, or
  /// middle-name-only matches.
  static bool familyGroupMatchesStrictSearch(
    Map<String, dynamic> group,
    String rawQuery,
  ) {
    final clean = _sanitizeFilterTerm(rawQuery);
    if (clean.isEmpty) return true;
    final members = (group['members'] as List? ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    if (members.any((m) => matchesLocalSearchQuery(m, clean))) {
      return true;
    }
    if (_digitsOnlyRe.hasMatch(clean)) {
      final groupHouse = (group['house_number'] ?? '').toString();
      if (_houseNumberParts(groupHouse).contains(clean)) return true;
    }
    return false;
  }

  Future<Map<String, dynamic>> _fallbackFamilyVotingGroups({
    required String normPart,
    required String safeSearch,
    required int pageSize,
  }) async {
    final matched = await _runPartitionedVoterQuery(
      page: 0,
      pageSize: safeSearch.isNotEmpty ? 45 : 160,
      alreadySinglePart: normPart != 'ALL',
      omitDbOrderOnScan: true,
      stopEarlyOnFirstPage: true,
      applyFilters: (q) {
        if (normPart != 'ALL') q = q.eq('part_no', normPart);
        if (safeSearch.isNotEmpty) {
          q = _applyComplaintTermFilter(q, safeSearch);
        }
        return q;
      },
    );

    if (matched.isEmpty) return {'groups': const []};

    List<Map<String, dynamic>> cohortRows = matched;
    if (safeSearch.isNotEmpty) {
      // Fetch full (part_no, surname) cohorts around the search hits so single
      // matched individuals link up with their complete families (spouse,
      // parents, children) before building trees.
      final orPairs = <String>[];
      final seenPairs = <String>{};
      for (final m in matched) {
        final part = (m['part_no'] ?? '').toString().trim();
        final lnEn = (m['applicant_last_name_l1'] ?? '').toString().trim();
        final lnMr = (m['applicant_last_name'] ?? '').toString().trim();
        if (part.isEmpty) continue;
        if (lnEn.isNotEmpty && seenPairs.add('$part:en:$lnEn')) {
          orPairs.add(
            'and(part_no.eq.${_quotePostgrestVal(part)},applicant_last_name_l1.eq.${_quotePostgrestVal(lnEn)})',
          );
        } else if (lnMr.isNotEmpty && seenPairs.add('$part:mr:$lnMr')) {
          orPairs.add(
            'and(part_no.eq.${_quotePostgrestVal(part)},applicant_last_name.eq.${_quotePostgrestVal(lnMr)})',
          );
        }
        if (orPairs.length >= 25) break;
      }
      if (orPairs.isNotEmpty) {
        try {
          final resp = await _supabase
              .from(kVotersTable)
              .select(listColumns)
              .eq('tenant_id', tenantId)
              .or(orPairs.join(','))
              .limit(600)
              .timeout(const Duration(seconds: 8));
          cohortRows = List<Map<String, dynamic>>.from(resp);
        } catch (_) {}
      }
    }

    final trees = buildFamilyTreesFromVoters(cohortRows)
        .where(
          (g) => safeSearch.isEmpty || familyGroupMatchesStrictSearch(g, safeSearch),
        )
        .toList();
    return {'groups': trees.take(pageSize).toList()};
  }

  // ---------------------------------------------------------------------------
  // Hierarchical Family-Wise Tree Builder (Steps 1-6 + Edge Cases)
  // ---------------------------------------------------------------------------

  static final RegExp _numTokensRe = RegExp(r'\d+');
  static const Set<String> _junkHouses = {
    '0',
    'na',
    'n/a',
    'nil',
    'none',
    'others',
    '-',
  };

  static List<String> _nameTokens(String raw) {
    final norm = _sanitizeFilterTerm(raw).toLowerCase();
    if (norm.isEmpty) return const [];
    return norm.split(_tokenSplitRe).where((t) => t.isNotEmpty).toList();
  }

  static List<String> _houseNumberParts(String raw) {
    final norm = L10nFormat.normalizeAsciiDigits(raw).trim();
    if (norm.isEmpty || _junkHouses.contains(norm.toLowerCase())) {
      return const [];
    }
    return _numTokensRe.allMatches(norm).map((m) => m.group(0)!).toList();
  }

  static String _primaryLastToken(Map<String, dynamic> v) {
    final lnEn = _nameTokens((v['applicant_last_name_l1'] ?? '').toString());
    if (lnEn.isNotEmpty) return lnEn.last;
    final fullEn = _nameTokens((v['applicant_full_name_l1'] ?? '').toString());
    if (fullEn.isNotEmpty) return fullEn.last;
    final lnMr = _nameTokens((v['applicant_last_name'] ?? '').toString());
    if (lnMr.isNotEmpty) return lnMr.last;
    final fullMr = _nameTokens((v['applicant_full_name'] ?? '').toString());
    if (fullMr.isNotEmpty) return fullMr.last;
    return '';
  }

  static List<String> _fullTokensEn(Map<String, dynamic> v) {
    final en = _nameTokens((v['applicant_full_name_l1'] ?? '').toString());
    return en.isNotEmpty
        ? en
        : _nameTokens((v['applicant_full_name'] ?? '').toString());
  }

  static List<String> _relTokens(Map<String, dynamic> v) {
    final en = _nameTokens((v['relation_full_name_l1'] ?? '').toString());
    return en.isNotEmpty
        ? en
        : _nameTokens((v['relation_full_name'] ?? '').toString());
  }

  static bool _relMentionsPerson(
    List<String> relTokens,
    List<String> personTokens,
  ) {
    if (relTokens.isEmpty || personTokens.isEmpty) return false;
    return relTokens.first == personTokens.first &&
        relTokens.last == personTokens.last;
  }

  static bool _famTokenClose(String a, String b) {
    if (a == b) return true;
    if (a.length < 5 || b.length < 5 || (a.length - b.length).abs() > 1) {
      return false;
    }
    if (a.length == b.length) {
      var diffs = 0;
      for (var i = 0; i < a.length; i++) {
        if (a.codeUnitAt(i) != b.codeUnitAt(i)) {
          diffs++;
          if (diffs > 1) return false;
        }
      }
      return true;
    }
    final longer = a.length > b.length ? a : b;
    final shorter = a.length > b.length ? b : a;
    var i = 0;
    var j = 0;
    var diffs = 0;
    while (i < longer.length && j < shorter.length) {
      if (longer.codeUnitAt(i) != shorter.codeUnitAt(j)) {
        diffs++;
        if (diffs > 1) return false;
        i++;
      } else {
        i++;
        j++;
      }
    }
    return true;
  }

  static bool _famNameMatches(
    String rf,
    String rl,
    String pf,
    String pl,
  ) {
    if (rf.isEmpty || pf.isEmpty) return false;
    if (rl.isNotEmpty && pl.isNotEmpty && rl != pl && !_famTokenClose(rl, pl)) {
      return false;
    }
    return rf == pf || _famTokenClose(rf, pf);
  }

  static String _normAddrForBucket(Map<String, dynamic> v) {
    final raw = (v['v_address_l1'] ?? '').toString().trim().isNotEmpty
        ? (v['v_address_l1'] ?? '').toString()
        : (v['v_address'] ?? '').toString();
    return _sanitizeFilterTerm(raw).toLowerCase();
  }

  static String _normHouseRaw(Map<String, dynamic> v) {
    final raw = (v['house_number'] ?? '').toString().trim();
    final low = raw.toLowerCase();
    if (low.isEmpty || _junkHouses.contains(low) || low == '00' || low == '.') {
      return '';
    }
    return low.replaceAll(RegExp(r'\s+'), ' ');
  }

  static String _normGenderChar(Map<String, dynamic> v) {
    final g = (v['gender'] ?? '').toString().trim().toUpperCase();
    if (g.isEmpty) return '';
    return g[0];
  }

  static bool _samePlaceInBucket(
    Map<String, dynamic> a,
    Map<String, dynamic> b, {
    required String aHraw,
    required String bHraw,
    required Set<String> aHnums,
    required Set<String> bHnums,
    required String aAddr,
    required String bAddr,
    required String aRf,
    required String aRl,
    required String bRf,
    required String bRl,
    required String aF,
    required String aL,
    required String bF,
    required String bL,
  }) {
    if (aHraw.isNotEmpty && bHraw.isNotEmpty) {
      if (aHraw == bHraw) {
        final aPre = aAddr.length > 24 ? aAddr.substring(0, 24) : aAddr;
        final bPre = bAddr.length > 24 ? bAddr.substring(0, 24) : bAddr;
        if (aAddr.isEmpty || bAddr.isEmpty || aPre == bPre) return true;
      }
      if (aHnums.isNotEmpty &&
          bHnums.isNotEmpty &&
          (aHnums.containsAll(bHnums) || bHnums.containsAll(aHnums))) {
        return true;
      }
      return false;
    }

    if (aAddr.isNotEmpty && bAddr.isNotEmpty && aAddr == bAddr) return true;
    if (_famNameMatches(aRf, aRl, bF, bL) || _famNameMatches(bRf, bRl, aF, aL)) {
      return true;
    }
    if (aRf.isNotEmpty && aRf == bRf && aRl == bRl) return true;
    return false;
  }

  /// Builds hierarchical family trees (`FAM-001`, `FAM-002`, ...) from [voters]
  /// using Steps 1-6 + Both Real-Life Missing-Parent Edge Cases, returning
  /// groups ordered largest-first with members ordered in DFS tree preorder.
  static List<Map<String, dynamic>> buildFamilyTreesFromVoters(
    List<Map<String, dynamic>> voters, {
    int startingSeq = 1,
    int minMembers = 2,
  }) {
    // Dedup input voters by id/epic
    final seen = <String>{};
    final items = <_FamItem>[];
    for (var i = 0; i < voters.length; i++) {
      final v = voters[i];
      if (v['is_dead'] == true) continue;
      final vid = (v['id'] ?? v['epic_number'] ?? 'row_$i').toString();
      if (!seen.add(vid)) continue;

      final toks = _fullTokensEn(v);
      final explicitLast = _primaryLastToken(v);
      final last = toks.isNotEmpty ? toks.last : explicitLast;
      if (last.isEmpty) continue;
      final first = toks.isNotEmpty ? toks.first : '';
      final mid = toks.length >= 3 ? toks[1] : '';

      final rToks = _relTokens(v);
      final rFirst = rToks.isNotEmpty ? rToks.first : '';
      final rLast = rToks.length >= 2 ? rToks.last : '';
      final rType = (v['relation_type'] ?? '').toString().trim().toUpperCase();

      final hraw = _normHouseRaw(v);
      final hnums = hraw.isEmpty
          ? const <String>{}
          : _houseNumberParts((v['house_number'] ?? '').toString()).toSet();

      items.add(_FamItem(
        raw: v,
        key: vid,
        part: (v['part_no'] ?? '').toString().trim().isEmpty
            ? 'Others'
            : (v['part_no'] ?? '').toString().trim(),
        first: first,
        middle: mid,
        last: last,
        rFirst: rFirst,
        rLast: rLast,
        rType: rType,
        hraw: hraw,
        hnums: hnums,
        addr: _normAddrForBucket(v),
        age: (v['age'] as num?)?.toInt(),
        gender: _normGenderChar(v),
        slno: int.tryParse((v['slnoinpart'] ?? '').toString()) ?? 999999999,
      ));
    }

    // Group by (part_no, surname)
    final byPs = <String, List<_FamItem>>{};
    for (final it in items) {
      byPs.putIfAbsent('${it.part}::${it.last}', () => []).add(it);
    }

    final builtGroups = <_BuiltFamTree>[];

    for (final psEntry in byPs.entries) {
      final slice = psEntry.value;
      if (slice.length < minMembers) continue;

      // Sort slice oldest -> youngest, Male first, slno ASC
      slice.sort((a, b) {
        final ageCmp = (b.age ?? -1).compareTo(a.age ?? -1);
        if (ageCmp != 0) return ageCmp;
        final mA = a.gender == 'M' ? 0 : 1;
        final mB = b.gender == 'M' ? 0 : 1;
        if (mA != mB) return mA.compareTo(mB);
        final slCmp = a.slno.compareTo(b.slno);
        if (slCmp != 0) return slCmp;
        return a.key.compareTo(b.key);
      });

      // Step 1: Partition (part, surname) into connected place buckets
      final n = slice.length;
      final bucketIds = List<int>.filled(n, 0);
      var bCount = 0;
      for (var i = 0; i < n; i++) {
        if (bucketIds[i] != 0) continue;
        bCount++;
        bucketIds[i] = bCount;
        final q = <int>[i];
        var qHead = 0;
        while (qHead < q.length) {
          final u = slice[q[qHead++]];
          for (var w = 0; w < n; w++) {
            if (bucketIds[w] != 0) continue;
            final v = slice[w];
            if (_samePlaceInBucket(
              u.raw,
              v.raw,
              aHraw: u.hraw,
              bHraw: v.hraw,
              aHnums: u.hnums,
              bHnums: v.hnums,
              aAddr: u.addr,
              bAddr: v.addr,
              aRf: u.rFirst,
              aRl: u.rLast,
              bRf: v.rFirst,
              bRl: v.rLast,
              aF: u.first,
              aL: u.last,
              bF: v.first,
              bL: v.last,
            )) {
              bucketIds[w] = bCount;
              q.add(w);
            }
          }
        }
      }

      // Steps 2-6 inside each bucket
      final assigned = <String>{};
      var localSeq = 0;
      for (var b = 1; b <= bCount; b++) {
        final bucket = <_FamItem>[];
        for (var i = 0; i < n; i++) {
          if (bucketIds[i] == b) bucket.add(slice[i]);
        }
        if (bucket.length < minMembers) continue;

        for (final candH in bucket) {
          if (assigned.contains(candH.key)) continue;

          // Safeguard: if oldest unassigned is Female HSBN pointing to a living
          // unassigned Male in the same bucket, promote that husband as Head.
          var head = candH;
          if (head.gender == 'F' &&
              head.rType == 'HSBN' &&
              head.rFirst.isNotEmpty) {
            for (final m in bucket) {
              if (!assigned.contains(m.key) &&
                  m.gender == 'M' &&
                  _famNameMatches(head.rFirst, head.rLast, m.first, m.last)) {
                head = m;
                break;
              }
            }
          }

          final nodes = <String, _FamNode>{};
          final queue = <_FamNode>[];
          var qHead = 0;

          void attach(_FamItem item, String role, int level, _FamItem? parent) {
            assigned.add(item.key);
            final node = _FamNode(
              item: item,
              roleKey: role,
              level: level,
              parentKey: parent?.key,
            );
            nodes[item.key] = node;
            queue.add(node);
          }

          attach(head, 'head', 1, null);

          // Real-Life Case 1: Father passed away -> Widow is Head, children point FTHR/OTHER to missing Husband
          if (head.gender == 'F' &&
              head.rType == 'HSBN' &&
              head.rFirst.isNotEmpty) {
            for (final c in bucket) {
              if (assigned.contains(c.key)) continue;
              final ageOk = head.age == null ||
                  c.age == null ||
                  (head.age! - c.age!) >= 15;
              if (!ageOk) continue;
              final relMatchesMissing =
                  (c.rType == 'FTHR' || c.rType == 'OTHER' || c.rType.isEmpty) &&
                      c.rFirst.isNotEmpty &&
                      _famNameMatches(
                        c.rFirst,
                        c.rLast,
                        head.rFirst,
                        head.rLast,
                      );
              final middleMatchesMissing =
                  (c.rType.isEmpty || c.rType == 'OTHER') &&
                      c.middle.isNotEmpty &&
                      _famNameMatches(
                        c.middle,
                        c.last,
                        head.rFirst,
                        head.rLast,
                      );
              if (relMatchesMissing || middleMatchesMissing) {
                attach(c, c.gender == 'F' ? 'daughter' : 'son', 2, head);
              }
            }
          }

          // Real-Life Case 2: Both parents passed away -> eldest child is Head, siblings share missing FTHR/MTHR
          if ((head.rType == 'FTHR' || head.rType == 'MTHR') &&
              head.rFirst.isNotEmpty) {
            for (final c in bucket) {
              if (assigned.contains(c.key)) continue;
              if (c.rType == head.rType &&
                  c.rFirst.isNotEmpty &&
                  _famNameMatches(c.rFirst, c.rLast, head.rFirst, head.rLast)) {
                attach(c, c.gender == 'F' ? 'sister' : 'brother', 1, head);
              }
            }
          }

          // Steps 3, 4, 5, 6: Expand spouses & descendants recursively downward
          while (qHead < queue.length) {
            final pNode = queue[qHead++];
            final pv = pNode.item;

            // Spouse (HSBN / WIFE when Male anchor)
            if (pv.gender == 'M') {
              for (final c in bucket) {
                if (assigned.contains(c.key)) continue;
                if (c.gender == 'F' &&
                    (c.rType == 'HSBN' || c.rType == 'WIFE') &&
                    _famNameMatches(c.rFirst, c.rLast, pv.first, pv.last)) {
                  final sRole = switch (pNode.roleKey) {
                    'head' => 'wife',
                    'son' => 'daughter_in_law',
                    'brother' => 'sister_in_law',
                    'grandson' => 'granddaughter_in_law',
                    _ => 'wife',
                  };
                  attach(c, sRole, pNode.level, pv);
                }
              }
            }

            // Children (Sons / Daughters / Grandchildren / Nephews / Great-Grandchildren)
            for (final c in bucket) {
              if (assigned.contains(c.key)) continue;
              if (c.rType != 'FTHR' &&
                  c.rType != 'MTHR' &&
                  c.rType != 'OTHER' &&
                  c.rType.isNotEmpty) {
                continue;
              }
              if (c.rType == 'FTHR' && pv.gender != 'M') continue;
              if (c.rType == 'MTHR' && pv.gender != 'F') continue;
              if (pv.age != null &&
                  c.age != null &&
                  (pv.age! - c.age!) < 15) {
                continue;
              }
              if (!_famNameMatches(c.rFirst, c.rLast, pv.first, pv.last)) {
                continue;
              }

              final cRole = switch (pNode.roleKey) {
                'head' || 'wife' => c.gender == 'F' ? 'daughter' : 'son',
                'son' || 'daughter_in_law' =>
                  c.gender == 'F' ? 'granddaughter' : 'grandson',
                'brother' || 'sister_in_law' =>
                  c.gender == 'F' ? 'niece' : 'nephew',
                'grandson' || 'granddaughter_in_law' =>
                  c.gender == 'F' ? 'great_granddaughter' : 'great_grandson',
                _ => c.gender == 'F' ? 'daughter' : 'son',
              };
              attach(c, cRole, pNode.level + 1, pv);
            }
          }

          if (nodes.length < minMembers) continue;

          // Build DFS Preorder list: Head -> Spouse -> Children -> Siblings
          final childrenByParent = <String, List<_FamNode>>{};
          for (final nd in nodes.values) {
            if (nd.parentKey != null) {
              childrenByParent.putIfAbsent(nd.parentKey!, () => []).add(nd);
            }
          }
          int dfsRank(String role) {
            if (const {
              'wife',
              'daughter_in_law',
              'sister_in_law',
              'granddaughter_in_law',
            }.contains(role)) {
              return 0;
            }
            if (role == 'brother' || role == 'sister') return 2;
            return 1;
          }
          for (final list in childrenByParent.values) {
            list.sort((a, b) {
              final rCmp = dfsRank(a.roleKey).compareTo(dfsRank(b.roleKey));
              if (rCmp != 0) return rCmp;
              final ageCmp = (b.item.age ?? -1).compareTo(a.item.age ?? -1);
              if (ageCmp != 0) return ageCmp;
              return a.item.slno.compareTo(b.item.slno);
            });
          }

          final orderedMembers = <Map<String, dynamic>>[];
          var ord = 0;
          void walk(_FamNode node) {
            ord++;
            final copy = Map<String, dynamic>.from(node.item.raw);
            copy['parent_voter_id'] = node.parentKey;
            copy['tree_level'] = node.level;
            copy['tree_order'] = ord;
            copy['role_key'] = node.roleKey;
            orderedMembers.add(copy);
            final kids = childrenByParent[node.item.key];
            if (kids != null) {
              for (final k in kids) {
                walk(k);
              }
            }
          }
          walk(nodes[head.key]!);

          localSeq++;
          builtGroups.add(_BuiltFamTree(
            groupKey: '${head.part}::${head.last}::$localSeq',
            partNo: head.part,
            surname: head.last,
            head: head,
            members: orderedMembers,
          ));
        }
      }
    }

    builtGroups.sort((a, b) {
      final lenCmp = b.members.length.compareTo(a.members.length);
      if (lenCmp != 0) return lenCmp;
      final pCmp = a.partNo.compareTo(b.partNo);
      if (pCmp != 0) return pCmp;
      return a.groupKey.compareTo(b.groupKey);
    });

    final result = <Map<String, dynamic>>[];
    for (var i = 0; i < builtGroups.length; i++) {
      final g = builtGroups[i];
      final seq = startingSeq + i;
      final code = 'FAM-${seq.toString().padLeft(3, '0')}';
      for (final m in g.members) {
        m['family_code'] = code;
      }
      final voted = g.members
          .where((m) => m['has_voted'] == true || m['favor_status'] == 'voted')
          .length;
      final hr = (g.head.raw['house_number'] ?? '').toString().trim();
      final va = (g.head.raw['v_address'] ?? '').toString();
      final va1 = (g.head.raw['v_address_l1'] ?? '').toString();
      result.add({
        'group_key': g.groupKey,
        'family_code': code,
        'part_no': g.partNo,
        'surname': g.surname,
        'house_number': hr.isEmpty ? '-' : hr,
        'address': va.trim().isNotEmpty ? va : va1,
        'v_address': va,
        'v_address_l1': va1,
        'total_members': g.members.length,
        'voted_members': voted,
        'members': g.members,
      });
    }
    return result;
  }

  /// Infers canonical relationship key for [member] relative to [currentVoter].
  /// Supports full hierarchical tree roles (head, spouse, children, daughters-in-law,
  /// grandchildren, siblings, nephews/nieces) plus legacy direct-pair fallback.
  static String inferFamilyRelationKey(
    Map<String, dynamic> currentVoter,
    Map<String, dynamic> member,
  ) {
    final curRole = (currentVoter['role_key'] ?? '').toString();
    final memRole = (member['role_key'] ?? '').toString();
    final curId = (currentVoter['id'] ?? currentVoter['epic_number'] ?? '').toString();
    final memId = (member['id'] ?? member['epic_number'] ?? '').toString();
    final curParent = (currentVoter['parent_voter_id'] ?? '').toString();
    final memParent = (member['parent_voter_id'] ?? '').toString();
    final memGender = (member['gender'] ?? '').toString().trim().toUpperCase();
    final isMemFemale = memGender == 'F' || memGender == 'FEMALE';
    final isMemMale = memGender == 'M' || memGender == 'MALE';

    // When both belong to the built tree:
    if (curRole == 'head' && memRole.isNotEmpty) {
      return memRole;
    }
    if (memRole == 'head' && curRole.isNotEmpty) {
      if (curRole == 'wife') return 'husband';
      if (curRole == 'son' || curRole == 'daughter') {
        return isMemFemale ? 'mother' : 'father';
      }
      if (curRole == 'brother' || curRole == 'sister') {
        return isMemFemale ? 'sister' : 'brother';
      }
      if (curRole == 'grandson' || curRole == 'granddaughter') {
        return 'relative';
      }
    }
    if (curId.isNotEmpty && memParent == curId && memRole.isNotEmpty) {
      if (memRole == 'wife' ||
          memRole == 'daughter_in_law' ||
          memRole == 'sister_in_law' ||
          memRole == 'granddaughter_in_law') {
        return 'wife';
      }
      return isMemFemale ? 'daughter' : (isMemMale ? 'son' : 'relative');
    }
    if (memId.isNotEmpty && curParent == memId) {
      if (curRole == 'wife' ||
          curRole == 'daughter_in_law' ||
          curRole == 'sister_in_law' ||
          curRole == 'granddaughter_in_law') {
        return 'husband';
      }
      return isMemFemale ? 'mother' : 'father';
    }
    if (curParent.isNotEmpty && curParent == memParent) {
      if ((curRole == 'son' || curRole == 'daughter') &&
          (memRole == 'son' || memRole == 'daughter')) {
        return isMemFemale ? 'sister' : (isMemMale ? 'brother' : 'relative');
      }
      if ((curRole == 'grandson' || curRole == 'granddaughter') &&
          (memRole == 'grandson' || memRole == 'granddaughter')) {
        return isMemFemale ? 'sister' : (isMemMale ? 'brother' : 'relative');
      }
    }

    final curTokens = _fullTokensEn(currentVoter);
    final memTokens = _fullTokensEn(member);
    final curRel = _relTokens(currentVoter);
    final memRel = _relTokens(member);

    final curType = (currentVoter['relation_type'] ?? '').toString().trim().toUpperCase();
    final memType = (member['relation_type'] ?? '').toString().trim().toUpperCase();

    final curAge = (currentVoter['age'] as num?)?.toInt();
    final memAge = (member['age'] as num?)?.toInt();

    if (_relMentionsPerson(curRel, memTokens)) {
      if (curType.startsWith('F') || curType == 'FTHR') return 'father';
      if (curType.startsWith('M') || curType == 'MTHR') return 'mother';
      if (curType.startsWith('H') || curType == 'HSBN') return 'husband';
      if (curType.startsWith('W')) return 'wife';
    }

    if (_relMentionsPerson(memRel, curTokens)) {
      if (memType.startsWith('H') || memType == 'HSBN') return 'wife';
      if (memType.startsWith('W')) return 'husband';
      if (memType.startsWith('F') || memType.startsWith('M')) {
        return isMemFemale ? 'daughter' : (isMemMale ? 'son' : 'relative');
      }
    }

    if (curRel.isNotEmpty &&
        memRel.isNotEmpty &&
        curRel.first == memRel.first &&
        curRel.last == memRel.last) {
      if ((memType.startsWith('H') || memType == 'HSBN') &&
          (curType.startsWith('F') ||
              curType == 'FTHR' ||
              (memAge != null && curAge != null && memAge - curAge >= 15))) {
        return 'mother';
      }
      if ((curType.startsWith('H') || curType == 'HSBN') &&
          (memType.startsWith('F') ||
              memType == 'FTHR' ||
              (memAge != null && curAge != null && curAge - memAge >= 15))) {
        return isMemFemale ? 'daughter' : (isMemMale ? 'son' : 'relative');
      }
      if (curAge == null || memAge == null || (curAge - memAge).abs() <= 14) {
        return isMemFemale ? 'sister' : (isMemMale ? 'brother' : 'relative');
      }
    }

    final curMid = curTokens.length >= 3 ? curTokens[1] : '';
    final memMid = memTokens.length >= 3 ? memTokens[1] : '';
    final last = _primaryLastToken(currentVoter);
    if (curMid.isNotEmpty &&
        last.isNotEmpty &&
        memRel.isNotEmpty &&
        memRel.first == curMid &&
        memRel.last == last &&
        (memType.startsWith('H') || memType == 'HSBN' || isMemFemale)) {
      if (curAge == null || memAge == null || memAge - curAge >= 14) {
        return 'mother';
      }
    }
    if (memMid.isNotEmpty &&
        last.isNotEmpty &&
        curRel.isNotEmpty &&
        curRel.first == memMid &&
        curRel.last == last &&
        (curType.startsWith('H') || curType == 'HSBN')) {
      if (curAge == null || memAge == null || curAge - memAge >= 14) {
        return isMemFemale ? 'daughter' : (isMemMale ? 'son' : 'relative');
      }
    }

    if (curAge != null && memAge != null) {
      final diff = memAge - curAge;
      if (diff >= 18) return isMemFemale ? 'mother' : 'father';
      if (diff <= -18) return isMemFemale ? 'daughter' : 'son';
      if (diff.abs() <= 12 &&
          ((curMid.isNotEmpty && curMid == memMid) ||
              (curRel.isNotEmpty &&
                  memRel.isNotEmpty &&
                  curRel.first == memRel.first))) {
        return isMemFemale ? 'sister' : (isMemMale ? 'brother' : 'relative');
      }
    }
    return memRole.isNotEmpty ? memRole : 'relative';
  }

  /// Resolves the ordered family tree members (excluding [currentVoter]) for a
  /// voter profile using Steps 1-6 + Both Edge Cases.
  @visibleForTesting
  static List<Map<String, dynamic>> extractFamilyMembersForVoter(
    Map<String, dynamic> currentVoter,
    List<Map<String, dynamic>> candidates,
  ) {
    final curId = (currentVoter['id'] ?? '').toString();
    final curEpic = (currentVoter['epic_number'] ?? '').toString().toUpperCase();

    final combined = <Map<String, dynamic>>[currentVoter, ...candidates];
    final trees = buildFamilyTreesFromVoters(combined);
    for (final g in trees) {
      final members = List<Map<String, dynamic>>.from(
        g['members'] as List? ?? const [],
      );
      final me = members.cast<Map<String, dynamic>?>().firstWhere(
            (m) {
              if (m == null) return false;
              final mid = (m['id'] ?? '').toString();
              final mepic = (m['epic_number'] ?? '').toString().toUpperCase();
              return (curId.isNotEmpty && mid == curId) ||
                  (curEpic.isNotEmpty && mepic == curEpic);
            },
            orElse: () => null,
          );
      if (me != null) {
        try {
          if (me['family_code'] != null) {
            currentVoter['family_code'] = me['family_code'];
          }
          if (me['role_key'] != null) {
            currentVoter['role_key'] = me['role_key'];
          }
          if (me['tree_level'] != null) {
            currentVoter['tree_level'] = me['tree_level'];
          }
          if (me['parent_voter_id'] != null) {
            currentVoter['parent_voter_id'] = me['parent_voter_id'];
          }
        } catch (_) {}
        return members.where((m) {
          final mid = (m['id'] ?? '').toString();
          final mepic = (m['epic_number'] ?? '').toString().toUpperCase();
          return !((curId.isNotEmpty && mid == curId) ||
              (curEpic.isNotEmpty && mepic == curEpic));
        }).toList();
      }
    }
    return const [];
  }

  /// Fetches and resolves the hierarchical family tree for [voter].
  Future<List<Map<String, dynamic>>> getFamilyMembersForVoter(
    Map<String, dynamic> voter,
  ) async {
    if (await _mustStayZeroState()) return const [];
    final partNo = (voter['part_no'] ?? '').toString().trim();
    final voterId = (voter['id'] ?? voter['epic_number'] ?? '').toString().trim();
    if (partNo.isEmpty || voterId.isEmpty) return const [];

    final house = (voter['house_number'] ?? '').toString().trim();
    final lnMr = (voter['applicant_last_name'] ?? '').toString().trim();
    final lnEn = (voter['applicant_last_name_l1'] ?? '').toString().trim();
    final fallbackLast = _primaryLastToken(voter);

    if (await _hasLocalDb()) {
      final rows = await _localDb.getFamilyCandidateRows(
        tenantId,
        partNo: partNo,
        houseNumber: _junkHouses.contains(house.toLowerCase()) ? '' : house,
        lastNameMr: lnMr,
        lastNameEn: lnEn.isNotEmpty ? lnEn : fallbackLast,
      );
      return extractFamilyMembersForVoter(voter, rows);
    }

    final sig = '$partNo:${lnEn.isNotEmpty ? lnEn : lnMr}:$house:$voterId';
    return _cache.getOrFetch<List<Map<String, dynamic>>>(
      key: 'tenant:$tenantId:family_profile:v2:$sig',
      softTtl: const Duration(minutes: 5),
      hardTtl: const Duration(hours: 6),
      decode: _decodeList,
      fetcher: () async {
        // Fast precomputed RPC path when voter.id is UUID
        final rawId = (voter['id'] ?? '').toString().trim();
        if (rawId.length == 36 && rawId.contains('-')) {
          try {
            final res = await _supabase
                .rpc('get_voter_family_tree', params: {
                  'p_tenant_id': tenantId,
                  'p_voter_id': rawId,
                })
                .timeout(const Duration(seconds: 4));
            if (res is Map) {
              final members = List<Map<String, dynamic>>.from(
                (res['members'] as List?) ?? const [],
              );
              if (members.length >= 2) {
                return members.where((m) => (m['id'] ?? '').toString() != rawId).toList();
              }
            }
          } catch (_) {}
        }

        // Pure-Dart Step 1-6 fallback (when RPC is not migrated or singletons)
        final orParts = <String>[
          if (lnMr.isNotEmpty) 'applicant_last_name.eq.${_quotePostgrestVal(lnMr)}',
          if (lnEn.isNotEmpty) 'applicant_last_name_l1.eq.${_quotePostgrestVal(lnEn)}',
          if (lnEn.isEmpty && fallbackLast.isNotEmpty)
            'applicant_last_name_l1.ilike.${_quotePostgrestVal(fallbackLast)}',
          if (house.isNotEmpty && !_junkHouses.contains(house.toLowerCase()))
            'house_number.eq.${_quotePostgrestVal(house)}',
        ];
        if (orParts.isEmpty) return const [];

        final resp = await _supabase
            .from(kVotersTable)
            .select(listColumns)
            .eq('tenant_id', tenantId)
            .eq('part_no', partNo)
            .or(orParts.join(','))
            .limit(150)
            .timeout(const Duration(seconds: 5));
        final rows = List<Map<String, dynamic>>.from(resp);
        return extractFamilyMembersForVoter(voter, rows);
      },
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
    if (await _mustStayZeroState()) return const CursorMapPage(items: []);
    final q = _sanitizeFilterTerm(search);
    final cursorSig = cursorId != null ? 'c:$cursorCount:$cursorId' : 'p0:$limit';
    final raw = await _cache.getOrFetch<Map<String, dynamic>>(
      key: 'tenant:$tenantId:first_names:${q.toLowerCase()}:$cursorSig:$limit',
      softTtl: const Duration(minutes: 15),
      hardTtl: const Duration(hours: 24),
      forceRefresh: forceRefresh,
      decode: (cached) => Map<String, dynamic>.from(cached as Map),
      fetcher: () async {
        if (await _hasLocalDb()) {
          final p = cursorId ?? 0;
          final localPage = await _localDb.getFirstNameCountsPage(
            tenantId,
            searchQuery: search,
            page: p,
            pageSize: limit,
          );
          return {
            'items': localPage.items,
            'next_cursor_count': localPage.nextCursorInt,
            'next_cursor_id': localPage.nextCursorInt,
          };
        }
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
    if (await _mustStayZeroState()) return const CursorMapPage(items: []);
    final safeTerm = _sanitizeFilterTerm(searchTerm);
    final normPart = (partNo.isEmpty || partNo == 'all')
        ? 'ALL'
        : L10nFormat.normalizeAsciiDigits(partNo).trim();
    final cursorSig = cursorId != null ? 'c:$cursorName:$cursorId' : 'p:$page';

    final raw = await _cache.getOrFetch<Map<String, dynamic>>(
      key: 'tenant:$tenantId:missing:$field:$normPart:${safeTerm.toLowerCase()}:$cursorSig:$pageSize',
      softTtl: const Duration(minutes: 2),
      hardTtl: const Duration(minutes: 15),
      forceRefresh: forceRefresh,
      decode: (cached) => Map<String, dynamic>.from(cached as Map),
      fetcher: () async {
        if (await _hasLocalDb()) {
          final localPage = await _localDb.getVotersMissingFieldPage(
            tenantId,
            field: field,
            partNo: partNo,
            searchTerm: searchTerm,
            page: page,
            pageSize: pageSize,
          );
          return {
            'items': localPage.items,
            'next_cursor_name': localPage.nextCursorText,
            'next_cursor_id': localPage.nextCursorId,
          };
        }
        Future<Map<String, dynamic>> runDirectSearch() async {
          final rows = await _runPartitionedVoterQuery(
            page: page,
            pageSize: pageSize,
            orderBy: 'applicant_full_name',
            alreadySinglePart: normPart != 'ALL',
            omitDbOrderOnScan: true,
            stopEarlyOnFirstPage: true,
            applyFilters: (q) {
              q = q.or('$field.is.null,$field.eq.');
              if (normPart != 'ALL') q = q.eq('part_no', normPart);
              if (safeTerm.isNotEmpty) {
                q = _applyComplaintTermFilter(q, safeTerm);
              }
              return q;
            },
          );
          final last = rows.isNotEmpty ? rows.last : null;
          return {
            'items': rows,
            'next_cursor_name': last?['applicant_full_name'] ?? '',
            'next_cursor_id': last?['id'],
          };
        }

        if (safeTerm.isNotEmpty) {
          return runDirectSearch();
        }
        try {
          final resp = await _supabase
              .rpc('get_tenant_voters_missing_field_cursor', params: {
                'p_tenant_id': tenantId,
                'p_field': field,
                'p_part_no': normPart,
                'p_search': safeTerm,
                'p_cursor_name': cursorName,
                'p_cursor_id': cursorId,
                'p_limit': pageSize,
              })
              .timeout(const Duration(seconds: 5));
          return Map<String, dynamic>.from(resp as Map);
        } on TimeoutException {
          return runDirectSearch();
        } on PostgrestException catch (e) {
          final missingRpc = e.code == 'PGRST202' ||
              e.message.contains('get_tenant_voters_missing_field_cursor');
          if (!missingRpc && !_isStatementTimeout(e)) rethrow;
          return runDirectSearch();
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
    if (await _mustStayZeroState()) return const CursorMapPage(items: []);
    final safeTerm = _sanitizeFilterTerm(searchTerm);
    final normPart = (partNo.isEmpty || partNo == 'all')
        ? 'ALL'
        : L10nFormat.normalizeAsciiDigits(partNo).trim();
    final cursorSig = cursorId != null ? 'c:$cursorSlno:$cursorId' : 'p:$page';

    final raw = await _cache.getOrFetch<Map<String, dynamic>>(
      key: 'tenant:$tenantId:mobile:$onlyWithMobile:$normPart:${safeTerm.toLowerCase()}:$cursorSig:$pageSize',
      softTtl: const Duration(minutes: 5),
      hardTtl: const Duration(hours: 2),
      forceRefresh: forceRefresh,
      decode: (cached) => Map<String, dynamic>.from(cached as Map),
      fetcher: () async {
        if (await _hasLocalDb()) {
          final localPage = await _localDb.getMobileVotersPage(
            tenantId,
            partNo: partNo,
            searchTerm: searchTerm,
            page: page,
            pageSize: pageSize,
          );
          return {
            'items': localPage.items,
            'next_cursor_slno': localPage.nextCursorInt,
            'next_cursor_id': localPage.nextCursorId,
          };
        }
        Future<Map<String, dynamic>> runDirectSearch() async {
          final rows = await _runPartitionedVoterQuery(
            page: page,
            pageSize: pageSize,
            alreadySinglePart: normPart != 'ALL',
            omitDbOrderOnScan: true,
            stopEarlyOnFirstPage: true,
            applyFilters: (q) {
              if (onlyWithMobile) {
                q = q.not('mobile_number', 'is', null).neq('mobile_number', '');
              }
              if (normPart != 'ALL') q = q.eq('part_no', normPart);
              if (safeTerm.isNotEmpty) {
                q = _applyComplaintTermFilter(q, safeTerm);
              }
              return q;
            },
          );
          final last = rows.isNotEmpty ? rows.last : null;
          return {
            'items': rows,
            'next_cursor_slno': last?['slnoinpart'],
            'next_cursor_id': last?['id'],
          };
        }

        if (safeTerm.isNotEmpty) {
          return runDirectSearch();
        }
        try {
          final resp = await _supabase
              .rpc('get_tenant_mobile_voters_cursor', params: {
                'p_tenant_id': tenantId,
                'p_part_no': normPart,
                'p_search': safeTerm,
                'p_only_mobile': onlyWithMobile,
                'p_cursor_slno': cursorSlno,
                'p_cursor_id': cursorId,
                'p_limit': pageSize,
              })
              .timeout(const Duration(seconds: 5));
          return Map<String, dynamic>.from(resp as Map);
        } on TimeoutException {
          return runDirectSearch();
        } on PostgrestException catch (e) {
          final missingRpc =
              e.code == 'PGRST202' || e.message.contains('get_tenant_mobile_voters_cursor');
          if (!missingRpc && !_isStatementTimeout(e)) rethrow;
          return runDirectSearch();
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
    if (await _mustStayZeroState()) return [];
    final normPart = (partNo.isEmpty || partNo == 'all')
        ? 'ALL'
        : L10nFormat.normalizeAsciiDigits(partNo).trim();
    return _cache.getOrFetch<List<Map<String, dynamic>>>(
      key: 'tenant:$tenantId:favour_counts:$normPart',
      softTtl: const Duration(minutes: 2),
      hardTtl: const Duration(minutes: 30),
      forceRefresh: forceRefresh,
      decode: _decodeList,
      fetcher: () async {
        if (await _hasLocalDb()) {
          return _localDb.getFavourCounts(tenantId, partNo: partNo);
        }
        final counts = <String, int>{};
        if (normPart != 'ALL') {
          final rows = List<Map<String, dynamic>>.from(
            await _supabase
                .from(kVotersTable)
                .select('favor_status')
                .eq('tenant_id', tenantId)
                .eq('part_no', normPart),
          );
          for (final r in rows) {
            final raw = (r['favor_status']?.toString() ?? '').trim();
            final label = raw.isEmpty ? 'Unassigned' : raw;
            counts[label] = (counts[label] ?? 0) + 1;
          }
        } else {
          final totalVoters = await getVoterCount(forceRefresh: forceRefresh);
          var assigned = 0;
          var from = 0;
          const pageSize = 1000;
          while (true) {
            final chunk = List<Map<String, dynamic>>.from(
              await _supabase
                  .from(kVotersTable)
                  .select('favor_status')
                  .eq('tenant_id', tenantId)
                  .not('favor_status', 'is', null)
                  .neq('favor_status', '')
                  .range(from, from + pageSize - 1),
            );
            for (final r in chunk) {
              final raw = (r['favor_status']?.toString() ?? '').trim();
              if (raw.isNotEmpty) {
                counts[raw] = (counts[raw] ?? 0) + 1;
                assigned++;
              }
            }
            if (chunk.length < pageSize) break;
            from += pageSize;
          }
          final unassigned = max(0, totalVoters - assigned);
          if (unassigned > 0) {
            counts['Unassigned'] = unassigned;
          }
        }

        final result = counts.entries
            .map((e) => <String, dynamic>{
                  'favor_status': e.key,
                  'voter_count': e.value,
                })
            .toList()
          ..sort((a, b) {
            final c = (b['voter_count'] as int).compareTo(a['voter_count'] as int);
            if (c != 0) return c;
            return (a['favor_status'] as String).compareTo(b['favor_status'] as String);
          });
        return result;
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
    final hasLocal = await _hasLocalDb();
    final storageMode = hasLocal && await _isStorageDbMode();
    var updatedCount = 0;
    if (storageMode) {
      final matchedIds = await _localDb.applyLocalBulkField(
        tenantId,
        field: field,
        value: value.trim(),
        voterIds: voterIds,
        lastNames: lastNames,
        firstNames: firstNames,
      );
      updatedCount = matchedIds.length;
      if (matchedIds.isNotEmpty) {
        try {
          await _withTransientRetry(() async {
            await _supabase.rpc('bulk_upsert_tenant_voter_edits', params: {
              'p_tenant_id': tenantId,
              'p_voter_ids': matchedIds,
              'p_patch': {field: value.trim()},
            });
          });
        } catch (e) {
          if (OfflineSyncService.isNetworkUnavailable(e)) {
            await _localDb.enqueueMutation(
              tenantId: tenantId,
              voterId: matchedIds.first,
              opType: 'bulk_allocate',
              payload: {
                'field': field,
                'value': value.trim(),
                'voter_ids': matchedIds,
              },
            );
          } else {
            rethrow;
          }
        }
      }
      await _cache.invalidateTenantVoterData(tenantId);
      await _cache.invalidateByPrefix('tenant:$tenantId:favour_counts:');
      await _cache.invalidateByPrefix('tenant:$tenantId:first_names:');
      await _cache.invalidateByPrefix('tenant:$tenantId:missing:');
      await _cache.invalidateByPrefix('tenant:$tenantId:mobile:');
      return updatedCount;
    }
    try {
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
      updatedCount = (res['updated_count'] as num?)?.toInt() ?? 0;
      if (hasLocal) {
        unawaited(OfflineSyncService.instance.syncDelta(tenantId));
      }
    } catch (e) {
      if (hasLocal && OfflineSyncService.isNetworkUnavailable(e)) {
        if (voterIds != null) {
          for (final id in voterIds) {
            await _localDb.applyLocalVoterPatch(tenantId, id, {field: value.trim()});
          }
          updatedCount = voterIds.length;
        }
        await _localDb.enqueueMutation(
          tenantId: tenantId,
          voterId: (voterIds != null && voterIds.isNotEmpty) ? voterIds.first : 'bulk',
          opType: 'bulk_allocate',
          payload: {
            'field': field,
            'value': value.trim(),
            'voter_ids': (voterIds == null || voterIds.isEmpty) ? null : voterIds,
            'last_names': (lastNames == null || lastNames.isEmpty) ? null : lastNames,
            'first_names': (firstNames == null || firstNames.isEmpty) ? null : firstNames,
          },
        );
      } else {
        rethrow;
      }
    }
    await _cache.invalidateTenantVoterData(tenantId);
    await _cache.invalidateByPrefix('tenant:$tenantId:favour_counts:');
    await _cache.invalidateByPrefix('tenant:$tenantId:first_names:');
    await _cache.invalidateByPrefix('tenant:$tenantId:missing:');
    await _cache.invalidateByPrefix('tenant:$tenantId:mobile:');
    return updatedCount;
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
    if (await _mustStayZeroState()) return [];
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
        if (await _hasLocalDb()) {
          return _localDb.fetchVotersByHouse(
            tenantId,
            partNo: p,
            houseNumber: h,
          );
        }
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
    if (await _mustStayZeroState()) return const {};
    final parts = partNos
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();
    if (parts.isEmpty) return const {};
    if (await _hasLocalDb()) {
      final local = await _localDb.getBoothAddressesForParts(tenantId, parts.toSet());
      if (local.isNotEmpty) return local;
    }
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
    if (await _mustStayZeroState()) return const {};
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

class _FamItem {
  final Map<String, dynamic> raw;
  final String key;
  final String part;
  final String first;
  final String middle;
  final String last;
  final String rFirst;
  final String rLast;
  final String rType;
  final String hraw;
  final Set<String> hnums;
  final String addr;
  final int? age;
  final String gender;
  final int slno;

  const _FamItem({
    required this.raw,
    required this.key,
    required this.part,
    required this.first,
    required this.middle,
    required this.last,
    required this.rFirst,
    required this.rLast,
    required this.rType,
    required this.hraw,
    required this.hnums,
    required this.addr,
    required this.age,
    required this.gender,
    required this.slno,
  });
}

class _FamNode {
  final _FamItem item;
  final String roleKey;
  final int level;
  final String? parentKey;

  const _FamNode({
    required this.item,
    required this.roleKey,
    required this.level,
    required this.parentKey,
  });
}

class _BuiltFamTree {
  final String groupKey;
  final String partNo;
  final String surname;
  final _FamItem head;
  final List<Map<String, dynamic>> members;

  const _BuiltFamTree({
    required this.groupKey,
    required this.partNo,
    required this.surname,
    required this.head,
    required this.members,
  });
}
