import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';

/// Provider for the VoterService
final voterServiceProvider = Provider<VoterService>((ref) {
  return VoterService();
});

/// Provider for fetching all voters (with optional filters)
final allVotersProvider = FutureProvider.family<List<Map<String, dynamic>>, QueryFilter?>((ref, filters) async {
  final service = ref.watch(voterServiceProvider);
  return service.fetchAllRows(filters: filters);
});

/// Provider for voter count
final voterCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final service = ref.watch(voterServiceProvider);
  return service.getVoterCount();
});

/// Provider for voted voter count
final votedCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final service = ref.watch(voterServiceProvider);
  return service.getVotedVoterCount();
});

/// Provider for voter statistics
final voterStatisticsProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final service = ref.watch(voterServiceProvider);
  return service.getVoterStatistics();
});