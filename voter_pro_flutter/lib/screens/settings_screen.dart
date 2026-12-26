import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/routes.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/desktop_nav_provider.dart';
import 'package:voter_pro_flutter/providers/language_provider.dart';
import 'package:voter_pro_flutter/providers/theme_provider.dart';
import 'package:voter_pro_flutter/providers/voter_provider.dart';
import 'package:voter_pro_flutter/services/cache_service.dart';
import 'package:voter_pro_flutter/services/excel_service.dart';
import 'package:voter_pro_flutter/services/printer_service.dart';
import 'package:voter_pro_flutter/tenant/models/tenant_config.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
import 'package:voter_pro_flutter/widgets/offline_sync_card.dart';
import 'package:voter_pro_flutter/widgets/printer_dialog.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  bool _pushNotifications = true;
  bool _emailNotifications = false;
  bool _smsNotifications = true;
  bool _surveyReminders = true;

  bool _autoLogout = true;
  String _logoutTime = '30';
  bool _twoFactorAuth = false;
  bool _biometricAuth = false;

  bool _autoBackup = true;
  String _backupFrequency = 'daily';
  String _dataRetention = '365';
  String _exportFormat = 'excel';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _handleSave() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.settings_savedSuccessfully),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final r = DesktopResponsive.of(context);

    if (r.isDesktop) {
      return Padding(
        padding: r.screenPadding,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: r.formMaxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TabBar(
                          controller: _tabController,
                          isScrollable: true,
                          tabAlignment: TabAlignment.start,
                          dividerColor: Colors.transparent,
                          indicatorSize: TabBarIndicatorSize.tab,
                          indicator: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: AppTheme.primaryDark,
                          ),
                          labelColor: Colors.white,
                          unselectedLabelColor: AppTheme.inkSecondary,
                          labelStyle: GoogleFonts.inter(
                            fontWeight: FontWeight.w500,
                            fontSize: 12.5,
                          ),
                          tabs: [
                            Tab(text: l10n.settings_tabGeneral),
                            Tab(text: l10n.settings_tabNotifications),
                            Tab(text: l10n.settings_tabSecurity),
                            Tab(text: l10n.settings_tabData),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: _handleSave,
                        icon: const Icon(Icons.check_rounded, size: 17),
                        label: Text(l10n.common_save),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: TabBarView(
                    physics: const NeverScrollableScrollPhysics(),
                    controller: _tabController,
                    children: [
                      _buildGeneralTab(l10n, isDesktop: true),
                      _buildNotificationsTab(l10n, isDesktop: true),
                      _buildSecurityTab(l10n, isDesktop: true),
                      _buildDataTab(l10n, isDesktop: true),
                    ],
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
            title: l10n.settings_title,
            subtitle: l10n.settings_subtitle,
            actions: [
              AppHeaderActionButton(
                icon: Icons.check_rounded,
                tooltip: l10n.common_save,
                onTap: _handleSave,
              ),
            ],
            bottom: Container(
              height: 46,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                padding: EdgeInsets.zero,
                dividerColor: Colors.transparent,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: Colors.white,
                ),
                labelColor: AppTheme.primaryDark,
                unselectedLabelColor: Colors.white.withValues(alpha: 0.9),
                labelStyle: GoogleFonts.inter(
                  fontWeight: FontWeight.w500,
                  fontSize: 12,
                  letterSpacing: 0.4,
                ),
                unselectedLabelStyle: GoogleFonts.inter(
                  fontWeight: FontWeight.w400,
                  fontSize: 12,
                  letterSpacing: 0.4,
                ),
                tabs: [
                  Tab(text: l10n.settings_tabGeneral),
                  Tab(text: l10n.settings_tabNotifications),
                  Tab(text: l10n.settings_tabSecurity),
                  Tab(text: l10n.settings_tabData),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              physics: const NeverScrollableScrollPhysics(),
              controller: _tabController,
              children: [
                _buildGeneralTab(l10n),
                _buildNotificationsTab(l10n),
                _buildSecurityTab(l10n),
                _buildDataTab(l10n),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGeneralTab(AppLocalizations l10n, {bool isDesktop = false}) {
    final currentLocale = ref.watch(languageProvider);
    final currentTheme = ref.watch(themeProvider);
    final tenantState = ref.watch(tenantManagerProvider);
    final activeTenant = tenantState.activeTenant;
    final availableTenants = tenantState.availableTenants;

    return ListView(
      padding: EdgeInsets.all(isDesktop ? 0 : AppTheme.pagePadding),
      children: [
        if (activeTenant == null && (tenantState.error != null || tenantState.isLoading))
          _SettingsGroup(
            title: 'Active Workspace',
            icon: Icons.apartment_rounded,
            children: [
              if (tenantState.isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 12),
                      Text('Loading workspace permissions...'),
                    ],
                  ),
                )
              else ...[
                Text(
                  tenantState.error ?? 'Workspace not loaded.',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppTheme.errorColor,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () =>
                      ref.read(tenantManagerProvider.notifier).refreshActiveTenant(),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(l10n.common_retry),
                ),
              ],
            ],
          ),
        if (activeTenant != null)
          _SettingsGroup(
            title: 'Active Workspace',
            icon: Icons.apartment_rounded,
            children: [
              if (availableTenants.length > 1) ...[
                _fieldLabel('Constituency / Workspace'),
                const SizedBox(height: 8),
                _buildDropdown<String>(
                  value: activeTenant.tenantId,
                  items: availableTenants
                      .map(
                        (t) => DropdownMenuItem<String>(
                          value: t.tenantId,
                          child: Text(
                            '${t.name} (${t.role.toUpperCase()})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (nextId) async {
                    if (nextId == null || nextId == activeTenant.tenantId) return;
                    await ref.read(tenantManagerProvider.notifier).switchTenant(nextId);
                    ref.invalidate(voterCountProvider);
                    ref.invalidate(votedCountProvider);
                    ref.invalidate(voterStatisticsProvider);
                    if (isDesktop) {
                      ref.read(desktopNavProvider.notifier).resetToDashboard();
                    }
                  },
                ),
              ] else
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        activeTenant.name,
                        style: GoogleFonts.inter(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.inkPrimary,
                        ),
                      ),
                    ),
                    AppStatusPill(
                      label: activeTenant.role.toUpperCase(),
                      color: AppTheme.primaryDark,
                    ),
                  ],
                ),
              if (activeTenant.canManageMembers) ...[
                const Divider(height: 18),
                _buildToolLinkTile(
                  icon: Icons.admin_panel_settings_rounded,
                  color: AppTheme.primaryDark,
                  title: l10n.team_title,
                  subtitle: l10n.team_subtitle,
                  onTap: () => _openModule('my_team', AppRoutes.myTeam, isDesktop),
                ),
              ],
            ],
          ),
        _SettingsGroup(
          title: l10n.settings_generalTitle,
          icon: Icons.tune_rounded,
          children: [
            _buildTextField(l10n.settings_appNameField, l10n.settings_appNameValue),
            const SizedBox(height: 16),
            _buildTextField(l10n.settings_orgField, l10n.settings_orgValue),
            const SizedBox(height: 20),
            _fieldLabel(l10n.settings_language),
            const SizedBox(height: 8),
            _buildDropdown<String>(
              value: currentLocale.languageCode,
              items: [
                DropdownMenuItem(value: 'en', child: Text(l10n.language_english)),
                DropdownMenuItem(value: 'hi', child: Text('${l10n.language_hindi} (Hindi)')),
                DropdownMenuItem(value: 'mr', child: Text('${l10n.language_marathi} (Marathi)')),
                DropdownMenuItem(value: 'ta', child: Text('${l10n.language_tamil} (Tamil)')),
              ],
              onChanged: (val) {
                if (val != null) {
                  ref.read(languageProvider.notifier).setLanguage(val);
                }
              },
            ),
            const SizedBox(height: 20),
            _fieldLabel(l10n.settings_theme),
            const SizedBox(height: 8),
            _buildDropdown<ThemeMode>(
              value: currentTheme,
              items: [
                DropdownMenuItem(value: ThemeMode.light, child: Text(l10n.settings_themeLight)),
                DropdownMenuItem(value: ThemeMode.dark, child: Text(l10n.settings_themeDark)),
                DropdownMenuItem(value: ThemeMode.system, child: Text(l10n.settings_themeSystem)),
              ],
              onChanged: (val) {
                if (val != null) {
                  ref.read(themeProvider.notifier).setTheme(val);
                }
              },
            ),
          ],
        ),
        _buildToolsGroup(l10n, activeTenant, isDesktop),
      ],
    );
  }

  Widget _buildToolsGroup(
    AppLocalizations l10n,
    TenantConfig? activeTenant,
    bool isDesktop,
  ) {
    bool canSee(String key) => activeTenant?.hasFeature(key) ?? true;
    final printerState = ref.watch(printerServiceProvider);
    final tiles = <Widget>[
      if (canSee('query'))
        _buildToolLinkTile(
          icon: Icons.support_agent_rounded,
          color: AppTheme.successColor,
          title: l10n.dashboard_query,
          subtitle: l10n.dashboard_queryDesc,
          onTap: () => _openModule('query', AppRoutes.query, isDesktop),
        ),
      if (canSee('notifications'))
        _buildToolLinkTile(
          icon: Icons.notifications_outlined,
          color: AppTheme.primaryColor,
          title: l10n.notification_title,
          subtitle: l10n.settings_notificationsDesc,
          onTap: () =>
              _openModule('notifications', AppRoutes.notifications, isDesktop),
        ),
      if (canSee('about'))
        _buildToolLinkTile(
          icon: Icons.info_outline_rounded,
          color: AppTheme.brand900,
          title: l10n.dashboard_about,
          subtitle: l10n.dashboard_aboutDesc,
          onTap: () => _openModule('about', AppRoutes.about, isDesktop),
        ),
      _buildToolLinkTile(
        icon: Icons.print_rounded,
        color: AppTheme.primaryDark,
        title: 'Printer & Election Slip Setup',
        subtitle: printerState.isConnected
            ? 'Connected: ${printerState.connectedName} (${printerState.paperSize.label})'
            : 'Connect Bluetooth thermal printer or configure ${printerState.paperSize.label}',
        onTap: () => showPrinterConnectionSheet(context, ref),
      ),
      if (canSee('scanner'))
        _buildToolLinkTile(
          icon: Icons.qr_code_scanner_rounded,
          color: AppTheme.primaryDark,
          title: l10n.scanner_qrTitle,
          subtitle: l10n.settings_scannerDesc,
          onTap: () => _openModule('scanner', AppRoutes.scanner, isDesktop),
        ),
    ];

    return _SettingsGroup(
      title: l10n.settings_toolsTitle,
      icon: Icons.apps_rounded,
      children: [
        for (int i = 0; i < tiles.length; i++) ...[
          if (i > 0) const Divider(height: 12),
          tiles[i],
        ],
      ],
    );
  }

  void _openModule(String desktopKey, String mobileRoute, bool isDesktop) {
    if (isDesktop) {
      ref.read(desktopNavProvider.notifier).setScreen(desktopKey);
    } else {
      context.push(mobileRoute);
    }
  }

  Widget _buildToolLinkTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.11),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w500,
                      fontSize: 14.5,
                      color: AppTheme.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      color: AppTheme.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 20, color: AppTheme.inkMuted),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationsTab(AppLocalizations l10n, {bool isDesktop = false}) {
    return ListView(
      padding: EdgeInsets.all(isDesktop ? 0 : AppTheme.pagePadding),
      children: [
        _SettingsGroup(
          title: l10n.settings_notifTitle,
          icon: Icons.notifications_outlined,
          children: [
            _buildSwitch(
              l10n.settings_notifPush,
              l10n.settings_notifPushDesc,
              _pushNotifications,
              (v) => setState(() => _pushNotifications = v),
            ),
            const Divider(height: 12),
            _buildSwitch(
              l10n.settings_notifEmail,
              l10n.settings_notifEmailDesc,
              _emailNotifications,
              (v) => setState(() => _emailNotifications = v),
            ),
            const Divider(height: 12),
            _buildSwitch(
              l10n.settings_notifSms,
              l10n.settings_notifSmsDesc,
              _smsNotifications,
              (v) => setState(() => _smsNotifications = v),
            ),
            const Divider(height: 12),
            _buildSwitch(
              l10n.settings_notifSurvey,
              l10n.settings_notifSurveyDesc,
              _surveyReminders,
              (v) => setState(() => _surveyReminders = v),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSecurityTab(AppLocalizations l10n, {bool isDesktop = false}) {
    return ListView(
      padding: EdgeInsets.all(isDesktop ? 0 : AppTheme.pagePadding),
      children: [
        _SettingsGroup(
          title: l10n.settings_securityTitle,
          icon: Icons.shield_outlined,
          children: [
            _buildSwitch(
              l10n.settings_secAutoLogout,
              l10n.settings_secAutoLogoutDesc,
              _autoLogout,
              (v) => setState(() => _autoLogout = v),
            ),
            if (_autoLogout) ...[
              const SizedBox(height: 14),
              _fieldLabel(l10n.settings_secLogoutTime),
              const SizedBox(height: 8),
              _buildDropdown<String>(
                value: _logoutTime,
                items: [
                  DropdownMenuItem(value: '15', child: Text(l10n.settings_time15m)),
                  DropdownMenuItem(value: '30', child: Text(l10n.settings_time30m)),
                  DropdownMenuItem(value: '60', child: Text(l10n.settings_time1h)),
                  DropdownMenuItem(value: '120', child: Text(l10n.settings_time2h)),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _logoutTime = val);
                },
              ),
              const SizedBox(height: 14),
            ],
            const Divider(height: 12),
            _buildSwitch(
              l10n.settings_sec2FA,
              l10n.settings_sec2FADesc,
              _twoFactorAuth,
              (v) => setState(() => _twoFactorAuth = v),
            ),
            const Divider(height: 12),
            _buildSwitch(
              l10n.settings_secBiometric,
              l10n.settings_secBiometricDesc,
              _biometricAuth,
              (v) => setState(() => _biometricAuth = v),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDataTab(AppLocalizations l10n, {bool isDesktop = false}) {
    return ListView(
      padding: EdgeInsets.all(isDesktop ? 0 : AppTheme.pagePadding),
      children: [
        const OfflineSyncCard(),
        const SizedBox(height: 14),
        _SettingsGroup(
          title: l10n.settings_dataTitle,
          icon: Icons.cloud_done_outlined,
          children: [
            _buildSwitch(
              l10n.settings_dataAutoBackup,
              l10n.settings_dataAutoBackupDesc,
              _autoBackup,
              (v) => setState(() => _autoBackup = v),
            ),
            if (_autoBackup) ...[
              const SizedBox(height: 14),
              _fieldLabel(l10n.settings_dataBackupFreq),
              const SizedBox(height: 8),
              _buildDropdown<String>(
                value: _backupFrequency,
                items: [
                  DropdownMenuItem(value: 'hourly', child: Text(l10n.settings_freqHourly)),
                  DropdownMenuItem(value: 'daily', child: Text(l10n.settings_freqDaily)),
                  DropdownMenuItem(value: 'weekly', child: Text(l10n.settings_freqWeekly)),
                  DropdownMenuItem(value: 'monthly', child: Text(l10n.settings_freqMonthly)),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _backupFrequency = val);
                },
              ),
              const SizedBox(height: 16),
            ],
            _buildTextField(
              l10n.settings_dataRetention,
              L10nFormat.digits(context, _dataRetention),
              isNumber: true,
              onChanged: (v) => _dataRetention = L10nFormat.normalizeAsciiDigits(v),
            ),
            const SizedBox(height: 20),
            _fieldLabel(l10n.settings_dataExportFormat),
            const SizedBox(height: 8),
            _buildDropdown<String>(
              value: _exportFormat,
              items: [
                DropdownMenuItem(value: 'excel', child: Text(l10n.settings_formatExcel)),
                DropdownMenuItem(value: 'csv', child: Text(l10n.settings_formatCsv)),
                DropdownMenuItem(value: 'pdf', child: Text(l10n.settings_formatPdf)),
                DropdownMenuItem(value: 'json', child: Text(l10n.settings_formatJson)),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _exportFormat = val);
              },
            ),
            const SizedBox(height: 24),
            if (ref.watch(activeTenantProvider)?.canEditRoll ?? false) ...[
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      final count = await ExcelService.pickAndImportVoters(
                        ref.read(voterServiceProvider),
                      );
                      if (count == null || !mounted) return;
                      ref.invalidate(voterCountProvider);
                      ref.invalidate(votedCountProvider);
                      ref.invalidate(voterStatisticsProvider);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Imported $count voter record(s) from Excel.'),
                          backgroundColor: AppTheme.successColor,
                        ),
                      );
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Import failed: $e'),
                          backgroundColor: AppTheme.errorColor,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.upload_file_rounded, size: 20),
                  label: const Text('Import Voter Roll (.xlsx)'),
                ),
              ),
              const SizedBox(height: 12),
            ],
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final tid = ref.read(activeTenantIdProvider);
                  if (tid != null) {
                    await CacheService.instance.invalidateTenantVoterData(tid);
                  }
                  ref.invalidate(voterCountProvider);
                  ref.invalidate(votedCountProvider);
                  ref.invalidate(voterStatisticsProvider);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Cache refreshed and synced with server.'),
                      backgroundColor: AppTheme.successColor,
                    ),
                  );
                },
                icon: const Icon(Icons.sync_rounded, size: 20),
                label: Text(l10n.settings_dataSyncBtn),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _fieldLabel(String label) {
    return Text(
      label,
      style: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppTheme.inkSecondary,
      ),
    );
  }

  Widget _buildTextField(
    String label,
    String initialValue, {
    bool isNumber = false,
    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(label),
        const SizedBox(height: 8),
        TextFormField(
          initialValue: initialValue,
          onChanged: onChanged,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          style: GoogleFonts.inter(
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
            color: AppTheme.inkPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown<T>({
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return AppDropdownField<T>(
      initialValue: value,
      items: items,
      onChanged: onChanged,
    );
  }

  Widget _buildSwitch(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return SwitchListTile(
      title: Text(
        title,
        style: GoogleFonts.inter(
          fontWeight: FontWeight.w500,
          fontSize: 14.5,
          color: AppTheme.inkPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.inter(
          fontSize: 12.5,
          color: AppTheme.inkMuted,
          fontWeight: FontWeight.w400,
        ),
      ),
      value: value,
      onChanged: onChanged,
      contentPadding: EdgeInsets.zero,
      activeThumbColor: Colors.white,
      activeTrackColor: AppTheme.primaryDark,
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SettingsGroup({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.brand50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: AppTheme.primaryDark, size: 18),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.inkPrimary,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}
