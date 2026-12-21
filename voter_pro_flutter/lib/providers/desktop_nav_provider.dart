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

  final List<DesktopScreenState> _history = [];

  bool get canGoBack => _history.isNotEmpty || state.activeKey != 'dashboard';

  void setScreen(
    String key, {
    String? searchType,
    String? title,
    List<Map<String, dynamic>>? voters,
    AdvancedSearchFilters? filters,
  }) {
    final isSame = state.activeKey == key &&
        state.searchType == searchType &&
        state.title == title &&
        voters == null &&
        filters == null;
    if (isSame) return;

    if (key == 'dashboard' &&
        searchType == null &&
        title == null &&
        voters == null &&
        filters == null) {
      _history.clear();
    } else {
      _history.add(state);
      if (_history.length > 30) {
        _history.removeAt(0);
      }
    }

    state = DesktopScreenState(
      activeKey: key,
      searchType: searchType,
      title: title,
      preloadedVoters: voters,
      initialFilters: filters,
    );
  }

  bool goBack() {
    if (_history.isNotEmpty) {
      state = _history.removeLast();
      return true;
    }
    if (state.activeKey != 'dashboard') {
      state = const DesktopScreenState(activeKey: 'dashboard');
      return true;
    }
    return false;
  }

  void resetToDashboard() {
    _history.clear();
    state = const DesktopScreenState(activeKey: 'dashboard');
  }
}

final desktopNavProvider =
    StateNotifierProvider<DesktopNavNotifier, DesktopScreenState>((ref) {
  return DesktopNavNotifier();
});
