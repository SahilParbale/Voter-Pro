import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/group_wise_list.dart';

class EducationWiseScreen extends StatelessWidget {
  const EducationWiseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    return GroupWiseList(
      title: l10n.reports_educationWise,
      rpcFunction: 'get_education_counts',
      itemKey: 'education',
      searchHint: 'Search Education...',
      dbFilterColumn: 'education',
    );
  }
}
