import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/core/routes.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';

enum AppFeatureCategory { core, reports, family, field, system }

class AppFeatureSpec {
  final String key;
  final AppFeatureCategory category;
  final IconData icon;
  final String Function(AppLocalizations l10n) title;

  const AppFeatureSpec({
    required this.key,
    required this.category,
    required this.icon,
    required this.title,
  });
}

/// Master catalog of every user-facing feature/screen in Voter Pro used by
/// tenant-scoped RBAC (`My Team`) and enforced across mobile & desktop navigation.
class AppFeatureCatalog {
  AppFeatureCatalog._();

  static const String teamLoginDomain = 'team.voterpro.local';

  static String normalizeLoginEmail(String rawLoginId) {
    final clean = rawLoginId.trim().toLowerCase();
    if (clean.isEmpty) return '';
    if (clean.contains('@')) return clean;
    final sanitized = clean.replaceAll(RegExp(r'[^a-z0-9._-]'), '');
    if (sanitized.isEmpty) return '';
    return '$sanitized@$teamLoginDomain';
  }

  static String displayLoginId(String emailOrId) {
    final trimmed = emailOrId.trim();
    const suffix = '@$teamLoginDomain';
    if (trimmed.toLowerCase().endsWith(suffix)) {
      return trimmed.substring(0, trimmed.length - suffix.length);
    }
    return trimmed;
  }

  static final List<AppFeatureSpec> allFeatures = [
    // Core & Search
    AppFeatureSpec(
      key: 'dashboard',
      category: AppFeatureCategory.core,
      icon: Icons.dashboard_rounded,
      title: (l) => l.dashboard_title,
    ),
    AppFeatureSpec(
      key: 'search',
      category: AppFeatureCategory.core,
      icon: Icons.person_search_rounded,
      title: (l) => l.dashboard_search,
    ),
    AppFeatureSpec(
      key: 'scanner',
      category: AppFeatureCategory.core,
      icon: Icons.qr_code_scanner_rounded,
      title: (l) => l.scanner_qrTitle,
    ),
    AppFeatureSpec(
      key: 'statistics',
      category: AppFeatureCategory.core,
      icon: Icons.pie_chart_rounded,
      title: (l) => l.dashboard_statistics,
    ),
    AppFeatureSpec(
      key: 'ward_map',
      category: AppFeatureCategory.core,
      icon: Icons.map_rounded,
      title: (l) => l.dashboard_map,
    ),

    // Reports & Voter Lists
    AppFeatureSpec(
      key: 'reports',
      category: AppFeatureCategory.reports,
      icon: Icons.insert_chart_rounded,
      title: (l) => l.dashboard_reports,
    ),
    AppFeatureSpec(
      key: 'booth_wise',
      category: AppFeatureCategory.reports,
      icon: Icons.apartment_rounded,
      title: (l) => l.reports_boothWise,
    ),
    AppFeatureSpec(
      key: 'address_wise',
      category: AppFeatureCategory.reports,
      icon: Icons.location_on_rounded,
      title: (l) => l.reports_addressWise,
    ),
    AppFeatureSpec(
      key: 'house_num_wise',
      category: AppFeatureCategory.reports,
      icon: Icons.home_rounded,
      title: (l) => l.reports_houseNumberWise,
    ),
    AppFeatureSpec(
      key: 'last_name_wise',
      category: AppFeatureCategory.reports,
      icon: Icons.badge_rounded,
      title: (l) => l.reports_lastNameWise,
    ),
    AppFeatureSpec(
      key: 'nagar_wise',
      category: AppFeatureCategory.reports,
      icon: Icons.location_city_rounded,
      title: (l) => l.reports_nagarWise,
    ),
    AppFeatureSpec(
      key: 'society_wise',
      category: AppFeatureCategory.reports,
      icon: Icons.holiday_village_rounded,
      title: (l) => l.reports_societyWise,
    ),
    AppFeatureSpec(
      key: 'caste_wise',
      category: AppFeatureCategory.reports,
      icon: Icons.people_rounded,
      title: (l) => l.reports_casteWise,
    ),
    AppFeatureSpec(
      key: 'education_wise',
      category: AppFeatureCategory.reports,
      icon: Icons.school_rounded,
      title: (l) => l.reports_educationWise,
    ),
    AppFeatureSpec(
      key: 'profession_wise',
      category: AppFeatureCategory.reports,
      icon: Icons.work_rounded,
      title: (l) => l.reports_professionWise,
    ),
    AppFeatureSpec(
      key: 'duplicate_voters',
      category: AppFeatureCategory.reports,
      icon: Icons.content_copy_rounded,
      title: (l) => l.reports_duplicate,
    ),
    AppFeatureSpec(
      key: 'special_voters',
      category: AppFeatureCategory.reports,
      icon: Icons.star_rounded,
      title: (l) => l.reports_special,
    ),

    // Family Tree & Slips
    AppFeatureSpec(
      key: 'family_wise',
      category: AppFeatureCategory.family,
      icon: Icons.family_restroom_rounded,
      title: (l) => l.reports_familyWise,
    ),
    AppFeatureSpec(
      key: 'family_slip',
      category: AppFeatureCategory.family,
      icon: Icons.receipt_long_rounded,
      title: (l) => l.reports_familySlip,
    ),
    AppFeatureSpec(
      key: 'family_member_slip',
      category: AppFeatureCategory.family,
      icon: Icons.group_rounded,
      title: (l) => l.reports_familyMemberSlip,
    ),
    AppFeatureSpec(
      key: 'family_voting',
      category: AppFeatureCategory.family,
      icon: Icons.how_to_vote_rounded,
      title: (l) => l.reports_familyVoting,
    ),

    // Field & Management
    AppFeatureSpec(
      key: 'booth_management',
      category: AppFeatureCategory.field,
      icon: Icons.how_to_vote_rounded,
      title: (l) => l.dashboard_boothMgt,
    ),
    AppFeatureSpec(
      key: 'election_management',
      category: AppFeatureCategory.field,
      icon: Icons.ballot_rounded,
      title: (l) => l.dashboard_electionMgt,
    ),
    AppFeatureSpec(
      key: 'survey',
      category: AppFeatureCategory.field,
      icon: Icons.assignment_rounded,
      title: (l) => l.dashboard_survey,
    ),
    AppFeatureSpec(
      key: 'users',
      category: AppFeatureCategory.field,
      icon: Icons.group_rounded,
      title: (l) => l.dashboard_users,
    ),
    AppFeatureSpec(
      key: 'query',
      category: AppFeatureCategory.field,
      icon: Icons.support_agent_rounded,
      title: (l) => l.dashboard_query,
    ),

    // System
    AppFeatureSpec(
      key: 'notifications',
      category: AppFeatureCategory.system,
      icon: Icons.notifications_outlined,
      title: (l) => l.notification_title,
    ),
    AppFeatureSpec(
      key: 'about',
      category: AppFeatureCategory.system,
      icon: Icons.info_outline_rounded,
      title: (l) => l.dashboard_about,
    ),
    AppFeatureSpec(
      key: 'settings',
      category: AppFeatureCategory.system,
      icon: Icons.settings_outlined,
      title: (l) => l.settings_title,
    ),
  ];

