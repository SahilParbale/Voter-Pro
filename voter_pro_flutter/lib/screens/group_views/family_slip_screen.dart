import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class FamilySlipScreen extends StatelessWidget {
  const FamilySlipScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: 'Family Slip',
            subtitle: 'Printable household polling slips',
          ),
          Expanded(
            child: AppEmptyState(
              icon: Icons.receipt_long_rounded,
              title: 'Family Slip Generator',
              subtitle: 'Printable family polling slips are coming in the next update.',
            ),
          ),
        ],
      ),
    );
  }
}
