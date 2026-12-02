import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class FamilyVotingListScreen extends StatelessWidget {
  const FamilyVotingListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: 'Family Voting List',
            subtitle: 'Household voting status & outreach tracking',
          ),
          Expanded(
            child: AppEmptyState(
              icon: Icons.how_to_vote_rounded,
              title: 'Family Voting List',
              subtitle: 'Household voting status tracking is coming in the next update.',
            ),
          ),
        ],
      ),
    );
  }
}
