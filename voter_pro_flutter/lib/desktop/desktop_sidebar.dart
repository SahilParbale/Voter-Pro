import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/routes.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/auth_provider.dart';
import 'package:voter_pro_flutter/providers/desktop_nav_provider.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';

class _NavItem {
  final String key;
  final String label;
  final IconData icon;

  const _NavItem({
    required this.key,
    required this.label,
    required this.icon,
  });
}

class DesktopSidebar extends ConsumerStatefulWidget {
  final bool isCollapsed;
  final VoidCallback onToggleCollapse;

  const DesktopSidebar({
    super.key,
    required this.isCollapsed,
    required this.onToggleCollapse,
  });

  @override
  ConsumerState<DesktopSidebar> createState() => _DesktopSidebarState();
}

class _DesktopSidebarState extends ConsumerState<DesktopSidebar> {
  bool _fieldGroupOpen = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final navState = ref.watch(desktopNavProvider);
    final activeKey = navState.activeKey;
    final user = ref.watch(authProvider).user;
    final activeTenant = ref.watch(activeTenantProvider);
    bool canSee(String key) => activeTenant?.hasFeature(key) ?? true;

    final primaryItems = [
      _NavItem(key: 'dashboard', label: l10n.dashboard_title, icon: Icons.dashboard_rounded),
      _NavItem(key: 'reports', label: l10n.dashboard_reports, icon: Icons.insert_chart_rounded),
      _NavItem(key: 'search', label: l10n.dashboard_search, icon: Icons.person_search_rounded),
      _NavItem(key: 'booth_management', label: l10n.dashboard_boothMgt, icon: Icons.how_to_vote_rounded),
      _NavItem(key: 'election_management', label: l10n.dashboard_electionMgt, icon: Icons.ballot_rounded),
      _NavItem(key: 'statistics', label: l10n.dashboard_statistics, icon: Icons.pie_chart_rounded),
      _NavItem(key: 'users', label: l10n.dashboard_users, icon: Icons.group_rounded),
      if (activeTenant?.canManageMembers ?? false)
        _NavItem(
          key: 'my_team',
          label: l10n.team_title,
          icon: Icons.admin_panel_settings_rounded,
        ),
    ].where((item) => item.key == 'my_team' || canSee(item.key)).toList();

