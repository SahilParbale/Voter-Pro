import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/group_wise_list.dart';

class SocietyWiseScreen extends StatelessWidget {
  const SocietyWiseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return GroupWiseList(
      title: l10n.reports_societyWise,
      rpcFunction: 'get_tenant_society_groups',
      itemKey: 'society_key',
      searchHint: l10n.group_searchSociety,
      dbFilterColumn: 'society_bucket',
    );
  }
}
