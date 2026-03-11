import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/group_wise_list.dart';

class CasteWiseScreen extends StatelessWidget {
  const CasteWiseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    return GroupWiseList(
      title: l10n.reports_casteWise,
      rpcFunction: 'get_caste_counts',
      itemKey: 'caste_name',
      countKey: 'voter_count',
      searchHint: 'Search Caste...',
      dbFilterColumn: 'caste_name',
    );
  }
}
