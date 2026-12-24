import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/app_features.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

/// Tenant-scoped Team Management & Feature RBAC screen accessible from Settings
/// and the Desktop Sidebar. Lets `TENANT_ADMIN` create Login ID + Password
/// accounts pinned to the active tenant data holder, choose exact visible
/// features per account, edit details/permissions/passwords, and remove members.
class MyTeamScreen extends ConsumerStatefulWidget {
  const MyTeamScreen({super.key});

  @override
  ConsumerState<MyTeamScreen> createState() => _MyTeamScreenState();
}

class _MyTeamScreenState extends ConsumerState<MyTeamScreen> {
  List<Map<String, dynamic>> _members = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final tenant = ref.read(activeTenantProvider);
    if (tenant == null) {
      setState(() {
        _members = const [];
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final epoch = ref.read(tenantEpochProvider);
    try {
      final rows = await ref
          .read(tenantRepositoryProvider)
          .listTeamMembers(tenant.tenantId);
      if (!mounted || epoch != ref.read(tenantEpochProvider)) return;
      setState(() {
        _members = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || epoch != ref.read(tenantEpochProvider)) return;
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _openEditor({Map<String, dynamic>? existing}) async {
    final tenant = ref.read(activeTenantProvider);
    if (tenant == null) return;

    final result = await showDialog<_TeamMemberSavedResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _TeamMemberEditorDialog(
        tenantId: tenant.tenantId,
        tenantName: tenant.name,
        existing: existing,
      ),
    );
    if (result == null) return;
    await _load();
    if (!mounted) return;
    if (result.createdCredentials != null) {
      await _showCredentialsDialog(result.createdCredentials!);
    }
  }

  Future<void> _showCredentialsDialog(Map<String, String> creds) async {
    final l10n = AppLocalizations.of(context)!;
    final loginId = creds['loginId'] ?? '';
    final password = creds['password'] ?? '';
    final name = creds['name'] ?? '';
    final copyText = 'Login ID: $loginId\nPassword: $password';

    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppTheme.lightSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.successColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.verified_user_rounded,
                        color: AppTheme.successColor,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.team_credentialsReady,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.inkPrimary,
                            ),
                          ),
                          if (name.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 12.5,
                                color: AppTheme.inkMuted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceSubtle,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.lightBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _CredentialLine(label: l10n.team_loginId, value: loginId),
                      const Divider(height: 16),
                      _CredentialLine(label: l10n.team_password, value: password),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: copyText));
                          Navigator.of(ctx).pop();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  l10n.voter_valueCopied(l10n.team_loginId, loginId),
                                ),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy_rounded, size: 17),
                        label: Text(
                          MaterialLocalizations.of(ctx).copyButtonLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: Text(l10n.common_done),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Map<String, dynamic> member) async {
    final l10n = AppLocalizations.of(context)!;
    final tenant = ref.read(activeTenantProvider);
    if (tenant == null) return;
    final rawName = (member['full_name'] ?? '').toString().trim();
    final rawLogin = AppFeatureCatalog.displayLoginId((member['login_id'] ?? '').toString());
    final name = rawName.isNotEmpty ? rawName : rawLogin;
    final targetId = (member['user_id'] ?? '').toString();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.team_deleteMember),
        content: Text(l10n.team_deleteConfirm(name)),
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
            child: Text(l10n.common_delete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    try {
      await ref.read(tenantRepositoryProvider).deleteTeamMember(
            tenantId: tenant.tenantId,
            targetUserId: targetId,
          );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${l10n.team_deleteMember}: $name')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  String _shortRoleLabel(String role) {
    switch (role.toUpperCase()) {
      case 'TENANT_ADMIN':
        return 'Admin';
      case 'MANAGER':
        return 'Manager';
      case 'VIEWER':
        return 'Viewer';
      default:
        return 'Operator';
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final r = DesktopResponsive.of(context);
    final activeTenant = ref.watch(activeTenantProvider);
    final canManage = activeTenant?.canManageMembers ?? false;
    final featureByKey = {for (final f in AppFeatureCatalog.allFeatures) f.key: f};

    final body = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1080),
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.all(r.isDesktop ? r.contentPadding : AppTheme.pagePadding),
              sliver: SliverMainAxisGroup(
                slivers: [
                  SliverToBoxAdapter(
                    child: AppCard(
                      padding: const EdgeInsets.all(16),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final narrow = constraints.maxWidth < 440;
                          final titleBlock = Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppTheme.brand50,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.admin_panel_settings_rounded,
                                  color: AppTheme.primaryDark,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      activeTenant?.name ?? l10n.team_title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.inkPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      l10n.team_subtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        fontSize: 12.5,
                                        color: AppTheme.inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );

                          if (!canManage) return titleBlock;

                          final addBtn = ElevatedButton.icon(
                            onPressed: () => _openEditor(),
                            icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                            label: Text(
                              l10n.team_addMember,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );

                          if (narrow) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                titleBlock,
                                const SizedBox(height: 12),
                                addBtn,
                              ],
                            );
                          }

                          return Row(
                            children: [
                              Expanded(child: titleBlock),
                              const SizedBox(width: 12),
                              addBtn,
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 14)),
                  if (!canManage)
                    const SliverToBoxAdapter(
                      child: AppEmptyState(
                        icon: Icons.lock_outline_rounded,
                        title: 'Admin Access Required',
                        subtitle: 'Tenant Admin required.',
                      ),
                    )
                  else if (_loading)
                    const SliverToBoxAdapter(
                      child: AppListShimmer(itemCount: 4, cardHeight: 112),
                    )
                  else if (_error != null)
                    SliverToBoxAdapter(
                      child: AppErrorState(
                        message: _error!,
                        retryLabel: l10n.common_retry,
                        onRetry: _load,
                      ),
                    )
                  else if (_members.isEmpty)
                    SliverToBoxAdapter(
                      child: AppEmptyState(
                        icon: Icons.groups_outlined,
                        title: l10n.team_noMembers,
                        subtitle: l10n.team_noMembersSubtitle,
                      ),
                    )
                  else
                    SliverList.separated(
                      itemCount: _members.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (ctx, idx) {
                        final m = _members[idx];
                        final name = (m['full_name'] ?? '').toString().trim();
                        final rawLogin = (m['login_id'] ?? '').toString();
                        final displayLogin = AppFeatureCatalog.displayLoginId(rawLogin);
                        final mobile = (m['mobile_number'] ?? '').toString().trim();
                        final role = (m['role'] ?? 'OPERATOR').toString();
                        final status = (m['status'] ?? 'active').toString();
                        final isSelf = m['is_self'] == true;
                        final rawAllowed = m['allowed_features'];
                        final List<String>? allowed = rawAllowed is List
                            ? rawAllowed.map((e) => e.toString()).toList()
                            : null;
                        final isActive = status == 'active';

                        return AppCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 20,
                                    backgroundColor: isActive
                                        ? AppTheme.brand50
                                        : AppTheme.errorColor.withValues(alpha: 0.1),
                                    child: Text(
                                      (name.isNotEmpty
                                              ? name[0]
                                              : displayLogin.isNotEmpty
                                                  ? displayLogin[0]
                                                  : 'U')
                                          .toUpperCase(),
                                      style: GoogleFonts.inter(
                                        fontWeight: FontWeight.w600,
                                        color: isActive ? AppTheme.primaryDark : AppTheme.errorColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                name.isNotEmpty ? name : displayLogin,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.inter(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppTheme.inkPrimary,
                                                ),
                                              ),
                                            ),
                                            if (isSelf) ...[
                                              const SizedBox(width: 6),
                                              const AppStatusPill(
                                                label: 'YOU',
                                                color: AppTheme.successColor,
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Wrap(
                                          spacing: 10,
                                          runSpacing: 4,
                                          crossAxisAlignment: WrapCrossAlignment.center,
                                          children: [
                                            if (displayLogin.isNotEmpty)
                                              InkWell(
                                                borderRadius: BorderRadius.circular(6),
                                                onTap: () {
                                                  Clipboard.setData(
                                                    ClipboardData(text: displayLogin),
                                                  );
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        l10n.voter_valueCopied(
                                                          l10n.team_loginId,
                                                          displayLogin,
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                },
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Flexible(
                                                      child: Text(
                                                        displayLogin,
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: GoogleFonts.inter(
                                                          fontSize: 12.5,
                                                          fontWeight: FontWeight.w500,
                                                          color: AppTheme.primaryDark,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 4),
                                                    const Icon(
                                                      Icons.copy_rounded,
                                                      size: 12,
                                                      color: AppTheme.primaryColor,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            if (mobile.isNotEmpty)
                                              Text(
                                                L10nFormat.digits(context, mobile),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.inter(
                                                  fontSize: 12,
                                                  color: AppTheme.inkMuted,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  AppStatusPill(
                                    label: _shortRoleLabel(role),
                                    color: AppTheme.primaryDark,
                                  ),
                                  AppStatusPill(
                                    label: isActive ? l10n.team_active : l10n.team_suspended,
                                    color: isActive ? AppTheme.successColor : AppTheme.errorColor,
                                  ),
                                  if (allowed == null)
                                    AppStatusPill(
                                      label: l10n.team_fullAccess,
                                      color: AppTheme.brand700,
                                    )
                                  else
                                    AppStatusPill(
                                      label: l10n.team_selectedFeatures(
                                        L10nFormat.digits(context, '${allowed.length}'),
                                      ),
                                      color: AppTheme.warningDark,
                                    ),
                                ],
                              ),
                              if (allowed != null && allowed.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    ...allowed.take(5).map((k) {
                                      final spec = featureByKey[k];
                                      return ConstrainedBox(
                                        constraints: const BoxConstraints(maxWidth: 160),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppTheme.surfaceSubtle,
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: AppTheme.lightBorder),
                                          ),
                                          child: Text(
                                            spec != null ? spec.title(l10n) : k,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.inter(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                              color: AppTheme.inkSecondary,
                                            ),
                                          ),
                                        ),
                                      );
                                    }),
                                    if (allowed.length > 5)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.brand50,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '+${L10nFormat.digits(context, '${allowed.length - 5}')}',
                                          style: GoogleFonts.inter(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.primaryDark,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                              if (!isSelf && role != 'TENANT_ADMIN') ...[
                                const Divider(height: 18),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    alignment: WrapAlignment.end,
                                    children: [
                                      OutlinedButton.icon(
                                        onPressed: () => _openEditor(existing: m),
                                        icon: const Icon(Icons.edit_outlined, size: 16),
                                        label: Text(l10n.common_edit),
                                      ),
                                      TextButton.icon(
                                        style: TextButton.styleFrom(
                                          foregroundColor: AppTheme.errorColor,
                                        ),
                                        onPressed: () => _confirmDelete(m),
                                        icon: const Icon(Icons.delete_outline_rounded, size: 16),
                                        label: Text(l10n.common_delete),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (r.isDesktop) return body;

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: l10n.team_title,
            subtitle: l10n.team_subtitle,
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _CredentialLine extends StatelessWidget {
  final String label;
  final String value;

  const _CredentialLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: AppTheme.inkMuted,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.inkPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _TeamMemberSavedResult {
  final Map<String, String>? createdCredentials;
  const _TeamMemberSavedResult({this.createdCredentials});
}

class _TeamMemberEditorDialog extends ConsumerStatefulWidget {
  final String tenantId;
  final String tenantName;
  final Map<String, dynamic>? existing;

  const _TeamMemberEditorDialog({
    required this.tenantId,
    required this.tenantName,
    this.existing,
  });

  @override
  ConsumerState<_TeamMemberEditorDialog> createState() =>
      _TeamMemberEditorDialogState();
}

class _TeamMemberEditorDialogState
    extends ConsumerState<_TeamMemberEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _loginCtrl;
  late final TextEditingController _passwordCtrl;
  late final TextEditingController _mobileCtrl;

  String _role = 'OPERATOR';
  String _status = 'active';
  bool _fullAccess = false;
  late Set<String> _selectedFeatures;
  bool _obscurePassword = true;
  bool _saving = false;
  String? _errorMsg;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: (e?['full_name'] ?? '').toString());
    _loginCtrl = TextEditingController(
      text: AppFeatureCatalog.displayLoginId((e?['login_id'] ?? '').toString()),
    );
    _passwordCtrl = TextEditingController();
    _mobileCtrl =
        TextEditingController(text: (e?['mobile_number'] ?? '').toString());

                    _role = (e?['role'] ?? 'OPERATOR').toString();
                    if (_role == 'TENANT_ADMIN') _role = 'OPERATOR';
    _status = (e?['status'] ?? 'active').toString();
    final rawAllowed = e?['allowed_features'];
    if (_isEditing) {
      if (rawAllowed is List) {
        _fullAccess = false;
        _selectedFeatures = rawAllowed.map((x) => x.toString()).toSet();
      } else {
        _fullAccess = true;
        _selectedFeatures = AppFeatureCatalog.allFeatureKeys.toSet();
      }
    } else {
      _fullAccess = false;
      _selectedFeatures = {'dashboard', 'search', 'family_wise', 'survey'};
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _loginCtrl.dispose();
    _passwordCtrl.dispose();
    _mobileCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_fullAccess && _selectedFeatures.isEmpty) {
      setState(() => _errorMsg = 'Select at least 1 feature or Full Access.');
      return;
    }

    setState(() {
      _saving = true;
      _errorMsg = null;
    });

    final repo = ref.read(tenantRepositoryProvider);
    final allowedPayload = _fullAccess ? null : _selectedFeatures.toList();

    try {
      if (_isEditing) {
        await repo.updateTeamMember(
          tenantId: widget.tenantId,
          targetUserId: widget.existing!['user_id'].toString(),
          fullName: _nameCtrl.text,
          mobileNumber: _mobileCtrl.text,
          role: _role,
          status: _status,
          allowedFeatures: allowedPayload,
          newPassword: _passwordCtrl.text.trim(),
        );
        if (!mounted) return;
        Navigator.of(context).pop(const _TeamMemberSavedResult());
      } else {
        final rawId = _loginCtrl.text.trim();
        final pass = _passwordCtrl.text;
        await repo.createTeamMember(
          tenantId: widget.tenantId,
          loginId: rawId,
          password: pass,
          fullName: _nameCtrl.text,
          mobileNumber: _mobileCtrl.text,
          role: _role,
          allowedFeatures: allowedPayload,
        );
        if (!mounted) return;
        Navigator.of(context).pop(
          _TeamMemberSavedResult(
            createdCredentials: {
              'name': _nameCtrl.text.trim(),
              'loginId': rawId,
              'password': pass,
            },
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMsg = e.toString().replaceAll('Exception: ', '');
        _saving = false;
      });
    }
  }

  String _catTitle(AppFeatureCategory c) {
    switch (c) {
      case AppFeatureCategory.core:
        return 'Core';
      case AppFeatureCategory.reports:
        return 'Reports';
      case AppFeatureCategory.family:
        return 'Family';
      case AppFeatureCategory.field:
        return 'Field';
      case AppFeatureCategory.system:
        return 'System';
    }
  }

  Widget _pairOrStack(bool twoCol, Widget first, Widget second) {
    if (!twoCol) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          first,
          const SizedBox(height: 12),
          second,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        const SizedBox(width: 12),
        Expanded(child: second),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final size = MediaQuery.sizeOf(context);
    final compact = size.width < 600;
    final dialogWidth = math.min(640.0, size.width - (compact ? 24.0 : 48.0));
    final maxDialogHeight = size.height * 0.90;
    final totalFeatures = AppFeatureCatalog.allFeatureKeys.length;

    return Dialog(
      backgroundColor: AppTheme.lightSurface,
      surfaceTintColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 24,
        vertical: compact ? 16 : 24,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: dialogWidth,
          maxHeight: maxDialogHeight,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Header Bar ─────────────────────────────────────────────
            Container(
              padding: EdgeInsets.fromLTRB(compact ? 16 : 20, 14, 12, 14),
              decoration: const BoxDecoration(
                color: AppTheme.lightSurface,
                border: Border(bottom: BorderSide(color: AppTheme.lightBorder)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.brand50,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: AppTheme.brand100),
                    ),
                    child: Icon(
                      _isEditing
                          ? Icons.manage_accounts_rounded
                          : Icons.person_add_alt_1_rounded,
                      color: AppTheme.primaryDark,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isEditing ? l10n.team_editMember : l10n.team_addMember,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.tenantName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.common_close,
                    onPressed: _saving ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: AppTheme.inkMuted),
                  ),
                ],
              ),
            ),

            // ── Scrollable Body ────────────────────────────────────────
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(compact ? 14 : 20),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final twoCol = constraints.maxWidth >= 460;

                    final nameField = TextFormField(
                      controller: _nameCtrl,
                      decoration: InputDecoration(
                        labelText: l10n.voter_name,
                        prefixIcon: const Icon(Icons.person_outline_rounded, size: 19),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? l10n.common_requiredField : null,
                    );

                    final mobileField = TextFormField(
                      controller: _mobileCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: l10n.voter_mobile,
                        prefixIcon: const Icon(Icons.phone_outlined, size: 19),
                      ),
                    );

                    final loginField = TextFormField(
                      controller: _loginCtrl,
                      enabled: !_isEditing,
                      decoration: InputDecoration(
                        labelText: l10n.team_loginId,
                        hintText: l10n.team_loginIdHint,
                        prefixIcon: const Icon(Icons.badge_outlined, size: 19),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().length < 3) ? 'Min 3 chars' : null,
                    );

                    final passwordField = TextFormField(
                      controller: _passwordCtrl,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: l10n.team_password,
                        hintText: _isEditing ? l10n.team_newPasswordHint : 'Min 6 chars',
                        prefixIcon: const Icon(Icons.lock_outline_rounded, size: 19),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 19,
                          ),
                          onPressed: () =>
                              setState(() => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                      validator: (v) {
                        final s = v ?? '';
                        if (!_isEditing && s.length < 6) return 'Min 6 chars';
                        if (_isEditing && s.isNotEmpty && s.length < 6) return 'Min 6 chars';
                        return null;
                      },
                    );

                    final roleField = AppDropdownField<String>(
                      initialValue: _role,
                      labelText: l10n.team_role,
                      prefixIcon: const Icon(Icons.security_rounded, size: 19),
                      items: const [
                        DropdownMenuItem(
                          value: 'OPERATOR',
                          child: Text('Operator', maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                        DropdownMenuItem(
                          value: 'MANAGER',
                          child: Text('Manager', maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                        DropdownMenuItem(
                          value: 'VIEWER',
                          child: Text('Viewer', maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _role = val);
                      },
                    );

                    final statusField = AppDropdownField<String>(
                      initialValue: _status,
                      labelText: l10n.team_status,
                      prefixIcon: const Icon(Icons.verified_outlined, size: 19),
                      items: [
                        DropdownMenuItem(
                          value: 'active',
                          child: Text(
                            l10n.team_active,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'suspended',
                          child: Text(
                            l10n.team_suspended,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _status = val);
                      },
                    );

                    return Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_errorMsg != null) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.errorColor.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppTheme.errorColor.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    color: AppTheme.errorColor,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _errorMsg!,
                                      style: GoogleFonts.inter(
                                        fontSize: 12.5,
                                        color: AppTheme.errorColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],

                          // ── Account Info Container ───────────────────
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceSubtle,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppTheme.lightBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _pairOrStack(twoCol, nameField, mobileField),
                                const SizedBox(height: 12),
                                _pairOrStack(twoCol, loginField, passwordField),
                                const SizedBox(height: 12),
                                if (_isEditing)
                                  _pairOrStack(twoCol, roleField, statusField)
                                else
                                  roleField,
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          // ── Feature Access Section ───────────────────
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    l10n.team_featurePermissions,
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  AppStatusPill(
                                    label: _fullAccess
                                        ? L10nFormat.digits(
                                            context,
                                            '$totalFeatures/$totalFeatures',
                                          )
                                        : L10nFormat.digits(
                                            context,
                                            '${_selectedFeatures.length}/$totalFeatures',
                                          ),
                                    color: AppTheme.primaryDark,
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                    ),
                                    onPressed: () => setState(() {
                                      _fullAccess = false;
                                      _selectedFeatures =
                                          AppFeatureCatalog.allFeatureKeys.toSet();
                                    }),
                                    child: Text(l10n.team_selectAll),
                                  ),
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                    ),
                                    onPressed: () => setState(() {
                                      _fullAccess = false;
                                      _selectedFeatures.clear();
                                    }),
                                    child: Text(l10n.team_clearAll),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // Full Access Toggle Card
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _fullAccess ? AppTheme.brand50 : AppTheme.lightSurface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _fullAccess
                                    ? AppTheme.primaryColor.withValues(alpha: 0.45)
                                    : AppTheme.lightBorder,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.all_inclusive_rounded,
                                  size: 18,
                                  color: _fullAccess
                                      ? AppTheme.primaryDark
                                      : AppTheme.inkSecondary,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    l10n.team_fullAccess,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: AppTheme.inkPrimary,
                                    ),
                                  ),
                                ),
                                Switch(
                                  value: _fullAccess,
                                  activeThumbColor: AppTheme.primaryDark,
                                  onChanged: (v) => setState(() => _fullAccess = v),
                                ),
                              ],
                            ),
                          ),

                          if (!_fullAccess) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _PresetPill(
                                  label: 'Field Worker',
                                  onTap: () => setState(() {
                                    _selectedFeatures = {
                                      'dashboard',
                                      'search',
                                      'scanner',
                                      'family_wise',
                                      'family_voting',
                                      'survey',
                                    };
                                  }),
                                ),
                                _PresetPill(
                                  label: 'Slips & Print',
                                  onTap: () => setState(() {
                                    _selectedFeatures = {
                                      'dashboard',
                                      'search',
                                      'family_wise',
                                      'family_slip',
                                      'family_member_slip',
                                    };
                                  }),
                                ),
                                _PresetPill(
                                  label: 'Booth Lead',
                                  onTap: () => setState(() {
                                    _selectedFeatures = {
                                      'dashboard',
                                      'search',
                                      'reports',
                                      'booth_wise',
                                      'booth_management',
                                      'family_wise',
                                      'family_voting',
                                      'statistics',
                                    };
                                  }),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            for (final cat in AppFeatureCategory.values) ...[
                              Padding(
                                padding: const EdgeInsets.only(top: 10, bottom: 6),
                                child: Text(
                                  _catTitle(cat),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.primaryDark,
                                  ),
                                ),
                              ),
                              _FeatureGrid(
                                features: AppFeatureCatalog.allFeatures
                                    .where((f) => f.category == cat)
                                    .toList(),
                                twoColumns: twoCol,
                                selectedKeys: _selectedFeatures,
                                l10n: l10n,
                                onToggle: (key, checked) {
                                  setState(() {
                                    if (checked) {
                                      _selectedFeatures.add(key);
                                    } else {
                                      _selectedFeatures.remove(key);
                                    }
                                  });
                                },
                              ),
                            ],
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),

            // ── Bottom Action Bar ──────────────────────────────────────
            Container(
              padding: EdgeInsets.fromLTRB(
                compact ? 14 : 20,
                12,
                compact ? 14 : 20,
                14,
              ),
              decoration: const BoxDecoration(
                color: AppTheme.surfaceSubtle,
                border: Border(top: BorderSide(color: AppTheme.lightBorder)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : () => Navigator.of(context).pop(),
                      child: Text(
                        l10n.common_cancel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _saving ? null : _submit,
                      icon: _saving
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_rounded, size: 17),
                      label: Text(
                        _saving ? l10n.voter_saving : l10n.common_save,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PresetPill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _PresetPill({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.surfaceSubtle,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppTheme.lightBorder),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppTheme.primaryDark,
          ),
        ),
      ),
    );
  }
}

class _FeatureGrid extends StatelessWidget {
  final List<AppFeatureSpec> features;
  final bool twoColumns;
  final Set<String> selectedKeys;
  final AppLocalizations l10n;
  final void Function(String key, bool checked) onToggle;

  const _FeatureGrid({
    required this.features,
    required this.twoColumns,
    required this.selectedKeys,
    required this.l10n,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    if (!twoColumns) {
      return Column(
        children: [
          for (int i = 0; i < features.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            _buildTile(features[i]),
          ],
        ],
      );
    }

    final rows = <Widget>[];
    for (int i = 0; i < features.length; i += 2) {
      final left = _buildTile(features[i]);
      final right = i + 1 < features.length ? _buildTile(features[i + 1]) : null;
      if (i > 0) rows.add(const SizedBox(height: 8));
      rows.add(
        Row(
          children: [
            Expanded(child: left),
            const SizedBox(width: 8),
            Expanded(child: right ?? const SizedBox.shrink()),
          ],
        ),
      );
    }
    return Column(children: rows);
  }

  Widget _buildTile(AppFeatureSpec f) {
    final checked = selectedKeys.contains(f.key);
    return InkWell(
      onTap: () => onToggle(f.key, !checked),
      borderRadius: BorderRadius.circular(11),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: checked ? AppTheme.brand50 : AppTheme.lightSurface,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: checked
                ? AppTheme.primaryColor.withValues(alpha: 0.45)
                : AppTheme.lightBorder,
          ),
        ),
        child: Row(
          children: [
            Icon(
              f.icon,
              size: 16,
              color: checked ? AppTheme.primaryDark : AppTheme.inkMuted,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                f.title(l10n),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: checked ? FontWeight.w600 : FontWeight.w500,
                  color: AppTheme.inkPrimary,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              checked ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              size: 18,
              color: checked ? AppTheme.primaryDark : AppTheme.inkMuted,
            ),
          ],
        ),
      ),
    );
  }
}
