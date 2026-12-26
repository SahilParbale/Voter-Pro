import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:sqflite/sqflite.dart';
import 'package:voter_pro_flutter/services/sqlite_init_stub.dart'
    if (dart.library.io) 'package:voter_pro_flutter/services/sqlite_init_io.dart'
    if (dart.library.js_interop) 'package:voter_pro_flutter/services/sqlite_init_web.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';

class OfflineDbStatus {
  final String tenantId;
  final bool isReady;
  final bool isDownloading;
  final int totalVoters;
  final int downloadedVoters;
  final int summaryVersion;
  final int pendingMutations;
  final int dbSizeBytes;
  final DateTime? lastFullSyncAt;
  final DateTime? lastDeltaSyncAt;

  const OfflineDbStatus({
    required this.tenantId,
    this.isReady = false,
    this.isDownloading = false,
    this.totalVoters = 0,
    this.downloadedVoters = 0,
    this.summaryVersion = 1,
    this.pendingMutations = 0,
    this.dbSizeBytes = 0,
    this.lastFullSyncAt,
    this.lastDeltaSyncAt,
  });
}

/// Tenant-isolated local SQLite database powering offline/instant search,
/// group aggregations, and an outbox queue (`pending_mutations`) for syncing
/// edits back to Supabase.
class LocalVoterDb {
  LocalVoterDb._();

  static final LocalVoterDb instance = LocalVoterDb._();

  static const int _schemaVersion = 1;
  static const String _filePrefix = 'voters_';

  final Map<String, Database> _openDbs = {};
  final Map<String, bool> _readyCache = {};
  final Map<String, String> _syncModeCache = {};
  final StreamController<String> _mutationStream =
      StreamController<String>.broadcast();
  String? _inMemoryTestDbTenant;

  Stream<String> get onMutationChanged => _mutationStream.stream;

  Future<bool> get isPlatformSupported => ensureSqlitePlatformInitialized();

  /// Fast cached check whether [tenantId] already has a completed offline DB.
  bool isReadyCached(String tenantId) {
    return _readyCache[tenantId] == true;
  }

  Future<String?> _dbPathForTenant(String tenantId) async {
    final safeId = tenantId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    if (safeId.isEmpty) return null;
    final dir = await resolveOfflineDbDirectoryPath();
    if (dir == null) return null;
    if (dir.isEmpty) return '$_filePrefix$safeId.db';
    final sep = dir.contains('\\') ? '\\' : '/';
    return '$dir$sep$_filePrefix$safeId.db';
  }

  Future<Database?> _openDb(String tenantId, {bool createIfMissing = false}) async {
    if (_openDbs.containsKey(tenantId)) return _openDbs[tenantId];

    if (!await isPlatformSupported) return null;
    final path = await _dbPathForTenant(tenantId);
    if (path == null) return null;

    if (!createIfMissing) {
      final exists = await databaseExists(path);
      if (!exists) {
        _readyCache[tenantId] = false;
        return null;
      }
    }

    final db = await openDatabase(
      path,
      version: _schemaVersion,
      onCreate: (db, version) async {
        await _createSchema(db);
      },
      onOpen: (db) async {
        if (!kIsWeb) {
          await db.execute('PRAGMA journal_mode = WAL;');
          await db.execute('PRAGMA synchronous = NORMAL;');
        }
        await db.execute('PRAGMA temp_store = MEMORY;');
        await _ensureMetaSyncModeColumn(db);
        await _repairStaleNameTokens(db);
      },
    );
    _openDbs[tenantId] = db;
    return db;
  }

