import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:voter_pro_flutter/core/app_features.dart';
import 'package:voter_pro_flutter/core/routes.dart';
export 'package:voter_pro_flutter/core/routes.dart';
import 'package:voter_pro_flutter/desktop/adaptive_shell.dart';
import 'package:voter_pro_flutter/providers/auth_provider.dart';
import 'package:voter_pro_flutter/providers/offline_sync_provider.dart';
import 'package:voter_pro_flutter/screens/offline_data_setup_screen.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/screens/about_screen.dart';
import 'package:voter_pro_flutter/screens/my_team_screen.dart';
import 'package:voter_pro_flutter/screens/booth_management/booth_management_screen.dart';
import 'package:voter_pro_flutter/screens/election_management/election_management_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/address_wise_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/booth_wise_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/caste_wise_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/duplicate_voters_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/education_wise_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/family_voting_list_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/family_wise_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/house_num_wise_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/last_name_wise_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/nagar_wise_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/profession_wise_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/society_wise_screen.dart';
import 'package:voter_pro_flutter/screens/group_views/special_voters_screen.dart';
import 'package:voter_pro_flutter/screens/notification_screen.dart';
import 'package:voter_pro_flutter/screens/query_screen.dart';
import 'package:voter_pro_flutter/screens/reports_screen.dart';
import 'package:voter_pro_flutter/screens/scanner_screen.dart';
import 'package:voter_pro_flutter/screens/search_screen.dart';
import 'package:voter_pro_flutter/screens/settings_screen.dart';
import 'package:voter_pro_flutter/screens/splash_screen.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';
import 'package:voter_pro_flutter/screens/statistics_screen.dart';
import 'package:voter_pro_flutter/screens/survey_form_screen.dart';
import 'package:voter_pro_flutter/screens/survey_screen.dart';
import 'package:voter_pro_flutter/screens/user_detail_screen.dart';
import 'package:voter_pro_flutter/screens/user_management_screen.dart';
import 'package:voter_pro_flutter/screens/ward_map_screen.dart';

CustomTransitionPage<void> _slidePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 280),
    reverseTransitionDuration: const Duration(milliseconds: 240),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final slideIn = Tween<Offset>(
        begin: const Offset(1.0, 0.0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));

      final slideOut = Tween<Offset>(
        begin: Offset.zero,
        end: const Offset(-0.25, 0.0),
      ).animate(CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeOutCubic));

      return SlideTransition(
        position: slideOut,
        child: SlideTransition(position: slideIn, child: child),
      );
    },
  );
}

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    _authSub = ref.listen<AuthState>(authProvider, (_, _) {
      notifyListeners();
    });
    _offlineSub = ref.listen<OfflineSyncState>(offlineSyncProvider, (prev, next) {
      if (prev?.isReady != next.isReady ||
          prev?.hasCheckedLocal != next.hasCheckedLocal ||
          prev?.tenantId != next.tenantId) {
        notifyListeners();
      }
    });
  }

  late final ProviderSubscription<AuthState> _authSub;
  late final ProviderSubscription<OfflineSyncState> _offlineSub;

  @override
  void dispose() {
    _authSub.close();
    _offlineSub.close();
    super.dispose();
  }
}

