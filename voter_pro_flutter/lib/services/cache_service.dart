import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class _MemCacheEntry {
  final dynamic value;
  final int expiresAtMs;

  const _MemCacheEntry({
    required this.value,
    required this.expiresAtMs,
  });

  bool get isExpired => DateTime.now().millisecondsSinceEpoch >= expiresAtMs;
}

/// Two-tier (in-memory + SharedPreferences) cache with TTL, in-flight request
/// deduplication, and prefix-based invalidation to avoid redundant Supabase API calls.
class CacheService {
  CacheService._();

  static final CacheService instance = CacheService._();

  static const String _diskPrefix = 'vp_cache_v3:';
  static const int _maxDiskKeys = 120;

  final Map<String, _MemCacheEntry> _memory = {};
  final Map<String, Future<dynamic>> _inFlight = {};
  SharedPreferences? _prefs;
  bool _cleanedLegacy = false;

  Future<SharedPreferences?> _getPrefs() async {
    if (_prefs == null) {
      try {
        _prefs = await SharedPreferences.getInstance();
      } catch (_) {
        // Ignore in test environments without platform SharedPreferences binding.
      }
    }
    if (_prefs != null && !_cleanedLegacy) {
      _cleanedLegacy = true;
      final legacyKeys = _prefs!
          .getKeys()
          .where((k) => k.startsWith('vp_cache_v1:') || k.startsWith('vp_cache_v2:'))
          .toList();
      for (final k in legacyKeys) {
        await _prefs!.remove(k);
      }
    }
    return _prefs;
  }

  /// Reads a valid cached value for [key], returning `null` if missing or expired.
  Future<T?> get<T>(String key) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final mem = _memory[key];
    if (mem != null) {
      if (now < mem.expiresAtMs) {
        return mem.value as T?;
      }
      _memory.remove(key);
    }

    final prefs = await _getPrefs();
    if (prefs == null) return null;

    final raw = prefs.getString('$_diskPrefix$key');
    if (raw == null) return null;

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final expiresAtMs = (decoded['exp'] as num?)?.toInt() ?? 0;
      if (now >= expiresAtMs) {
        await prefs.remove('$_diskPrefix$key');
        return null;
      }
      final val = decoded['val'];
      _memory[key] = _MemCacheEntry(value: val, expiresAtMs: expiresAtMs);
      return val as T?;
    } catch (_) {
      await prefs.remove('$_diskPrefix$key');
      return null;
    }
  }

  /// Stores [value] in memory and persistent storage with [ttl].
  Future<void> set(
    String key,
    dynamic value, {
    Duration ttl = const Duration(minutes: 20),
    bool persistToDisk = true,
  }) async {
    final expiresAtMs = DateTime.now().add(ttl).millisecondsSinceEpoch;
    _memory[key] = _MemCacheEntry(value: value, expiresAtMs: expiresAtMs);

    if (!persistToDisk) return;
    final prefs = await _getPrefs();
    if (prefs == null) return;

    try {
      await _pruneDiskIfNeeded(prefs);
      final encoded = jsonEncode({'exp': expiresAtMs, 'val': value});
      await prefs.setString('$_diskPrefix$key', encoded);
    } catch (_) {
      // Skip disk persistence if value is non-JSON-encodable or storage full.
    }
  }

  /// Returns cached value if fresh, deduplicating concurrent requests for [key].
  /// Pass [forceRefresh] = true to bypass cached entries on pull-to-refresh.
  Future<T> getOrFetch<T>({
    required String key,
    required Future<T> Function() fetcher,
    required T Function(dynamic raw) decode,
    Duration ttl = const Duration(minutes: 20),
    bool forceRefresh = false,
    bool persistToDisk = true,
  }) async {
    if (!forceRefresh) {
      final cached = await get<dynamic>(key);
      if (cached != null) {
        return decode(cached);
      }
    }

    final existing = _inFlight[key];
    if (existing != null) {
      final result = await existing;
      return decode(result);
    }

    final future = () async {
      final fresh = await fetcher();
      await set(key, fresh, ttl: ttl, persistToDisk: persistToDisk);
      return fresh;
    }();

    _inFlight[key] = future;
    try {
      final result = await future;
      return result;
    } finally {
      if (identical(_inFlight[key], future)) {
        _inFlight.remove(key);
      }
    }
  }

  /// Clears the in-memory cache layer (keeps persisted entries unless invalidated).
  void clearMemory() => _memory.clear();

  /// Invalidates a single key across memory and persistent storage.
  Future<void> invalidate(String key) async {
    _memory.remove(key);
    final prefs = await _getPrefs();
    await prefs?.remove('$_diskPrefix$key');
  }

  /// Invalidates all keys starting with [prefix].
  Future<void> invalidateByPrefix(String prefix) async {
    _memory.removeWhere((k, _) => k.startsWith(prefix));
    final prefs = await _getPrefs();
    if (prefs == null) return;
    final targetPrefix = '$_diskPrefix$prefix';
    final keys = prefs.getKeys().where((k) => k.startsWith(targetPrefix)).toList();
    for (final k in keys) {
      await prefs.remove(k);
    }
  }

  /// Clears all cached voter queries, counts, statistics, and group RPC entries.
  Future<void> invalidateAllVoterData() async {
    await invalidateByPrefix('voters:');
    await invalidateByPrefix('rpc:');
  }

  Future<void> _pruneDiskIfNeeded(SharedPreferences prefs) async {
    final cacheKeys = prefs.getKeys().where((k) => k.startsWith(_diskPrefix)).toList();
    if (cacheKeys.length < _maxDiskKeys) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    final entries = <MapEntry<String, int>>[];
    for (final fullKey in cacheKeys) {
      final raw = prefs.getString(fullKey);
      if (raw == null) continue;
      try {
        final exp = ((jsonDecode(raw) as Map<String, dynamic>)['exp'] as num?)?.toInt() ?? 0;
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
      final toRemove = entries.length - (_maxDiskKeys - 10);
      for (var i = 0; i < toRemove && i < entries.length; i++) {
        await prefs.remove(entries[i].key);
      }
    }
  }
}
