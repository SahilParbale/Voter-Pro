import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class SurveyFormScreen extends StatelessWidget {
  final List<Map<String, dynamic>> voters;
  const SurveyFormScreen({super.key, required this.voters});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: 'Survey Form',
            subtitle: 'Targeted voter survey workflow',
          ),
          Expanded(
            child: AppEmptyState(
              icon: Icons.assignment_outlined,
              title: 'Survey Form',
              subtitle: 'Targeted batch voter survey form is coming in the next update.',
            ),
          ),
        ],
      ),
    );
  }
}
