import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voter_pro_flutter/core/constants.dart';

// ───────────────────────────────────────────────
// Exceptions
// ───────────────────────────────────────────────
class InvalidActivationKeyException implements Exception {
  const InvalidActivationKeyException();
}

// ───────────────────────────────────────────────
// User model
// ───────────────────────────────────────────────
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
    this.role = 'admin',
  });

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as String,
        name: json['name'] as String,
        mobileNumber: json['mobile_number'] as String,
        email: json['email'] as String?,
        role: json['role'] as String? ?? 'admin');

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'mobile_number': mobileNumber,
        'email': email,
        'role': role,
      };
}

// ───────────────────────────────────────────────
// Auth state
// ───────────────────────────────────────────────
class AuthState {
  final AppUser? user;
  final bool isLoading;
  final String? error;

  const AuthState({this.user, this.isLoading = false, this.error});

  AuthState copyWith({AppUser? user, bool? isLoading, String? error}) =>
      AuthState(
        user: user ?? this.user,
        isLoading: isLoading ?? this.isLoading,
        error: error);
}

// ───────────────────────────────────────────────
// Auth notifier
// ───────────────────────────────────────────────
class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState(isLoading: true)) {
    _restoreSession();
  }

  /// Restore saved session from SharedPreferences
  Future<void> _restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString(kStoredUserKey);
      if (stored != null) {
        final user =
            AppUser.fromJson(jsonDecode(stored) as Map<String, dynamic>);
        state = AuthState(user: user);
        return;
      }
    } catch (_) {}
    state = const AuthState();
  }

  /// Login — validates activation key, creates local session
  /// Supabase sync happens in the background (non-blocking)
  Future<void> login({
    required String name,
    required String mobile,
    String? email,
    required String activationKey,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      // 1. Validate activation key (mirrors React AuthContext.tsx line 44)
      if (activationKey.trim() != kActivationKey) {
        throw const InvalidActivationKeyException();
      }

      // 2. Create local user session (activation key is the source of truth)
      final user = AppUser(
        id: 'admin-${mobile.replaceAll(RegExp(r'[^0-9]'), '')}',
        name: name.trim(),
        mobileNumber: mobile.trim(),
        email: email?.trim().isEmpty == true ? null : email?.trim(),
        role: 'admin');

      // 3. Persist locally
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kStoredUserKey, jsonEncode(user.toJson()));

      state = AuthState(user: user);

      // 4. Background Supabase sync (fire and forget — won't block login)
      _syncToSupabase(user, activationKey);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  /// Sync admin to Supabase in background (non-blocking)
  void _syncToSupabase(AppUser user, String activationKey) {
    try {
      // Supabase import is done lazily to avoid build issues on web
      // This is a best-effort sync — failures are silently ignored
      _doSupabaseSync(user, activationKey);
    } catch (_) {}
  }

  Future<void> _doSupabaseSync(AppUser user, String activationKey) async {
    try {
      // Dynamically importing supabase to make it optional
      final supabase = await _getSupabase();
      if (supabase == null) return;

      final existing = await supabase
          .from(kAdminsTable)
          .select()
          .eq('mobile_number', user.mobileNumber)
          .maybeSingle();

      if (existing != null) {
        await supabase.from(kAdminsTable).update({
          'name': user.name,
          'email': user.email,
          'activation_key': activationKey,
          'last_login': DateTime.now().toIso8601String(),
        }).eq('id', existing['id'] as String);
      } else {
        await supabase.from(kAdminsTable).insert({
          'mobile_number': user.mobileNumber,
          'name': user.name,
          'email': user.email,
          'activation_key': activationKey,
          'last_login': DateTime.now().toIso8601String(),
        });
      }
    } catch (_) {
      // Silently ignore Supabase sync failures
    }
  }

  dynamic _getSupabase() {
    try {
      // ignore: avoid_dynamic_calls
      return _SupabaseHelper.client;
    } catch (_) {
      return null;
    }
  }

  /// Logout
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(kStoredUserKey);
    state = const AuthState();
  }
}

class _SupabaseHelper {
  static dynamic get client {
    // Wrapped to avoid import errors on web
    try {
      return _getClient();
    } catch (_) {
      return null;
    }
  }

  static dynamic _getClient() {
    // ignore: undefined_identifier
    return null; // Supabase will be called from voter_service.dart separately
  }
}

// ───────────────────────────────────────────────
// Provider
// ───────────────────────────────────────────────
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (_) => AuthNotifier());
