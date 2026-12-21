import 'dart:collection';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

class _MemCacheEntry {
  final dynamic value;
  final int createdAtMs;
  final int softExpiresAtMs;
  final int hardExpiresAtMs;
  final int approxBytes;

  const _MemCacheEntry({
    required this.value,
    required this.createdAtMs,
    required this.softExpiresAtMs,
    required this.hardExpiresAtMs,
    required this.approxBytes,
  });

  bool isSoftExpired(int nowMs) => nowMs >= softExpiresAtMs;
  bool isHardExpired(int nowMs) => nowMs >= hardExpiresAtMs;
}

class CacheLookupResult<T> {
  final T value;
  final bool needsBackgroundRefresh;

  const CacheLookupResult({
    required this.value,
    this.needsBackgroundRefresh = false,
  });
}

/// Tenant-isolated two-tier cache (Bounded L1 RAM LRU + L2 persistent storage)
/// with Stale-While-Revalidate (SWR) and in-flight request deduplication.
class CacheService {
  CacheService._();

  static final CacheService instance = CacheService._();

  static const String _diskPrefix = 'vp_cache_v4:';
  static const int _maxMemEntries = 200;
  static const int _maxMemBytes = 15 * 1024 * 1024;
  static const int _maxDiskKeys = kIsWeb ? 48 : 160;
  static const int _maxWebDiskEntryBytes = 32 * 1024;

  final LinkedHashMap<String, _MemCacheEntry> _memory = LinkedHashMap();
  final Map<String, Future<dynamic>> _inFlight = {};
  int _currentMemBytes = 0;
  int _lastPruneMs = 0;
  SharedPreferences? _prefs;
  bool _cleanedLegacy = false;

  // Mandatory tenant-namespaced cache key builders
  static String votersPageKey(String tenantId, String cursor) =>
      'tenant:$tenantId:voters:page:$cursor';

  static String groupsPageKey(String tenantId, String groupType, String cursor) =>
      'tenant:$tenantId:groups:$groupType:page:$cursor';

  static String dashboardStatsKey(String tenantId) =>
      'tenant:$tenantId:dashboard:stats';

  static String searchKey(String tenantId, String queryHash) =>
      'tenant:$tenantId:search:v4:$queryHash';

  static String duplicatesKey(String tenantId, String cursor) =>
      'tenant:$tenantId:duplicates:$cursor';

  static String boothsKey(String tenantId) =>
      'tenant:$tenantId:booths:list';

  static String voterDetailKey(String tenantId, String voterId) =>
      'tenant:$tenantId:voters:id:$voterId';

  Future<SharedPreferences?> _getPrefs() async {
    if (_prefs == null) {
      try {
        _prefs = await SharedPreferences.getInstance();
      } catch (_) {
        // Ignore in headless unit tests without platform binding.
      }
    }
    if (_prefs != null && !_cleanedLegacy) {
      _cleanedLegacy = true;
      final legacyKeys = _prefs!
          .getKeys()
          .where((k) =>
              k.startsWith('vp_cache_v1:') ||
              k.startsWith('vp_cache_v2:') ||
              k.startsWith('vp_cache_v3:') ||
              k == 'voter_connect_user')
          .toList();
      for (final k in legacyKeys) {
        await _prefs!.remove(k);
      }
    }
    return _prefs;
  }

  int _estimateBytes(dynamic val) {
    try {
      return jsonEncode(val).length * 2;
    } catch (_) {
      return 512;
    }
  }

  void _touchLru(String key, _MemCacheEntry entry) {
    final existing = _memory.remove(key);
    if (existing != null) {
      _currentMemBytes -= existing.approxBytes;
    }
    _memory[key] = entry;
    _currentMemBytes += entry.approxBytes;

    while (_memory.length > _maxMemEntries || _currentMemBytes > _maxMemBytes) {
      if (_memory.isEmpty) break;
      final oldestKey = _memory.keys.first;
      final removed = _memory.remove(oldestKey);
      if (removed != null) {
        _currentMemBytes -= removed.approxBytes;
      }
    }
  }

