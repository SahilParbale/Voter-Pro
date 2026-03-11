// Helper to generate a placeholder screen stub
// This generates: reports, statistics, settings, user_management,
// survey, survey_form, ward_map, query, about + all group_views

const fs = require('fs');
const path = require('path');

const base = String.raw`C:\Users\SAHIL\Downloads\Office\Voter-Pro\voter_pro_flutter\lib`;

function stub(className, title, icon = 'construction_rounded') {
    return `import 'package:flutter/material.dart';

class ${className} extends StatelessWidget {
  const ${className}({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('${title}'),
        leading: Navigator.canPop(context) ? const BackButton() : null,
      ),
      body: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.${icon}, size: 64, color: Color(0xFFCBD5E1)),
            SizedBox(height: 16),
            Text(
              '${title}',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
            ),
            SizedBox(height: 8),
            Text(
              'Coming soon — implementation in progress',
              style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
            ),
          ],
        ),
      ),
    );
  }
}
`;
}

const screens = [
    { file: 'screens/reports_screen.dart', cls: 'ReportsScreen', title: 'Reports', icon: 'bar_chart_rounded' },
    { file: 'screens/statistics_screen.dart', cls: 'StatisticsScreen', title: 'Statistics', icon: 'pie_chart_rounded' },
    { file: 'screens/settings_screen.dart', cls: 'SettingsScreen', title: 'Settings', icon: 'settings_rounded' },
    { file: 'screens/user_management_screen.dart', cls: 'UserManagementScreen', title: 'User Management', icon: 'group_rounded' },
    { file: 'screens/survey_screen.dart', cls: 'SurveyScreen', title: 'Survey', icon: 'assignment_rounded' },
    { file: 'screens/survey_form_screen.dart', cls: 'SurveyFormScreen', title: 'Survey Form', icon: 'edit_note_rounded' },
    { file: 'screens/ward_map_screen.dart', cls: 'WardMapScreen', title: 'Ward Map', icon: 'map_rounded' },
    { file: 'screens/query_screen.dart', cls: 'QueryScreen', title: 'Query', icon: 'query_stats_rounded' },
    { file: 'screens/about_screen.dart', cls: 'AboutScreen', title: 'About', icon: 'info_outline_rounded' },
    { file: 'screens/group_views/address_wise_screen.dart', cls: 'AddressWiseScreen', title: 'Address Wise', icon: 'location_on_rounded' },
    { file: 'screens/group_views/caste_wise_screen.dart', cls: 'CasteWiseScreen', title: 'Caste Wise', icon: 'people_rounded' },
    { file: 'screens/group_views/family_wise_screen.dart', cls: 'FamilyWiseScreen', title: 'Family Wise', icon: 'family_restroom_rounded' },
    { file: 'screens/group_views/house_number_wise_screen.dart', cls: 'HouseNumberWiseScreen', title: 'House Number Wise', icon: 'home_rounded' },
    { file: 'screens/group_views/last_name_wise_screen.dart', cls: 'LastNameWiseScreen', title: 'Last Name Wise', icon: 'sort_by_alpha_rounded' },
    { file: 'screens/group_views/nagar_wise_screen.dart', cls: 'NagarWiseScreen', title: 'Nagar Wise', icon: 'apartment_rounded' },
    { file: 'screens/group_views/society_wise_screen.dart', cls: 'SocietyWiseScreen', title: 'Society Wise', icon: 'villa_rounded' },
    { file: 'screens/group_views/education_wise_screen.dart', cls: 'EducationWiseScreen', title: 'Education Wise', icon: 'school_rounded' },
    { file: 'screens/group_views/profession_wise_screen.dart', cls: 'ProfessionWiseScreen', title: 'Profession Wise', icon: 'work_rounded' },
    { file: 'screens/group_views/duplicate_voters_screen.dart', cls: 'DuplicateVotersScreen', title: 'Duplicate Voters', icon: 'content_copy_rounded' },
    { file: 'screens/group_views/special_voters_screen.dart', cls: 'SpecialVotersScreen', title: 'Special Voters', icon: 'star_rounded' },
    { file: 'screens/group_views/family_slip_screen.dart', cls: 'FamilySlipScreen', title: 'Family Slip', icon: 'receipt_long_rounded' },
    { file: 'screens/group_views/family_voting_list_screen.dart', cls: 'FamilyVotingListScreen', title: 'Family Voting List', icon: 'how_to_vote_rounded' },
    { file: 'screens/group_views/family_member_slip_screen.dart', cls: 'FamilyMemberSlipScreen', title: 'Family Member Slip', icon: 'receipt_rounded' },
];

let created = 0;
for (const s of screens) {
    let content = stub(s.cls, s.title, s.icon);
    // SurveyFormScreen needs a voters param
    if (s.cls === 'SurveyFormScreen') {
        content = `import 'package:flutter/material.dart';\n\nclass SurveyFormScreen extends StatelessWidget {\n  final List<Map<String, dynamic>> voters;\n  const SurveyFormScreen({super.key, required this.voters});\n\n  @override\n  Widget build(BuildContext context) {\n    return Scaffold(\n      appBar: AppBar(title: const Text('Survey Form'), leading: const BackButton()),\n      body: const Center(child: Text('Survey Form — coming soon')),\n    );\n  }\n}\n`;
    }
    const fullPath = path.join(base, s.file);
    const dir = path.dirname(fullPath);
    if (!fs.existsSync(dir)) fs.mkdirSync(dir, { recursive: true });
    if (!fs.existsSync(fullPath)) {
        fs.writeFileSync(fullPath, content, 'utf8');
        created++;
        console.log('Created:', s.file);
    } else {
        console.log('Skipped (exists):', s.file);
    }
}
console.log(`\nDone. Created ${created} stub screens.`);
