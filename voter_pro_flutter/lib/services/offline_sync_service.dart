import 'dart:async';
import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/constants.dart';
import 'package:voter_pro_flutter/services/cache_service.dart';
import 'package:voter_pro_flutter/services/local_voter_db.dart';
import 'package:voter_pro_flutter/services/sqlite_init_stub.dart'
    if (dart.library.io) 'package:voter_pro_flutter/services/sqlite_init_io.dart'
    if (dart.library.js_interop) 'package:voter_pro_flutter/services/sqlite_init_web.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';

typedef DownloadProgressCallback = void Function(
  int downloaded,
  int total,
);

/// Coordinates full snapshot downloads (Supabase Storage `.db.gz`/`.db`
/// preferred, Postgres keyset RPC fallback), outgoing offline mutation queue
/// flush, and incoming incremental delta synchronization.
class OfflineSyncService {
  OfflineSyncService._();

  static final OfflineSyncService instance = OfflineSyncService._();

  static const String storageBucket = 'tenant-voter-dbs';

  final SupabaseClient _supabase = Supabase.instance.client;
  final LocalVoterDb _localDb = LocalVoterDb.instance;

  static bool isNetworkUnavailable(Object error) {
    if (isOfflineNetworkError(error)) return true;
    if (error is TimeoutException) return true;
    final msg = error.toString().toLowerCase();
    return msg.contains('socketexception') ||
        msg.contains('failed host lookup') ||
        msg.contains('network is unreachable') ||
        msg.contains('connection timed out') ||
        msg.contains('connection refused') ||
        msg.contains('connection reset') ||
        msg.contains('clientexception');
  }

  Future<bool> get isPlatformSupported => _localDb.isPlatformSupported;

  Future<OfflineDbStatus> getStatus(String tenantId) => _localDb.getStatus(tenantId);

  /// Downloads the complete voter roll for [tenantId] into local SQLite using
  /// fast keyset pagination (`id > last_id`) with zero OFFSET scans.
  Future<OfflineDbStatus> downloadFullDatabase(
    String tenantId, {
    DownloadProgressCallback? onProgress,
    bool Function()? isCancelled,
  }) async {
    if (!await isPlatformSupported) {
      throw UnsupportedError('Offline SQLite download is supported on mobile and desktop apps.');
    }

    // Flush any queued edits first so we don't overwrite unsynced local changes.
    await flushPendingMutations(tenantId);

    // Preferred mode: download single pre-built `.db.gz` / `.db` from Supabase
    // Storage (keeps Postgres DB minimal while loading 70k+ rows in seconds).
    final storageStatus = await _tryDownloadStorageSnapshot(
      tenantId,
      onProgress: onProgress,
      isCancelled: isCancelled,
    );
    if (storageStatus != null) {
      await CacheService.instance.invalidateTenantVoterData(tenantId);
      return _localDb.getStatus(tenantId);
    }

    var totalVoters = 0;
    var summaryVersion = 1;
    var serverNow = DateTime.now().toUtc();
    var useRpc = true;

    try {
      final metaRes = await _supabase
          .rpc('get_tenant_offline_snapshot_meta', params: {'p_tenant_id': tenantId})
          .timeout(const Duration(seconds: 12));
      final meta = Map<String, dynamic>.from(metaRes as Map);
      totalVoters = (meta['total_voters'] as num?)?.toInt() ?? 0;
      summaryVersion = (meta['summary_version'] as num?)?.toInt() ?? 1;
      serverNow = DateTime.tryParse((meta['server_now'] ?? '').toString()) ?? serverNow;
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST202' || e.message.contains('get_tenant_offline_snapshot_meta')) {
        useRpc = false;
        totalVoters = await _supabase
            .from(kVotersTable)
            .count(CountOption.exact)
            .eq('tenant_id', tenantId)
            .timeout(const Duration(seconds: 15));
      } else {
        rethrow;
      }
    }

    await _localDb.beginFullSnapshot(
      tenantId,
      totalVoters: totalVoters,
      summaryVersion: summaryVersion,
    );
    onProgress?.call(0, totalVoters);

    String? afterId;
    var downloaded = 0;
    const rpcChunkLimit = 2000;
    const restChunkLimit = 1000;

