import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:voter_pro_flutter/tenant/models/tenant_config.dart';
import 'package:voter_pro_flutter/tenant/models/tenant_session.dart';
import 'package:voter_pro_flutter/tenant/tenant_manager.dart';
import 'package:voter_pro_flutter/tenant/tenant_repository.dart';

export 'package:voter_pro_flutter/providers/voter_provider.dart' show voterServiceProvider;

final tenantRepositoryProvider = Provider<TenantRepository>((ref) {
  return TenantRepository();
});

final tenantManagerProvider =
    StateNotifierProvider<TenantManager, TenantSession>((ref) {
  return TenantManager(repository: ref.watch(tenantRepositoryProvider));
});

final activeTenantProvider = Provider<TenantConfig?>((ref) {
  return ref.watch(tenantManagerProvider).activeTenant;
});

final activeTenantIdProvider = Provider<String?>((ref) {
  return ref.watch(tenantManagerProvider).tenantId;
});

final tenantEpochProvider = Provider<int>((ref) {
  return ref.watch(tenantManagerProvider).epoch;
});
