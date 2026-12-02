import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/language_provider.dart';
import 'package:voter_pro_flutter/providers/theme_provider.dart';
<<<<<<< HEAD
import 'package:voter_pro_flutter/utils/l10n_format.dart';
=======
import 'package:voter_pro_flutter/widgets/app_ui.dart';
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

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

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            title: l10n.settings_title,
            subtitle: 'App preferences, security & data sync',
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
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  letterSpacing: 0.4,
                ),
                unselectedLabelStyle: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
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

  Widget _buildGeneralTab(AppLocalizations l10n) {
    final currentLocale = ref.watch(languageProvider);
    final currentTheme = ref.watch(themeProvider);

    return ListView(
      padding: const EdgeInsets.all(AppTheme.pagePadding),
      children: [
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
              value: ['en', 'hi', 'mr', 'ta'].contains(currentLocale.languageCode)
                  ? currentLocale.languageCode
                  : 'en',
              items: [
                DropdownMenuItem(value: 'en', child: Text(l10n.language_english)),
                DropdownMenuItem(value: 'hi', child: Text(l10n.language_hindi)),
                DropdownMenuItem(value: 'mr', child: Text(l10n.language_marathi)),
                DropdownMenuItem(value: 'ta', child: Text(l10n.language_tamil)),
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
      ],
    );
  }

  Widget _buildNotificationsTab(AppLocalizations l10n) {
    return ListView(
      padding: const EdgeInsets.all(AppTheme.pagePadding),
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

  Widget _buildSecurityTab(AppLocalizations l10n) {
    return ListView(
      padding: const EdgeInsets.all(AppTheme.pagePadding),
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

  Widget _buildDataTab(AppLocalizations l10n) {
    return ListView(
      padding: const EdgeInsets.all(AppTheme.pagePadding),
      children: [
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
<<<<<<< HEAD
              L10nFormat.digits(context, _dataRetention),
              isNumber: true,
              onChanged: (v) => _dataRetention = L10nFormat.normalizeAsciiDigits(v),
            ),
            const SizedBox(height: 24),
            Text(l10n.settings_dataExportFormat, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
=======
              _dataRetention,
              isNumber: true,
              onChanged: (v) => _dataRetention = v,
            ),
            const SizedBox(height: 20),
            _fieldLabel(l10n.settings_dataExportFormat),
            const SizedBox(height: 8),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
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
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.settings_dataSyncing)),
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
        fontWeight: FontWeight.w600,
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
          key: ValueKey('${label}_$initialValue'),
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
    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.primaryDark),
      style: GoogleFonts.inter(
        color: AppTheme.inkPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      dropdownColor: Colors.white,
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
          fontWeight: FontWeight.w600,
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
                    fontWeight: FontWeight.w700,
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
