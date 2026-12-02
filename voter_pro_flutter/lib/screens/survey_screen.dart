import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/theme.dart';
<<<<<<< HEAD
import 'package:voter_pro_flutter/utils/l10n_format.dart';
=======
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

class SurveyScreen extends StatefulWidget {
  const SurveyScreen({super.key});

  @override
  State<SurveyScreen> createState() => _SurveyScreenState();
}

class _SurveyScreenState extends State<SurveyScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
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
<<<<<<< HEAD
        SnackBar(content: Text(l10n.survey_submitSuccess)));
=======
        const SnackBar(
          content: Text('Survey submitted successfully!'),
          backgroundColor: AppTheme.successColor,
        ),
      );
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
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
<<<<<<< HEAD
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
=======
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            onBack: () {
              if (_showForm) {
                setState(() => _showForm = false);
              } else {
                Navigator.of(context).pop();
              }
            },
            title: _showForm ? 'New Voter Survey' : l10n.dashboard_survey,
            subtitle: _showForm
                ? 'Capture voter outreach & feedback'
                : 'Field survey tracking & outreach logs',
            actions: [
              if (!_showForm)
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _showForm = true),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.add_rounded, color: AppTheme.primaryDark, size: 18),
                          const SizedBox(width: 4),
                          Text(
                            'New',
                            style: GoogleFonts.inter(
                              color: AppTheme.primaryDark,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
            bottom: _showForm
                ? null
                : Container(
                    height: 44,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      dividerColor: Colors.transparent,
                      indicatorSize: TabBarIndicatorSize.tab,
                      indicator: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      labelColor: AppTheme.primaryDark,
                      unselectedLabelColor: Colors.white.withValues(alpha: 0.9),
                      labelStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 12.5),
                      unselectedLabelStyle:
                          GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 12.5),
                      tabs: const [
                        Tab(text: 'Non Voter'),
                        Tab(text: 'Name Wise'),
                        Tab(text: 'Society Wise'),
                      ],
                    ),
                  ),
          ),
          Expanded(
            child: _showForm
                ? _buildSurveyForm()
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildNonVoterTab(),
                      const AppEmptyState(
                        icon: Icons.people_outline_rounded,
                        title: 'Name Wise Survey',
                        subtitle: 'Name-based field survey workflows are coming soon.',
                      ),
                      const AppEmptyState(
                        icon: Icons.business_rounded,
                        title: 'Society Wise Survey',
                        subtitle: 'Society-level survey workflows are coming soon.',
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildNonVoterTab() {
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
    return ListView(
      padding: const EdgeInsets.all(AppTheme.pagePadding),
      children: [
<<<<<<< HEAD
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

=======
        AppCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppTheme.brand50,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.brand200),
                ),
                child: const Icon(
                  Icons.assignment_add,
                  size: 30,
                  color: AppTheme.primaryDark,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Start a Field Survey',
                style: GoogleFonts.inter(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Record voter preferences, issues, and suggestions directly from the field.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  color: AppTheme.inkMuted,
                  fontSize: 13.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => setState(() => _showForm = true),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Create Survey'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const AppSectionHeader(
          title: 'Recent Survey Activity',
          subtitle: 'Latest field submissions',
        ),
        const SizedBox(height: 12),
        _buildRecentActivityItem('राज कुमार शर्मा', '2 hours ago', 'Completed by Volunteer'),
        const SizedBox(height: 10),
        _buildRecentActivityItem('सुनीता देवी', '1 day ago', 'Completed by Field Worker'),
        const SizedBox(height: 10),
        _buildRecentActivityItem('अमित वर्मा', '2 days ago', 'Pending Review', isPending: true),
      ],
    );
  }

  Widget _buildRecentActivityItem(
    String name,
    String time,
    String status, {
    bool isPending = false,
  }) {
    final badgeColor = isPending ? AppTheme.primaryColor : AppTheme.successColor;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppTheme.brand50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.brand200),
            ),
            child: const Icon(Icons.person_rounded, color: AppTheme.primaryDark, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  status,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    color: AppTheme.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AppStatusPill(
                label: isPending ? 'Pending' : 'Done',
                color: badgeColor,
                icon: isPending ? Icons.schedule_rounded : Icons.check_circle_rounded,
              ),
              const SizedBox(height: 5),
              Text(
                time,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  color: AppTheme.inkMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSurveyForm() {
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
    return ListView(
      padding: const EdgeInsets.all(AppTheme.pagePadding),
      children: [
<<<<<<< HEAD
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
=======
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.brand50,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.assignment_outlined,
                        color: AppTheme.primaryDark,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Non-Voter Survey Form',
                      style: GoogleFonts.inter(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.inkPrimary,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 28),
                _buildTextField('Voter Name *', 'voterName', required: true),
                const SizedBox(height: 14),
                _buildTextField('Mobile Number *', 'mobile', required: true, isPhone: true),
                const SizedBox(height: 14),
                _buildTextField('Complete Address *', 'address', required: true, maxLines: 2),
                const SizedBox(height: 14),
                _buildTextField('Profession', 'profession'),
                const SizedBox(height: 14),
                _buildDropdown(
                  'Political Preference',
                  'politicalPreference',
                  ['Party A', 'Party B', 'Independent', 'Undecided'],
                ),
                const SizedBox(height: 14),
                _buildDropdown(
                  'Likely to Vote',
                  'likelyToVote',
                  ['Definitely', 'Probably', 'Maybe', 'Unlikely'],
                ),
                const SizedBox(height: 14),
                _buildTextField('Main Issues / Concerns', 'issues', maxLines: 2),
                const SizedBox(height: 14),
                _buildTextField('Suggestions', 'suggestions', maxLines: 3),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _showForm = false),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.successColor,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _submitSurvey,
                        icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                        label: const Text('Submit Survey'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(
    String label,
    String key, {
    bool required = false,
    bool isPhone = false,
    int maxLines = 1,
  }) {
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
    return TextFormField(
      decoration: InputDecoration(labelText: label),
      keyboardType: isPhone ? TextInputType.phone : TextInputType.text,
      maxLines: maxLines,
      validator: required
<<<<<<< HEAD
          ? (v) => v == null || v.isEmpty ? l10n.common_requiredField : null
=======
          ? (v) => v == null || v.trim().isEmpty ? 'This field is required' : null
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
          : null,
      onSaved: (v) => _surveyData[key] = v,
    );
  }

  Widget _buildDropdown(String label, String key, Map<String, String> options) {
    return DropdownButtonFormField<String>(
      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.primaryDark),
      style: GoogleFonts.inter(
        color: AppTheme.inkPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
<<<<<<< HEAD
      items: options.entries
          .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
          .toList(),
      onChanged: (v) {},
      onSaved: (v) => _surveyData[key] = v);
=======
      dropdownColor: Colors.white,
      decoration: InputDecoration(labelText: label),
      items: options.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
      onChanged: (_) {},
      onSaved: (v) => _surveyData[key] = v,
    );
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
  }
}
