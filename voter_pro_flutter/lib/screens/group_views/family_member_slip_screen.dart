import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';

class FamilyMemberSlipScreen extends StatelessWidget {
  const FamilyMemberSlipScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.reports_familyMemberSlip),
        leading: Navigator.canPop(context) ? const BackButton() : null),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.receipt_rounded, size: 64, color: Color(0xFFCBD5E1)),
            const SizedBox(height: 16),
            Text(
              l10n.reports_familyMemberSlip,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey)),
            const SizedBox(height: 8),
            Text(
              l10n.common_comingSoonInProgress,
              style: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8))),
          ])));
  }
}
