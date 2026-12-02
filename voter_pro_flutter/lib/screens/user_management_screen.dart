import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
<<<<<<< HEAD
import 'package:go_router/go_router.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
=======
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final _supabase = Supabase.instance.client;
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

  Future<void> _fetchAdmins() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final response = await _supabase
          .from('admins')
          .select()
          .order('last_login', ascending: false);

      setState(() {
        _admins = List<Map<String, dynamic>>.from(response as List);
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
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
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: ListView(
                    controller: scrollController,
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
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.users_permissionsTitle,
                              style: GoogleFonts.inter(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.inkPrimary,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded, color: AppTheme.inkMuted),
                            onPressed: () => Navigator.pop(context),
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
                                style: const TextStyle(fontWeight: FontWeight.bold),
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
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.inkPrimary,
                                    ),
                                  ),
                                  Text(
                                    user['mobile_number']?.toString() ?? '',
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
                      const SizedBox(height: 20),
                      Text(
<<<<<<< HEAD
                        l10n.users_permissionsTitle,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context)),
                    ]),
                  const SizedBox(height: 16),
                  Text(
                    user['name']?.toString() ?? l10n.users_unknownUser,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  Text(
                    L10nFormat.digits(context, user['mobile_number']?.toString() ?? ''),
                    style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 24),
                  Text(l10n.users_availablePermissions, style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  
                  ...[
                    l10n.users_permDashboard,
                    l10n.users_permReport,
                    l10n.users_permUserMgmt,
                    l10n.users_permSurvey,
                    l10n.users_permExport,
                    l10n.users_permSettings
                  ].map((perm) {
                    return CheckboxListTile(
                      title: Text(perm, style: const TextStyle(fontSize: 14)),
                      value: true, // Mocked as true for demo
                      onChanged: (v) {},
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      dense: true);
                  }),
                  
                  const SizedBox(height: 32),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(l10n.common_cancel))),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryDark,
                            foregroundColor: Colors.white),
                          onPressed: () {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(l10n.users_permissionsSaved)));
=======
                        l10n.users_availablePermissions,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w700,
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
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                          },
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                        );
                      }),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(l10n.common_cancel),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(content: Text(l10n.users_permissionsSaved)),
                                );
                              },
                              child: Text(l10n.common_save),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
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
    final l10n = AppLocalizations.of(context)!;

    final filteredAdmins = _admins.where((admin) {
      final name = admin['name']?.toString().toLowerCase() ?? '';
      final mobile = admin['mobile_number']?.toString() ?? '';
      final query = _searchQuery.toLowerCase();
      return name.contains(query) || mobile.contains(query);
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            title: l10n.dashboard_users,
            subtitle: 'Portal administrators & field access control',
            actions: [
              AppHeaderActionButton(
                icon: Icons.refresh_rounded,
                tooltip: 'Refresh',
                onTap: _fetchAdmins,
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
<<<<<<< HEAD
            padding: const EdgeInsets.only(top: 170),
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryDark))
                : filteredAdmins.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.people_outline, size: 64, color: Colors.black12),
                            const SizedBox(height: 16),
                            Text(
                              l10n.users_noUsersFound,
                              style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black38),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                        itemCount: filteredAdmins.length,
                        itemBuilder: (context, index) {
                          final admin = filteredAdmins[index];
                          final name = admin['name']?.toString() ?? l10n.users_unknown;
                          final rawMobile = admin['mobile_number']?.toString() ?? '-';
                          final mobile = L10nFormat.digits(context, rawMobile);
                          final email = admin['email']?.toString() ?? l10n.users_notProvided;
                          final lastLoginStr = admin['last_login']?.toString();
                          
                          String formattedDate = '-';
                          if (lastLoginStr != null) {
                            try {
                              final dt = DateTime.parse(lastLoginStr);
                              formattedDate = L10nFormat.date(context, dt);
                            } catch (_) {}
                          }
=======
            padding: const EdgeInsets.fromLTRB(AppTheme.pagePadding, 14, AppTheme.pagePadding, 8),
            child: Row(
              children: [
                AppStatusPill(
                  label: '${filteredAdmins.length} Authorized Users',
                  color: AppTheme.primaryDark,
                  icon: Icons.verified_user_outlined,
                ),
              ],
            ),
          ),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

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
                            subtitle: 'No administrators match your current search.',
                          )
                        : RefreshIndicator(
                            color: AppTheme.primaryDark,
                            onRefresh: _fetchAdmins,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(
                                AppTheme.pagePadding,
                                4,
                                AppTheme.pagePadding,
                                24,
                              ),
                              itemCount: filteredAdmins.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final admin = filteredAdmins[index];
                                final name = admin['name']?.toString() ?? l10n.users_unknown;
                                final mobile = admin['mobile_number']?.toString() ?? '-';
                                final email = admin['email']?.toString();
                                final displayEmail =
                                    (email != null && email.trim().isNotEmpty)
                                        ? email
                                        : l10n.users_notProvided;
                                final lastLoginStr = admin['last_login']?.toString();

                                String formattedDate = '-';
                                if (lastLoginStr != null) {
                                  try {
                                    final dt = DateTime.parse(lastLoginStr).toLocal();
                                    formattedDate =
                                        '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
                                  } catch (_) {}
                                }

                                return AppCard(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
<<<<<<< HEAD
                                          CircleAvatar(
                                            backgroundColor: AppTheme.primaryDark.withOpacity(0.1),
                                            foregroundColor: AppTheme.primaryDark,
                                            child: Text(name.isNotEmpty ? name[0].toUpperCase() : '')),
=======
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
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 15,
                                                ),
                                              ),
                                            ),
                                          ),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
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
                                                    fontWeight: FontWeight.w700,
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
                                                    fontFeatures: const [
                                                      FontFeature.tabularFigures()
                                                    ],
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
                                      const SizedBox(height: 14),
                                      _DetailRow(Icons.email_outlined, l10n.users_email, displayEmail),
                                      const SizedBox(height: 6),
                                      _DetailRow(
                                        Icons.access_time_rounded,
                                        l10n.users_lastLogin,
                                        formattedDate,
                                      ),
                                      const Divider(height: 22),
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
                                                  SnackBar(
                                                    content: Text(
                                                      'Last active on $formattedDate',
                                                    ),
                                                  ),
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
                                                  SnackBar(
                                                    content: Text(
                                                      'Survey logs for $name',
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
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
              fontWeight: FontWeight.w600,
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
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 15),
      label: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w600),
      ),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
        foregroundColor: AppTheme.primaryDark,
        backgroundColor: AppTheme.brand50.withValues(alpha: 0.5),
        side: const BorderSide(color: AppTheme.brand200),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