  /// Repairs rows where `applicant_full_name*` was edited previously without
  /// updating `applicant_first_name*` / `first_lower` / `first_l1_lower`.
  Future<void> _repairStaleNameTokens(Database db) async {
    try {
      final stale = await db.rawQuery('''
        SELECT * FROM voters
        WHERE (
          full_l1_lower IS NOT NULL AND TRIM(full_l1_lower) != ''
          AND (
            TRIM(COALESCE(first_l1_lower, '')) = ''
            OR LOWER(TRIM(full_l1_lower)) NOT LIKE (LOWER(TRIM(first_l1_lower)) || '%')
          )
        ) OR (
          full_lower IS NOT NULL AND TRIM(full_lower) != ''
          AND (
            TRIM(COALESCE(first_lower, '')) = ''
            OR LOWER(TRIM(full_lower)) NOT LIKE (LOWER(TRIM(first_lower)) || '%')
          )
        )
        LIMIT 500
      ''');
      if (stale.isEmpty) return;

      await db.transaction((txn) async {
        for (final row in stale) {
          final hydrated = _fromSqliteRow(row);
          final enParts = VoterService.splitNameParts(
            hydrated['applicant_full_name_l1']?.toString(),
          );
          final mrParts = VoterService.splitNameParts(
            hydrated['applicant_full_name']?.toString(),
          );
          final tid = (hydrated['tenant_id'] ?? '').toString();
          final patched = <String, dynamic>{
            ...hydrated,
            if (enParts.first != null) 'applicant_first_name_l1': enParts.first,
            if (enParts.last != null) 'applicant_last_name_l1': enParts.last,
            if (mrParts.first != null) 'applicant_first_name': mrParts.first,
            if (mrParts.last != null) 'applicant_last_name': mrParts.last,
          };
          await txn.insert(
            'voters',
            _toSqliteRow(patched, tid),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      });
    } catch (_) {
      // Table may not exist yet before _createSchema runs on first create.
    }
  }

  Future<void> _ensureMetaSyncModeColumn(Database db) async {
    try {
      await db.execute(
        "ALTER TABLE offline_meta ADD COLUMN sync_mode TEXT NOT NULL DEFAULT 'pg_sync'",
      );
    } catch (_) {
      // Column already exists or offline_meta not created yet.
    }
  }

  /// Returns `'storage_db'` when backed by a Supabase Storage `.db`/`.db.gz`
  /// snapshot (edits go to `public.voter_edits`), or `'pg_sync'` otherwise.
  Future<String> getSyncMode(String tenantId) async {
    final cached = _syncModeCache[tenantId];
    if (cached != null) return cached;
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return 'pg_sync';
    try {
      final rows = await db.query(
        'offline_meta',
        columns: ['sync_mode'],
        where: 'id = 1',
        limit: 1,
      );
      final mode = rows.isEmpty
          ? 'pg_sync'
          : (rows.first['sync_mode']?.toString() ?? 'pg_sync');
      _syncModeCache[tenantId] = mode;
      return mode;
    } catch (_) {
      return 'pg_sync';
    }
  }

  @visibleForTesting
  Future<void> attachTestDatabase(String tenantId, Database db) async {
    _inMemoryTestDbTenant = tenantId;
    await _createSchema(db);
    await _createSecondaryIndexes(db);
    _openDbs[tenantId] = db;
    _readyCache[tenantId] = true;
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS voters (
        id TEXT PRIMARY KEY,
        tenant_id TEXT NOT NULL,
        slnoinpart INTEGER,
        epic_number TEXT,
        applicant_full_name TEXT,
        applicant_full_name_l1 TEXT,
        applicant_first_name TEXT,
        applicant_first_name_l1 TEXT,
        applicant_last_name TEXT,
        applicant_last_name_l1 TEXT,
        relation_full_name TEXT,
        relation_full_name_l1 TEXT,
        relation_type TEXT,
        house_number TEXT,
        age INTEGER,
        gender TEXT,
        v_address TEXT,
        v_address_l1 TEXT,
        booth_address TEXT,
        booth_address_l1 TEXT,
        ac_no TEXT,
        part_no TEXT,
        mobile_number TEXT,
        party_worker TEXT,
        visited_by TEXT,
        caste TEXT,
        nagar TEXT,
        society TEXT,
        education TEXT,
        profession TEXT,
        survey_status TEXT,
        favor_status TEXT,
        party TEXT,
        has_voted INTEGER NOT NULL DEFAULT 0,
        is_dead INTEGER NOT NULL DEFAULT 0,
        is_special INTEGER NOT NULL DEFAULT 0,
        birthday TEXT,
        updated_at TEXT,
        epic_lower TEXT,
        mobile_clean TEXT,
        first_lower TEXT,
        first_l1_lower TEXT,
        last_lower TEXT,
        last_l1_lower TEXT,
        full_lower TEXT,
        full_l1_lower TEXT,
        nagar_key TEXT,
        nagar_label_mr TEXT,
        nagar_label_en TEXT,
        society_key TEXT,
        society_label_mr TEXT,
        society_label_en TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS offline_meta (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        tenant_id TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'none',
        sync_mode TEXT NOT NULL DEFAULT 'pg_sync',
        total_voters INTEGER NOT NULL DEFAULT 0,
        downloaded_voters INTEGER NOT NULL DEFAULT 0,
        summary_version INTEGER NOT NULL DEFAULT 1,
        last_full_sync_at TEXT,
        last_delta_sync_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS pending_mutations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tenant_id TEXT NOT NULL,
        voter_id TEXT NOT NULL,
        op_type TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        created_at_ms INTEGER NOT NULL,
        retry_count INTEGER NOT NULL DEFAULT 0,
        last_error TEXT
      )
    ''');
  }

  Future<void> _createSecondaryIndexes(Database db) async {
    const stmts = [
      'CREATE INDEX IF NOT EXISTS idx_lv_part_slno ON voters (part_no, slnoinpart, id)',
      'CREATE INDEX IF NOT EXISTS idx_lv_slno_id ON voters (slnoinpart, id)',
      'CREATE INDEX IF NOT EXISTS idx_lv_epic ON voters (epic_lower)',
      'CREATE INDEX IF NOT EXISTS idx_lv_first ON voters (first_lower)',
      'CREATE INDEX IF NOT EXISTS idx_lv_first_l1 ON voters (first_l1_lower)',
      'CREATE INDEX IF NOT EXISTS idx_lv_last ON voters (last_lower)',
      'CREATE INDEX IF NOT EXISTS idx_lv_last_l1 ON voters (last_l1_lower)',
      'CREATE INDEX IF NOT EXISTS idx_lv_mobile ON voters (mobile_clean)',
      'CREATE INDEX IF NOT EXISTS idx_lv_house ON voters (part_no, house_number)',
      'CREATE INDEX IF NOT EXISTS idx_lv_voted ON voters (has_voted, part_no, slnoinpart)',
      'CREATE INDEX IF NOT EXISTS idx_lv_special ON voters (is_special, applicant_full_name)',
      'CREATE INDEX IF NOT EXISTS idx_lv_dead ON voters (is_dead)',
      'CREATE INDEX IF NOT EXISTS idx_lv_birthday ON voters (birthday)',
      'CREATE INDEX IF NOT EXISTS idx_lv_nagar ON voters (nagar_key, part_no)',
      'CREATE INDEX IF NOT EXISTS idx_lv_society ON voters (society_key, part_no)',
      'CREATE INDEX IF NOT EXISTS idx_lv_pm_created ON pending_mutations (created_at_ms, id)',
    ];
    for (final sql in stmts) {
      await db.execute(sql);
    }
  }

  Future<void> _dropSecondaryIndexesForBulkLoad(Database db) async {
    const names = [
      'idx_lv_part_slno',
      'idx_lv_slno_id',
      'idx_lv_epic',
      'idx_lv_first',
      'idx_lv_first_l1',
      'idx_lv_last',
      'idx_lv_last_l1',
      'idx_lv_mobile',
      'idx_lv_house',
      'idx_lv_voted',
      'idx_lv_special',
      'idx_lv_dead',
      'idx_lv_birthday',
      'idx_lv_nagar',
      'idx_lv_society',
    ];
    for (final name in names) {
      await db.execute('DROP INDEX IF EXISTS $name');
    }
  }

  /// Checks disk metadata to verify whether [tenantId] has a completed local DB.
  Future<bool> isReadyForTenant(String tenantId) async {
    final cached = _readyCache[tenantId];
    if (cached != null) return cached;
    final status = await getStatus(tenantId);
    _readyCache[tenantId] = status.isReady;
    return status.isReady;
  }

  Future<OfflineDbStatus> getStatus(String tenantId) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) {
      _readyCache[tenantId] = false;
      return OfflineDbStatus(tenantId: tenantId);
    }

    final metaRows = await db.query('offline_meta', where: 'id = 1', limit: 1);
    final pendingRows = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM pending_mutations WHERE tenant_id = ?',
      [tenantId],
    );
    final pendingCount = (pendingRows.first['cnt'] as num?)?.toInt() ?? 0;

    final path = _inMemoryTestDbTenant == tenantId ? null : await _dbPathForTenant(tenantId);
    var sizeBytes = path != null ? await measureFileSizeBytes(path) : 0;
    if (sizeBytes == 0) {
      try {
        final pc = await db.rawQuery('PRAGMA page_count');
        final ps = await db.rawQuery('PRAGMA page_size');
        final pages = (pc.first.values.first as num?)?.toInt() ?? 0;
        final psize = (ps.first.values.first as num?)?.toInt() ?? 0;
        sizeBytes = pages * psize;
      } catch (_) {}
    }

    if (metaRows.isEmpty) {
      _readyCache[tenantId] = false;
      return OfflineDbStatus(
        tenantId: tenantId,
        pendingMutations: pendingCount,
        dbSizeBytes: sizeBytes,
      );
    }

    final m = metaRows.first;
    final ready = (m['status']?.toString() ?? '') == 'ready';
    final syncMode = (m['sync_mode']?.toString() ?? 'pg_sync');
    _readyCache[tenantId] = ready;
    _syncModeCache[tenantId] = syncMode;

    return OfflineDbStatus(
      tenantId: tenantId,
      isReady: ready,
      isDownloading: (m['status']?.toString() ?? '') == 'downloading',
      totalVoters: (m['total_voters'] as num?)?.toInt() ?? 0,
      downloadedVoters: (m['downloaded_voters'] as num?)?.toInt() ?? 0,
      summaryVersion: (m['summary_version'] as num?)?.toInt() ?? 1,
      pendingMutations: pendingCount,
      dbSizeBytes: sizeBytes,
      lastFullSyncAt: DateTime.tryParse((m['last_full_sync_at'] ?? '').toString()),
      lastDeltaSyncAt: DateTime.tryParse((m['last_delta_sync_at'] ?? '').toString()),
    );
  }

  /// Prepares [tenantId]'s SQLite DB for a clean full-roll download.
  Future<void> beginFullSnapshot(
    String tenantId, {
    required int totalVoters,
    required int summaryVersion,
  }) async {
    final db = await _openDb(tenantId, createIfMissing: true);
    if (db == null) throw StateError('SQLite is not available on this platform.');
    _readyCache[tenantId] = false;
    await _dropSecondaryIndexesForBulkLoad(db);
    await db.delete('voters');
    await db.insert(
      'offline_meta',
      {
        'id': 1,
        'tenant_id': tenantId,
        'status': 'downloading',
        'sync_mode': 'pg_sync',
        'total_voters': totalVoters,
        'downloaded_voters': 0,
        'summary_version': summaryVersion,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _syncModeCache[tenantId] = 'pg_sync';
  }

  /// Inserts a batch of voter rows inside a single SQLite transaction.
  Future<void> insertVoterChunk(
    String tenantId,
    List<Map<String, dynamic>> rows, {
    int? cumulativeDownloaded,
  }) async {
    if (rows.isEmpty) return;
    final db = await _openDb(tenantId, createIfMissing: true);
    if (db == null) return;

    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final raw in rows) {
        batch.insert(
          'voters',
          _toSqliteRow(raw, tenantId),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      if (cumulativeDownloaded != null) {
        batch.update(
          'offline_meta',
          {'downloaded_voters': cumulativeDownloaded},
          where: 'id = 1',
        );
      }
      await batch.commit(noResult: true);
    });
  }

  /// Finalizes indexes & marks [tenantId]'s local DB as `ready`.
  Future<void> finishFullSnapshot(
    String tenantId, {
    required int totalVoters,
    required int summaryVersion,
    required DateTime serverNow,
  }) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return;

    await _createSecondaryIndexes(db);
    final actualCntRows = await db.rawQuery('SELECT COUNT(*) AS cnt FROM voters');
    final actualCnt = (actualCntRows.first['cnt'] as num?)?.toInt() ?? totalVoters;

    await db.insert(
      'offline_meta',
      {
        'id': 1,
        'tenant_id': tenantId,
        'status': 'ready',
        'sync_mode': 'pg_sync',
        'total_voters': actualCnt,
        'downloaded_voters': actualCnt,
        'summary_version': summaryVersion,
        'last_full_sync_at': serverNow.toUtc().toIso8601String(),
        'last_delta_sync_at': serverNow.toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _readyCache[tenantId] = true;
    _syncModeCache[tenantId] = 'pg_sync';
  }

  /// Installs a pre-built `.db` (or `.db.gz`) file downloaded from Supabase
  /// Storage into [tenantId]'s local SQLite path and sets `sync_mode = 'storage_db'`.
  Future<OfflineDbStatus> installDownloadedSnapshotDb(
    String tenantId,
    List<int> bytes, {
    required bool isGzipped,
  }) async {
    _readyCache.remove(tenantId);
    _syncModeCache.remove(tenantId);
    final existing = _openDbs.remove(tenantId);
    if (existing != null) {
      try {
        await existing.close();
      } catch (_) {}
    }

    if (!await isPlatformSupported) {
      throw StateError('SQLite is not available on this platform.');
    }
    final path = await _dbPathForTenant(tenantId);
    if (path == null) {
      throw StateError('Could not resolve local offline database path.');
    }

    await writeDownloadedDbBytes(path, bytes, isGzipped: isGzipped);
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) {
      throw StateError('Downloaded SQLite snapshot could not be opened.');
    }

    await _createSchema(db);
    await _ensureMetaSyncModeColumn(db);
    await _createSecondaryIndexes(db);

    final cntRows = await db.rawQuery('SELECT COUNT(*) AS cnt FROM voters');
    final actualCnt = (cntRows.first['cnt'] as num?)?.toInt() ?? 0;
    final existingMeta = await db.query('offline_meta', where: 'id = 1', limit: 1);
    final prevFullSync = existingMeta.isNotEmpty
        ? existingMeta.first['last_full_sync_at']?.toString()
        : null;
    final snapshotTs = (prevFullSync != null && prevFullSync.isNotEmpty)
        ? prevFullSync
        : '1970-01-01T00:00:00.000Z';

    await db.insert(
      'offline_meta',
      {
        'id': 1,
        'tenant_id': tenantId,
        'status': 'ready',
        'sync_mode': 'storage_db',
        'total_voters': actualCnt,
        'downloaded_voters': actualCnt,
        'summary_version': 1,
        'last_full_sync_at': snapshotTs,
        'last_delta_sync_at': snapshotTs,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _readyCache[tenantId] = true;
    _syncModeCache[tenantId] = 'storage_db';
    return getStatus(tenantId);
  }

  /// Applies slim delta rows from `public.voter_edits` (`op_type` + `patch` JSON)
  /// directly onto the local SQLite database.
  Future<void> applyDeltaEdits(
    String tenantId,
    List<Map<String, dynamic>> editRows, {
    DateTime? serverNow,
  }) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return;

    if (editRows.isNotEmpty) {
      await db.transaction((txn) async {
        for (final row in editRows) {
          final voterId = (row['voter_id'] ?? row['id'] ?? '').toString().trim();
          if (voterId.isEmpty) continue;
          final opType = (row['op_type'] ?? 'upsert').toString().toLowerCase();
          if (opType == 'delete') {
            await txn.delete('voters', where: 'id = ?', whereArgs: [voterId]);
            continue;
          }
          final rawPatch = row['patch'];
          final patch = VoterService.withDerivedNameParts(
            rawPatch is Map
                ? Map<String, dynamic>.from(rawPatch)
                : <String, dynamic>{},
          );
          final updatedAt = (row['updated_at'] ?? '').toString();
          final existingRows = await txn.query(
            'voters',
            where: 'id = ?',
            whereArgs: [voterId],
            limit: 1,
          );
          if (existingRows.isNotEmpty) {
            final base = _fromSqliteRow(existingRows.first);
            final merged = <String, dynamic>{
              ...base,
              ...patch,
              'id': voterId,
              if (updatedAt.isNotEmpty) 'updated_at': updatedAt,
            };
            await txn.insert(
              'voters',
              _toSqliteRow(merged, tenantId),
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          } else if (patch.containsKey('applicant_full_name') ||
              patch.containsKey('epic_number')) {
            final inserted = <String, dynamic>{
              ...patch,
              'id': voterId,
              'tenant_id': tenantId,
              if (updatedAt.isNotEmpty) 'updated_at': updatedAt,
            };
            await txn.insert(
              'voters',
              _toSqliteRow(inserted, tenantId),
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
      });
    }

    if (serverNow != null) {
      await db.update(
        'offline_meta',
        {'last_delta_sync_at': serverNow.toUtc().toIso8601String()},
        where: 'id = 1',
      );
    }
  }

  /// Upserts delta voter rows and updates `last_delta_sync_at` cleanly.
  Future<void> applyDeltaRows(
    String tenantId,
    List<Map<String, dynamic>> rows, {
    DateTime? serverNow,
  }) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return;

    if (rows.isNotEmpty) {
      await db.transaction((txn) async {
        final batch = txn.batch();
        for (final raw in rows) {
          batch.insert(
            'voters',
            _toSqliteRow(raw, tenantId),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        await batch.commit(noResult: true);
      });
    }

    if (serverNow != null) {
      await db.update(
        'offline_meta',
        {'last_delta_sync_at': serverNow.toUtc().toIso8601String()},
        where: 'id = 1',
      );
    }
  }

  Future<void> deleteTenantDb(String tenantId) async {
    _readyCache.remove(tenantId);
    _syncModeCache.remove(tenantId);
    final existing = _openDbs.remove(tenantId);
    if (existing != null) {
      try {
        await existing.close();
      } catch (_) {}
    }
    if (_inMemoryTestDbTenant == tenantId) {
      _inMemoryTestDbTenant = null;
      return;
    }
    final path = await _dbPathForTenant(tenantId);
    if (path != null) {
      await deleteFileIfExists(path);
    }
  }

  /// Closes in-memory SQLite handles on logout without deleting `.db` files on disk
  /// so subsequent logins on this device reuse the already-downloaded database.
  Future<void> closeAllOpenHandles() async {
    final dbs = _openDbs.values.toList();
    _openDbs.clear();
    _readyCache.clear();
    _syncModeCache.clear();
    for (final db in dbs) {
      try {
        await db.close();
      } catch (_) {}
    }
    _inMemoryTestDbTenant = null;
  }

  Future<void> clearAllLocalDbs() async {
    _readyCache.clear();
    _syncModeCache.clear();
    final dbs = _openDbs.values.toList();
    _openDbs.clear();
    for (final db in dbs) {
      try {
        await db.close();
      } catch (_) {}
    }
    _inMemoryTestDbTenant = null;
    if (kIsWeb) return;
    final dir = await resolveOfflineDbDirectoryPath();
    if (dir != null) {
      await deleteDirectoryFilesWithPrefix(dir, _filePrefix);
    }
  }

  // ---------------------------------------------------------------------------
  // Offline Mutation Outbox + Immediate Local State Updates
  // ---------------------------------------------------------------------------

  Future<void> enqueueMutation({
    required String tenantId,
    required String voterId,
    required String opType,
    required Map<String, dynamic> payload,
  }) async {
    final db = await _openDb(tenantId, createIfMissing: true);
    if (db == null) return;
    await db.insert('pending_mutations', {
      'tenant_id': tenantId,
      'voter_id': voterId,
      'op_type': opType,
      'payload_json': jsonEncode(payload),
      'created_at_ms': DateTime.now().millisecondsSinceEpoch,
      'retry_count': 0,
    });
    _mutationStream.add(tenantId);
  }

  Future<List<Map<String, dynamic>>> getPendingMutations(String tenantId) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return const [];
    final rows = await db.query(
      'pending_mutations',
      where: 'tenant_id = ?',
      whereArgs: [tenantId],
      orderBy: 'id ASC',
    );
    return rows.map((r) => Map<String, dynamic>.from(r)).toList();
  }

  Future<int> getPendingMutationCount(String tenantId) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return 0;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM pending_mutations WHERE tenant_id = ?',
      [tenantId],
    );
    return (rows.first['cnt'] as num?)?.toInt() ?? 0;
  }

  Future<void> removeMutation(String tenantId, int mutationId) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return;
    await db.delete(
      'pending_mutations',
      where: 'id = ?',
      whereArgs: [mutationId],
    );
    _mutationStream.add(tenantId);
  }

  Future<void> markMutationFailed(
    String tenantId,
    int mutationId,
    String error,
  ) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return;
    await db.rawUpdate(
      'UPDATE pending_mutations SET retry_count = retry_count + 1, last_error = ? WHERE id = ?',
      [error.substring(0, min(error.length, 300)), mutationId],
    );
  }

  Future<void> applyLocalVoterPatch(
    String tenantId,
    String voterId,
    Map<String, dynamic> patch,
  ) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return;
    final existing = await getVoterById(tenantId, voterId);
    if (existing == null) return;
    final normalizedPatch = VoterService.withDerivedNameParts(patch);
    final merged = <String, dynamic>{
      ...existing,
      ...normalizedPatch,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    await db.insert(
      'voters',
      _toSqliteRow(merged, tenantId),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> applyLocalBulkVote(
    String tenantId,
    List<String> voterIds,
    bool hasVoted,
  ) async {
    if (voterIds.isEmpty) return;
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final id in voterIds) {
        if (hasVoted) {
          batch.rawUpdate(
            "UPDATE voters SET has_voted = 1, favor_status = 'voted', updated_at = ? WHERE id = ?",
            [nowIso, id],
          );
        } else {
          batch.rawUpdate(
            "UPDATE voters SET has_voted = 0, favor_status = CASE WHEN favor_status = 'voted' THEN '' ELSE favor_status END, updated_at = ? WHERE id = ?",
            [nowIso, id],
          );
        }
      }
      await batch.commit(noResult: true);
    });
  }

  /// Resolves matching voter IDs locally and patches [field] = [value] in
  /// SQLite, returning all updated voter IDs so callers can sync via `voter_edits`.
  Future<List<String>> applyLocalBulkField(
    String tenantId, {
    required String field,
    required String value,
    List<String>? voterIds,
    List<String>? lastNames,
    List<String>? firstNames,
  }) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return const [];

    const allowedFields = {
      'education',
      'profession',
      'caste',
      'nagar',
      'society',
      'party_worker',
      'visited_by',
      'favor_status',
      'party',
      'survey_status',
    };
    if (!allowedFields.contains(field)) return const [];

    final whereParts = <String>[];
    final args = <Object?>[];
    if (voterIds != null && voterIds.isNotEmpty) {
      whereParts.add('id IN (${List.filled(voterIds.length, '?').join(',')})');
      args.addAll(voterIds);
    }
    if (lastNames != null && lastNames.isNotEmpty) {
      final low = lastNames.map((e) => e.trim().toLowerCase()).where((e) => e.isNotEmpty).toList();
      if (low.isNotEmpty) {
        final ph = List.filled(low.length, '?').join(',');
        whereParts.add('(last_lower IN ($ph) OR last_l1_lower IN ($ph))');
        args.addAll(low);
        args.addAll(low);
      }
    }
    if (firstNames != null && firstNames.isNotEmpty) {
      final low = firstNames.map((e) => e.trim().toLowerCase()).where((e) => e.isNotEmpty).toList();
      if (low.isNotEmpty) {
        final ph = List.filled(low.length, '?').join(',');
        whereParts.add('(first_lower IN ($ph) OR first_l1_lower IN ($ph))');
        args.addAll(low);
        args.addAll(low);
      }
    }
    if (whereParts.isEmpty) return const [];

    final rows = await db.rawQuery(
      'SELECT id FROM voters WHERE ${whereParts.join(' AND ')}',
      args,
    );
    final matchedIds = rows.map((r) => (r['id'] ?? '').toString()).where((e) => e.isNotEmpty).toList();
    if (matchedIds.isEmpty) return const [];

    final nowIso = DateTime.now().toUtc().toIso8601String();
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final id in matchedIds) {
        batch.rawUpdate(
          'UPDATE voters SET $field = ?, updated_at = ? WHERE id = ?',
          [value, nowIso, id],
        );
      }
      await batch.commit(noResult: true);
    });
    return matchedIds;
  }

  Future<void> applyLocalInsert(String tenantId, Map<String, dynamic> row) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return;
    await db.insert(
      'voters',
      _toSqliteRow(row, tenantId),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> applyLocalDelete(String tenantId, String voterId) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return;
    await db.delete('voters', where: 'id = ?', whereArgs: [voterId]);
  }

  // ---------------------------------------------------------------------------
  // Local Queries (Milliseonds over 70k+ rows)
  // ---------------------------------------------------------------------------

  Future<Map<String, dynamic>?> getVoterById(String tenantId, String voterId) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return null;
    final rows = await db.query(
      'voters',
      where: 'id = ?',
      whereArgs: [voterId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _fromSqliteRow(rows.first);
  }

  Future<List<Map<String, dynamic>>> fetchPage(
    String tenantId, {
    int page = 0,
    int pageSize = 50,
    String orderBy = 'slnoinpart',
    bool ascending = true,
    int? cursorOrderVal,
    String? cursorId,
  }) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return const [];

    final dir = ascending ? 'ASC' : 'DESC';
    if (orderBy == 'slnoinpart' && ascending && cursorOrderVal != null && cursorId != null) {
      final rows = await db.rawQuery(
        'SELECT * FROM voters WHERE (slnoinpart > ? OR (slnoinpart = ? AND id > ?)) '
        'ORDER BY CASE WHEN slnoinpart IS NULL THEN 1 ELSE 0 END, slnoinpart ASC, id ASC LIMIT ?',
        [cursorOrderVal, cursorOrderVal, cursorId, pageSize],
      );
      return rows.map(_fromSqliteRow).toList();
    }

    final col = _safeOrderColumn(orderBy);
    final offset = page * pageSize;
    final rows = await db.rawQuery(
      'SELECT * FROM voters ORDER BY CASE WHEN $col IS NULL THEN 1 ELSE 0 END, $col $dir, id ASC LIMIT ? OFFSET ?',
      [pageSize, offset],
    );
    return rows.map(_fromSqliteRow).toList();
  }

  /// Appends an index-backed SQL search clause so substring noise (e.g.
  /// `"Kiran"` / `"Hira"` containing `"ira"`) never truncates exact name hits
  /// like `"Ira Hemant Patil"` regardless of `slnoinpart`.
  static void _appendIndexedTermClause(
    List<String> whereParts,
    List<Object?> args,
    String rawTerm,
  ) {
    final norm = L10nFormat.normalizeAsciiDigits(rawTerm)
        .replaceAll(RegExp(r'[,()]+'), ' ')
        .trim();
    if (norm.isEmpty) return;

    final digitsOnly = RegExp(r'^\d+$').hasMatch(norm);
    final epicLike = RegExp(r'^[A-Za-z]{2,5}\d{4,}$').hasMatch(norm);
    final alnumMixed =
        RegExp(r'^(?=.*[A-Za-z])(?=.*\d)[A-Za-z0-9]+$').hasMatch(norm);

    if (digitsOnly) {
      final slno = int.tryParse(norm) ?? -1;
      whereParts.add(
        '(slnoinpart = ? OR mobile_clean LIKE ? OR house_number = ? OR part_no = ?)',
      );
      args.addAll([slno, '%$norm%', norm, norm]);
      return;
    }

    if (epicLike || alnumMixed) {
      final low = norm.toLowerCase();
      whereParts.add(epicLike ? 'epic_lower = ?' : 'epic_lower LIKE ?');
      args.add(epicLike ? low : '%$low%');
      return;
    }

    final words = norm
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return;

    void addExactTokenClause(String w) {
      whereParts.add(
        '(first_lower = ? OR first_l1_lower = ? OR last_lower = ? OR last_l1_lower = ? OR epic_lower = ?)',
      );
      args.addAll([w, w, w, w, w]);
    }

    addExactTokenClause(words.first);
    if (words.length >= 2) {
      addExactTokenClause(words.last);
      for (var i = 1; i < words.length - 1; i++) {
        final mid = words[i];
        whereParts.add(
          '(full_lower LIKE ? OR full_l1_lower LIKE ? OR first_lower = ? OR first_l1_lower = ? OR last_lower = ? OR last_l1_lower = ?)',
        );
        args.addAll(['%$mid%', '%$mid%', mid, mid, mid, mid]);
      }
    }
  }

  Future<List<Map<String, dynamic>>> searchVoters(
    String tenantId, {
    required String searchTerm,
    int pageSize = 20,
    int page = 0,
    String orderBy = 'slnoinpart',
  }) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return const [];

    final norm = L10nFormat.normalizeAsciiDigits(searchTerm)
        .replaceAll(RegExp(r'[,()]+'), ' ')
        .trim();
    if (norm.isEmpty) {
      return fetchPage(tenantId, page: page, pageSize: pageSize, orderBy: orderBy);
    }

    final col = _safeOrderColumn(orderBy);
    final whereParts = <String>[];
    final args = <Object?>[];
    _appendIndexedTermClause(whereParts, args, norm);
    if (whereParts.isEmpty) return const [];

    final candidatesRaw = await db.rawQuery(
      'SELECT * FROM voters WHERE ${whereParts.join(' AND ')} '
      'ORDER BY CASE WHEN $col IS NULL THEN 1 ELSE 0 END, $col ASC, id ASC LIMIT 2500',
      args,
    );
    final hydrated = candidatesRaw.map(_fromSqliteRow).toList();
    final filtered = hydrated
        .where((r) => VoterService.matchesLocalSearchQuery(r, norm))
        .toList();
    final start = page * pageSize;
    if (start >= filtered.length) return const [];
    return filtered.skip(start).take(pageSize).toList();
  }

  Future<List<Map<String, dynamic>>> searchVotersAdvanced(
    String tenantId, {
    required AdvancedSearchFilters filters,
    int pageSize = 50,
    int page = 0,
    String orderBy = 'slnoinpart',
    bool ascending = true,
  }) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return const [];

    final whereParts = <String>[];
    final args = <Object?>[];

    void addLikeCol(String col, String? val) {
      final t = (val ?? '').trim().toLowerCase();
      if (t.isEmpty) return;
      whereParts.add('LOWER(COALESCE($col, "")) LIKE ?');
      args.add('%$t%');
    }

    if ((filters.boothNo ?? '').trim().isNotEmpty) {
      whereParts.add('part_no = ?');
      args.add(L10nFormat.normalizeAsciiDigits(filters.boothNo!).trim());
    }
    if ((filters.srNo ?? '').trim().isNotEmpty) {
      final n = int.tryParse(L10nFormat.normalizeAsciiDigits(filters.srNo!).trim());
      if (n != null) {
        whereParts.add('slnoinpart = ?');
        args.add(n);
      }
    }
    if ((filters.cardNo ?? '').trim().isNotEmpty) {
      whereParts.add('epic_lower LIKE ?');
      args.add('%${filters.cardNo!.trim().toLowerCase()}%');
    }
    if ((filters.houseNo ?? '').trim().isNotEmpty) {
      addLikeCol('house_number', filters.houseNo);
    }
    if (filters.ageFrom != null) {
      whereParts.add('age >= ?');
      args.add(filters.ageFrom);
    }
    if (filters.ageTo != null) {
      whereParts.add('age <= ?');
      args.add(filters.ageTo);
    }
    if ((filters.gender ?? '').trim().isNotEmpty &&
        filters.gender != 'Both' &&
        filters.gender != 'all') {
      final g = filters.gender!.trim().toUpperCase().substring(0, 1);
      whereParts.add('UPPER(SUBSTR(COALESCE(gender, ""), 1, 1)) = ?');
      args.add(g);
    }
    if ((filters.firstName ?? '').trim().isNotEmpty) {
      final fn = filters.firstName!.trim().toLowerCase();
      whereParts.add('(first_lower = ? OR first_l1_lower = ? OR full_lower LIKE ? OR full_l1_lower LIKE ?)');
      args.addAll([fn, fn, '$fn %', '$fn %']);
    }
    if ((filters.lastName ?? '').trim().isNotEmpty) {
      final ln = filters.lastName!.trim().toLowerCase();
      whereParts.add('(last_lower = ? OR last_l1_lower = ? OR full_lower LIKE ? OR full_l1_lower LIKE ?)');
      args.addAll([ln, ln, '% $ln', '% $ln']);
    }
    if ((filters.middleName ?? '').trim().isNotEmpty) {
      final mn = filters.middleName!.trim().toLowerCase();
      whereParts.add('(LOWER(COALESCE(relation_full_name,"")) LIKE ? OR LOWER(COALESCE(relation_full_name_l1,"")) LIKE ?)');
      args.addAll(['%$mn%', '%$mn%']);
    }
    if ((filters.caste ?? '').trim().isNotEmpty) {
      addLikeCol('caste', filters.caste);
    }
    if ((filters.society ?? '').trim().isNotEmpty) {
      final s = filters.society!.trim().toLowerCase();
      whereParts.add('(LOWER(COALESCE(society,"")) LIKE ? OR LOWER(COALESCE(society_label_en,"")) LIKE ? OR LOWER(COALESCE(society_label_mr,"")) LIKE ?)');
      args.addAll(['%$s%', '%$s%', '%$s%']);
    }
    if ((filters.nagar ?? '').trim().isNotEmpty) {
      final ng = filters.nagar!.trim().toLowerCase();
      whereParts.add('(LOWER(COALESCE(nagar,"")) LIKE ? OR LOWER(COALESCE(nagar_label_en,"")) LIKE ? OR LOWER(COALESCE(nagar_label_mr,"")) LIKE ?)');
      args.addAll(['%$ng%', '%$ng%', '%$ng%']);
    }
    if ((filters.favour ?? '').trim().isNotEmpty) {
      addLikeCol('favor_status', filters.favour);
    }
    if ((filters.address ?? '').trim().isNotEmpty) {
      final a = filters.address!.trim().toLowerCase();
      whereParts.add('(LOWER(COALESCE(v_address_l1,"")) LIKE ? OR LOWER(COALESCE(v_address,"")) LIKE ?)');
      args.addAll(['%$a%', '%$a%']);
    }

    if ((filters.groupColumn ?? '').trim().isNotEmpty &&
        filters.groupValue != null) {
      final gc = filters.groupColumn!.trim();
      final gv = filters.groupValue!.trim();
      if (gc == 'nagar_bucket') {
        whereParts.add('nagar_key = ?');
        args.add(gv);
      } else if (gc == 'society_bucket') {
        whereParts.add('society_key = ?');
        args.add(gv);
      } else if (gc == 'v_address') {
        if (gv == 'Others') {
          whereParts.add("(COALESCE(TRIM(v_address),'') = '' AND COALESCE(TRIM(v_address_l1),'') = '')");
        } else {
          final low = gv.toLowerCase();
          whereParts.add('(LOWER(COALESCE(v_address,"")) = ? OR LOWER(COALESCE(v_address_l1,"")) = ? OR LOWER(COALESCE(v_address,"")) LIKE ? OR LOWER(COALESCE(v_address_l1,"")) LIKE ?)');
          args.addAll([low, low, '%$low%', '%$low%']);
        }
      } else if (const {
        'part_no',
        'caste',
        'house_number',
        'education',
        'profession',
        'applicant_last_name',
        'applicant_first_name',
        'favor_status',
      }.contains(gc)) {
        if (gv == 'Others') {
          whereParts.add("(COALESCE(TRIM($gc), '') = '')");
        } else if (filters.groupIlike) {
          whereParts.add('LOWER(COALESCE($gc,"")) LIKE ?');
          args.add('%${gv.toLowerCase()}%');
        } else {
          whereParts.add('LOWER(COALESCE($gc,"")) = ?');
          args.add(gv.toLowerCase());
        }
      }
    }

    final hasTerm = (filters.term ?? '').trim().isNotEmpty;
    final col = _safeOrderColumn(orderBy);
    final dir = ascending ? 'ASC' : 'DESC';

    if (hasTerm) {
      final term = filters.term!.trim();
      final termWhere = List<String>.from(whereParts);
      final termArgs = List<Object?>.from(args);
      _appendIndexedTermClause(termWhere, termArgs, term);
      final whereSql =
          termWhere.isEmpty ? '' : 'WHERE ${termWhere.join(' AND ')}';
      final rawRows = await db.rawQuery(
        'SELECT * FROM voters $whereSql ORDER BY CASE WHEN $col IS NULL THEN 1 ELSE 0 END, $col $dir, id ASC LIMIT 2500',
        termArgs,
      );
      final filtered = rawRows
          .map(_fromSqliteRow)
          .where((r) => VoterService.matchesLocalSearchQuery(r, term))
          .toList();
      final start = page * pageSize;
      if (start >= filtered.length) return const [];
      return filtered.skip(start).take(pageSize).toList();
    }

    final whereSql = whereParts.isEmpty ? '' : 'WHERE ${whereParts.join(' AND ')}';
    final rows = await db.rawQuery(
      'SELECT * FROM voters $whereSql ORDER BY CASE WHEN $col IS NULL THEN 1 ELSE 0 END, $col $dir, id ASC LIMIT ? OFFSET ?',
      [...args, pageSize, page * pageSize],
    );
    return rows.map(_fromSqliteRow).toList();
  }

  Future<List<Map<String, dynamic>>> getSpecialVotersPage(
    String tenantId, {
    required String filterType,
    String searchTerm = '',
    int page = 0,
    int pageSize = 50,
  }) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return const [];

    String where;
    switch (filterType) {
      case 'dead':
        where = 'is_dead = 1';
        break;
      case 'birthday':
        where = "birthday IS NOT NULL AND TRIM(birthday) != ''";
        break;
      case 'visited':
        where = "survey_status IS NOT NULL AND TRIM(survey_status) != '' AND LOWER(survey_status) != 'pending'";
        break;
      case 'nonvoters':
        where = "has_voted = 0 AND (favor_status IS NULL OR favor_status != 'voted')";
        break;
      case 'partyworker':
        where = "party_worker IS NOT NULL AND TRIM(party_worker) != ''";
        break;
      case 'favourwise':
        where = "favor_status IS NOT NULL AND TRIM(favor_status) != ''";
        break;
      case 'mobile':
        where = "mobile_number IS NOT NULL AND TRIM(mobile_number) != ''";
        break;
      case 'is_special':
        where = 'is_special = 1';
        break;
      default:
        return const [];
    }

    final orderCol = filterType == 'is_special' ? 'applicant_full_name' : 'slnoinpart';
    final cleanTerm = L10nFormat.normalizeAsciiDigits(searchTerm).trim();
    if (cleanTerm.isNotEmpty) {
      final whereParts = <String>[where];
      final args = <Object?>[];
      _appendIndexedTermClause(whereParts, args, cleanTerm);
      final rows = await db.rawQuery(
        'SELECT * FROM voters WHERE ${whereParts.join(' AND ')} '
        'ORDER BY CASE WHEN $orderCol IS NULL THEN 1 ELSE 0 END, $orderCol ASC, id ASC LIMIT 2500',
        args,
      );
      final filtered = rows
          .map(_fromSqliteRow)
          .where((r) => VoterService.matchesLocalSearchQuery(r, cleanTerm))
          .toList();
      final start = page * pageSize;
      if (start >= filtered.length) return const [];
      return filtered.skip(start).take(pageSize).toList();
    }

    final rows = await db.rawQuery(
      'SELECT * FROM voters WHERE $where ORDER BY CASE WHEN $orderCol IS NULL THEN 1 ELSE 0 END, $orderCol ASC, id ASC LIMIT ? OFFSET ?',
      [pageSize, page * pageSize],
    );
    return rows.map(_fromSqliteRow).toList();
  }

  Future<Map<String, dynamic>> getVoterStatistics(String tenantId) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return const {};

    final rows = await db.rawQuery('''
      SELECT
        COUNT(*) AS total_voters,
        SUM(CASE WHEN has_voted = 1 OR favor_status = 'voted' THEN 1 ELSE 0 END) AS voted_count,
        SUM(CASE WHEN is_special = 1 THEN 1 ELSE 0 END) AS special_count,
        SUM(CASE WHEN age BETWEEN 18 AND 25 THEN 1 ELSE 0 END) AS age_18_25,
        SUM(CASE WHEN age BETWEEN 26 AND 35 THEN 1 ELSE 0 END) AS age_26_35,
        SUM(CASE WHEN age BETWEEN 36 AND 45 THEN 1 ELSE 0 END) AS age_36_45,
        SUM(CASE WHEN age BETWEEN 46 AND 59 THEN 1 ELSE 0 END) AS age_46_59,
        SUM(CASE WHEN age >= 60 AND age <= 120 THEN 1 ELSE 0 END) AS age_60_plus,
        SUM(CASE WHEN UPPER(SUBSTR(COALESCE(gender,''),1,1)) = 'M' OR gender = 'पुरुष' THEN 1 ELSE 0 END) AS male_cnt,
        SUM(CASE WHEN UPPER(SUBSTR(COALESCE(gender,''),1,1)) = 'F' OR gender = 'स्त्री' THEN 1 ELSE 0 END) AS female_cnt
      FROM voters
    ''');
    final r = rows.first;
    final status = await getStatus(tenantId);
    return {
      'total_voters': (r['total_voters'] as num?)?.toInt() ?? 0,
      'voted_count': (r['voted_count'] as num?)?.toInt() ?? 0,
      'special_count': (r['special_count'] as num?)?.toInt() ?? 0,
      'duplicate_group_count': 0,
      'summary_version': status.summaryVersion,
      'age_groups': {
        '18-25': (r['age_18_25'] as num?)?.toInt() ?? 0,
        '26-35': (r['age_26_35'] as num?)?.toInt() ?? 0,
        '36-45': (r['age_36_45'] as num?)?.toInt() ?? 0,
        '46-59': (r['age_46_59'] as num?)?.toInt() ?? 0,
        '60+': (r['age_60_plus'] as num?)?.toInt() ?? 0,
      },
      'gender_groups': {
        'Male': (r['male_cnt'] as num?)?.toInt() ?? 0,
        'Female': (r['female_cnt'] as num?)?.toInt() ?? 0,
      },
    };
  }

  Future<Map<String, dynamic>> getBoothVotingStats(
    String tenantId, {
    String partNo = 'all',
  }) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return const {};
    final normPart = (partNo.isEmpty || partNo == 'all') ? 'ALL' : partNo.trim();
    final where = normPart == 'ALL' ? '' : 'WHERE part_no = ?';
    final args = normPart == 'ALL' ? const <Object?>[] : [normPart];
    final rows = await db.rawQuery(
      '''
      SELECT
        COUNT(*) AS total_voters,
        SUM(CASE WHEN has_voted = 1 OR favor_status = 'voted' THEN 1 ELSE 0 END) AS voted_count
      FROM voters $where
      ''',
      args,
    );
    final total = (rows.first['total_voters'] as num?)?.toInt() ?? 0;
    final voted = (rows.first['voted_count'] as num?)?.toInt() ?? 0;
    final pending = max(0, total - voted);
    final pct = total > 0 ? (voted * 100.0 / total) : 0.0;
    return {
      'total_voters': total,
      'voted_count': voted,
      'pending_count': pending,
      'completion_pct': pct,
    };
  }

  Future<List<String>> getDistinctPartNumbers(String tenantId) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return const [];
    final rows = await db.rawQuery(
      "SELECT DISTINCT part_no FROM voters WHERE part_no IS NOT NULL AND TRIM(part_no) != ''",
    );
    final list = rows.map((r) => (r['part_no'] ?? '').toString()).toList();
    list.sort((a, b) {
      final ai = int.tryParse(a);
      final bi = int.tryParse(b);
      if (ai != null && bi != null) return ai.compareTo(bi);
      return a.compareTo(b);
    });
    return list;
  }

  Future<CursorMapPage> getVotersByVotingStatusPage(
    String tenantId, {
    required bool voted,
    String partNo = 'all',
    String searchTerm = '',
    int? cursorSlno,
    String? cursorId,
    int page = 0,
    int pageSize = 50,
  }) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return const CursorMapPage(items: []);

    final normPart = (partNo.isEmpty || partNo == 'all')
        ? 'ALL'
        : L10nFormat.normalizeAsciiDigits(partNo).trim();
    final whereParts = <String>[
      voted
          ? "(has_voted = 1 OR favor_status = 'voted')"
          : "(has_voted = 0 AND (favor_status IS NULL OR favor_status != 'voted'))",
    ];
    final args = <Object?>[];
    if (normPart != 'ALL') {
      whereParts.add('part_no = ?');
      args.add(normPart);
    }

    final safeTerm = L10nFormat.normalizeAsciiDigits(searchTerm).trim();
    if (safeTerm.isNotEmpty) {
      _appendIndexedTermClause(whereParts, args, safeTerm);
      final rawRows = await db.rawQuery(
        'SELECT * FROM voters WHERE ${whereParts.join(' AND ')} '
        'ORDER BY CASE WHEN slnoinpart IS NULL THEN 1 ELSE 0 END, slnoinpart ASC, id ASC LIMIT 2500',
        args,
      );
      final filtered = rawRows
          .map(_fromSqliteRow)
          .where((r) => VoterService.matchesLocalSearchQuery(r, safeTerm))
          .toList();
      final start = page * pageSize;
      final slice = start < filtered.length
          ? filtered.skip(start).take(pageSize).toList()
          : <Map<String, dynamic>>[];
      final last = slice.isNotEmpty ? slice.last : null;
      return CursorMapPage(
        items: slice,
        nextCursorInt: int.tryParse(last?['slnoinpart']?.toString() ?? ''),
        nextCursorId: last?['id']?.toString(),
      );
    }

    if (cursorId != null && cursorSlno != null) {
      whereParts.add('(slnoinpart > ? OR (slnoinpart = ? AND id > ?))');
      args.addAll([cursorSlno, cursorSlno, cursorId]);
    }
    final offset = (cursorId == null) ? page * pageSize : 0;
    final rows = await db.rawQuery(
      'SELECT * FROM voters WHERE ${whereParts.join(' AND ')} '
      'ORDER BY CASE WHEN slnoinpart IS NULL THEN 1 ELSE 0 END, slnoinpart ASC, id ASC LIMIT ? OFFSET ?',
      [...args, pageSize, offset],
    );
    final items = rows.map(_fromSqliteRow).toList();
    final last = items.isNotEmpty ? items.last : null;
    return CursorMapPage(
      items: items,
      nextCursorInt: int.tryParse(last?['slnoinpart']?.toString() ?? ''),
      nextCursorId: last?['id']?.toString(),
    );
  }

  Future<NagarBucketPage> getBucketGroupsPage(
    String tenantId, {
    required bool isSociety,
    String partNo = 'all',
    String searchQuery = '',
    int? cursorCount,
    String? cursorKey,
    int pageSize = 30,
  }) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return const NagarBucketPage(items: [], totalCount: 0);

    final keyCol = isSociety ? 'society_key' : 'nagar_key';
    final mrCol = isSociety ? 'society_label_mr' : 'nagar_label_mr';
    final enCol = isSociety ? 'society_label_en' : 'nagar_label_en';
    final normPart = (partNo.isEmpty || partNo == 'all')
        ? 'ALL'
        : L10nFormat.normalizeAsciiDigits(partNo).trim();

    final whereParts = <String>["COALESCE($keyCol, '') != ''"];
    final args = <Object?>[];
    if (normPart != 'ALL') {
      whereParts.add('part_no = ?');
      args.add(normPart);
    }

    final cleanSearch = L10nFormat.normalizeAsciiDigits(searchQuery).trim().toLowerCase();
    if (cleanSearch.isNotEmpty) {
      whereParts.add(
        '(LOWER($keyCol) LIKE ? OR LOWER(COALESCE($enCol,"")) LIKE ? OR LOWER(COALESCE($mrCol,"")) LIKE ?)',
      );
      args.addAll(['%$cleanSearch%', '%$cleanSearch%', '%$cleanSearch%']);
    }

    final rows = await db.rawQuery(
      '''
      SELECT
        $keyCol AS bucket_key,
        MAX($mrCol) AS label_mr,
        MAX($enCol) AS label_en,
        COUNT(*) AS voter_count,
        SUM(CASE WHEN has_voted = 1 OR favor_status = 'voted' THEN 1 ELSE 0 END) AS voted_count,
        COUNT(DISTINCT part_no) AS booth_count
      FROM voters
      WHERE ${whereParts.join(' AND ')}
      GROUP BY $keyCol
      ORDER BY voter_count DESC, bucket_key ASC
      ''',
      args,
    );

    final totalCount = rows.length;
    Iterable<Map<String, Object?>> slice = rows;
    if (cursorCount != null && cursorKey != null) {
      slice = rows.where((r) {
        final vc = (r['voter_count'] as num?)?.toInt() ?? 0;
        final k = (r['bucket_key'] ?? '').toString();
        return vc < cursorCount || (vc == cursorCount && k.compareTo(cursorKey) > 0);
      });
    }
    final pageList = slice.take(pageSize).map((r) {
      return <String, dynamic>{
        keyCol: r['bucket_key'],
        'part_no': normPart,
        'label_mr': r['label_mr'] ?? r['label_en'] ?? r['bucket_key'],
        'label_en': r['label_en'] ?? r['label_mr'] ?? r['bucket_key'],
        'voter_count': (r['voter_count'] as num?)?.toInt() ?? 0,
        'voted_count': (r['voted_count'] as num?)?.toInt() ?? 0,
        'booth_count': (r['booth_count'] as num?)?.toInt() ?? 1,
      };
    }).toList();

    final last = pageList.isNotEmpty ? pageList.last : null;
    return NagarBucketPage(
      items: pageList,
      totalCount: totalCount,
      nextCursorCount: last != null ? last['voter_count'] as int : null,
      nextCursorKey: last != null ? last[keyCol]?.toString() : null,
    );
  }

  Future<GroupSummaryPage> getBucketVotersPage(
    String tenantId, {
    required bool isSociety,
    required String bucketKey,
    String partNo = 'all',
    String searchQuery = '',
    int page = 0,
    int pageSize = 50,
  }) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return const GroupSummaryPage(items: [], totalCount: 0);

    final keyCol = isSociety ? 'society_key' : 'nagar_key';
    final normPart = (partNo.isEmpty || partNo == 'all')
        ? 'ALL'
        : L10nFormat.normalizeAsciiDigits(partNo).trim();
    final whereParts = <String>['$keyCol = ?'];
    final args = <Object?>[bucketKey];
    if (normPart != 'ALL') {
      whereParts.add('part_no = ?');
      args.add(normPart);
    }

    final rows = await db.rawQuery(
      'SELECT * FROM voters WHERE ${whereParts.join(' AND ')} '
      'ORDER BY CASE WHEN slnoinpart IS NULL THEN 1 ELSE 0 END, slnoinpart ASC, id ASC',
      args,
    );
    var hydrated = rows.map(_fromSqliteRow).toList();
    final cleanSearch = L10nFormat.normalizeAsciiDigits(searchQuery).trim();
    if (cleanSearch.isNotEmpty) {
      hydrated = hydrated
          .where((r) => VoterService.matchesLocalSearchQuery(r, cleanSearch))
          .toList();
    }
    final total = hydrated.length;
    final start = page * pageSize;
    final slice = start < total ? hydrated.skip(start).take(pageSize).toList() : <Map<String, dynamic>>[];
    return GroupSummaryPage(items: slice, totalCount: total);
  }

  Future<GroupSummaryPage> getGroupSummariesPage(
    String tenantId, {
    required String groupType,
    String partNo = 'all',
    String searchQuery = '',
    int page = 0,
    int pageSize = 50,
  }) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return const GroupSummaryPage(items: [], totalCount: 0);

    final normPart = (partNo.isEmpty || partNo == 'all')
        ? 'ALL'
        : L10nFormat.normalizeAsciiDigits(partNo).trim();
    final partWhere = normPart == 'ALL' ? '1=1' : 'part_no = ?';
    final args = normPart == 'ALL' ? <Object?>[] : <Object?>[normPart];

    String mrExpr;
    String enExpr;
    switch (groupType) {
      case 'address':
        mrExpr = "COALESCE(NULLIF(TRIM(v_address), ''), NULLIF(TRIM(v_address_l1), ''), 'Others')";
        enExpr = "COALESCE(NULLIF(TRIM(v_address_l1), ''), NULLIF(TRIM(v_address), ''), 'Others')";
        break;
      case 'caste':
        mrExpr = "COALESCE(NULLIF(TRIM(caste), ''), 'Others')";
        enExpr = mrExpr;
        break;
      case 'house_number':
        mrExpr = "COALESCE(NULLIF(TRIM(house_number), ''), 'Others')";
        enExpr = mrExpr;
        break;
      case 'education':
        mrExpr = "COALESCE(NULLIF(TRIM(education), ''), 'Others')";
        enExpr = mrExpr;
        break;
      case 'profession':
        mrExpr = "COALESCE(NULLIF(TRIM(profession), ''), 'Others')";
        enExpr = mrExpr;
        break;
      case 'last_name':
        mrExpr = "COALESCE(NULLIF(TRIM(applicant_last_name), ''), NULLIF(TRIM(applicant_last_name_l1), ''), 'Others')";
        enExpr = "COALESCE(NULLIF(TRIM(applicant_last_name_l1), ''), NULLIF(TRIM(applicant_last_name), ''), 'Others')";
        break;
      case 'part_no':
        mrExpr = "COALESCE(NULLIF(TRIM(part_no), ''), 'Others')";
        enExpr = mrExpr;
        break;
      default:
        return const GroupSummaryPage(items: [], totalCount: 0);
    }

    final rows = await db.rawQuery(
      '''
      SELECT
        LOWER($mrExpr) AS grp_key,
        MAX($mrExpr) AS item_label,
        MAX($enExpr) AS item_label_en,
        COUNT(*) AS voter_count
      FROM voters
      WHERE $partWhere
      GROUP BY LOWER($mrExpr)
      ORDER BY voter_count DESC, item_label ASC
      ''',
      args,
    );

    final q = L10nFormat.normalizeAsciiDigits(searchQuery).trim().toLowerCase();
    final filtered = q.isEmpty
        ? rows
        : rows.where((r) {
            final l = (r['item_label'] ?? '').toString().toLowerCase();
            final le = (r['item_label_en'] ?? '').toString().toLowerCase();
            return l.contains(q) || le.contains(q);
          }).toList();

    final total = filtered.length;
    final start = page * pageSize;
    final slice = filtered.skip(start).take(pageSize).map((r) {
      return <String, dynamic>{
        'item_key': r['item_label'],
        'item_label': r['item_label'],
        'item_label_en': r['item_label_en'],
        'voter_count': (r['voter_count'] as num?)?.toInt() ?? 0,
      };
    }).toList();
    return GroupSummaryPage(items: slice, totalCount: total);
  }

  Future<List<Map<String, dynamic>>> fetchVotersByHouse(
    String tenantId, {
    required String partNo,
    required String houseNumber,
  }) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return const [];
    final rows = await db.rawQuery(
      'SELECT * FROM voters WHERE part_no = ? AND house_number = ? '
      'ORDER BY CASE WHEN slnoinpart IS NULL THEN 1 ELSE 0 END, slnoinpart ASC, id ASC LIMIT 50',
      [partNo, houseNumber],
    );
    return rows.map(_fromSqliteRow).toList();
  }

  Future<Map<String, Map<String, dynamic>>> getBoothAddressesForParts(
    String tenantId,
    Set<String> parts,
  ) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null || parts.isEmpty) return const {};
    final placeholders = List.filled(parts.length, '?').join(',');
    final rows = await db.rawQuery(
      'SELECT part_no, MAX(booth_address) AS booth_address, MAX(booth_address_l1) AS booth_address_l1 '
      'FROM voters WHERE part_no IN ($placeholders) GROUP BY part_no',
      parts.toList(),
    );
    final out = <String, Map<String, dynamic>>{};
    for (final r in rows) {
      final p = (r['part_no'] ?? '').toString();
      if (p.isNotEmpty) {
        out[p] = {
          'part_no': p,
          'booth_address': r['booth_address'],
          'booth_address_l1': r['booth_address_l1'],
        };
      }
    }
    return out;
  }

  Future<List<Map<String, dynamic>>> getFavourCounts(
    String tenantId, {
    String partNo = 'all',
  }) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return const [];
    final normPart = (partNo.isEmpty || partNo == 'all')
        ? 'ALL'
        : L10nFormat.normalizeAsciiDigits(partNo).trim();
    final where = normPart == 'ALL' ? '' : 'WHERE part_no = ?';
    final args = normPart == 'ALL' ? const <Object?>[] : [normPart];
    final rows = await db.rawQuery(
      '''
      SELECT
        COALESCE(NULLIF(TRIM(favor_status), ''), 'Unassigned') AS favor_status,
        COUNT(*) AS voter_count
      FROM voters $where
      GROUP BY COALESCE(NULLIF(TRIM(favor_status), ''), 'Unassigned')
      ORDER BY voter_count DESC, favor_status ASC
      ''',
      args,
    );
    return rows.map((r) => Map<String, dynamic>.from(r)).toList();
  }

  Future<CursorMapPage> getFirstNameCountsPage(
    String tenantId, {
    String partNo = 'all',
    String searchQuery = '',
    int page = 0,
    int pageSize = 30,
  }) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return const CursorMapPage(items: []);
    final normPart = (partNo.isEmpty || partNo == 'all')
        ? 'ALL'
        : L10nFormat.normalizeAsciiDigits(partNo).trim();
    final whereParts = <String>["COALESCE(TRIM(applicant_first_name), '') != ''"];
    final args = <Object?>[];
    if (normPart != 'ALL') {
      whereParts.add('part_no = ?');
      args.add(normPart);
    }
    final q = L10nFormat.normalizeAsciiDigits(searchQuery).trim().toLowerCase();
    if (q.isNotEmpty) {
      whereParts.add('(first_lower LIKE ? OR first_l1_lower LIKE ?)');
      args.addAll(['%$q%', '%$q%']);
    }
    final rows = await db.rawQuery(
      '''
      SELECT
        MAX(applicant_first_name) AS first_name,
        MAX(applicant_first_name_l1) AS first_name_en,
        COUNT(*) AS voter_count
      FROM voters
      WHERE ${whereParts.join(' AND ')}
      GROUP BY first_lower
      ORDER BY voter_count DESC, first_name ASC
      LIMIT ? OFFSET ?
      ''',
      [...args, pageSize, page * pageSize],
    );
    final items = rows.map((r) => Map<String, dynamic>.from(r)).toList();
    return CursorMapPage(
      items: items,
      nextCursorInt: items.length >= pageSize ? page + 1 : null,
      nextCursorId: items.length >= pageSize ? items.last['first_name'] : null,
    );
  }

  Future<CursorMapPage> getVotersMissingFieldPage(
    String tenantId, {
    required String field,
    String partNo = 'all',
    String searchTerm = '',
    int page = 0,
    int pageSize = 50,
  }) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return const CursorMapPage(items: []);
    const allowed = {'caste', 'nagar', 'society', 'education', 'profession', 'mobile_number'};
    if (!allowed.contains(field)) return const CursorMapPage(items: []);
    final normPart = (partNo.isEmpty || partNo == 'all')
        ? 'ALL'
        : L10nFormat.normalizeAsciiDigits(partNo).trim();
    final whereParts = <String>["($field IS NULL OR TRIM($field) = '')"];
    final args = <Object?>[];
    if (normPart != 'ALL') {
      whereParts.add('part_no = ?');
      args.add(normPart);
    }
    final cleanTerm = L10nFormat.normalizeAsciiDigits(searchTerm).trim();
    if (cleanTerm.isNotEmpty) {
      _appendIndexedTermClause(whereParts, args, cleanTerm);
      final rows = await db.rawQuery(
        'SELECT * FROM voters WHERE ${whereParts.join(' AND ')} '
        'ORDER BY CASE WHEN slnoinpart IS NULL THEN 1 ELSE 0 END, slnoinpart ASC, id ASC LIMIT 2500',
        args,
      );
      final filtered = rawMatch(rows, cleanTerm, page, pageSize);
      final last = filtered.isNotEmpty ? filtered.last : null;
      return CursorMapPage(
        items: filtered,
        nextCursorInt: int.tryParse(last?['slnoinpart']?.toString() ?? ''),
        nextCursorId: last?['id']?.toString(),
      );
    }
    final rows = await db.rawQuery(
      'SELECT * FROM voters WHERE ${whereParts.join(' AND ')} '
      'ORDER BY CASE WHEN slnoinpart IS NULL THEN 1 ELSE 0 END, slnoinpart ASC, id ASC LIMIT ? OFFSET ?',
      [...args, pageSize, page * pageSize],
    );
    final items = rows.map(_fromSqliteRow).toList();
    final last = items.isNotEmpty ? items.last : null;
    return CursorMapPage(
      items: items,
      nextCursorInt: int.tryParse(last?['slnoinpart']?.toString() ?? ''),
      nextCursorId: last?['id']?.toString(),
    );
  }

  Future<CursorMapPage> getMobileVotersPage(
    String tenantId, {
    String partNo = 'all',
    String searchTerm = '',
    int page = 0,
    int pageSize = 50,
  }) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return const CursorMapPage(items: []);
    final normPart = (partNo.isEmpty || partNo == 'all')
        ? 'ALL'
        : L10nFormat.normalizeAsciiDigits(partNo).trim();
    final whereParts = <String>["mobile_number IS NOT NULL AND TRIM(mobile_number) != ''"];
    final args = <Object?>[];
    if (normPart != 'ALL') {
      whereParts.add('part_no = ?');
      args.add(normPart);
    }
    final cleanTerm = L10nFormat.normalizeAsciiDigits(searchTerm).trim();
    if (cleanTerm.isNotEmpty) {
      _appendIndexedTermClause(whereParts, args, cleanTerm);
      final rows = await db.rawQuery(
        'SELECT * FROM voters WHERE ${whereParts.join(' AND ')} '
        'ORDER BY CASE WHEN slnoinpart IS NULL THEN 1 ELSE 0 END, slnoinpart ASC, id ASC LIMIT 2500',
        args,
      );
      final filtered = rawMatch(rows, cleanTerm, page, pageSize);
      final last = filtered.isNotEmpty ? filtered.last : null;
      return CursorMapPage(
        items: filtered,
        nextCursorInt: int.tryParse(last?['slnoinpart']?.toString() ?? ''),
        nextCursorId: last?['id']?.toString(),
      );
    }
    final rows = await db.rawQuery(
      'SELECT * FROM voters WHERE ${whereParts.join(' AND ')} '
      'ORDER BY CASE WHEN slnoinpart IS NULL THEN 1 ELSE 0 END, slnoinpart ASC, id ASC LIMIT ? OFFSET ?',
      [...args, pageSize, page * pageSize],
    );
    final items = rows.map(_fromSqliteRow).toList();
    final last = items.isNotEmpty ? items.last : null;
    return CursorMapPage(
      items: items,
      nextCursorInt: int.tryParse(last?['slnoinpart']?.toString() ?? ''),
      nextCursorId: last?['id']?.toString(),
    );
  }

  List<Map<String, dynamic>> rawMatch(
    List<Map<String, Object?>> rows,
    String term,
    int page,
    int pageSize,
  ) {
    final matched = rows
        .map(_fromSqliteRow)
        .where((r) => VoterService.matchesLocalSearchQuery(r, term))
        .toList();
    final start = page * pageSize;
    if (start >= matched.length) return const [];
    return matched.skip(start).take(pageSize).toList();
  }

  /// Indexed local candidate lookup for family tree resolution inside [partNo].
  Future<List<Map<String, dynamic>>> getFamilyCandidateRows(
    String tenantId, {
    required String partNo,
    String houseNumber = '',
    String lastNameMr = '',
    String lastNameEn = '',
    int limit = 150,
  }) async {
    final db = await _openDb(tenantId);
    if (db == null) return const [];
    final orClauses = <String>[];
    final args = <Object?>[partNo];
    if (lastNameMr.trim().isNotEmpty) {
      orClauses.add('last_lower = ?');
      args.add(lastNameMr.trim().toLowerCase());
    }
    if (lastNameEn.trim().isNotEmpty) {
      orClauses.add('last_l1_lower = ?');
      args.add(lastNameEn.trim().toLowerCase());
    }
    if (houseNumber.trim().isNotEmpty) {
      orClauses.add('house_number = ?');
      args.add(houseNumber.trim());
    }
    if (orClauses.isEmpty) return const [];
    final rows = await db.rawQuery(
      'SELECT * FROM voters WHERE part_no = ? AND (${orClauses.join(' OR ')}) LIMIT ?',
      [...args, limit],
    );
    return rows.map(_fromSqliteRow).toList();
  }

  /// Resolves hierarchical family voting groups completely offline from SQLite.
  Future<CursorMapPage> getFamilyVotingGroupsPage(
    String tenantId, {
    String partNo = 'all',
    String searchQuery = '',
    int? cursorOffset,
    int pageSize = 30,
  }) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) return const CursorMapPage(items: []);

    final normPart = (partNo.isEmpty || partNo == 'all')
        ? 'ALL'
        : L10nFormat.normalizeAsciiDigits(partNo).trim();
    final safeSearch = VoterService.sanitizeFilterTermForDb(searchQuery);
    final offset = (cursorOffset != null && cursorOffset >= 0) ? cursorOffset : 0;

    if (safeSearch.isNotEmpty) {
      final matched = await searchVoters(
        tenantId,
        searchTerm: safeSearch,
        pageSize: 60,
        page: 0,
      );
      if (matched.isEmpty) return const CursorMapPage(items: []);

      final seenPairs = <String>{};
      final orClauses = <String>[];
      final args = <Object?>[];
      for (final m in matched) {
        final part = (m['part_no'] ?? '').toString().trim();
        if (normPart != 'ALL' && part != normPart) continue;
        final lnEn = (m['applicant_last_name_l1'] ?? '').toString().trim().toLowerCase();
        final lnMr = (m['applicant_last_name'] ?? '').toString().trim().toLowerCase();
        if (part.isEmpty) continue;
        if (lnEn.isNotEmpty && seenPairs.add('$part:en:$lnEn')) {
          orClauses.add('(part_no = ? AND last_l1_lower = ?)');
          args.addAll([part, lnEn]);
        } else if (lnMr.isNotEmpty && seenPairs.add('$part:mr:$lnMr')) {
          orClauses.add('(part_no = ? AND last_lower = ?)');
          args.addAll([part, lnMr]);
        }
        if (orClauses.length >= 25) break;
      }
      if (orClauses.isEmpty) return const CursorMapPage(items: []);
      final rows = await db.rawQuery(
        'SELECT * FROM voters WHERE ${orClauses.join(' OR ')} LIMIT 800',
        args,
      );
      final cohort = rows.map(_fromSqliteRow).toList();
      final trees = VoterService.buildFamilyTreesFromVoters(cohort)
          .where((g) => VoterService.familyGroupMatchesStrictSearch(g, safeSearch))
          .toList();
      if (offset >= trees.length) return const CursorMapPage(items: []);
      final slice = trees.skip(offset).take(pageSize).toList();
      final nextOff = (offset + slice.length < trees.length) ? offset + slice.length : null;
      return CursorMapPage(
        items: slice,
        nextCursorInt: nextOff,
        nextCursorId: nextOff?.toString(),
      );
    }

    if (normPart != 'ALL') {
      final rows = await db.rawQuery(
        'SELECT * FROM voters WHERE part_no = ? '
        'ORDER BY CASE WHEN slnoinpart IS NULL THEN 1 ELSE 0 END, slnoinpart ASC, id ASC',
        [normPart],
      );
      final trees = VoterService.buildFamilyTreesFromVoters(
        rows.map(_fromSqliteRow).toList(),
      );
      if (offset >= trees.length) return const CursorMapPage(items: []);
      final slice = trees.skip(offset).take(pageSize).toList();
      final nextOff = (offset + slice.length < trees.length) ? offset + slice.length : null;
      return CursorMapPage(
        items: slice,
        nextCursorInt: nextOff,
        nextCursorId: nextOff?.toString(),
      );
    }

    // Browse ALL booths sequentially by distinct part_no batches so memory stays tiny.
    final parts = await getDistinctPartNumbers(tenantId);
    if (parts.isEmpty) return const CursorMapPage(items: []);

    final collected = <Map<String, dynamic>>[];
    var seenFamilies = 0;
    const partsPerBatch = 3;
    for (var i = 0; i < parts.length; i += partsPerBatch) {
      final batchParts = parts.skip(i).take(partsPerBatch).toList();
      final ph = List.filled(batchParts.length, '?').join(',');
      final rows = await db.rawQuery(
        'SELECT * FROM voters WHERE part_no IN ($ph) '
        'ORDER BY part_no ASC, CASE WHEN slnoinpart IS NULL THEN 1 ELSE 0 END, slnoinpart ASC, id ASC',
        batchParts,
      );
      final batchTrees = VoterService.buildFamilyTreesFromVoters(
        rows.map(_fromSqliteRow).toList(),
      );
      for (final g in batchTrees) {
        if (seenFamilies >= offset) {
          collected.add(g);
          if (collected.length > pageSize) break;
        }
        seenFamilies++;
      }
      if (collected.length > pageSize) break;
    }

    final hasMore = collected.length > pageSize;
    final items = hasMore ? collected.take(pageSize).toList() : collected;
    final nextOff = hasMore ? offset + items.length : null;
    return CursorMapPage(
      items: items,
      nextCursorInt: nextOff,
      nextCursorId: nextOff?.toString(),
    );
  }

  /// Resolves duplicate voter clusters locally from SQLite (zero Postgres call).
  Future<Map<String, dynamic>> getDuplicateGroupsPage(
    String tenantId, {
    int offset = 0,
    int limit = 25,
  }) async {
    final db = await _openDb(tenantId, createIfMissing: false);
    if (db == null) {
      return {'status': 'OK', 'summary_version': 1, 'groups': const []};
    }

    final clusterRows = await db.rawQuery(
      '''
      SELECT
        COALESCE(NULLIF(TRIM(full_l1_lower), ''), TRIM(full_lower)) AS norm_name,
        COALESCE(TRIM(gender), '') AS norm_gender,
        COUNT(*) AS cnt,
        MIN(age) AS age_min,
        MAX(age) AS age_max
      FROM voters
      WHERE COALESCE(NULLIF(TRIM(full_l1_lower), ''), TRIM(full_lower)) IS NOT NULL
        AND COALESCE(NULLIF(TRIM(full_l1_lower), ''), TRIM(full_lower)) != ''
      GROUP BY COALESCE(NULLIF(TRIM(full_l1_lower), ''), TRIM(full_lower)), COALESCE(TRIM(gender), '')
      HAVING COUNT(*) > 1
      ORDER BY cnt DESC, norm_name ASC
      LIMIT ? OFFSET ?
      ''',
      [limit + 1, offset],
    );

    if (clusterRows.isEmpty) {
      return {'status': 'OK', 'summary_version': 1, 'groups': const []};
    }

    final hasMore = clusterRows.length > limit;
    final activeClusters = hasMore ? clusterRows.take(limit).toList() : clusterRows;

    final groups = <Map<String, dynamic>>[];
    for (var i = 0; i < activeClusters.length; i++) {
      final c = activeClusters[i];
      final normName = (c['norm_name'] ?? '').toString();
      final normGender = (c['norm_gender'] ?? '').toString();
      final memberRowsRaw = await db.rawQuery(
        '''
        SELECT * FROM voters
        WHERE COALESCE(NULLIF(TRIM(full_l1_lower), ''), TRIM(full_lower)) = ?
          AND COALESCE(TRIM(gender), '') = ?
        ORDER BY part_no ASC, slnoinpart ASC
        LIMIT 25
        ''',
        [normName, normGender],
      );
      if (memberRowsRaw.length < 2) continue;
      final members = memberRowsRaw.map(_fromSqliteRow).toList();
      final first = members.first;
      groups.add({
        'id': offset + i + 1,
        'duplicate_key': '$normName|$normGender',
        'display_name_mr': first['applicant_full_name'] ?? '',
        'display_name_en': first['applicant_full_name_l1'] ?? first['applicant_full_name'] ?? '',
        'display_relation_mr': first['relation_full_name'] ?? '',
        'display_relation_en': first['relation_full_name_l1'] ?? first['relation_full_name'] ?? '',
        'gender': normGender,
        'age_min': c['age_min'],
        'age_max': c['age_max'],
        'confidence': 100,
        'voter_count': (c['cnt'] as num?)?.toInt() ?? members.length,
        'members': members,
      });
    }

    final nextOff = hasMore ? offset + activeClusters.length : null;
    return {
      'status': 'OK',
      'summary_version': 1,
      'next_cursor_count': nextOff,
      'next_cursor_id': nextOff,
      'groups': groups,
    };
  }

  // ---------------------------------------------------------------------------
  // Mapping Helpers
  // ---------------------------------------------------------------------------

  static String _safeOrderColumn(String orderBy) {
    const allowed = {
      'slnoinpart',
      'age',
      'applicant_full_name',
      'applicant_full_name_l1',
      'part_no',
      'updated_at',
    };
    return allowed.contains(orderBy) ? orderBy : 'slnoinpart';
  }

  static int? _toInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString().trim());
  }

  static bool _toBool(dynamic v) {
    if (v == null) return false;
    if (v is bool) return v;
    if (v is num) return v != 0;
    final s = v.toString().trim().toLowerCase();
    return s == 'true' || s == '1';
  }

  static String? _toOptStr(dynamic v) {
    if (v == null) return null;
    final s = v.toString();
    return s;
  }

  Map<String, Object?> _toSqliteRow(Map<String, dynamic> raw, String fallbackTenantId) {
    final full = _toOptStr(raw['applicant_full_name']);
    final fullL1 = _toOptStr(raw['applicant_full_name_l1']);
    final mrParts = VoterService.splitNameParts(full);
    final enParts = VoterService.splitNameParts(fullL1);
    final firstRaw = _toOptStr(raw['applicant_first_name']);
    final firstL1Raw = _toOptStr(raw['applicant_first_name_l1']);
    final first = (firstRaw != null && firstRaw.trim().isNotEmpty)
        ? firstRaw
        : mrParts.first;
    final firstL1 = (firstL1Raw != null && firstL1Raw.trim().isNotEmpty)
        ? firstL1Raw
        : enParts.first;
    final lastRaw = _toOptStr(raw['applicant_last_name']);
    final lastL1Raw = _toOptStr(raw['applicant_last_name_l1']);
    final last = (lastRaw != null && lastRaw.trim().isNotEmpty)
        ? lastRaw
        : mrParts.last;
    final lastL1 = (lastL1Raw != null && lastL1Raw.trim().isNotEmpty)
        ? lastL1Raw
        : enParts.last;
    final epic = _toOptStr(raw['epic_number']);
    final mobile = _toOptStr(raw['mobile_number'] ?? raw['mobile_no']);
    final hasVoted = _toBool(raw['has_voted']) ||
        (raw['favor_status']?.toString() ?? '') == 'voted';

    final nagar = VoterService.extractNagarBucketFromRow(raw);
    final society = VoterService.extractSocietyBucketFromRow(raw);

    return {
      'id': (raw['id'] ?? '').toString(),
      'tenant_id': (raw['tenant_id'] ?? fallbackTenantId).toString(),
      'slnoinpart': _toInt(raw['slnoinpart']),
      'epic_number': epic,
      'applicant_full_name': full,
      'applicant_full_name_l1': fullL1,
      'applicant_first_name': first,
      'applicant_first_name_l1': firstL1,
      'applicant_last_name': last,
      'applicant_last_name_l1': lastL1,
      'relation_full_name': _toOptStr(raw['relation_full_name']),
      'relation_full_name_l1': _toOptStr(raw['relation_full_name_l1']),
      'relation_type': _toOptStr(raw['relation_type']),
      'house_number': _toOptStr(raw['house_number']),
      'age': _toInt(raw['age']),
      'gender': _toOptStr(raw['gender']),
      'v_address': _toOptStr(raw['v_address']),
      'v_address_l1': _toOptStr(raw['v_address_l1']),
      'booth_address': _toOptStr(raw['booth_address']),
      'booth_address_l1': _toOptStr(raw['booth_address_l1']),
      'ac_no': _toOptStr(raw['ac_no']),
      'part_no': _toOptStr(raw['part_no']),
      'mobile_number': mobile,
      'party_worker': _toOptStr(raw['party_worker']),
      'visited_by': _toOptStr(raw['visited_by']),
      'caste': _toOptStr(raw['caste']),
      'nagar': _toOptStr(raw['nagar']),
      'society': _toOptStr(raw['society']),
      'education': _toOptStr(raw['education']),
      'profession': _toOptStr(raw['profession']),
      'survey_status': _toOptStr(raw['survey_status']),
      'favor_status': _toOptStr(raw['favor_status']),
      'party': _toOptStr(raw['party']),
      'has_voted': hasVoted ? 1 : 0,
      'is_dead': _toBool(raw['is_dead']) ? 1 : 0,
      'is_special': _toBool(raw['is_special']) ? 1 : 0,
      'birthday': _toOptStr(raw['birthday']),
      'updated_at': _toOptStr(raw['updated_at']),
      'epic_lower': (epic ?? '').trim().toLowerCase(),
      'mobile_clean': L10nFormat.normalizeAsciiDigits(mobile ?? '').replaceAll(RegExp(r'\D'), ''),
      'first_lower': (first ?? '').trim().toLowerCase(),
      'first_l1_lower': (firstL1 ?? '').trim().toLowerCase(),
      'last_lower': (last ?? '').trim().toLowerCase(),
      'last_l1_lower': (lastL1 ?? '').trim().toLowerCase(),
      'full_lower': (full ?? '').trim().toLowerCase(),
      'full_l1_lower': (fullL1 ?? '').trim().toLowerCase(),
      'nagar_key': nagar?.key ?? '',
      'nagar_label_mr': nagar?.labelMr ?? '',
      'nagar_label_en': nagar?.labelEn ?? '',
      'society_key': society?.key ?? '',
      'society_label_mr': society?.labelMr ?? '',
      'society_label_en': society?.labelEn ?? '',
    };
  }

  Map<String, dynamic> _fromSqliteRow(Map<String, Object?> r) {
    return {
      'id': r['id'],
      'tenant_id': r['tenant_id'],
      'slnoinpart': r['slnoinpart'],
      'epic_number': r['epic_number'],
      'applicant_full_name': r['applicant_full_name'],
      'applicant_full_name_l1': r['applicant_full_name_l1'],
      'applicant_first_name': r['applicant_first_name'],
      'applicant_first_name_l1': r['applicant_first_name_l1'],
      'applicant_last_name': r['applicant_last_name'],
      'applicant_last_name_l1': r['applicant_last_name_l1'],
      'relation_full_name': r['relation_full_name'],
      'relation_full_name_l1': r['relation_full_name_l1'],
      'relation_type': r['relation_type'],
      'house_number': r['house_number'],
      'age': r['age'],
      'gender': r['gender'],
      'v_address': r['v_address'],
      'v_address_l1': r['v_address_l1'],
      'booth_address': r['booth_address'],
      'booth_address_l1': r['booth_address_l1'],
      'ac_no': r['ac_no'],
      'part_no': r['part_no'],
      'mobile_number': r['mobile_number'],
      'party_worker': r['party_worker'],
      'visited_by': r['visited_by'],
      'caste': r['caste'],
      'nagar': r['nagar'],
      'society': r['society'],
      'education': r['education'],
      'profession': r['profession'],
      'survey_status': r['survey_status'],
      'favor_status': r['favor_status'],
      'party': r['party'],
      'has_voted': ((r['has_voted'] as num?)?.toInt() ?? 0) == 1,
      'is_dead': ((r['is_dead'] as num?)?.toInt() ?? 0) == 1,
      'is_special': ((r['is_special'] as num?)?.toInt() ?? 0) == 1,
      'birthday': r['birthday'],
      'updated_at': r['updated_at'],
    };
  }
}
