import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
      const SnackBar(content: Text('Settings saved successfully')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(l10n.dashboard_settings),
        elevation: 0,
        actions: [
          TextButton.icon(
            onPressed: _handleSave,
            icon: const Icon(Icons.save, color: Colors.white, size: 20),
            label: Text(l10n.common_save, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: Theme.of(context).cardColor,
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              labelColor: Theme.of(context).primaryColor,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Theme.of(context).primaryColor,
              tabs: const [
                Tab(text: 'General'),
                Tab(text: 'Notifications'),
                Tab(text: 'Security'),
                Tab(text: 'Data'),
              ],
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
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.settings, color: Colors.blue),
                    SizedBox(width: 8),
                    Text('General Settings', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
                const Divider(height: 32),
                _buildTextField('App Name', 'Voter Management System'),
                const SizedBox(height: 16),
                _buildTextField('Organization', 'Political Party Organization'),
                const SizedBox(height: 16),
                
                // Language Selector
                const Text('Default Language', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: currentLocale.languageCode,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'en', child: Text('English')),
                    DropdownMenuItem(value: 'mr', child: Text('मराठी (Marathi)')),
                    DropdownMenuItem(value: 'ta', child: Text('தமிழ் (Tamil)')),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      ref.read(languageProvider.notifier).setLanguage(val);
                    }
                  },
                ),
                
                const SizedBox(height: 16),
                
                // Theme Selector
                const Text('Theme Preference', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                const SizedBox(height: 8),
                DropdownButtonFormField<ThemeMode>(
                  value: currentTheme,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                  ),
                  items: const [
                    DropdownMenuItem(value: ThemeMode.light, child: Text('Light Theme')),
                    DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark Theme')),
                    DropdownMenuItem(value: ThemeMode.system, child: Text('System Default')),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      ref.read(themeProvider.notifier).setTheme(val);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationsTab(AppLocalizations l10n) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.notifications, color: Colors.blue),
                    SizedBox(width: 8),
                    Text('Notifications', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
                const Divider(height: 32),
                _buildSwitch('Push Notifications', 'Receive push alerts on device', _pushNotifications, (v) => setState(() => _pushNotifications = v)),
                const Divider(),
                _buildSwitch('Email Notifications', 'Receive daily and weekly summaries', _emailNotifications, (v) => setState(() => _emailNotifications = v)),
                const Divider(),
                _buildSwitch('SMS Notifications', 'Receive critical alerts via SMS', _smsNotifications, (v) => setState(() => _smsNotifications = v)),
                const Divider(),
                _buildSwitch('Survey Reminders', 'Get notified about pending surveys', _surveyReminders, (v) => setState(() => _surveyReminders = v)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSecurityTab(AppLocalizations l10n) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.security, color: Colors.blue),
                    SizedBox(width: 8),
                    Text('Security', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
                const Divider(height: 32),
                _buildSwitch('Auto Logout', 'Automatically logout after inactivity', _autoLogout, (v) => setState(() => _autoLogout = v)),
                if (_autoLogout) ...[
                  const SizedBox(height: 16),
                  const Text('Auto Logout Time', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _logoutTime,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                    ),
                    items: const [
                      DropdownMenuItem(value: '15', child: Text('15 Minutes')),
                      DropdownMenuItem(value: '30', child: Text('30 Minutes')),
                      DropdownMenuItem(value: '60', child: Text('1 Hour')),
                      DropdownMenuItem(value: '120', child: Text('2 Hours')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _logoutTime = val);
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                const Divider(),
                _buildSwitch('Two-Factor Authentication', 'Require OTP for login', _twoFactorAuth, (v) => setState(() => _twoFactorAuth = v)),
                const Divider(),
                _buildSwitch('Biometric Authentication', 'Use fingerprint/face ID', _biometricAuth, (v) => setState(() => _biometricAuth = v)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDataTab(AppLocalizations l10n) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.storage, color: Colors.blue),
                    SizedBox(width: 8),
                    Text('Data & Backup', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
                const Divider(height: 32),
                _buildSwitch('Auto Backup', 'Automatically backup data to cloud', _autoBackup, (v) => setState(() => _autoBackup = v)),
                if (_autoBackup) ...[
                  const SizedBox(height: 16),
                  const Text('Backup Frequency', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _backupFrequency,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'hourly', child: Text('Hourly')),
                      DropdownMenuItem(value: 'daily', child: Text('Daily')),
                      DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                      DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _backupFrequency = val);
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                _buildTextField('Data Retention (Days)', _dataRetention, isNumber: true, onChanged: (v) => _dataRetention = v),
                const SizedBox(height: 16),
                const Text('Default Export Format', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _exportFormat,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'excel', child: Text('Excel (.xlsx)')),
                    DropdownMenuItem(value: 'csv', child: Text('CSV')),
                    DropdownMenuItem(value: 'pdf', child: Text('PDF')),
                    DropdownMenuItem(value: 'json', child: Text('JSON')),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _exportFormat = val);
                  },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Syncing data with cloud...')),
                      );
                    },
                    icon: const Icon(Icons.sync),
                    label: const Text('Sync Now'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(String label, String initialValue, {bool isNumber = false, ValueChanged<String>? onChanged}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        TextFormField(
          initialValue: initialValue,
          onChanged: onChanged,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
        ),
      ],
    );
  }

  Widget _buildSwitch(String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    return SwitchListTile(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      value: value,
      onChanged: onChanged,
      contentPadding: EdgeInsets.zero,
      activeColor: Theme.of(context).primaryColor,
    );
  }
}