// ───────────────────────────────────────────────
// Router provider
// ───────────────────────────────────────────────
final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final isLoggedIn = authState.user != null;
      final isLoading = authState.isLoading;
      final isOnAuth = state.matchedLocation == AppRoutes.login;
      final isOnSplash = state.matchedLocation == AppRoutes.splash;
      final isOnOfflineSetup = state.matchedLocation == AppRoutes.offlineSetup;

      if (isLoading) return null;
      if (isOnSplash) return null;
      if (!isLoggedIn && !isOnAuth) return AppRoutes.login;

      if (isLoggedIn) {
        final offlineState = ref.read(offlineSyncProvider);
        final mustDownloadFirst =
            !offlineState.hasCheckedLocal || !offlineState.isReady;
        if (mustDownloadFirst) {
          return isOnOfflineSetup ? null : AppRoutes.offlineSetup;
        }
        if (isOnOfflineSetup) {
          return AppRoutes.home;
        }
        if (isOnAuth) return AppRoutes.home;

        final activeTenant = ref.read(activeTenantProvider);
        if (activeTenant != null) {
          final loc = state.matchedLocation;
          if (loc == AppRoutes.myTeam && !activeTenant.canManageMembers) {
            return AppRoutes.home;
          }
          if (loc != AppRoutes.home &&
              loc != AppRoutes.login &&
              loc != AppRoutes.splash &&
              loc != AppRoutes.offlineSetup &&
              loc != AppRoutes.myTeam) {
            final extra = state.extra is Map<String, dynamic>
                ? state.extra as Map<String, dynamic>
                : null;
            if (loc == AppRoutes.search &&
                extra?['searchType'] != null &&
                activeTenant.hasFeature('reports')) {
              return null;
            }
            if (loc == AppRoutes.userDetail &&
                (activeTenant.hasFeature('search') ||
                    activeTenant.hasFeature('reports') ||
                    activeTenant.hasFeature('family_wise'))) {
              return null;
            }
            final featureKey = AppFeatureCatalog.featureKeyForMobileRoute(loc);
            if (featureKey != null && !activeTenant.hasFeature(featureKey)) {
              return AppRoutes.home;
            }
          }
        }
      }
      return null;
    },
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: AppRoutes.login, builder: (_, _) => const AdaptiveLoginScreen()),
      GoRoute(
        path: AppRoutes.offlineSetup,
        builder: (_, _) => const OfflineDataSetupScreen(),
      ),
      GoRoute(path: AppRoutes.home, builder: (_, _) => const AdaptiveShell()),
      GoRoute(
        path: AppRoutes.search,
        pageBuilder: (_, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return _slidePage(
            state,
            SearchScreen(
              searchType: extra?['searchType'] as String? ?? '',
              title: extra?['title'] as String?,
              voters: extra?['voters'] as List<Map<String, dynamic>>?,
              initialFilters:
                  (extra?['filters'] ?? extra?['initialFilters'])
                      as AdvancedSearchFilters?,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.reports,
        pageBuilder: (_, state) => _slidePage(state, const ReportsScreen()),
      ),
      GoRoute(
        path: AppRoutes.userDetail,
        redirect: (_, state) =>
            state.extra is Map<String, dynamic> ? null : AppRoutes.home,
        pageBuilder: (_, state) {
          final voter = state.extra as Map<String, dynamic>;
          return _slidePage(state, UserDetailScreen(voter: voter));
        },
      ),
      GoRoute(
        path: AppRoutes.survey,
        pageBuilder: (_, state) => _slidePage(state, const SurveyScreen()),
      ),
      GoRoute(
        path: AppRoutes.surveyForm,
        pageBuilder: (_, state) {
          final voters = state.extra as List<Map<String, dynamic>>? ?? [];
          return _slidePage(state, SurveyFormScreen(voters: voters));
        },
      ),
      GoRoute(
        path: AppRoutes.wardMap,
        pageBuilder: (_, state) => _slidePage(state, const WardMapScreen()),
      ),
      GoRoute(
        path: AppRoutes.query,
        pageBuilder: (_, state) => _slidePage(state, const QueryScreen()),
      ),
      GoRoute(
        path: AppRoutes.about,
        pageBuilder: (_, state) => _slidePage(state, const AboutScreen()),
      ),
      GoRoute(
        path: AppRoutes.addressWise,
        pageBuilder: (_, state) => _slidePage(state, const AddressWiseScreen()),
      ),
      GoRoute(
        path: AppRoutes.casteWise,
        pageBuilder: (_, state) => _slidePage(state, const CasteWiseScreen()),
      ),
      GoRoute(
        path: AppRoutes.familyWise,
        pageBuilder: (_, state) => _slidePage(state, const FamilyWiseScreen()),
      ),
      GoRoute(
        path: AppRoutes.boothWise,
        pageBuilder: (_, state) => _slidePage(state, const BoothWiseScreen()),
      ),
      GoRoute(
        path: AppRoutes.houseNumWise,
        pageBuilder: (_, state) => _slidePage(state, const HouseNumWiseScreen()),
      ),
      GoRoute(
        path: AppRoutes.lastNameWise,
        pageBuilder: (_, state) => _slidePage(state, const LastNameWiseScreen()),
      ),
      GoRoute(
        path: AppRoutes.nagarWise,
        pageBuilder: (_, state) => _slidePage(state, const NagarWiseScreen()),
      ),
      GoRoute(
        path: AppRoutes.societyWise,
        pageBuilder: (_, state) => _slidePage(state, const SocietyWiseScreen()),
      ),
      GoRoute(
        path: AppRoutes.educationWise,
        pageBuilder: (_, state) => _slidePage(state, const EducationWiseScreen()),
      ),
      GoRoute(
        path: AppRoutes.professionWise,
        pageBuilder: (_, state) => _slidePage(state, const ProfessionWiseScreen()),
      ),
      GoRoute(
        path: AppRoutes.duplicateVoters,
        pageBuilder: (_, state) => _slidePage(state, const DuplicateVotersScreen()),
      ),
      GoRoute(
        path: AppRoutes.specialVoters,
        pageBuilder: (_, state) => _slidePage(state, const SpecialVotersScreen()),
      ),
      GoRoute(
        path: AppRoutes.familyVoting,
        pageBuilder: (_, state) => _slidePage(state, const FamilyVotingListScreen()),
      ),
      GoRoute(
        path: AppRoutes.boothManagement,
        pageBuilder: (_, state) => _slidePage(state, const BoothManagementScreen()),
      ),
      GoRoute(
        path: AppRoutes.electionManagement,
        pageBuilder: (_, state) => _slidePage(state, const ElectionManagementScreen()),
      ),
      GoRoute(
        path: AppRoutes.statistics,
        pageBuilder: (_, state) => _slidePage(state, const StatisticsScreen()),
      ),
      GoRoute(
        path: AppRoutes.settings,
        pageBuilder: (_, state) => _slidePage(state, const SettingsScreen()),
      ),
      GoRoute(
        path: AppRoutes.myTeam,
        pageBuilder: (_, state) => _slidePage(state, const MyTeamScreen()),
      ),
      GoRoute(
        path: AppRoutes.userManagement,
        pageBuilder: (_, state) => _slidePage(state, const UserManagementScreen()),
      ),
      GoRoute(
        path: AppRoutes.scanner,
        pageBuilder: (_, state) => _slidePage(state, const ScannerScreen()),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        pageBuilder: (_, state) => _slidePage(state, const NotificationScreen()),
      ),
    ],
  );

  ref.onDispose(() {
    refreshNotifier.dispose();
    router.dispose();
  });

  return router;
});
