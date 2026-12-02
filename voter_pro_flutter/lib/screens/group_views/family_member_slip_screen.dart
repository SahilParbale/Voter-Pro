import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class FamilyMemberSlipScreen extends StatelessWidget {
  const FamilyMemberSlipScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: 'Family Member Slip',
            subtitle: 'Individual slips grouped by household',
          ),
          Expanded(
            child: AppEmptyState(
              icon: Icons.receipt_rounded,
              title: 'Family Member Slips',
              subtitle: 'Member-level polling slip generation is coming in the next update.',
            ),
          ),
        ],
      ),
    );
  }
}
