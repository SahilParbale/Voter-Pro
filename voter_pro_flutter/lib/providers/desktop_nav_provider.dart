import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';

class DesktopScreenState {
  final String activeKey;
  final String? searchType;
  final String? title;
  final List<Map<String, dynamic>>? preloadedVoters;
  final AdvancedSearchFilters? initialFilters;

  const DesktopScreenState({
    this.activeKey = 'dashboard',
    this.searchType,
    this.title,
    this.preloadedVoters,
    this.initialFilters,
  });

  DesktopScreenState copyWith({
    String? activeKey,
    String? searchType,
    String? title,
    List<Map<String, dynamic>>? preloadedVoters,
    AdvancedSearchFilters? initialFilters,
    bool clearExtras = false,
  }) {
    return DesktopScreenState(
      activeKey: activeKey ?? this.activeKey,
      searchType: clearExtras ? null : (searchType ?? this.searchType),
      title: clearExtras ? null : (title ?? this.title),
      preloadedVoters: clearExtras ? null : (preloadedVoters ?? this.preloadedVoters),
      initialFilters: clearExtras ? null : (initialFilters ?? this.initialFilters),
    );
  }
}

class DesktopNavNotifier extends StateNotifier<DesktopScreenState> {
  DesktopNavNotifier() : super(const DesktopScreenState());

  void setScreen(
    String key, {
    String? searchType,
    String? title,
    List<Map<String, dynamic>>? voters,
    AdvancedSearchFilters? filters,
  }) {
    state = DesktopScreenState(
      activeKey: key,
      searchType: searchType,
      title: title,
      preloadedVoters: voters,
      initialFilters: filters,
    );
  }

  void resetToDashboard() {
    state = const DesktopScreenState(activeKey: 'dashboard');
  }
}

final desktopNavProvider =
    StateNotifierProvider<DesktopNavNotifier, DesktopScreenState>((ref) {
  return DesktopNavNotifier();
});
