import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/group_wise_list.dart';

class AddressWiseScreen extends StatelessWidget {
  const AddressWiseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    return GroupWiseList(
      title: l10n.reports_addressWise,
      rpcFunction: 'get_address_counts',
      itemKey: 'address',
      countKey: 'count', // the RPC returns 'count'
      searchHint: 'Search Address...',
      dbFilterColumn: 'v_address',
    );
  }
}