    while (true) {
      if (isCancelled != null && isCancelled()) {
        await _localDb.deleteTenantDb(tenantId);
        throw StateError('Download cancelled');
      }

      List<Map<String, dynamic>> items;
      var hasMore = false;

      if (useRpc) {
        try {
          final chunkRes = await _supabase
              .rpc('pull_tenant_voters_snapshot_chunk', params: {
                'p_tenant_id': tenantId,
                'p_after_id': afterId,
                'p_limit': rpcChunkLimit,
              })
              .timeout(const Duration(seconds: 20));
          final map = Map<String, dynamic>.from(chunkRes as Map);
          items = ((map['items'] as List?) ?? const [])
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          afterId = map['next_after_id']?.toString();
          hasMore = map['has_more'] == true && afterId != null;
          serverNow =
              DateTime.tryParse((map['server_now'] ?? '').toString()) ?? serverNow;
        } on PostgrestException catch (e) {
          if (e.code == 'PGRST202' ||
              e.code == '0A000' ||
              e.message.contains('pull_tenant_voters_snapshot_chunk')) {
            useRpc = false;
            continue;
          }
          rethrow;
        }
      } else {
        var query = _supabase
            .from(kVotersTable)
            .select('${VoterService.listColumns},updated_at')
            .eq('tenant_id', tenantId);
        if (afterId != null) {
          query = query.gt('id', afterId);
        }
        final rows = List<Map<String, dynamic>>.from(
          await query
              .order('id', ascending: true)
              .limit(restChunkLimit)
              .timeout(const Duration(seconds: 20)),
        );
        items = rows;
        afterId = rows.isNotEmpty ? rows.last['id']?.toString() : null;
        hasMore = rows.length >= restChunkLimit && afterId != null;
      }

      if (items.isNotEmpty) {
        downloaded += items.length;
        await _localDb.insertVoterChunk(
          tenantId,
          items,
          cumulativeDownloaded: downloaded,
        );
        onProgress?.call(downloaded, totalVoters > downloaded ? totalVoters : downloaded);
      }

      if (!hasMore || items.isEmpty) break;
    }

