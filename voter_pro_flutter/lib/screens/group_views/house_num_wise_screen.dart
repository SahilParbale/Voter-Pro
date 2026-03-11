import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/group_wise_list.dart';

class HouseNumWiseScreen extends StatelessWidget {
  const HouseNumWiseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    return GroupWiseList(
      title: l10n.reports_houseNumberWise,
      rpcFunction: 'get_house_number_counts',
      itemKey: 'house_number',
      searchHint: 'Search House Number...',
      dbFilterColumn: 'house_number',
    );
  }
}
