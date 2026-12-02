import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/group_wise_list.dart';

class BoothWiseScreen extends StatelessWidget {
  const BoothWiseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    return GroupWiseList(
      title: l10n.reports_boothWise,
      rpcFunction: 'get_part_no_counts',
      itemKey: 'part_no',
      countKey: 'count', // the RPC returns 'count'
      searchHint: l10n.group_searchBooth,
      dbFilterColumn: 'part_no');
  }
}