    await _localDb.finishFullSnapshot(
      tenantId,
      totalVoters: downloaded,
      summaryVersion: summaryVersion,
      serverNow: serverNow,
    );
    await CacheService.instance.invalidateTenantVoterData(tenantId);
    return _localDb.getStatus(tenantId);
  }

  /// Flushes pending offline mutations first, then pulls only rows modified
  /// on Supabase since the previous sync (`updated_at > lastDeltaSyncAt`).
  Future<({OfflineDbStatus status, int pushed, int pulled})> syncDelta(
    String tenantId,
  ) async {
    if (!await isPlatformSupported) {
      return (status: OfflineDbStatus(tenantId: tenantId), pushed: 0, pulled: 0);
    }
    final statusBefore = await _localDb.getStatus(tenantId);
    if (!statusBefore.isReady) {
      return (status: statusBefore, pushed: 0, pulled: 0);
    }

    final pushed = await flushPendingMutations(tenantId);
    final syncMode = await _localDb.getSyncMode(tenantId);
    final since =
        (statusBefore.lastDeltaSyncAt ?? statusBefore.lastFullSyncAt ?? DateTime.now().toUtc())
            .subtract(const Duration(seconds: 5));

    if (syncMode == 'storage_db') {
      final pulledEdits = await _pullDeltaEditsFromServer(tenantId, since: since);
      if (pushed > 0 || pulledEdits > 0) {
        await CacheService.instance.invalidateTenantVoterData(tenantId);
      }
      final statusAfter = await _localDb.getStatus(tenantId);
      return (status: statusAfter, pushed: pushed, pulled: pulledEdits);
    }

    var pulled = 0;
    var serverNow = DateTime.now().toUtc();
    DateTime currentSince = since;
    String? afterId;

    while (true) {
      try {
        final res = await _supabase
            .rpc('pull_tenant_voters_delta', params: {
              'p_tenant_id': tenantId,
              'p_since': currentSince.toUtc().toIso8601String(),
              'p_after_id': afterId,
              'p_limit': 1000,
            })
            .timeout(const Duration(seconds: 15));
        final map = Map<String, dynamic>.from(res as Map);
        final items = ((map['items'] as List?) ?? const [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        serverNow =
            DateTime.tryParse((map['server_now'] ?? '').toString()) ?? serverNow;

        if (items.isNotEmpty) {
          pulled += items.length;
          await _localDb.applyDeltaRows(tenantId, items);
        }

        final hasMore = map['has_more'] == true;
        final nextTs = DateTime.tryParse((map['next_since'] ?? '').toString());
        final nextId = map['next_after_id']?.toString();
        if (!hasMore || items.isEmpty || nextTs == null || nextId == null) {
          break;
        }
        currentSince = nextTs;
        afterId = nextId;
      } on PostgrestException catch (e) {
        if (e.code == 'PGRST202' ||
            e.code == '0A000' ||
            e.message.contains('pull_tenant_voters_delta')) {
          final rows = List<Map<String, dynamic>>.from(
            await _supabase
                .from(kVotersTable)
                .select('${VoterService.listColumns},updated_at')
                .eq('tenant_id', tenantId)
                .gt('updated_at', currentSince.toUtc().toIso8601String())
                .order('updated_at', ascending: true)
                .limit(1000)
                .timeout(const Duration(seconds: 15)),
          );
          if (rows.isNotEmpty) {
            pulled += rows.length;
            await _localDb.applyDeltaRows(tenantId, rows);
          }
          break;
        }
        rethrow;
      }
    }

    await _localDb.applyDeltaRows(tenantId, const [], serverNow: serverNow);
    if (pushed > 0 || pulled > 0) {
      await CacheService.instance.invalidateTenantVoterData(tenantId);
    }
    final statusAfter = await _localDb.getStatus(tenantId);
    return (status: statusAfter, pushed: pushed, pulled: pulled);
  }

  Future<OfflineDbStatus?> _tryDownloadStorageSnapshot(
    String tenantId, {
    DownloadProgressCallback? onProgress,
    bool Function()? isCancelled,
  }) async {
    final candidates = <({String path, bool isGzipped})>[
      (path: '$tenantId/voters.db.gz', isGzipped: true),
      (path: '$tenantId/voters.db', isGzipped: false),
      (path: '$tenantId/voters_$tenantId.db.gz', isGzipped: true),
      (path: '$tenantId/voters_$tenantId.db', isGzipped: false),
    ];

    // Also search the tenant folder (and bucket root) in Supabase Storage so
    // any uploaded `.db` or `.db.gz` file for this tenant is found automatically.
    final seenPaths = {for (final c in candidates) c.path};
    try {
      final folderFiles = await _supabase.storage
          .from(storageBucket)
          .list(path: tenantId)
          .timeout(const Duration(seconds: 10));
      for (final f in folderFiles) {
        final name = f.name.toLowerCase();
        if (!name.endsWith('.db.gz') && !name.endsWith('.db')) continue;
        final fullPath = '$tenantId/${f.name}';
        if (seenPaths.add(fullPath)) {
          candidates.add((path: fullPath, isGzipped: name.endsWith('.db.gz')));
        }
      }
    } catch (_) {}

    try {
      final rootFiles = await _supabase.storage
          .from(storageBucket)
          .list()
          .timeout(const Duration(seconds: 10));
      for (final f in rootFiles) {
        final name = f.name.toLowerCase();
        if (!name.endsWith('.db.gz') && !name.endsWith('.db')) continue;
        if (name.contains(tenantId.toLowerCase())) {
          if (seenPaths.add(f.name)) {
            candidates.add((path: f.name, isGzipped: name.endsWith('.db.gz')));
          }
        }
      }
    } catch (_) {}

    for (final c in candidates) {
      if (isCancelled != null && isCancelled()) {
        throw StateError('Download cancelled');
      }
      final objectPath = c.path;
      try {
        onProgress?.call(0, 1);
        final bytes = await _supabase.storage
            .from(storageBucket)
            .download(objectPath)
            .timeout(const Duration(seconds: 120));
        if (bytes.isEmpty) continue;
        if (isCancelled != null && isCancelled()) {
          throw StateError('Download cancelled');
        }
        final installed = await _localDb.installDownloadedSnapshotDb(
          tenantId,
          bytes,
          isGzipped: c.isGzipped,
        );
        onProgress?.call(installed.downloadedVoters, installed.totalVoters);

        final pullSince = (installed.lastFullSyncAt ?? DateTime.utc(1970))
            .subtract(const Duration(seconds: 5));
        try {
          await _pullDeltaEditsFromServer(tenantId, since: pullSince);
        } on PostgrestException catch (e) {
          if (e.code != 'PGRST202' && !e.message.contains('pull_tenant_voter_edits_delta')) {
            rethrow;
          }
        }
        return await _localDb.getStatus(tenantId);
      } on StorageException catch (e) {
        final status = e.statusCode?.toString() ?? '';
        final msg = e.message.toLowerCase();
        final isMissing =
            status == '404' ||
            status == '400' && msg.contains('not found') ||
            msg.contains('not found') ||
            msg.contains('no such key');
        if (isMissing) continue;
        rethrow;
      }
    }
    return null;
  }

  Future<int> _pullDeltaEditsFromServer(
    String tenantId, {
    required DateTime since,
  }) async {
    var pulled = 0;
    var serverNow = DateTime.now().toUtc();
    DateTime currentSince = since;
    String? afterId;

    while (true) {
      final res = await _supabase
          .rpc('pull_tenant_voter_edits_delta', params: {
            'p_tenant_id': tenantId,
            'p_since': currentSince.toUtc().toIso8601String(),
            'p_after_id': afterId,
            'p_limit': 1000,
          })
          .timeout(const Duration(seconds: 15));
      final map = Map<String, dynamic>.from(res as Map);
      final items = ((map['items'] as List?) ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      serverNow =
          DateTime.tryParse((map['server_now'] ?? '').toString()) ?? serverNow;

      if (items.isNotEmpty) {
        pulled += items.length;
        await _localDb.applyDeltaEdits(tenantId, items);
      }

      final hasMore = map['has_more'] == true;
      final nextTs = DateTime.tryParse((map['next_since'] ?? '').toString());
      final nextId = map['next_after_id']?.toString();
      if (!hasMore || items.isEmpty || nextTs == null || nextId == null) {
        break;
      }
      currentSince = nextTs;
      afterId = nextId;
    }

    await _localDb.applyDeltaEdits(tenantId, const [], serverNow: serverNow);
    return pulled;
  }

  /// Replays queued mutations from `pending_mutations` to Supabase in FIFO order.
  Future<int> flushPendingMutations(String tenantId) async {
    if (!await isPlatformSupported) return 0;
    final pending = await _localDb.getPendingMutations(tenantId);
    if (pending.isEmpty) return 0;

    final storageMode = (await _localDb.getSyncMode(tenantId)) == 'storage_db';
    var flushed = 0;
    for (final m in pending) {
      final mutId = (m['id'] as num).toInt();
      final voterId = (m['voter_id'] ?? '').toString();
      final opType = (m['op_type'] ?? '').toString();
      final payload =
          Map<String, dynamic>.from(jsonDecode((m['payload_json'] ?? '{}').toString()) as Map);

      try {
        if (storageMode) {
          switch (opType) {
            case 'update_voter':
            case 'insert_voter':
              await _supabase.rpc('upsert_tenant_voter_edit', params: {
                'p_tenant_id': tenantId,
                'p_voter_id': voterId,
                'p_op_type': 'upsert',
                'p_patch': payload,
              });
              break;
            case 'mark_poll':
              final patch = <String, dynamic>{};
              if (payload['has_voted'] != null) {
                patch['has_voted'] = payload['has_voted'];
                if (payload['has_voted'] == true) {
                  patch['favor_status'] = payload['favor_status'] ?? 'voted';
                }
              }
              if (payload['favor_status'] != null) patch['favor_status'] = payload['favor_status'];
              if (payload['survey_status'] != null) patch['survey_status'] = payload['survey_status'];
              if (payload['mobile_number'] != null) patch['mobile_number'] = payload['mobile_number'];
              if (payload['is_special'] != null) patch['is_special'] = payload['is_special'];
              await _supabase.rpc('upsert_tenant_voter_edit', params: {
                'p_tenant_id': tenantId,
                'p_voter_id': voterId,
                'p_op_type': 'upsert',
                'p_patch': patch,
              });
              break;
            case 'bulk_vote':
              final ids = ((payload['voter_ids'] as List?) ?? const [])
                  .map((e) => e.toString())
                  .where((e) => e.isNotEmpty)
                  .toList();
              final voted = payload['has_voted'] == true;
              if (ids.isNotEmpty) {
                await _supabase.rpc('bulk_upsert_tenant_voter_edits', params: {
                  'p_tenant_id': tenantId,
                  'p_voter_ids': ids,
                  'p_patch': {
                    'has_voted': voted,
                    'favor_status': voted ? 'voted' : '',
                  },
                });
              }
              break;
            case 'bulk_allocate':
              final ids = ((payload['voter_ids'] as List?) ?? const [])
                  .map((e) => e.toString())
                  .where((e) => e.isNotEmpty)
                  .toList();
              final field = (payload['field'] ?? '').toString();
              final val = (payload['value'] ?? '').toString();
              if (ids.isNotEmpty && field.isNotEmpty) {
                await _supabase.rpc('bulk_upsert_tenant_voter_edits', params: {
                  'p_tenant_id': tenantId,
                  'p_voter_ids': ids,
                  'p_patch': {field: val},
                });
              }
              break;
            case 'delete_voter':
              await _supabase.rpc('upsert_tenant_voter_edit', params: {
                'p_tenant_id': tenantId,
                'p_voter_id': voterId,
                'p_op_type': 'delete',
                'p_patch': const {},
              });
              break;
          }
        } else {
          switch (opType) {
            case 'update_voter':
              await _execUpdateVoter(tenantId, voterId, payload);
              break;
            case 'mark_poll':
              await _execMarkPoll(tenantId, voterId, payload);
              break;
            case 'bulk_vote':
              final ids = ((payload['voter_ids'] as List?) ?? const [])
                  .map((e) => e.toString())
                  .where((e) => e.isNotEmpty)
                  .toList();
              if (ids.isNotEmpty) {
                await _supabase.rpc('bulk_mark_voters_voted', params: {
                  'p_tenant_id': tenantId,
                  'p_voter_ids': ids,
                  'p_has_voted': payload['has_voted'] == true,
                });
              }
              break;
            case 'bulk_allocate':
              await _supabase.rpc('bulk_allocate_voter_field', params: {
                'p_tenant_id': tenantId,
                'p_field': payload['field'],
                'p_value': payload['value'],
                'p_voter_ids': payload['voter_ids'],
                'p_last_names': payload['last_names'],
                'p_first_names': payload['first_names'],
              });
              break;
            case 'insert_voter':
              try {
                await _supabase.rpc('insert_tenant_voter', params: {
                  'p_tenant_id': tenantId,
                  'p_payload': payload,
                });
              } on PostgrestException catch (e) {
                if (e.code == 'PGRST202' || e.message.contains('insert_tenant_voter')) {
                  await _supabase.from(kVotersTable).insert({...payload, 'tenant_id': tenantId});
                } else {
                  rethrow;
                }
              }
              break;
            case 'delete_voter':
              try {
                await _supabase.rpc('delete_tenant_voter', params: {
                  'p_tenant_id': tenantId,
                  'p_voter_id': voterId,
                });
              } on PostgrestException catch (e) {
                if (e.code == 'PGRST202' || e.message.contains('delete_tenant_voter')) {
                  await _supabase.from(kVotersTable).delete().eq('tenant_id', tenantId).eq('id', voterId);
                } else {
                  rethrow;
                }
              }
              break;
          }
        }
        await _localDb.removeMutation(tenantId, mutId);
        flushed++;
      } catch (e) {
        if (isNetworkUnavailable(e)) {
          // Still offline; stop replaying so FIFO order is preserved cleanly.
          break;
        }
        await _localDb.markMutationFailed(tenantId, mutId, e.toString());
        if (e is PostgrestException && e.code == '42501') {
          rethrow;
        }
      }
    }
    return flushed;
  }

  Future<void> _execUpdateVoter(
    String tenantId,
    String voterId,
    Map<String, dynamic> data,
  ) async {
    try {
      await _supabase.rpc('update_tenant_voter', params: {
        'p_tenant_id': tenantId,
        'p_voter_id': voterId,
        'p_payload': data,
      });
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST202' || e.message.contains('update_tenant_voter')) {
        await _supabase.from(kVotersTable).update(data).eq('tenant_id', tenantId).eq('id', voterId);
      } else {
        rethrow;
      }
    }
  }

  Future<void> _execMarkPoll(
    String tenantId,
    String voterId,
    Map<String, dynamic> p,
  ) async {
    try {
      await _supabase.rpc('mark_voter_poll_status', params: {
        'p_tenant_id': tenantId,
        'p_voter_id': voterId,
        'p_has_voted': p['has_voted'],
        'p_favor_status': p['favor_status'],
        'p_survey_status': p['survey_status'],
        'p_mobile_number': p['mobile_number'],
        'p_is_special': p['is_special'],
      });
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST202' || e.message.contains('mark_voter_poll_status')) {
        final patch = <String, dynamic>{};
        if (p['has_voted'] != null) patch['has_voted'] = p['has_voted'];
        if (p['favor_status'] != null) patch['favor_status'] = p['favor_status'];
        if (p['survey_status'] != null) patch['survey_status'] = p['survey_status'];
        if (p['mobile_number'] != null) patch['mobile_number'] = p['mobile_number'];
        if (p['is_special'] != null) patch['is_special'] = p['is_special'];
        if (patch.isNotEmpty) {
          await _supabase.from(kVotersTable).update(patch).eq('tenant_id', tenantId).eq('id', voterId);
        }
      } else {
        rethrow;
      }
    }
  }

  Future<void> releaseHandlesOnLogout() async {
    await _localDb.closeAllOpenHandles();
  }

  Future<void> deleteOfflineData(String tenantId) async {
    await _localDb.deleteTenantDb(tenantId);
  }

  Future<void> clearAllLocalData() async {
    await _localDb.clearAllLocalDbs();
  }
}

