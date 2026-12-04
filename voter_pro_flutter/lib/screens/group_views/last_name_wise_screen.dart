import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/group_wise_list.dart';

class LastNameWiseScreen extends StatelessWidget {
  const LastNameWiseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    return GroupWiseList(
      title: l10n.reports_lastNameWise,
      rpcFunction: 'get_lastname_counts',
      groupType: 'last_name',
      itemKey: 'last_name',
      searchHint: l10n.group_searchLastName,
      dbFilterColumn: 'applicant_last_name',
      isIlikeFilter: false,
    );
  }
}
