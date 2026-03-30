import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/core/theme.dart';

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

  void _submitSurvey() {
    if (_formKey.currentState?.validate() ?? false) {
      _formKey.currentState?.save();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Survey submitted successfully!')));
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
              label: const Text('New', style: TextStyle(color: Colors.white))),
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
            tabs: const [
              Tab(text: 'Non Voter'),
              Tab(text: 'Name Wise'),
              Tab(text: 'Society Wise'),
            ])),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildNonVoterTab(l10n),
              _buildComingSoonTab('Name Wise Survey', Icons.people_outline),
              _buildComingSoonTab('Society Wise Survey', Icons.business),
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
                const Text(
                  'No Surveys Available',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text(
                  'Click the Add button to create a new survey',
                  style: TextStyle(color: Colors.grey)),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () => setState(() => _showForm = true),
                  icon: const Icon(Icons.add),
                  label: const Text('Create Survey'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white)),
              ]))),
        const SizedBox(height: 24),
        const Text('Recent Survey Activity', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        _buildRecentActivityItem('राज कुमार शर्मा', '2 hours ago', 'Completed by Volunteer'),
        _buildRecentActivityItem('सुनीता देवी', '1 day ago', 'Completed by Field Worker'),
        _buildRecentActivityItem('अमित वर्मा', '2 days ago', 'Pending', isPending: true),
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

  Widget _buildComingSoonTab(String title, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('This feature is coming soon.', style: TextStyle(color: Colors.grey)),
        ]));
  }

  Widget _buildSurveyForm(AppLocalizations l10n) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Non-Voter Survey Form', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            TextButton(
              onPressed: () => setState(() => _showForm = false),
              child: const Text('Cancel')),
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
                  _buildTextField('Voter Name *', 'voterName', required: true),
                  const SizedBox(height: 16),
                  _buildTextField('Mobile Number *', 'mobile', required: true, isPhone: true),
                  const SizedBox(height: 16),
                  _buildTextField('Complete Address *', 'address', required: true, maxLines: 2),
                  const SizedBox(height: 16),
                  _buildTextField('Profession', 'profession'),
                  const SizedBox(height: 16),
                  _buildDropdown('Political Preference', 'politicalPreference', ['Party A', 'Party B', 'Independent', 'Undecided']),
                  const SizedBox(height: 16),
                  _buildDropdown('Likely to Vote', 'likelyToVote', ['Definitely', 'Probably', 'Maybe', 'Unlikely']),
                  const SizedBox(height: 16),
                  _buildTextField('Main Issues/Concerns', 'issues', maxLines: 2),
                  const SizedBox(height: 16),
                  _buildTextField('Suggestions', 'suggestions', maxLines: 3),
                  const SizedBox(height: 32),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    onPressed: _submitSurvey,
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Submit Survey', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
                ])))),
      ]);
  }

  Widget _buildTextField(String label, String key, {bool required = false, bool isPhone = false, int maxLines = 1}) {
    return TextFormField(
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16)),
      keyboardType: isPhone ? TextInputType.phone : TextInputType.text,
      maxLines: maxLines,
      validator: required
          ? (v) => v == null || v.isEmpty ? 'This field is required' : null
          : null,
      onSaved: (v) => _surveyData[key] = v);
  }

  Widget _buildDropdown(String label, String key, List<String> options) {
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
      items: options
          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
          .toList(),
      onChanged: (v) {},
      onSaved: (v) => _surveyData[key] = v);
  }
}
