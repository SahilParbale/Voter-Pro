import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:voter_pro_flutter/services/cache_service.dart';
import 'package:voter_pro_flutter/tenant/models/tenant_config.dart';
import 'package:voter_pro_flutter/tenant/models/tenant_session.dart';
import 'package:voter_pro_flutter/tenant/tenant_repository.dart';

/// Coordinates tenant resolution, epoch-fenced tenant switching, and cache isolation.
class TenantManager extends StateNotifier<TenantSession> {
  final TenantRepository _repo;
  final CacheService _cache;

  TenantManager({
    TenantRepository? repository,
    CacheService? cache,
  })  : _repo = repository ?? TenantRepository(),
        _cache = cache ?? CacheService.instance,
        super(const TenantSession());

  int get currentEpoch => state.epoch;

  /// Resolves verified memberships for [userId] from Supabase without trusting
  /// client-stored roles.
  Future<void> loadForUser(String userId) async {
    final opEpoch = state.epoch + 1;
    state = state.copyWith(
      userId: userId,
      epoch: opEpoch,
      isLoading: true,
      error: null,
    );

    try {
      final tenants = await _repo.fetchMyTenants();
      if (!mounted || state.epoch != opEpoch) return;

      if (tenants.isEmpty) {
        state = TenantSession(
          userId: userId,
          activeTenant: null,
          availableTenants: const [],
          epoch: opEpoch,
          isLoading: false,
          error: 'No active tenant membership assigned to this account.',
        );
        return;
      }

      final preferredId = await _repo.fetchLastActiveTenantId(userId);
      if (!mounted || state.epoch != opEpoch) return;

      final selected = tenants.firstWhere(
        (t) => t.tenantId == preferredId && t.isActive,
        orElse: () => tenants.firstWhere(
          (t) => t.isActive,
          orElse: () => tenants.first,
        ),
      );

      state = TenantSession(
        userId: userId,
        activeTenant: selected,
        availableTenants: tenants,
        epoch: opEpoch,
        isLoading: false,
      );
    } catch (e) {
      if (!mounted || state.epoch != opEpoch) return;
      state = TenantSession(
        userId: userId,
        epoch: opEpoch,
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Atomically switches active tenant:
  /// 1. Increments epoch to fence/discard stale in-flight tenant requests.
  /// 2. Re-verifies target membership from server.
  /// 3. Evicts old tenant L1 RAM entries while preserving L2 tenant namespaces.
  /// 4. Persists last_active_tenant_id server-side.
  Future<bool> switchTenant(String targetTenantId) async {
    final userId = state.userId;
    if (userId == null) return false;
    if (state.tenantId == targetTenantId && state.hasActiveTenant) return true;

    final prevTenantId = state.tenantId;
    final nextEpoch = state.epoch + 1;

    state = state.copyWith(epoch: nextEpoch, isLoading: true, error: null);

    try {
      final freshTenants = await _repo.fetchMyTenants();
      if (!mounted || state.epoch != nextEpoch) return false;

      final match = freshTenants.cast<TenantConfig?>().firstWhere(
            (t) => t?.tenantId == targetTenantId && (t?.isActive ?? false),
            orElse: () => null,
          );

      if (match == null) {
        state = state.copyWith(
          availableTenants: freshTenants,
          isLoading: false,
          error: 'Access denied or tenant is suspended.',
        );
        return false;
      }

      if (prevTenantId != null && prevTenantId != match.tenantId) {
        _cache.evictTenantMemory(prevTenantId);
      }

      state = TenantSession(
        userId: userId,
        activeTenant: match,
        availableTenants: freshTenants,
        epoch: nextEpoch,
        isLoading: false,
      );

      await _repo.persistLastActiveTenant(userId, match.tenantId);
      return true;
    } catch (e) {
      if (!mounted || state.epoch != nextEpoch) return false;
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<void> refreshActiveTenant() async {
    final userId = state.userId;
    if (userId == null) return;
    await loadForUser(userId);
  }

  void clear() {
    final nextEpoch = state.epoch + 1;
    _cache.clearMemory();
    state = TenantSession(epoch: nextEpoch);
  }
}
