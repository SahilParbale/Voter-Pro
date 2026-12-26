import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/constants.dart';
import 'package:voter_pro_flutter/providers/voter_provider.dart';
import 'package:voter_pro_flutter/services/cache_service.dart';
import 'package:voter_pro_flutter/services/local_voter_db.dart';
import 'package:voter_pro_flutter/services/offline_sync_service.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';

class OfflineSyncState {
  final String tenantId;
  final bool isSupported;
  final bool hasCheckedLocal;
  final bool isReady;
  final bool isDownloading;
  final bool isSyncing;
  final int downloadedCount;
  final int totalCount;
  final int pendingMutations;
  final int dbSizeBytes;
  final DateTime? lastSyncAt;
  final bool bannerDismissed;
  final String? error;

  const OfflineSyncState({
    required this.tenantId,
    this.isSupported = true,
    this.hasCheckedLocal = false,
    this.isReady = false,
    this.isDownloading = false,
    this.isSyncing = false,
    this.downloadedCount = 0,
    this.totalCount = 0,
    this.pendingMutations = 0,
    this.dbSizeBytes = 0,
    this.lastSyncAt,
    this.bannerDismissed = false,
    this.error,
  });

  double get progress {
    if (totalCount <= 0) return 0.0;
    return (downloadedCount / totalCount).clamp(0.0, 1.0);
  }

