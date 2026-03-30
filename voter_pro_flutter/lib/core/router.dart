// router.dart — no direct Flutter material import needed here
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:voter_pro_flutter/providers/auth_provider.dart';
import 'package:voter_pro_flutter/screens/splash_screen.dart';
import 'package:voter_pro_flutter/screens/login_screen.dart';
import 'package:voter_pro_flutter/screens/main_shell.dart';
import 'package:voter_pro_flutter/screens/reports_screen.dart';
import 'package:voter_pro_flutter/screens/search_screen.dart';
import 'package:voter_pro_flutter/screens/user_detail_screen.dart';
import 'package:voter_pro_flutter/screens/statistics_screen.dart';
import 'package:voter_pro_flutter/screens/settings_screen.dart';
import 'package:voter_pro_flutter/screens/user_management_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/address_wise_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/caste_wise_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/family_wise_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/house_number_wise_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/last_name_wise_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/nagar_wise_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/society_wise_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/education_wise_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/profession_wise_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/duplicate_voters_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/special_voters_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/family_slip_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/family_voting_list_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/family_member_slip_screen.dart';
import 'package:voter_pro_flutter/screens/survey_screen.dart';
import 'package:voter_pro_flutter/screens/survey_form_screen.dart';
import 'package:voter_pro_flutter/screens/ward_map_screen.dart';
import 'package:voter_pro_flutter/screens/query_screen.dart';
import 'package:voter_pro_flutter/screens/about_screen.dart';
import 'package:voter_pro_flutter/screens/scanner_screen.dart';
import 'package:voter_pro_flutter/screens/notification_screen.dart';

// ───────────────────────────────────────────────
// Route paths
// ───────────────────────────────────────────────
class AppRoutes {
  static const splash = '/';
  static const login = '/login';
  static const home = '/home'; // main shell with bottom nav
  static const reports = '/reports';
  static const search = '/search';
  static const userDetail = '/user-detail';
  static const survey = '/survey';
  static const surveyForm = '/survey-form';
  static const wardMap = '/map';
  static const query = '/query';
  static const about = '/about';
  static const scanner = '/scanner';
  static const notifications = '/notifications';

  // Group views
  static const addressWise = '/address-wise';
  static const casteWise = '/caste-wise';
  static const familyWise = '/family-wise';
  static const houseNumWise = '/house-number-wise';
  static const lastNameWise = '/last-name-wise';
  static const nagarWise = '/nagar-wise';
  static const societyWise = '/society-wise';
  static const educationWise = '/education-wise';
  static const professionWise = '/profession-wise';
  static const duplicateVoters = '/duplicate-voters';
  static const specialVoters = '/special-voters';
  static const familySlip = '/family-slip';
  static const familyVoting = '/family-voting-list';
  static const familyMemberSlip = '/family-member-slip';

  // App Menus
  static const statistics = '/statistics';
  static const settings = '/settings';
  static const userManagement = '/user-management';
}

// ───────────────────────────────────────────────
// Router provider
// ───────────────────────────────────────────────
final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    redirect: (context, state) {
      final isLoggedIn = authState.user != null;
      final isLoading = authState.isLoading;
      final isOnAuth = state.matchedLocation == AppRoutes.login;
      final isOnSplash = state.matchedLocation == AppRoutes.splash;

      if (isLoading) return null; // Wait for session restore
      if (isOnSplash) return null; // Always allow splash
      if (!isLoggedIn && !isOnAuth) return AppRoutes.login;
      if (isLoggedIn && isOnAuth) return AppRoutes.home;
      return null;
    },
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, __) => const SplashScreen()),
      GoRoute(path: AppRoutes.login, builder: (_, __) => const LoginScreen()),
      GoRoute(path: AppRoutes.home, builder: (_, __) => const MainShell()),
      GoRoute(
        path: AppRoutes.search,
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return SearchScreen(
            searchType: extra?['searchType'] as String? ?? '',
            title: extra?['title'] as String?,
            voters: extra?['voters'] as List<Map<String, dynamic>>?,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.reports,
        builder: (_, __) => const ReportsScreen(),
      ),
      GoRoute(
        path: AppRoutes.userDetail,
        builder: (_, state) {
          final voter = state.extra as Map<String, dynamic>;
          return UserDetailScreen(voter: voter);
        },
      ),
      GoRoute(path: AppRoutes.survey, builder: (_, __) => const SurveyScreen()),
      GoRoute(
        path: AppRoutes.surveyForm,
        builder: (_, state) {
          final voters = state.extra as List<Map<String, dynamic>>? ?? [];
          return SurveyFormScreen(voters: voters);
        },
      ),
      GoRoute(
        path: AppRoutes.wardMap,
        builder: (_, __) => const WardMapScreen(),
      ),
      GoRoute(path: AppRoutes.query, builder: (_, __) => const QueryScreen()),
      GoRoute(path: AppRoutes.about, builder: (_, __) => const AboutScreen()),
      GoRoute(
        path: AppRoutes.addressWise,
        builder: (_, __) => const AddressWiseScreen(),
      ),
      GoRoute(
        path: AppRoutes.casteWise,
        builder: (_, __) => const CasteWiseScreen(),
      ),
      GoRoute(
        path: AppRoutes.familyWise,
        builder: (_, __) => const FamilyWiseScreen(),
      ),
      GoRoute(
        path: AppRoutes.houseNumWise,
        builder: (_, __) => const HouseNumberWiseScreen(),
      ),
      GoRoute(
        path: AppRoutes.lastNameWise,
        builder: (_, __) => const LastNameWiseScreen(),
      ),
      GoRoute(
        path: AppRoutes.nagarWise,
        builder: (_, __) => const NagarWiseScreen(),
      ),
      GoRoute(
        path: AppRoutes.societyWise,
        builder: (_, __) => const SocietyWiseScreen(),
      ),
      GoRoute(
        path: AppRoutes.educationWise,
        builder: (_, __) => const EducationWiseScreen(),
      ),
      GoRoute(
        path: AppRoutes.professionWise,
        builder: (_, __) => const ProfessionWiseScreen(),
      ),
      GoRoute(
        path: AppRoutes.duplicateVoters,
        builder: (_, __) => const DuplicateVotersScreen(),
      ),
      GoRoute(
        path: AppRoutes.specialVoters,
        builder: (_, __) => const SpecialVotersScreen(),
      ),
      GoRoute(
        path: AppRoutes.familySlip,
        builder: (_, __) => const FamilySlipScreen(),
      ),
      GoRoute(
        path: AppRoutes.familyVoting,
        builder: (_, __) => const FamilyVotingListScreen(),
      ),
      GoRoute(
        path: AppRoutes.familyMemberSlip,
        builder: (_, __) => const FamilyMemberSlipScreen(),
      ),
      GoRoute(
        path: AppRoutes.statistics,
        builder: (_, __) => const StatisticsScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (_, __) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.userManagement,
        builder: (_, __) => const UserManagementScreen(),
      ),
      GoRoute(
        path: AppRoutes.scanner,
        builder: (_, __) => const ScannerScreen(),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (_, __) => const NotificationScreen(),
      ),
    ],
  );
});
