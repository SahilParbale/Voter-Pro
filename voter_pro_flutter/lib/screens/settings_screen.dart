import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/language_provider.dart';
import 'package:voter_pro_flutter/providers/theme_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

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
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final primaryColor = AppTheme.primaryColor;

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Stack(
        children: [
          // ─── Fixed Curved Header ───
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 140, // Reduced height as per previous adjustments
            child: Container(
              decoration: const BoxDecoration(
                color: AppTheme.primaryDark,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: const SizedBox.shrink(),
                ),
              ),
            ),
          ),

          // ─── Tab Selection Header (Floating below top curve) ───
          Positioned(
            top: 100,
            left: 12, // Minimal padding to use edges
            right: 12,
            child: Container(
              height: 58,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                padding: EdgeInsets.zero,
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                indicator: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: AppTheme.primaryDark.withOpacity(0.08),
                  border: Border.all(
                    color: AppTheme.primaryDark.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                labelColor: AppTheme.primaryDark,
                unselectedLabelColor: Colors.black38,
                labelStyle: GoogleFonts.inter(
                  fontWeight: FontWeight.w800, 
                  fontSize: 12,
                  letterSpacing: 0.5,
                ),
                unselectedLabelStyle: GoogleFonts.inter(
                  fontWeight: FontWeight.w600, 
                  fontSize: 12,
                  letterSpacing: 0.5,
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

          // ─── Main Content ───
          Padding(
            padding: const EdgeInsets.only(top: 172),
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      children: [
        _SettingsGroup(
          title: l10n.settings_generalTitle,
          icon: Icons.settings_rounded,
          children: [
            _buildTextField(l10n.settings_appNameField, l10n.settings_appNameValue),
            const SizedBox(height: 16),
            _buildTextField(l10n.settings_orgField, l10n.settings_orgValue),
            const SizedBox(height: 24),
            
            // Language Selector
            Text(l10n.settings_language, 
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppTheme.lightBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.black.withOpacity(0.05)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: currentLocale.languageCode,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(value: 'en', child: Text('English')),
                    DropdownMenuItem(value: 'hi', child: Text('हिंदी (Hindi)')),
                    DropdownMenuItem(value: 'mr', child: Text('मराठी (Marathi)')),
                    DropdownMenuItem(value: 'ta', child: Text('தமிழ் (Tamil)')),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      ref.read(languageProvider.notifier).setLanguage(val);
                    }
                  }),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Theme Selector
            Text(l10n.settings_theme, 
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppTheme.lightBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.black.withOpacity(0.05)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<ThemeMode>(
                  value: currentTheme,
                  isExpanded: true,
                  items: [
                    DropdownMenuItem(value: ThemeMode.light, child: Text(l10n.settings_themeLight)),
                    DropdownMenuItem(value: ThemeMode.dark, child: Text(l10n.settings_themeDark)),
                    DropdownMenuItem(value: ThemeMode.system, child: Text(l10n.settings_themeSystem)),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      ref.read(themeProvider.notifier).setTheme(val);
                    }
                  }),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNotificationsTab(AppLocalizations l10n) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      children: [
        _SettingsGroup(
          title: l10n.settings_notifTitle,
          icon: Icons.notifications_rounded,
          children: [
            _buildSwitch(l10n.settings_notifPush, l10n.settings_notifPushDesc, _pushNotifications, (v) => setState(() => _pushNotifications = v)),
            const Divider(height: 1),
            _buildSwitch(l10n.settings_notifEmail, l10n.settings_notifEmailDesc, _emailNotifications, (v) => setState(() => _emailNotifications = v)),
            const Divider(height: 1),
            _buildSwitch(l10n.settings_notifSms, l10n.settings_notifSmsDesc, _smsNotifications, (v) => setState(() => _smsNotifications = v)),
            const Divider(height: 1),
            _buildSwitch(l10n.settings_notifSurvey, l10n.settings_notifSurveyDesc, _surveyReminders, (v) => setState(() => _surveyReminders = v)),
          ],
        ),
      ],
    );
  }

  Widget _buildSecurityTab(AppLocalizations l10n) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      children: [
        _SettingsGroup(
          title: l10n.settings_securityTitle,
          icon: Icons.security_rounded,
          children: [
            _buildSwitch(l10n.settings_secAutoLogout, l10n.settings_secAutoLogoutDesc, _autoLogout, (v) => setState(() => _autoLogout = v)),
            if (_autoLogout) ...[
              const SizedBox(height: 16),
              Text(l10n.settings_secLogoutTime, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppTheme.lightBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.black.withOpacity(0.05)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _logoutTime,
                    isExpanded: true,
                    items: [
                      DropdownMenuItem(value: '15', child: Text(l10n.settings_time15m)),
                      DropdownMenuItem(value: '30', child: Text(l10n.settings_time30m)),
                      DropdownMenuItem(value: '60', child: Text(l10n.settings_time1h)),
                      DropdownMenuItem(value: '120', child: Text(l10n.settings_time2h)),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _logoutTime = val);
                    }),
                ),
              ),
              const SizedBox(height: 16),
            ],
            const Divider(height: 1),
            _buildSwitch(l10n.settings_sec2FA, l10n.settings_sec2FADesc, _twoFactorAuth, (v) => setState(() => _twoFactorAuth = v)),
            const Divider(height: 1),
            _buildSwitch(l10n.settings_secBiometric, l10n.settings_secBiometricDesc, _biometricAuth, (v) => setState(() => _biometricAuth = v)),
          ],
        ),
      ],
    );
  }

  Widget _buildDataTab(AppLocalizations l10n) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      children: [
        _SettingsGroup(
          title: l10n.settings_dataTitle,
          icon: Icons.storage_rounded,
          children: [
            _buildSwitch(l10n.settings_dataAutoBackup, l10n.settings_dataAutoBackupDesc, _autoBackup, (v) => setState(() => _autoBackup = v)),
            if (_autoBackup) ...[
              const SizedBox(height: 16),
              Text(l10n.settings_dataBackupFreq, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppTheme.lightBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.black.withOpacity(0.05)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _backupFrequency,
                    isExpanded: true,
                    items: [
                      DropdownMenuItem(value: 'hourly', child: Text(l10n.settings_freqHourly)),
                      DropdownMenuItem(value: 'daily', child: Text(l10n.settings_freqDaily)),
                      DropdownMenuItem(value: 'weekly', child: Text(l10n.settings_freqWeekly)),
                      DropdownMenuItem(value: 'monthly', child: Text(l10n.settings_freqMonthly)),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _backupFrequency = val);
                    }),
                ),
              ),
              const SizedBox(height: 16),
            ],
            _buildTextField(l10n.settings_dataRetention, _dataRetention, isNumber: true, onChanged: (v) => _dataRetention = v),
            const SizedBox(height: 24),
            Text(l10n.settings_dataExportFormat, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppTheme.lightBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.black.withOpacity(0.05)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _exportFormat,
                  isExpanded: true,
                  items: [
                    DropdownMenuItem(value: 'excel', child: Text(l10n.settings_formatExcel)),
                    DropdownMenuItem(value: 'csv', child: Text(l10n.settings_formatCsv)),
                    DropdownMenuItem(value: 'pdf', child: Text(l10n.settings_formatPdf)),
                    DropdownMenuItem(value: 'json', child: Text(l10n.settings_formatJson)),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _exportFormat = val);
                  }),
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.settings_dataSyncing)));
                },
                icon: const Icon(Icons.sync_rounded),
                label: Text(l10n.settings_dataSyncBtn, style: const TextStyle(fontWeight: FontWeight.bold))),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTextField(String label, String initialValue, {bool isNumber = false, ValueChanged<String>? onChanged}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
        const SizedBox(height: 12),
        TextFormField(
          initialValue: initialValue,
          onChanged: onChanged,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w500),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppTheme.lightBg,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.black.withOpacity(0.05)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppTheme.primaryDark, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16))),
      ],
    );
  }

  Widget _buildSwitch(String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    return SwitchListTile(
      title: Text(title, style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 15, color: Colors.black87)),
      subtitle: Text(subtitle, style: GoogleFonts.inter(fontSize: 13, color: Colors.black45, fontWeight: FontWeight.w500)),
      value: value,
      onChanged: onChanged,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      activeColor: AppTheme.primaryDark,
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
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24), // Large radius for modern look
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryDark.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: AppTheme.primaryDark, size: 18),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(20),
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
