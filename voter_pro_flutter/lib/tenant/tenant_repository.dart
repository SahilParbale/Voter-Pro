import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/constants.dart';
import 'package:voter_pro_flutter/tenant/models/tenant_config.dart';

/// Server-verified repository resolving tenant memberships and settings
/// through Supabase Auth (`auth.uid()`). Never trusts client-supplied roles.
class TenantRepository {
  final SupabaseClient _supabase;

  TenantRepository([SupabaseClient? client])
      : _supabase = client ?? Supabase.instance.client;

  Future<List<TenantConfig>> fetchMyTenants() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return const [];

    try {
      final response = await _supabase.rpc('get_my_tenants');
      final rows = List<Map<String, dynamic>>.from(response as List);
      return rows.map(TenantConfig.fromRpcMap).toList();
    } on PostgrestException catch (e) {
      // Transition bridge during M1-M4 before M5 deploys get_my_tenants():
      final isMissingRpc = e.code == 'PGRST202' || e.message.contains('get_my_tenants');
      if (!isMissingRpc) rethrow;

      try {
        final memRows = await _supabase
            .from('tenant_memberships')
            .select('tenant_id, role, status, tenants(id, name, slug, status)')
            .eq('user_id', user.id)
            .eq('status', 'active');
        final list = List<Map<String, dynamic>>.from(memRows);
        if (list.isNotEmpty) {
          return list.map((row) {
            final t = row['tenants'] as Map<String, dynamic>? ?? {};
            return TenantConfig(
              tenantId: (t['id'] ?? row['tenant_id'] ?? kDefaultTenantId).toString(),
              name: (t['name'] ?? 'Default Constituency').toString(),
              slug: (t['slug'] ?? 'default-ward').toString(),
              status: (t['status'] ?? 'active').toString(),
              role: (row['role'] ?? 'VIEWER').toString(),
            );
          }).toList();
        }
      } catch (_) {}

      return const [
        TenantConfig(
          tenantId: kDefaultTenantId,
          name: 'Default Constituency',
          slug: 'default-ward',
          status: 'active',
          role: 'VIEWER',
        ),
      ];
    }
  }

  Future<String?> fetchLastActiveTenantId(String userId) async {
    try {
      final row = await _supabase
          .from('user_profiles')
          .select('last_active_tenant_id')
          .eq('user_id', userId)
          .maybeSingle();
      return row?['last_active_tenant_id']?.toString();
    } catch (_) {
      return null;
    }
  }

  Future<void> persistLastActiveTenant(String userId, String tenantId) async {
    try {
      await _supabase
          .from('user_profiles')
          .update({'last_active_tenant_id': tenantId})
          .eq('user_id', userId);
    } catch (_) {}
  }

  Future<Map<String, dynamic>?> fetchUserProfile(String userId) async {
    try {
      final row = await _supabase
          .from('user_profiles')
          .select('user_id, full_name, mobile_number, email, last_active_tenant_id')
          .eq('user_id', userId)
          .maybeSingle();
      return row == null ? null : Map<String, dynamic>.from(row);
    } catch (_) {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> listTeamMembers(String tenantId) async {
    final res = await _supabase.rpc('list_tenant_team_members', params: {
      'p_tenant_id': tenantId,
    });
    return List<Map<String, dynamic>>.from(res as List);
  }

  Future<Map<String, dynamic>> createTeamMember({
    required String tenantId,
    required String loginId,
    required String password,
    required String fullName,
    String? mobileNumber,
    required String role,
    List<String>? allowedFeatures,
  }) async {
    final res = await _supabase.rpc('create_tenant_team_member', params: {
      'p_tenant_id': tenantId,
      'p_login_id': loginId.trim(),
      'p_password': password,
      'p_full_name': fullName.trim(),
      'p_mobile': mobileNumber?.trim(),
      'p_role': role,
      'p_allowed_features': allowedFeatures,
    });
    return Map<String, dynamic>.from(res as Map);
  }

  Future<void> updateTeamMember({
    required String tenantId,
    required String targetUserId,
    required String fullName,
    String? mobileNumber,
    required String role,
    required String status,
    List<String>? allowedFeatures,
    String? newPassword,
  }) async {
    await _supabase.rpc('update_tenant_team_member', params: {
      'p_tenant_id': tenantId,
      'p_target_user_id': targetUserId,
      'p_full_name': fullName.trim(),
      'p_mobile': mobileNumber?.trim(),
      'p_role': role,
      'p_status': status,
      'p_allowed_features': allowedFeatures,
      'p_new_password':
          (newPassword == null || newPassword.isEmpty) ? null : newPassword,
    });
  }

  Future<void> deleteTeamMember({
    required String tenantId,
    required String targetUserId,
  }) async {
    await _supabase.rpc('delete_tenant_team_member', params: {
      'p_tenant_id': tenantId,
      'p_target_user_id': targetUserId,
    });
  }
}
