import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
import 'package:voter_pro_flutter/widgets/party_workers_dialog.dart';

class UserManagementScreen extends ConsumerStatefulWidget {
  const UserManagementScreen({super.key});

  @override
  ConsumerState<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends ConsumerState<UserManagementScreen> {
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _admins = [];
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchAdmins();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchAdmins({bool forceRefresh = false}) async {
    final epoch = ref.read(tenantEpochProvider);
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final rawList = await ref
          .read(voterServiceProvider)
          .getTenantMemberDirectory(forceRefresh: forceRefresh);
      if (!mounted || epoch != ref.read(tenantEpochProvider)) return;

      final normalized = rawList.map((m) {
        final displayName =
            (m['display_name'] ?? m['full_name'] ?? m['name'] ?? '').toString().trim();
        final contact = (m['mobile_number'] ?? m['email'] ?? m['role'] ?? '').toString();
        return <String, dynamic>{
          ...m,
          'name': displayName.isNotEmpty ? displayName : (m['email']?.toString() ?? 'Member'),
          'mobile_number': contact,
          'last_login': m['last_login_at'] ?? m['last_login'],
        };
      }).toList();

      setState(() {
        _admins = normalized;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted && epoch == ref.read(tenantEpochProvider)) {
        setState(() {
          _isLoading = false;
          _error = e.toString();
        });
      }
    }
  }

  void _showPermissionsDialog(Map<String, dynamic> user, AppLocalizations l10n) {
    final permState = <String, bool>{
      l10n.users_permDashboard: true,
      l10n.users_permReport: true,
      l10n.users_permUserMgmt: true,
      l10n.users_permSurvey: true,
      l10n.users_permExport: true,
      l10n.users_permSettings: true,
    };

    final isDesktop = DesktopResponsive.isDesktopMode(context);

    Widget buildPermissionsBody(BuildContext dialogContext, StateSetter setModalState) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.users_permissionsTitle,
                  style: GoogleFonts.inter(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.inkPrimary,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, color: AppTheme.inkMuted),
                onPressed: () => Navigator.pop(dialogContext),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.brand50,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.brand100),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppTheme.primaryDark,
                  foregroundColor: Colors.white,
                  child: Text(
                    (user['name']?.toString() ?? 'U').isNotEmpty
                        ? user['name'].toString()[0].toUpperCase()
                        : 'U',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user['name']?.toString() ?? l10n.users_unknownUser,
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.inkPrimary,
                        ),
                      ),
                      Text(
                        L10nFormat.digits(
                          context,
                          user['mobile_number']?.toString() ?? '',
                        ),
                        style: GoogleFonts.inter(
                          color: AppTheme.inkMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            l10n.users_availablePermissions,
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w500,
              fontSize: 14,
              color: AppTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 8),
          ...permState.entries.map((entry) {
            return CheckboxListTile(
              title: Text(
                entry.key,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.inkPrimary,
                ),
              ),
              value: entry.value,
              activeColor: AppTheme.primaryDark,
              onChanged: (v) {
                setModalState(() => permState[entry.key] = v ?? false);
              },
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              dense: true,
            );
          }),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(l10n.common_cancel),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.users_permissionsSaved)),
                    );
                  },
                  child: Text(l10n.common_save),
                ),
              ),
            ],
          ),
        ],
      );
    }

    if (isDesktop) {
      final desktopMaxWidth = DesktopResponsive.of(context).maxDialogWidth(480);
      showDialog(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: StatefulBuilder(
            builder: (ctx, setModalState) => ConstrainedBox(
              constraints: BoxConstraints(maxWidth: desktopMaxWidth),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: SingleChildScrollView(
                  child: buildPermissionsBody(ctx, setModalState),
                ),
              ),
            ),
          ),
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.65,
              minChildSize: 0.45,
              maxChildSize: 0.9,
              builder: (context, scrollController) {
                return ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: AppTheme.lightBorder,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    buildPermissionsBody(context, setModalState),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(tenantEpochProvider, (prev, next) {
      if (prev != null && prev != next && mounted) {
        setState(() => _admins = []);
        _fetchAdmins();
      }
    });

    final l10n = AppLocalizations.of(context)!;
    final r = DesktopResponsive.of(context);

    final filteredAdmins = _admins.where((admin) {
      final name = admin['name']?.toString().toLowerCase() ?? '';
      final mobile = admin['mobile_number']?.toString() ?? '';
      final query =
          L10nFormat.normalizeAsciiDigits(_searchQuery).trim().toLowerCase();
      return name.contains(query) || mobile.contains(query);
    }).toList();

    if (r.isDesktop) {
      return Padding(
        padding: r.screenPadding,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1360),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final searchWidth =
                          constraints.maxWidth < 680 ? constraints.maxWidth : 340.0;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          SizedBox(
                            width: searchWidth,
                            child: AppSearchBar(
                              controller: _searchCtrl,
                              hintText: l10n.users_searchPlaceholder,
                              hasText: _searchQuery.isNotEmpty,
                              onChanged: (val) => setState(() => _searchQuery = val),
                              onClear: () => setState(() => _searchQuery = ''),
                            ),
                          ),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => showPartyWorkersDialog(context, ref),
                                icon: const Icon(Icons.groups_rounded, size: 17),
                                label: const Text('Party Workers'),
                              ),
                              AppStatusPill(
                                label: l10n.users_authorizedCount(
                                  L10nFormat.number(context, filteredAdmins.length),
                                ),
                                color: AppTheme.primaryDark,
                                icon: Icons.verified_user_outlined,
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: _isLoading
                      ? const AppListShimmer(itemCount: 4, cardHeight: 150)
                      : _error != null
                          ? AppErrorState(
                              message: l10n.users_error,
                              onRetry: () => _fetchAdmins(forceRefresh: true),
                              retryLabel: l10n.common_retry,
                            )
                          : filteredAdmins.isEmpty
                              ? AppEmptyState(
                                  icon: Icons.people_outline_rounded,
                                  title: l10n.users_noUsersFound,
                                  subtitle: l10n.users_noMatchSubtitle,
                                )
                              : LayoutBuilder(
                                  builder: (_, constraints) {
                                    final cols = constraints.maxWidth < 740
                                        ? 1
                                        : (constraints.maxWidth < 1080 ? 2 : 3);
                                    return GridView.builder(
                                      itemCount: filteredAdmins.length,
                                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: cols,
                                        crossAxisSpacing: 14,
                                        mainAxisSpacing: 14,
                                        mainAxisExtent: 222,
                                      ),
                                      itemBuilder: (_, index) =>
                                          _buildAdminCard(filteredAdmins[index], l10n),
                                    );
                                  },
                                ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            title: l10n.dashboard_users,
            subtitle: l10n.users_subtitle,
            actions: [
              AppHeaderActionButton(
                icon: Icons.groups_rounded,
                tooltip: 'Party Workers',
                onTap: () => showPartyWorkersDialog(context, ref),
              ),
              const SizedBox(width: 8),
              AppHeaderActionButton(
                icon: Icons.refresh_rounded,
                tooltip: l10n.common_refresh,
                onTap: () => _fetchAdmins(forceRefresh: true),
              ),
            ],
            bottom: AppSearchBar(
              controller: _searchCtrl,
              hintText: l10n.users_searchPlaceholder,
              hasText: _searchQuery.isNotEmpty,
              onChanged: (val) => setState(() => _searchQuery = val),
              onClear: () => setState(() => _searchQuery = ''),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppTheme.pagePadding, 14, AppTheme.pagePadding, 8),
            child: Row(
              children: [
                AppStatusPill(
                  label: l10n.users_authorizedCount(
                    L10nFormat.number(context, filteredAdmins.length),
                  ),
                  color: AppTheme.primaryDark,
                  icon: Icons.verified_user_outlined,
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const AppListShimmer(itemCount: 5, cardHeight: 150)
                : _error != null
                    ? AppErrorState(
                        message: l10n.users_error,
                        onRetry: _fetchAdmins,
                        retryLabel: l10n.common_retry,
                      )
                    : filteredAdmins.isEmpty
                        ? AppEmptyState(
                            icon: Icons.people_outline_rounded,
                            title: l10n.users_noUsersFound,
                            subtitle: l10n.users_noMatchSubtitle,
                          )
                        : RefreshIndicator(
                            color: AppTheme.primaryDark,
                            onRefresh: () => _fetchAdmins(forceRefresh: true),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                if (constraints.maxWidth >= 620) {
                                  return GridView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                      AppTheme.pagePadding,
                                      4,
                                      AppTheme.pagePadding,
                                      24,
                                    ),
                                    itemCount: filteredAdmins.length,
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      crossAxisSpacing: 12,
                                      mainAxisSpacing: 12,
                                      mainAxisExtent: 222,
                                    ),
                                    itemBuilder: (context, index) =>
                                        _buildAdminCard(filteredAdmins[index], l10n),
                                  );
                                }
                                return ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(
                                    AppTheme.pagePadding,
                                    4,
                                    AppTheme.pagePadding,
                                    24,
                                  ),
                                  itemCount: filteredAdmins.length,
                                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                                  itemBuilder: (context, index) =>
                                      _buildAdminCard(filteredAdmins[index], l10n),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminCard(Map<String, dynamic> admin, AppLocalizations l10n) {
    final name = admin['name']?.toString() ?? l10n.users_unknown;
    final mobile = L10nFormat.digits(
      context,
      admin['mobile_number']?.toString() ?? '-',
    );
    final email = admin['email']?.toString();
    final displayEmail = (email != null && email.trim().isNotEmpty)
        ? L10nFormat.digits(context, email)
        : l10n.users_notProvided;
    final lastLoginStr = admin['last_login']?.toString();

    String formattedDate = '-';
    if (lastLoginStr != null) {
      try {
        final dt = DateTime.parse(lastLoginStr).toLocal();
        formattedDate = L10nFormat.date(context, dt);
      } catch (_) {}
    }

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppTheme.brand50,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: AppTheme.brand200),
                    ),
                    child: Center(
                      child: Text(
                        _initials(name),
                        style: GoogleFonts.inter(
                          color: AppTheme.primaryDark,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w500,
                            fontSize: 15.5,
                            color: AppTheme.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          mobile,
                          style: GoogleFonts.inter(
                            color: AppTheme.inkMuted,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppStatusPill(
                    label: l10n.users_statusActive,
                    color: AppTheme.successColor,
                    showDot: true,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _DetailRow(Icons.email_outlined, l10n.users_email, displayEmail),
              const SizedBox(height: 5),
              _DetailRow(Icons.access_time_rounded, l10n.users_lastLogin, formattedDate),
            ],
          ),
          Column(
            children: [
              const Divider(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _ActionBtn(
                      icon: Icons.admin_panel_settings_outlined,
                      label: l10n.users_btnAccess,
                      onPressed: () => _showPermissionsDialog(admin, l10n),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ActionBtn(
                      icon: Icons.history_rounded,
                      label: l10n.users_btnActivity,
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.users_lastActiveOn(formattedDate))),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ActionBtn(
                      icon: Icons.assignment_outlined,
                      label: l10n.dashboard_survey,
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.users_surveyLogsFor(name))),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppTheme.inkMuted),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: GoogleFonts.inter(
            color: AppTheme.inkMuted,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w500,
              fontSize: 12.5,
              color: AppTheme.inkPrimary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
        foregroundColor: AppTheme.primaryDark,
        backgroundColor: AppTheme.brand50.withValues(alpha: 0.5),
        side: const BorderSide(color: AppTheme.brand200),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15),
            const SizedBox(width: 5),
            Text(
              label,
              maxLines: 1,
              style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}