    final fieldItems = [
      _NavItem(key: 'survey', label: l10n.dashboard_survey, icon: Icons.assignment_outlined),
      _NavItem(key: 'ward_map', label: l10n.dashboard_map, icon: Icons.map_outlined),
      _NavItem(key: 'family_wise', label: l10n.reports_familyWise, icon: Icons.family_restroom_rounded),
      _NavItem(key: 'family_slip', label: l10n.reports_familySlip, icon: Icons.receipt_long_outlined),
      _NavItem(key: 'family_member_slip', label: l10n.reports_familyMemberSlip, icon: Icons.receipt_outlined),
      _NavItem(key: 'family_voting', label: l10n.reports_familyVoting, icon: Icons.how_to_vote_outlined),
    ].where((item) => canSee(item.key)).toList();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: widget.isCollapsed ? 76 : 272,
      clipBehavior: Clip.hardEdge,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: AppTheme.lightBorder, width: 1)),
      ),
      child: Column(
        children: [
          _buildBrandHeader(l10n),
          if (!widget.isCollapsed) _buildTenantSwitcher(),
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(
                horizontal: widget.isCollapsed ? 10 : 12,
                vertical: 14,
              ),
              children: [
                ...primaryItems.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: _buildNavItem(
                      item: item,
                      isActive: activeKey == item.key,
                      isTopLevel: true,
                    ),
                  ),
                ),
                if (fieldItems.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _buildNavGroup(
                    title: l10n.desktop_fieldFamily,
                    icon: Icons.layers_outlined,
                    items: fieldItems,
                    activeKey: activeKey,
                    isOpen: _fieldGroupOpen,
                    onToggle: () => setState(() => _fieldGroupOpen = !_fieldGroupOpen),
                  ),
                ],
              ],
            ),
          ),
          _buildFooter(
            user,
            l10n,
            activeKey == 'settings' || activeKey == 'my_team',
            showSettings: canSee('settings'),
          ),
        ],
      ),
    );
  }

  Widget _buildBrandHeader(AppLocalizations l10n) {
    return Container(
      height: 68,
      padding: EdgeInsets.symmetric(horizontal: widget.isCollapsed ? 12 : 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.lightBorder)),
      ),
      child: Row(
        mainAxisAlignment:
            widget.isCollapsed ? MainAxisAlignment.center : MainAxisAlignment.spaceBetween,
        children: [
          if (!widget.isCollapsed) ...[
            Expanded(
              child: InkWell(
                onTap: () => ref.read(desktopNavProvider.notifier).resetToDashboard(),
                borderRadius: BorderRadius.circular(10),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        'assets/images/app_icon.png',
                        width: 36,
                        height: 36,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.appName.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.inkPrimary,
                              letterSpacing: 0.4,
                            ),
                          ),
                          Text(
                            l10n.desktop_portal,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              onPressed: widget.onToggleCollapse,
              icon: const Icon(Icons.menu_open_rounded, size: 20, color: AppTheme.inkMuted),
              tooltip: l10n.desktop_collapseSidebar,
            ),
          ] else
            Tooltip(
              message: l10n.desktop_expandSidebar,
              child: InkWell(
                onTap: widget.onToggleCollapse,
                borderRadius: BorderRadius.circular(10),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    'assets/images/app_icon.png',
                    width: 38,
                    height: 38,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTenantSwitcher() {
    final tenantState = ref.watch(tenantManagerProvider);
    final active = tenantState.activeTenant;
    if (active == null) return const SizedBox.shrink();

    final available = tenantState.availableTenants;
    final hasMultiple = available.length > 1;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: AppTheme.brand50,
        border: Border(bottom: BorderSide(color: AppTheme.lightBorder)),
      ),
      child: hasMultiple
          ? DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: active.tenantId,
                isExpanded: true,
                isDense: true,
                icon: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: AppTheme.brand100,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.unfold_more_rounded,
                    size: 15,
                    color: AppTheme.primaryDark,
                  ),
                ),
                dropdownColor: AppTheme.lightSurface,
                elevation: 4,
                borderRadius: BorderRadius.circular(14),
                items: available.map((t) {
                  return DropdownMenuItem<String>(
                    value: t.tenantId,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          t.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.inkPrimary,
                          ),
                        ),
                        Text(
                          t.role.toUpperCase(),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.primaryDark,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (nextId) async {
                  if (nextId == null || nextId == active.tenantId) return;
                  await ref.read(tenantManagerProvider.notifier).switchTenant(nextId);
                  ref.read(desktopNavProvider.notifier).resetToDashboard();
                },
              ),
            )
          : Row(
              children: [
                const Icon(
                  Icons.apartment_rounded,
                  size: 16,
                  color: AppTheme.primaryDark,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    active.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.inkPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppTheme.brand200),
                  ),
                  child: Text(
                    active.role.toUpperCase(),
                    style: GoogleFonts.inter(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryDark,
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildNavItem({
    required _NavItem item,
    required bool isActive,
    bool isTopLevel = false,
  }) {
    final tile = InkWell(
      onTap: () => ref.read(desktopNavProvider.notifier).setScreen(item.key),
      borderRadius: BorderRadius.circular(10),
      hoverColor: AppTheme.brand50,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(
          horizontal: widget.isCollapsed ? 0 : 12,
          vertical: 9,
        ),
        decoration: BoxDecoration(
          color: isActive ? AppTheme.primaryDark : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment:
              widget.isCollapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
          children: [
            Icon(
              item.icon,
              size: 19,
              color: isActive ? Colors.white : AppTheme.inkMuted,
            ),
            if (!widget.isCollapsed) ...[
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: isActive
                        ? FontWeight.w500
                        : (isTopLevel ? FontWeight.w500 : FontWeight.w400),
                    color: isActive ? Colors.white : AppTheme.inkSecondary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (widget.isCollapsed) {
      return Tooltip(message: item.label, child: tile);
    }
    return tile;
  }

  Widget _buildNavGroup({
    required String title,
    required IconData icon,
    required List<_NavItem> items,
    required String activeKey,
    required bool isOpen,
    required VoidCallback onToggle,
  }) {
    final hasActiveChild = items.any((i) => i.key == activeKey);

    if (widget.isCollapsed) {
      return Tooltip(
        message: title,
        child: InkWell(
          onTap: () {
            if (!isOpen) onToggle();
            widget.onToggleCollapse();
          },
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: hasActiveChild ? AppTheme.brand50 : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 20,
              color: hasActiveChild ? AppTheme.primaryDark : AppTheme.inkMuted,
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(10),
          hoverColor: AppTheme.surfaceSubtle,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: hasActiveChild ? AppTheme.primaryDark : AppTheme.inkMuted,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: hasActiveChild ? FontWeight.w600 : FontWeight.w500,
                      color: hasActiveChild ? AppTheme.primaryDark : AppTheme.inkPrimary,
                    ),
                  ),
                ),
                AnimatedRotation(
                  turns: isOpen ? 0.25 : 0.0,
                  duration: const Duration(milliseconds: 180),
                  child: const Icon(
                    Icons.keyboard_arrow_right_rounded,
                    size: 18,
                    color: AppTheme.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (isOpen)
          Padding(
            padding: const EdgeInsets.only(left: 14, top: 2, bottom: 4),
            child: Container(
              decoration: const BoxDecoration(
                border: Border(left: BorderSide(color: AppTheme.lightBorder, width: 1.5)),
              ),
              padding: const EdgeInsets.only(left: 8),
              child: Column(
                children: items
                    .map(
                      (item) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 1.5),
                        child: _buildNavItem(
                          item: item,
                          isActive: activeKey == item.key,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFooter(
    AppUser? user,
    AppLocalizations l10n,
    bool isSettingsActive, {
    bool showSettings = true,
  }) {
    final name = (user?.name.trim().isNotEmpty ?? false)
        ? L10nFormat.digits(context, user!.name.trim())
        : l10n.dashboard_officialUser;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'A';
    final subLabel = (user?.mobileNumber.trim().isNotEmpty ?? false)
        ? L10nFormat.digits(context, user!.mobileNumber.trim())
        : l10n.desktop_administrator;

    return Container(
      padding: EdgeInsets.all(widget.isCollapsed ? 10 : 14),
      decoration: const BoxDecoration(
        color: AppTheme.surfaceSubtle,
        border: Border(top: BorderSide(color: AppTheme.lightBorder)),
      ),
      child: widget.isCollapsed
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showSettings)
                  IconButton(
                    tooltip: l10n.dashboard_settings,
                    onPressed: () =>
                        ref.read(desktopNavProvider.notifier).setScreen('settings'),
                    icon: Icon(
                      isSettingsActive ? Icons.settings_rounded : Icons.settings_outlined,
                      color: isSettingsActive ? AppTheme.primaryDark : AppTheme.inkSecondary,
                      size: 20,
                    ),
                  ),
                IconButton(
                  tooltip: l10n.dashboard_logout,
                  onPressed: () => _confirmLogout(l10n),
                  icon: const Icon(Icons.logout_rounded, color: AppTheme.errorColor, size: 20),
                ),
              ],
            )
          : Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppTheme.brand100,
                  foregroundColor: AppTheme.primaryDark,
                  child: Text(
                    initial,
                    style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.inkPrimary,
                        ),
                      ),
                      Text(
                        subLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: AppTheme.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (showSettings)
                  IconButton(
                    tooltip: l10n.dashboard_settings,
                    onPressed: () =>
                        ref.read(desktopNavProvider.notifier).setScreen('settings'),
                    style: isSettingsActive
                        ? IconButton.styleFrom(
                            backgroundColor: AppTheme.brand100,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          )
                        : null,
                    icon: Icon(
                      isSettingsActive ? Icons.settings_rounded : Icons.settings_outlined,
                      size: 18,
                      color: isSettingsActive ? AppTheme.primaryDark : AppTheme.inkSecondary,
                    ),
                  ),
                IconButton(
                  tooltip: l10n.dashboard_logout,
                  onPressed: () => _confirmLogout(l10n),
                  icon: const Icon(Icons.logout_rounded, size: 18, color: AppTheme.errorColor),
                ),
              ],
            ),
    );
  }

  Future<void> _confirmLogout(AppLocalizations l10n) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.dashboard_logout),
        content: Text(l10n.dashboard_logoutConfirm(l10n.appName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.common_cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.dashboard_logout),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authProvider.notifier).logout();
      if (mounted) context.go(AppRoutes.login);
    }
  }
}