  Future<CacheLookupResult<T>?> getWithMeta<T>(
    String key,
    T Function(dynamic raw) decode,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final mem = _memory[key];
    if (mem != null) {
      if (!mem.isHardExpired(now)) {
        _touchLru(key, mem);
        return CacheLookupResult<T>(
          value: decode(mem.value),
          needsBackgroundRefresh: mem.isSoftExpired(now),
        );
      }
      _memory.remove(key);
      _currentMemBytes -= mem.approxBytes;
    }

    final prefs = await _getPrefs();
    if (prefs == null) return null;

    final raw = prefs.getString('$_diskPrefix$key');
    if (raw == null) return null;

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final hardExp = (decoded['hard_exp'] as num?)?.toInt() ?? 0;
      if (now >= hardExp) {
        await prefs.remove('$_diskPrefix$key');
        return null;
      }
      final softExp = (decoded['soft_exp'] as num?)?.toInt() ?? hardExp;
      final createdAt = (decoded['created_at'] as num?)?.toInt() ?? now;
      final val = decoded['val'];
      final entry = _MemCacheEntry(
        value: val,
        createdAtMs: createdAt,
        softExpiresAtMs: softExp,
        hardExpiresAtMs: hardExp,
        approxBytes: raw.length * 2,
      );
      _touchLru(key, entry);
      return CacheLookupResult<T>(
        value: decode(val),
        needsBackgroundRefresh: now >= softExp,
      );
    } catch (_) {
      await prefs.remove('$_diskPrefix$key');
      return null;
    }
  }

  Future<T?> get<T>(String key) async {
    final res = await getWithMeta<dynamic>(key, (r) => r);
    return res?.value as T?;
  }

  Future<void> set(
    String key,
    dynamic value, {
    Duration softTtl = const Duration(minutes: 15),
    Duration hardTtl = const Duration(hours: 24),
    bool persistToDisk = true,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final softExp = now + softTtl.inMilliseconds;
    final hardExp = now + (hardTtl >= softTtl ? hardTtl : softTtl).inMilliseconds;

    String? encoded;
    var approxBytes = 512;
    if (persistToDisk) {
      try {
        encoded = jsonEncode({
          'created_at': now,
          'soft_exp': softExp,
          'hard_exp': hardExp,
          'val': value,
        });
        approxBytes = encoded.length * 2;
      } catch (_) {}
    } else {
      approxBytes = _estimateBytes(value);
    }

    final entry = _MemCacheEntry(
      value: value,
      createdAtMs: now,
      softExpiresAtMs: softExp,
      hardExpiresAtMs: hardExp,
      approxBytes: approxBytes,
    );
    _touchLru(key, entry);

    if (!persistToDisk || encoded == null) return;
    // Avoid synchronous localStorage bloat / main-thread lag on Flutter Web for large lists.
    if (kIsWeb && encoded.length > _maxWebDiskEntryBytes) return;
    final prefs = await _getPrefs();
    if (prefs == null) return;

    try {
      await _pruneDiskIfNeeded(prefs);
      await prefs.setString('$_diskPrefix$key', encoded);
    } catch (_) {}
  }

  /// Fetch with optional Stale-While-Revalidate (SWR) background refresh
  /// and concurrent in-flight request deduplication.
  Future<T> getOrFetch<T>({
    required String key,
    required Future<T> Function() fetcher,
    required T Function(dynamic raw) decode,
    Duration softTtl = const Duration(minutes: 15),
    Duration hardTtl = const Duration(hours: 24),
    Duration? ttl,
    bool forceRefresh = false,
    bool persistToDisk = true,
    void Function(T fresh)? onBackgroundUpdate,
  }) async {
    final effectiveSoft = ttl ?? softTtl;
    final effectiveHard = ttl ?? hardTtl;

    if (!forceRefresh) {
      final hit = await getWithMeta<T>(key, decode);
      if (hit != null) {
        if (hit.needsBackgroundRefresh) {
          _triggerBackgroundRefresh(
            key: key,
            fetcher: fetcher,
            softTtl: effectiveSoft,
            hardTtl: effectiveHard,
            persistToDisk: persistToDisk,
            onBackgroundUpdate: onBackgroundUpdate,
          );
        }
        return hit.value;
      }
    }

    return _deduplicatedFetch<T>(
      key: key,
      fetcher: fetcher,
      decode: decode,
      softTtl: effectiveSoft,
      hardTtl: effectiveHard,
      persistToDisk: persistToDisk,
    );
  }

  void _triggerBackgroundRefresh<T>({
    required String key,
    required Future<T> Function() fetcher,
    required Duration softTtl,
    required Duration hardTtl,
    required bool persistToDisk,
    void Function(T fresh)? onBackgroundUpdate,
  }) {
    if (_inFlight.containsKey(key)) return;
    _deduplicatedFetch<T>(
      key: key,
      fetcher: fetcher,
      decode: (raw) => raw as T,
      softTtl: softTtl,
      hardTtl: hardTtl,
      persistToDisk: persistToDisk,
    ).then((fresh) {
      onBackgroundUpdate?.call(fresh);
    }).catchError((_) {});
  }

  Future<T> _deduplicatedFetch<T>({
    required String key,
    required Future<T> Function() fetcher,
    required T Function(dynamic raw) decode,
    required Duration softTtl,
    required Duration hardTtl,
    required bool persistToDisk,
  }) async {
    final existing = _inFlight[key];
    if (existing != null) {
      final result = await existing;
      return decode(result);
    }

    final future = () async {
      final fresh = await fetcher();
      await set(
        key,
        fresh,
        softTtl: softTtl,
        hardTtl: hardTtl,
        persistToDisk: persistToDisk,
      );
      return fresh;
    }();

    _inFlight[key] = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlight[key], future)) {
        _inFlight.remove(key);
      }
    }
  }

  int get memoryEntryCount => _memory.length;

  void clearMemory() {
    _memory.clear();
    _currentMemBytes = 0;
  }

  void evictTenantMemory(String tenantId) {
    final prefix = 'tenant:$tenantId:';
    final toRemove = _memory.keys.where((k) => k.startsWith(prefix)).toList();
    for (final k in toRemove) {
      final removed = _memory.remove(k);
      if (removed != null) _currentMemBytes -= removed.approxBytes;
    }
  }

  Future<void> invalidate(String key) async {
    final removed = _memory.remove(key);
    if (removed != null) _currentMemBytes -= removed.approxBytes;
    final prefs = await _getPrefs();
    await prefs?.remove('$_diskPrefix$key');
  }

  Future<void> invalidateByPrefix(String prefix) async {
    final memKeys = _memory.keys.where((k) => k.startsWith(prefix)).toList();
    for (final k in memKeys) {
      final removed = _memory.remove(k);
      if (removed != null) _currentMemBytes -= removed.approxBytes;
    }
    final prefs = await _getPrefs();
    if (prefs == null) return;
    final targetPrefix = '$_diskPrefix$prefix';
    final keys = prefs.getKeys().where((k) => k.startsWith(targetPrefix)).toList();
    for (final k in keys) {
      await prefs.remove(k);
    }
  }

  Future<void> invalidateTenant(String tenantId) async {
    await invalidateByPrefix('tenant:$tenantId:');
  }

  Future<void> invalidateTenantVoterData(String tenantId) async {
    await invalidateByPrefix('tenant:$tenantId:voters:');
    await invalidateByPrefix('tenant:$tenantId:groups:');
    await invalidateByPrefix('tenant:$tenantId:search:');
    await invalidateByPrefix('tenant:$tenantId:duplicates:');
    await invalidateByPrefix('tenant:$tenantId:dashboard:');
    await invalidateByPrefix('tenant:$tenantId:family_voting:');
    await invalidateByPrefix('tenant:$tenantId:first_names:');
    await invalidateByPrefix('tenant:$tenantId:missing:');
    await invalidateByPrefix('tenant:$tenantId:mobile:');
    await invalidateByPrefix('tenant:$tenantId:favour_counts:');
  }

  Future<void> clearAll() async {
    clearMemory();
    final prefs = await _getPrefs();
    if (prefs == null) return;
    final keys = prefs.getKeys().where((k) => k.startsWith(_diskPrefix)).toList();
    for (final k in keys) {
      await prefs.remove(k);
    }
  }

  Future<void> _pruneDiskIfNeeded(SharedPreferences prefs) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastPruneMs < 60000) return;
    final cacheKeys = prefs.getKeys().where((k) => k.startsWith(_diskPrefix)).toList();
    if (cacheKeys.length < _maxDiskKeys) return;
    _lastPruneMs = now;
    final entries = <MapEntry<String, int>>[];
    for (final fullKey in cacheKeys) {
      final raw = prefs.getString(fullKey);
      if (raw == null) continue;
      try {
        final exp = ((jsonDecode(raw) as Map<String, dynamic>)['hard_exp'] as num?)?.toInt() ?? 0;
        if (exp <= now) {
          await prefs.remove(fullKey);
        } else {
          entries.add(MapEntry(fullKey, exp));
        }
      } catch (_) {
        await prefs.remove(fullKey);
      }
    }

    if (entries.length >= _maxDiskKeys) {
      entries.sort((a, b) => a.value.compareTo(b.value));
      final toRemove = entries.length - (_maxDiskKeys - 15);
      for (var i = 0; i < toRemove && i < entries.length; i++) {
        await prefs.remove(entries[i].key);
      }
    }
  }
}