  static final List<String> allFeatureKeys =
      allFeatures.map((f) => f.key).toList(growable: false);

  static String? featureKeyForMobileRoute(String route) {
    final clean = route.startsWith('tab:') ? route.split(':').last : route;
    switch (clean) {
      case AppRoutes.home:
        return 'dashboard';
      case AppRoutes.reports:
        return 'reports';
      case AppRoutes.search:
      case AppRoutes.userDetail:
        return 'search';
      case AppRoutes.scanner:
        return 'scanner';
      case AppRoutes.statistics:
        return 'statistics';
      case AppRoutes.wardMap:
        return 'ward_map';
      case AppRoutes.survey:
      case AppRoutes.surveyForm:
        return 'survey';
      case AppRoutes.query:
        return 'query';
      case AppRoutes.about:
        return 'about';
      case AppRoutes.notifications:
        return 'notifications';
      case AppRoutes.boothWise:
        return 'booth_wise';
      case AppRoutes.addressWise:
        return 'address_wise';
      case AppRoutes.houseNumWise:
        return 'house_num_wise';
      case AppRoutes.lastNameWise:
        return 'last_name_wise';
      case AppRoutes.nagarWise:
        return 'nagar_wise';
      case AppRoutes.societyWise:
        return 'society_wise';
      case AppRoutes.casteWise:
        return 'caste_wise';
      case AppRoutes.educationWise:
        return 'education_wise';
      case AppRoutes.professionWise:
        return 'profession_wise';
      case AppRoutes.duplicateVoters:
        return 'duplicate_voters';
      case AppRoutes.specialVoters:
        return 'special_voters';
      case AppRoutes.familyWise:
        return 'family_wise';
      case AppRoutes.familySlip:
        return 'family_slip';
      case AppRoutes.familyMemberSlip:
        return 'family_member_slip';
      case AppRoutes.familyVoting:
        return 'family_voting';
      case AppRoutes.boothManagement:
        return 'booth_management';
      case AppRoutes.electionManagement:
        return 'election_management';
      case AppRoutes.userManagement:
        return 'users';
      case AppRoutes.settings:
        return 'settings';
      default:
        return null;
    }
  }
}

