import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';

class SurveyScreen extends StatefulWidget {
  const SurveyScreen({super.key});

  @override
  State<SurveyScreen> createState() => _SurveyScreenState();
}

class _SurveyScreenState extends State<SurveyScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _showForm = false;

  final _formKey = GlobalKey<FormState>();
  final Map<String, dynamic> _surveyData = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _submitSurvey(AppLocalizations l10n) {
    if (_formKey.currentState?.validate() ?? false) {
      _formKey.currentState?.save();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.survey_submitSuccess)));
      setState(() {
        _showForm = false;
        _surveyData.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(l10n.dashboard_survey),
        elevation: 0,
        actions: [
          if (!_showForm)
            TextButton.icon(
              onPressed: () => setState(() => _showForm = true),
              icon: const Icon(Icons.add, color: Colors.white, size: 20),
              label: Text(l10n.survey_newBtn, style: const TextStyle(color: Colors.white))),
        ]),
      body: _showForm ? _buildSurveyForm(l10n) : _buildSurveyDashboard(l10n));
  }

  Widget _buildSurveyDashboard(AppLocalizations l10n) {
    return Column(
      children: [
        Container(
          color: Colors.white,
          child: TabBar(
            controller: _tabController,
            labelColor: AppTheme.primaryColor,
            unselectedLabelColor: Colors.grey,
            indicatorColor: AppTheme.primaryColor,
            tabs: [
              Tab(text: l10n.survey_tabNonVoter),
              Tab(text: l10n.survey_tabNameWise),
              Tab(text: l10n.survey_tabSocietyWise),
            ])),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildNonVoterTab(l10n),
              _buildComingSoonTab(l10n.survey_nameWiseTitle, l10n.survey_comingSoonDesc, Icons.people_outline),
              _buildComingSoonTab(l10n.survey_societyWiseTitle, l10n.survey_comingSoonDesc, Icons.business),
            ])),
      ]);
  }

  Widget _buildNonVoterTab(AppLocalizations l10n) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
      children: [
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                const Icon(Icons.assignment_outlined, size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                Text(
                  l10n.survey_noSurveys,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(
                  l10n.survey_noSurveysDesc,
                  style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () => setState(() => _showForm = true),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.survey_createBtn),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white)),
              ]))),
        const SizedBox(height: 24),
        Text(l10n.survey_recentActivity, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        _buildRecentActivityItem(
          l10n.survey_mockName1,
          l10n.survey_hoursAgo(L10nFormat.digits(context, '2')),
          l10n.survey_completedVolunteer,
        ),
        _buildRecentActivityItem(
          l10n.survey_mockName2,
          l10n.survey_dayAgo(L10nFormat.digits(context, '1')),
          l10n.survey_completedFieldWorker,
        ),
        _buildRecentActivityItem(
          l10n.survey_mockName3,
          l10n.survey_daysAgo(L10nFormat.digits(context, '2')),
          l10n.survey_statusPending,
          isPending: true,
        ),
      ]);
  }

  Widget _buildRecentActivityItem(String name, String time, String status, {bool isPending = false}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
          child: const Icon(Icons.person, color: AppTheme.primaryColor)),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(status),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(time, style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 4),
            Icon(
              isPending ? Icons.schedule : Icons.check_circle,
              color: isPending ? AppTheme.brand500 : Colors.green,
              size: 20),
          ])));
  }

  Widget _buildComingSoonTab(String title, String subtitle, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(subtitle, style: const TextStyle(color: Colors.grey)),
        ]));
  }

  Widget _buildSurveyForm(AppLocalizations l10n) {
    final politicalOptions = {
      'party_a': l10n.survey_partyA,
      'party_b': l10n.survey_partyB,
      'independent': l10n.survey_independent,
      'undecided': l10n.survey_undecided,
    };
    final likelihoodOptions = {
      'definitely': l10n.survey_definitely,
      'probably': l10n.survey_probably,
      'maybe': l10n.survey_maybe,
      'unlikely': l10n.survey_unlikely,
    };

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(l10n.survey_formTitle, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            TextButton(
              onPressed: () => setState(() => _showForm = false),
              child: Text(l10n.common_cancel)),
          ]),
        const SizedBox(height: 16),
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildTextField(l10n, l10n.survey_voterNameRequired, 'voterName', required: true),
                  const SizedBox(height: 16),
                  _buildTextField(l10n, l10n.survey_mobileRequired, 'mobile', required: true, isPhone: true),
                  const SizedBox(height: 16),
                  _buildTextField(l10n, l10n.survey_addressRequired, 'address', required: true, maxLines: 2),
                  const SizedBox(height: 16),
                  _buildTextField(l10n, l10n.voter_profession, 'profession'),
                  const SizedBox(height: 16),
                  _buildDropdown(l10n.survey_politicalPreference, 'politicalPreference', politicalOptions),
                  const SizedBox(height: 16),
                  _buildDropdown(l10n.survey_likelyToVote, 'likelyToVote', likelihoodOptions),
                  const SizedBox(height: 16),
                  _buildTextField(l10n, l10n.survey_issuesConcerns, 'issues', maxLines: 2),
                  const SizedBox(height: 16),
                  _buildTextField(l10n, l10n.survey_suggestions, 'suggestions', maxLines: 3),
                  const SizedBox(height: 32),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    onPressed: () => _submitSurvey(l10n),
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text(l10n.survey_submitBtn, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
                ])))),
      ]);
  }

  Widget _buildTextField(AppLocalizations l10n, String label, String key, {bool required = false, bool isPhone = false, int maxLines = 1}) {
    return TextFormField(
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16)),
      keyboardType: isPhone ? TextInputType.phone : TextInputType.text,
      maxLines: maxLines,
      validator: required
          ? (v) => v == null || v.isEmpty ? l10n.common_requiredField : null
          : null,
      onSaved: (v) => _surveyData[key] = v);
  }

  Widget _buildDropdown(String label, String key, Map<String, String> options) {
    return DropdownButtonFormField<String>(
      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.primaryDark),
      style: GoogleFonts.inter(color: Colors.black87, fontSize: 14, fontWeight: FontWeight.w600),
      dropdownColor: Colors.white,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.inter(color: Colors.black54, fontWeight: FontWeight.normal),
        filled: true,
        fillColor: Colors.grey.shade50,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primaryDark),
        ),
      ),
      items: options.entries
          .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
          .toList(),
      onChanged: (v) {},
      onSaved: (v) => _surveyData[key] = v);
  }
}
