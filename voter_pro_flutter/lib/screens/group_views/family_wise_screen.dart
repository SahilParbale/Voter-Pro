import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class FamilyWiseScreen extends StatelessWidget {
  const FamilyWiseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: 'Family Wise',
            subtitle: 'Household & family voter grouping',
          ),
          Expanded(
            child: AppEmptyState(
              icon: Icons.family_restroom_rounded,
              title: 'Family Wise Module',
              subtitle: 'Household grouping and family analytics are coming in the next update.',
            ),
          ),
        ],
      ),
    );
  }
}
