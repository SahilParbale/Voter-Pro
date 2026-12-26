import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/desktop/desktop_command_palette.dart';
import 'package:voter_pro_flutter/desktop/desktop_dashboard_view.dart';
import 'package:voter_pro_flutter/desktop/desktop_header.dart';
import 'package:voter_pro_flutter/desktop/desktop_reports_view.dart';
import 'package:voter_pro_flutter/desktop/desktop_search_view.dart';
import 'package:voter_pro_flutter/desktop/desktop_sidebar.dart';
import 'package:voter_pro_flutter/providers/desktop_nav_provider.dart';
import 'package:voter_pro_flutter/screens/about_screen.dart';
import 'package:voter_pro_flutter/screens/booth_management/booth_management_screen.dart';
import 'package:voter_pro_flutter/screens/election_management/election_management_screen.dart';
import 'package:voter_pro_flutter/screens/my_team_screen.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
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
import 'package:voter_pro_flutter/screens/scanner_screen.dart';
import 'package:voter_pro_flutter/screens/settings_screen.dart';
import 'package:voter_pro_flutter/screens/statistics_screen.dart';
import 'package:voter_pro_flutter/screens/survey_screen.dart';
import 'package:voter_pro_flutter/screens/user_management_screen.dart';
import 'package:voter_pro_flutter/screens/ward_map_screen.dart';

class DesktopScaffold extends ConsumerStatefulWidget {
  const DesktopScaffold({super.key});

  @override
  ConsumerState<DesktopScaffold> createState() => _DesktopScaffoldState();
}

class _DesktopScaffoldState extends ConsumerState<DesktopScaffold> {
  bool _isSidebarCollapsed = false;
  bool _manualCollapse = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final w = MediaQuery.sizeOf(context).width;
    if (!_manualCollapse) {
      if (w < 1100 && !_isSidebarCollapsed) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _isSidebarCollapsed = true);
        });
      } else if (w >= 1200 && _isSidebarCollapsed) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _isSidebarCollapsed = false);
        });
      }
    }
  }

  void _openCommandPalette() {
    DesktopCommandPalette.show(context, (key, {searchType, title}) {
      ref.read(desktopNavProvider.notifier).setScreen(
            key,
            searchType: searchType,
            title: title,
          );
    });
  }

  Widget _buildActiveView(DesktopScreenState navState) {
    switch (navState.activeKey) {
      case 'dashboard':
        return const DesktopDashboardView();
      case 'reports':
        return const DesktopReportsView();
      case 'search':
        return DesktopSearchView(
          key: ValueKey(
            '${navState.searchType}-${navState.title}-${navState.preloadedVoters?.length ?? 0}-${navState.initialFilters?.cacheKeySignature() ?? ''}',
          ),
          searchType: navState.searchType ?? '',
          title: navState.title,
          voters: navState.preloadedVoters,
          initialFilters: navState.initialFilters,
        );
      case 'booth_management':
        return const BoothManagementScreen();
      case 'election_management':
        return const ElectionManagementScreen();
      case 'statistics':
        return const StatisticsScreen();
      case 'users':
        return const UserManagementScreen();
      case 'settings':
        return const SettingsScreen();
      case 'survey':
        return const SurveyScreen();
      case 'query':
        return const QueryScreen();
      case 'ward_map':
        return const WardMapScreen();
      case 'about':
        return const AboutScreen();
      case 'my_team':
        return const MyTeamScreen();
      case 'notifications':
        return const NotificationScreen();
      case 'scanner':
        return const ScannerScreen();
      case 'booth_wise':
        return const BoothWiseScreen();
      case 'address_wise':
        return const AddressWiseScreen();
      case 'house_num_wise':
        return const HouseNumWiseScreen();
      case 'nagar_wise':
        return const NagarWiseScreen();
      case 'society_wise':
        return const SocietyWiseScreen();
      case 'caste_wise':
        return const CasteWiseScreen();
      case 'education_wise':
        return const EducationWiseScreen();
      case 'profession_wise':
        return const ProfessionWiseScreen();
      case 'last_name_wise':
        return const LastNameWiseScreen();
      case 'duplicate_voters':
        return const DuplicateVotersScreen();
      case 'special_voters':
        return const SpecialVotersScreen();
      case 'family_wise':
        return const FamilyWiseScreen();
      case 'family_voting':
        return const FamilyVotingListScreen();
      default:
        return const DesktopDashboardView();
    }
  }

  @override
  Widget build(BuildContext context) {
    final navState = ref.watch(desktopNavProvider);
    final activeTenant = ref.watch(activeTenantProvider);
    final activeTenantId = ref.watch(activeTenantIdProvider);
    final tenantEpoch = ref.watch(tenantEpochProvider);

    final isPermitted = activeTenant == null ||
        (navState.activeKey == 'my_team'
            ? activeTenant.canManageMembers
            : (navState.activeKey == 'search' && navState.searchType != null
                ? (activeTenant.hasFeature('reports') ||
                    activeTenant.hasFeature('search'))
                : activeTenant.hasFeature(navState.activeKey)));
    final fallbackKey = activeTenant?.firstAllowedFeatureKey() ?? 'dashboard';
    final effectiveNavState = isPermitted
        ? navState
        : DesktopScreenState(activeKey: fallbackKey);

    if (!isPermitted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(desktopNavProvider.notifier).setScreen(fallbackKey);
      });
    }

    final canGoBack =
        effectiveNavState.activeKey != fallbackKey ||
        ref.read(desktopNavProvider.notifier).canGoBack;

    return PopScope(
      canPop: !canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        ref.read(desktopNavProvider.notifier).goBack();
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyK, control: true): _openCommandPalette,
          const SingleActivator(LogicalKeyboardKey.keyK, meta: true): _openCommandPalette,
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: AppTheme.lightBg,
            body: Row(
              children: [
                DesktopSidebar(
                  isCollapsed: _isSidebarCollapsed,
                  onToggleCollapse: () {
                    setState(() {
                      _manualCollapse = true;
                      _isSidebarCollapsed = !_isSidebarCollapsed;
                    });
                  },
                ),
                Expanded(
                  child: Column(
                    children: [
                      DesktopHeader(onOpenCommandPalette: _openCommandPalette),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          switchInCurve: Curves.easeOut,
                          layoutBuilder: (currentChild, previousChildren) {
                            return Stack(
                              alignment: Alignment.topLeft,
                              fit: StackFit.expand,
                              children: <Widget>[
                                ...previousChildren,
                                ?currentChild,
                              ],
                            );
                          },
                          child: KeyedSubtree(
                            key: ValueKey(
                              '$activeTenantId-$tenantEpoch-${effectiveNavState.activeKey}-${effectiveNavState.searchType}-${effectiveNavState.title}-${effectiveNavState.preloadedVoters?.length ?? 0}-${effectiveNavState.initialFilters?.cacheKeySignature() ?? ''}',
                            ),
                            child: _buildActiveView(effectiveNavState),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
