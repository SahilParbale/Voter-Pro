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
      const SnackBar(
        content: Text('Settings saved successfully'),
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
                color: AppTheme.primaryColor,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.maybePop(context),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'CONFIGURATION',
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: _handleSave,
                        icon: const Icon(Icons.save_rounded, color: Colors.white),
                        tooltip: l10n.common_save,
                      ),
                    ],
                  ),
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
                  color: AppTheme.primaryColor.withOpacity(0.08),
                  border: Border.all(
                    color: AppTheme.primaryColor.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                labelColor: AppTheme.primaryColor,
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
                tabs: const [
                  Tab(text: 'GENERAL'),
                  Tab(text: 'NOTIFICATIONS'),
                  Tab(text: 'SECURITY'),
                  Tab(text: 'DATA'),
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
          title: 'General Settings',
          icon: Icons.settings_rounded,
          children: [
            _buildTextField('App Name', 'Voter Management System'),
            const SizedBox(height: 16),
            _buildTextField('Organization', 'Political Party Organization'),
            const SizedBox(height: 24),
            
            // Language Selector
            const Text('Default Language', 
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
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
            const Text('Theme Preference', 
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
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
                  items: const [
                    DropdownMenuItem(value: ThemeMode.light, child: Text('Light Theme')),
                    DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark Theme')),
                    DropdownMenuItem(value: ThemeMode.system, child: Text('System Default')),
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
          title: 'Notifications',
          icon: Icons.notifications_rounded,
          children: [
            _buildSwitch('Push Notifications', 'Receive push alerts on device', _pushNotifications, (v) => setState(() => _pushNotifications = v)),
            const Divider(height: 1),
            _buildSwitch('Email Notifications', 'Receive daily and weekly summaries', _emailNotifications, (v) => setState(() => _emailNotifications = v)),
            const Divider(height: 1),
            _buildSwitch('SMS Notifications', 'Receive critical alerts via SMS', _smsNotifications, (v) => setState(() => _smsNotifications = v)),
            const Divider(height: 1),
            _buildSwitch('Survey Reminders', 'Get notified about pending surveys', _surveyReminders, (v) => setState(() => _surveyReminders = v)),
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
          title: 'Security',
          icon: Icons.security_rounded,
          children: [
            _buildSwitch('Auto Logout', 'Automatically logout after inactivity', _autoLogout, (v) => setState(() => _autoLogout = v)),
            if (_autoLogout) ...[
              const SizedBox(height: 16),
              const Text('Auto Logout Time', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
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
                    items: const [
                      DropdownMenuItem(value: '15', child: Text('15 Minutes')),
                      DropdownMenuItem(value: '30', child: Text('30 Minutes')),
                      DropdownMenuItem(value: '60', child: Text('1 Hour')),
                      DropdownMenuItem(value: '120', child: Text('2 Hours')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _logoutTime = val);
                    }),
                ),
              ),
              const SizedBox(height: 16),
            ],
            const Divider(height: 1),
            _buildSwitch('Two-Factor Authentication', 'Require OTP for login', _twoFactorAuth, (v) => setState(() => _twoFactorAuth = v)),
            const Divider(height: 1),
            _buildSwitch('Biometric Authentication', 'Use fingerprint/face ID', _biometricAuth, (v) => setState(() => _biometricAuth = v)),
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
          title: 'Data & Backup',
          icon: Icons.storage_rounded,
          children: [
            _buildSwitch('Auto Backup', 'Automatically backup data to cloud', _autoBackup, (v) => setState(() => _autoBackup = v)),
            if (_autoBackup) ...[
              const SizedBox(height: 16),
              const Text('Backup Frequency', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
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
                    items: const [
                      DropdownMenuItem(value: 'hourly', child: Text('Hourly')),
                      DropdownMenuItem(value: 'daily', child: Text('Daily')),
                      DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                      DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _backupFrequency = val);
                    }),
                ),
              ),
              const SizedBox(height: 16),
            ],
            _buildTextField('Data Retention (Days)', _dataRetention, isNumber: true, onChanged: (v) => _dataRetention = v),
            const SizedBox(height: 24),
            const Text('Default Export Format', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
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
                  items: const [
                    DropdownMenuItem(value: 'excel', child: Text('Excel (.xlsx)')),
                    DropdownMenuItem(value: 'csv', child: Text('CSV')),
                    DropdownMenuItem(value: 'pdf', child: Text('PDF')),
                    DropdownMenuItem(value: 'json', child: Text('JSON')),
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
                    const SnackBar(content: Text('Syncing data with cloud...')));
                },
                icon: const Icon(Icons.sync_rounded),
                label: const Text('Sync with Cloud', style: TextStyle(fontWeight: FontWeight.bold))),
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
              borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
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
      activeColor: AppTheme.primaryColor,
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
                    color: AppTheme.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: AppTheme.primaryColor, size: 18),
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
