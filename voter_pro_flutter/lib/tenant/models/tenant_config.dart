/// Immutable configuration & permission model for an active tenant membership.
class TenantConfig {
  final String tenantId;
  final String name;
  final String slug;
  final String status;
  final String role;
  final String defaultLanguage;
  final String? wardTitle;
  final Map<String, dynamic>? wardBoundaryGeojson;
  final Map<String, dynamic> featureFlags;
  final List<String>? allowedFeatures;
  final int summaryVersion;

  const TenantConfig({
    required this.tenantId,
    required this.name,
    required this.slug,
    this.status = 'active',
    required this.role,
    this.defaultLanguage = 'mr',
    this.wardTitle,
    this.wardBoundaryGeojson,
    this.featureFlags = const {},
    this.allowedFeatures,
    this.summaryVersion = 1,
  });

  factory TenantConfig.fromRpcMap(Map<String, dynamic> map) {
    final rawAllowed = map['allowed_features'];
    List<String>? parsedAllowed;
    if (rawAllowed is List) {
      parsedAllowed = rawAllowed.map((e) => e.toString()).toList();
    }
    return TenantConfig(
      tenantId: (map['tenant_id'] ?? map['id'] ?? '').toString(),
      name: (map['name'] ?? 'Default Constituency').toString(),
      slug: (map['slug'] ?? 'default-ward').toString(),
      status: (map['status'] ?? 'active').toString(),
      role: (map['role'] ?? 'VIEWER').toString(),
      defaultLanguage: (map['default_language'] ?? 'mr').toString(),
      wardTitle: map['ward_title']?.toString(),
      wardBoundaryGeojson: map['ward_boundary_geojson'] is Map
          ? Map<String, dynamic>.from(map['ward_boundary_geojson'] as Map)
          : null,
      featureFlags: map['feature_flags'] is Map
          ? Map<String, dynamic>.from(map['feature_flags'] as Map)
          : const {},
      allowedFeatures: parsedAllowed,
      summaryVersion: (map['summary_version'] as num?)?.toInt() ?? 1,
    );
  }

  bool get isActive => status == 'active';
  bool get isSuperAdmin => role == 'SUPER_ADMIN';
  bool get isTenantAdmin => isSuperAdmin || role == 'TENANT_ADMIN';
  bool get isManagerOrAbove => isTenantAdmin || role == 'MANAGER';
  bool get canEditSurvey => isManagerOrAbove || role == 'OPERATOR';
  bool get canEditRoll => isManagerOrAbove;
  bool get canDeleteVoters => isTenantAdmin;
  bool get canManageMembers =>
      isSuperAdmin || (role == 'TENANT_ADMIN' && allowedFeatures == null);

  /// Checks whether [featureKey] is visible/permitted for this membership.
  /// `null` `allowedFeatures` grants unrestricted role-based access; a non-null
  /// list restricts visibility strictly to checked keys.
  bool hasFeature(String featureKey) {
    if (isSuperAdmin || allowedFeatures == null) return true;
    return allowedFeatures!.contains(featureKey);
  }

  String firstAllowedFeatureKey({String fallback = 'dashboard'}) {
    if (allowedFeatures == null || allowedFeatures!.isEmpty) return fallback;
    if (allowedFeatures!.contains('dashboard')) return 'dashboard';
    return allowedFeatures!.first;
  }
}
