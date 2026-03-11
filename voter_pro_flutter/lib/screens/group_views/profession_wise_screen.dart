import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/group_wise_list.dart';

class ProfessionWiseScreen extends StatelessWidget {
  const ProfessionWiseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    return GroupWiseList(
      title: l10n.reports_professionWise,
      rpcFunction: 'get_profession_counts',
      itemKey: 'profession',
      searchHint: 'Search Profession...',
      dbFilterColumn: 'profession',
    );
  }
}