  OfflineSyncState copyWith({
    String? tenantId,
    bool? isSupported,
    bool? hasCheckedLocal,
    bool? isReady,
    bool? isDownloading,
    bool? isSyncing,
    int? downloadedCount,
    int? totalCount,
    int? pendingMutations,
    int? dbSizeBytes,
    DateTime? lastSyncAt,
    bool? bannerDismissed,
    String? error,
    bool clearError = false,
  }) {
    return OfflineSyncState(
      tenantId: tenantId ?? this.tenantId,
      isSupported: isSupported ?? this.isSupported,
      hasCheckedLocal: hasCheckedLocal ?? this.hasCheckedLocal,
      isReady: isReady ?? this.isReady,
      isDownloading: isDownloading ?? this.isDownloading,
      isSyncing: isSyncing ?? this.isSyncing,
      downloadedCount: downloadedCount ?? this.downloadedCount,
      totalCount: totalCount ?? this.totalCount,
      pendingMutations: pendingMutations ?? this.pendingMutations,
      dbSizeBytes: dbSizeBytes ?? this.dbSizeBytes,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      bannerDismissed: bannerDismissed ?? this.bannerDismissed,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class OfflineSyncNotifier extends StateNotifier<OfflineSyncState>
    with WidgetsBindingObserver {
  final Ref _ref;
  final OfflineSyncService _syncService = OfflineSyncService.instance;
  Timer? _autoSyncTimer;
  Timer? _pendingRetryTimer;
  Timer? _realtimeUiDebounceTimer;
  RealtimeChannel? _realtimeChannel;
  String? _realtimeTenantId;
  StreamSubscription<String>? _mutSub;
  int _generation = 0;

  OfflineSyncNotifier(this._ref, String initialTenantId)
      : super(OfflineSyncState(tenantId: initialTenantId)) {
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoSyncTimer?.cancel();
    _pendingRetryTimer?.cancel();
    _unsubscribeRealtime();
    _mutSub?.cancel();
    super.dispose();
  }

  @override
  // ignore: avoid_renaming_method_parameters
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if (lifecycleState == AppLifecycleState.resumed &&
        mounted &&
        state.isReady &&
        !state.isDownloading &&
        !state.isSyncing) {
      _ensureRealtimeSubscribed(state.tenantId);
      unawaited(syncDelta(silent: true));
    }
  }

  Future<void> _init() async {
    _mutSub = LocalVoterDb.instance.onMutationChanged.listen((tid) {
      if (mounted && tid == state.tenantId) {
        unawaited(refreshPendingCount());
      }
    });
    await refreshStatus();
    _autoSyncTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted && state.isReady && !state.isDownloading && !state.isSyncing) {
        unawaited(syncDelta(silent: true));
      }
    });
  }

  void _schedulePendingAutoSync() {
    _pendingRetryTimer?.cancel();
    if (!mounted || !state.isReady || state.pendingMutations <= 0) return;
    _pendingRetryTimer = Timer(const Duration(seconds: 5), () {
      if (mounted &&
          state.isReady &&
          state.pendingMutations > 0 &&
          !state.isDownloading &&
          !state.isSyncing) {
        unawaited(syncDelta(silent: true));
      }
    });
  }

  Future<void> onTenantChanged(String newTenantId) async {
    _generation++;
    _unsubscribeRealtime();
    state = OfflineSyncState(tenantId: newTenantId);
    await refreshStatus();
  }

  Future<void> refreshStatus() async {
    final tid = state.tenantId;
    final supported = await _syncService.isPlatformSupported;
    final dbStatus = await _syncService.getStatus(tid);
    if (!mounted || state.tenantId != tid) return;
    if (!dbStatus.isReady) {
      unawaited(CacheService.instance.invalidateTenantVoterData(tid));
    }
    state = state.copyWith(
      isSupported: supported,
      hasCheckedLocal: true,
      isReady: dbStatus.isReady,
      downloadedCount: dbStatus.downloadedVoters,
      totalCount: dbStatus.totalVoters,
      pendingMutations: dbStatus.pendingMutations,
      dbSizeBytes: dbStatus.dbSizeBytes,
      lastSyncAt: dbStatus.lastDeltaSyncAt ?? dbStatus.lastFullSyncAt,
    );
    if (dbStatus.isReady) {
      _ensureRealtimeSubscribed(tid);
      unawaited(syncDelta(silent: true));
    } else {
      _unsubscribeRealtime();
    }
  }

  Future<void> refreshPendingCount() async {
    final tid = state.tenantId;
    final cnt = await LocalVoterDb.instance.getPendingMutationCount(tid);
    if (mounted && state.tenantId == tid) {
      state = state.copyWith(pendingMutations: cnt);
      if (cnt > 0) _schedulePendingAutoSync();
    }
  }

  void dismissBanner() {
    state = state.copyWith(bannerDismissed: true);
  }

  Future<void> downloadFullDatabase() async {
    if (state.isDownloading) return;
    final tid = state.tenantId;
    final gen = ++_generation;

    state = state.copyWith(
      isDownloading: true,
      downloadedCount: 0,
      clearError: true,
    );

    try {
      final res = await _syncService.downloadFullDatabase(
        tid,
        isCancelled: () => !mounted || gen != _generation || state.tenantId != tid,
        onProgress: (downloaded, total) {
          if (mounted && gen == _generation && state.tenantId == tid) {
            state = state.copyWith(
              downloadedCount: downloaded,
              totalCount: total,
            );
          }
        },
      );
      if (!mounted || gen != _generation || state.tenantId != tid) return;

      state = state.copyWith(
        hasCheckedLocal: true,
        isReady: res.isReady,
        isDownloading: false,
        downloadedCount: res.downloadedVoters,
        totalCount: res.totalVoters,
        pendingMutations: res.pendingMutations,
        dbSizeBytes: res.dbSizeBytes,
        lastSyncAt: res.lastDeltaSyncAt ?? res.lastFullSyncAt,
        clearError: true,
      );
      if (res.isReady) {
        _ensureRealtimeSubscribed(tid);
      }
      _invalidateVoterProviders();
    } catch (e) {
      if (!mounted || gen != _generation || state.tenantId != tid) return;
      state = state.copyWith(
        isDownloading: false,
        error: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }

  Future<({int pushed, int pulled})> syncDelta({bool silent = false}) async {
    if (state.isDownloading || state.isSyncing || !state.isReady) {
      return (pushed: 0, pulled: 0);
    }
    final tid = state.tenantId;
    final gen = _generation;
    _ensureRealtimeSubscribed(tid);
    if (!silent) {
      state = state.copyWith(isSyncing: true, clearError: true);
    }
    try {
      final res = await _syncService.syncDelta(tid);
      if (!mounted || gen != _generation || state.tenantId != tid) {
        return (pushed: 0, pulled: 0);
      }
      state = state.copyWith(
        isSyncing: false,
        isReady: res.status.isReady,
        downloadedCount: res.status.downloadedVoters,
        totalCount: res.status.totalVoters,
        pendingMutations: res.status.pendingMutations,
        dbSizeBytes: res.status.dbSizeBytes,
        lastSyncAt: res.status.lastDeltaSyncAt ?? res.status.lastFullSyncAt,
        clearError: true,
      );
      if (res.pushed > 0 || res.pulled > 0) {
        _invalidateVoterProviders();
      }
      return (pushed: res.pushed, pulled: res.pulled);
    } catch (e) {
      if (mounted && gen == _generation && state.tenantId == tid) {
        state = state.copyWith(
          isSyncing: false,
          error: silent ? null : e.toString().replaceAll('Exception: ', ''),
        );
      }
      return (pushed: 0, pulled: 0);
    }
  }

  Future<void> deleteOfflineData() async {
    final tid = state.tenantId;
    _generation++;
    _unsubscribeRealtime();
    await _syncService.deleteOfflineData(tid);
    if (!mounted || state.tenantId != tid) return;
    state = OfflineSyncState(
      tenantId: tid,
      isSupported: state.isSupported,
      hasCheckedLocal: true,
      isReady: false,
    );
    unawaited(CacheService.instance.invalidateTenantVoterData(tid));
    _invalidateVoterProviders();
  }

  void _ensureRealtimeSubscribed(String tid) {
    if (!mounted || !state.isReady || state.tenantId != tid || tid.isEmpty) {
      _unsubscribeRealtime();
      return;
    }
    if (_realtimeChannel != null && _realtimeTenantId == tid) return;
    _unsubscribeRealtime();

    try {
      final client = Supabase.instance.client;
      if (client.auth.currentSession == null) return;
      _realtimeTenantId = tid;
      final gen = _generation;
      final channel = client
          .channel('voter_edits_$tid')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'voter_edits',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'tenant_id',
              value: tid,
            ),
            callback: (payload) {
              unawaited(_handleRealtimeEdit(tid, gen, payload));
            },
          )
          .subscribe((status, error) {
            if (status == RealtimeSubscribeStatus.subscribed &&
                mounted &&
                gen == _generation &&
                state.tenantId == tid &&
                state.isReady) {
              // Catch up any edits missed before/during WebSocket reconnection.
              unawaited(syncDelta(silent: true));
            }
          });
      _realtimeChannel = channel;
    } catch (_) {
      // Supabase may not be initialized in isolated unit tests.
    }
  }

  void _unsubscribeRealtime() {
    _realtimeUiDebounceTimer?.cancel();
    _realtimeUiDebounceTimer = null;
    final ch = _realtimeChannel;
    _realtimeChannel = null;
    _realtimeTenantId = null;
    if (ch != null) {
      try {
        unawaited(Supabase.instance.client.removeChannel(ch));
      } catch (_) {}
    }
  }

  Future<void> _handleRealtimeEdit(
    String tid,
    int gen,
    PostgresChangePayload payload,
  ) async {
    if (!mounted ||
        gen != _generation ||
        state.tenantId != tid ||
        !state.isReady ||
        state.isDownloading) {
      return;
    }

    final record = payload.eventType == PostgresChangeEvent.delete
        ? <String, dynamic>{
            ...payload.oldRecord,
            'op_type': 'delete',
          }
        : Map<String, dynamic>.from(payload.newRecord);

    final rowTenantId = (record['tenant_id'] ?? '').toString().trim();
    if (rowTenantId.isNotEmpty && rowTenantId != tid) return;

    final voterId =
        (record['voter_id'] ?? record['id'] ?? '').toString().trim();
    if (voterId.isEmpty) return;

    DateTime? updatedAt;
    final rawUpdated = record['updated_at']?.toString();
    if (rawUpdated != null && rawUpdated.isNotEmpty) {
      updatedAt = DateTime.tryParse(rawUpdated);
    }

    await LocalVoterDb.instance.applyDeltaEdits(tid, [record]);
    if (!mounted || gen != _generation || state.tenantId != tid) return;

    await CacheService.instance.invalidateTenantVoterData(tid);
    if (!mounted || gen != _generation || state.tenantId != tid) return;

    if (updatedAt != null &&
        (state.lastSyncAt == null || updatedAt.isAfter(state.lastSyncAt!))) {
      state = state.copyWith(lastSyncAt: updatedAt);
    }

    _scheduleRealtimeUiRefresh();
  }

  void _scheduleRealtimeUiRefresh() {
    _realtimeUiDebounceTimer?.cancel();
    _realtimeUiDebounceTimer = Timer(const Duration(milliseconds: 120), () {
      if (mounted && state.isReady) {
        _invalidateVoterProviders();
      }
    });
  }

  void _invalidateVoterProviders() {
    _ref.read(voterRevisionProvider.notifier).state++;
    _ref.invalidate(voterCountProvider);
    _ref.invalidate(votedCountProvider);
    _ref.invalidate(voterStatisticsProvider);
  }
}

final offlineSyncProvider =
    StateNotifierProvider<OfflineSyncNotifier, OfflineSyncState>((ref) {
  final tenantId = ref.watch(activeTenantIdProvider) ?? kDefaultTenantId;
  ref.watch(tenantEpochProvider);
  return OfflineSyncNotifier(ref, tenantId);
});
