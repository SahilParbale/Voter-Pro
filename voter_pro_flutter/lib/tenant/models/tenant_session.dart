import 'package:voter_pro_flutter/tenant/models/tenant_config.dart';

/// Immutable multi-tenant runtime context scoped to a verified Supabase Auth user.
class TenantSession {
  final String? userId;
  final TenantConfig? activeTenant;
  final List<TenantConfig> availableTenants;
  final int epoch;
  final bool isLoading;
  final String? error;

  const TenantSession({
    this.userId,
    this.activeTenant,
    this.availableTenants = const [],
    this.epoch = 0,
    this.isLoading = false,
    this.error,
  });

  String? get tenantId => activeTenant?.tenantId;
  bool get hasActiveTenant => activeTenant != null && activeTenant!.isActive;

  TenantSession copyWith({
    String? userId,
    TenantConfig? activeTenant,
    List<TenantConfig>? availableTenants,
    int? epoch,
    bool? isLoading,
    String? error,
    bool clearActive = false,
  }) {
    return TenantSession(
      userId: userId ?? this.userId,
      activeTenant: clearActive ? null : (activeTenant ?? this.activeTenant),
      availableTenants: availableTenants ?? this.availableTenants,
      epoch: epoch ?? this.epoch,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}
