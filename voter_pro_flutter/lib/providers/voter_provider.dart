import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:voter_pro_flutter/core/constants.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';

/// Tenant-aware VoterService provider keyed to active tenant + epoch so
/// switching tenants automatically provides an isolated service context.
final voterServiceProvider = Provider<VoterService>((ref) {
  final tenantId = ref.watch(activeTenantIdProvider) ?? kDefaultTenantId;
  ref.watch(tenantEpochProvider);
  return VoterService(tenantId: tenantId);
});

final allVotersProvider =
    FutureProvider.family<List<Map<String, dynamic>>, QueryFilter?>((ref, filters) async {
  final service = ref.watch(voterServiceProvider);
  return service.fetchAllRows(filters: filters);
});

final voterCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final service = ref.watch(voterServiceProvider);
  return service.getVoterCount();
});

final votedCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final service = ref.watch(voterServiceProvider);
  return service.getVotedVoterCount();
});

final voterStatisticsProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final service = ref.watch(voterServiceProvider);
  return service.getVoterStatistics();
});

/// Bumped whenever a voter record is mutated so mounted directory/special lists
/// (such as Birthday Wise) immediately refresh from updated data.
final voterRevisionProvider = StateProvider<int>((ref) => 0);
