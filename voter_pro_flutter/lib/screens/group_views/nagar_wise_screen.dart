import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/group_wise_list.dart';

class NagarWiseScreen extends StatelessWidget {
  const NagarWiseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return GroupWiseList(
      title: l10n.reports_nagarWise,
      rpcFunction: 'get_tenant_nagar_groups',
      itemKey: 'nagar_key',
      searchHint: l10n.group_searchNagar,
      dbFilterColumn: 'nagar_bucket',
    );
  }
}
