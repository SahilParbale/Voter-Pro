import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/app_features.dart';
import 'package:voter_pro_flutter/services/cache_service.dart';
import 'package:voter_pro_flutter/services/offline_sync_service.dart';
import 'package:voter_pro_flutter/tenant/tenant_manager.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/tenant/tenant_repository.dart';

class AppUser {
  final String id;
  final String name;
  final String mobileNumber;
  final String? email;
  final String role;

  const AppUser({
    required this.id,
    required this.name,
    required this.mobileNumber,
    this.email,
    this.role = 'VIEWER',
  });
}

class AuthState {
  final AppUser? user;
  final bool isLoading;
  final String? error;

  const AuthState({this.user, this.isLoading = false, this.error});

  AuthState copyWith({AppUser? user, bool? isLoading, String? error}) =>
      AuthState(
        user: user ?? this.user,
        isLoading: isLoading ?? this.isLoading,
        error: error,
      );
}

/// Real Supabase Auth notifier. SharedPreferences is NEVER used for auth trust.
class AuthNotifier extends StateNotifier<AuthState> {
  final Ref _ref;
  final SupabaseClient _supabase = Supabase.instance.client;
  StreamSubscription<AuthState>? _sub;
  StreamSubscription? _authChangeSub;

  AuthNotifier(this._ref) : super(const AuthState(isLoading: true)) {
    _init();
  }

  TenantManager get _tenantManager => _ref.read(tenantManagerProvider.notifier);
  TenantRepository get _tenantRepo => _ref.read(tenantRepositoryProvider);

  Future<void> _init() async {
    _authChangeSub = _supabase.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.signedOut) {
        _handleSignedOut();
      } else if (data.event == AuthChangeEvent.tokenRefreshed &&
          data.session?.user != null) {
        _syncFromSession(data.session!);
      }
    });

    await _restoreSession();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _authChangeSub?.cancel();
    super.dispose();
  }

  Future<void> _restoreSession() async {
    try {
      final session = _supabase.auth.currentSession;
      if (session == null || session.isExpired) {
        state = const AuthState();
        return;
      }
      await _syncFromSession(session);
    } catch (e) {
      state = AuthState(error: e.toString());
    }
  }

  Future<void> _syncFromSession(Session session) async {
    final supaUser = session.user;
    await _tenantManager.loadForUser(supaUser.id);
    final profile = await _tenantRepo.fetchUserProfile(supaUser.id);
    final activeTenant = _ref.read(tenantManagerProvider).activeTenant;

    final meta = supaUser.userMetadata ?? const {};
    final fullName = (profile?['full_name'] ??
            meta['full_name'] ??
            supaUser.email?.split('@').first ??
            'User')
        .toString();
    final mobile =
        (profile?['mobile_number'] ?? meta['mobile_number'] ?? '').toString();

    state = AuthState(
      user: AppUser(
        id: supaUser.id,
        name: fullName,
        mobileNumber: mobile,
        email: (profile?['email'] ?? supaUser.email)?.toString(),
        role: activeTenant?.role ?? 'VIEWER',
      ),
      isLoading: false,
    );
  }

  /// Authenticates strictly through Supabase Auth (`signInWithPassword`).
  Future<void> loginWithPassword({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final resolvedEmail = AppFeatureCatalog.normalizeLoginEmail(email);
      final res = await _supabase.auth.signInWithPassword(
        email: resolvedEmail,
        password: password,
      );
      final session = res.session;
      if (session == null) {
        throw Exception('No active session returned by Supabase Auth.');
      }
      await _syncFromSession(session);
    } catch (e) {
      state = AuthState(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> logout() async {
    await CacheService.instance.clearAll();
    // Keep the downloaded per-tenant `.db` on this device so re-login does not
    // require re-downloading 70k+ voters; only release open DB handles.
    await OfflineSyncService.instance.releaseHandlesOnLogout();
    _tenantManager.clear();
    try {
      await _supabase.auth.signOut();
    } catch (_) {}
    state = const AuthState();
  }

  void _handleSignedOut() {
    CacheService.instance.clearAll();
    unawaited(OfflineSyncService.instance.releaseHandlesOnLogout());
    _tenantManager.clear();
    if (mounted) state = const AuthState();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(ref),
);
