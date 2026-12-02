import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';

class UserDetailScreen extends StatelessWidget {
  final Map<String, dynamic> voter;
  const UserDetailScreen({super.key, required this.voter});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final name = L10nFormat.voterName(context, voter);
    final rawVoterId = voter['voter_id'] as String? ?? voter['epic_number'] as String? ?? '';
    final voterId = L10nFormat.digits(context, rawVoterId);
    final rawMobile = voter['mobile_no'] as String? ?? voter['mobile_number'] as String? ?? '';
    final mobile = L10nFormat.digits(context, rawMobile);
    final age = L10nFormat.digits(context, voter['age']?.toString() ?? '');
    final rawGender = voter['gender'] as String? ?? '';
    final gender = rawGender.isNotEmpty ? L10nFormat.gender(context, rawGender) : '';
    final address = L10nFormat.voterAddress(context, voter);
    final partNo = L10nFormat.digits(context, voter['part_no']?.toString() ?? '');
    final caste = L10nFormat.digits(context, voter['caste_name'] as String? ?? voter['caste'] as String? ?? '');
    final education = L10nFormat.digits(context, voter['education'] as String? ?? '');
    final profession = L10nFormat.digits(context, voter['profession'] as String? ?? '');
    final boothAddr = L10nFormat.voterBoothAddress(context, voter);
    final houseNo = L10nFormat.digits(context, voter['house_number'] as String? ?? '');
    final nagar = L10nFormat.digits(context, voter['nagar'] as String? ?? '');
    final society = L10nFormat.digits(context, voter['society'] as String? ?? '');

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ─── Hero header ───
          SliverAppBar(
            expandedHeight: 160,
            pinned: true,
            backgroundColor: AppTheme.primaryDark,
            leading: const BackButton(color: Colors.white),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                color: AppTheme.primaryDark,
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 20),
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                        child: Icon(
                          rawGender.toUpperCase().startsWith('F') ? Icons.person_3 : Icons.person,
                          size: 40,
                          color: Colors.white)),
                      const SizedBox(height: 10),
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                      if (voterId.isNotEmpty)
                        Text(
                          '${l10n.voter_id}: $voterId',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.white.withValues(alpha: 0.8))),
                    ])))),
          ),

          // ─── Detail fields ───
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionCard(
                    title: l10n.voter_personalInfo,
                    icon: Icons.person_outline,
                    children: [
                      _FieldRow(l10n.voter_age, age),
                      _FieldRow(l10n.voter_gender, gender),
                      _FieldRow(l10n.voter_mobile, mobile),
                      _FieldRow(l10n.voter_caste, caste),
                      _FieldRow(l10n.voter_education, education),
                      _FieldRow(l10n.voter_profession, profession),
                    ]),
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: l10n.voter_address,
                    icon: Icons.location_on_outlined,
                    children: [
                      _FieldRow(l10n.voter_address, address),
                      _FieldRow(l10n.voter_houseNumber, houseNo),
                      _FieldRow(l10n.voter_nagar, nagar),
                      _FieldRow(l10n.voter_society, society),
                    ]),
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: l10n.voter_detailsTitle,
                    icon: Icons.how_to_vote_outlined,
                    children: [
                      _FieldRow(l10n.voter_id, voterId),
                      _FieldRow(l10n.voter_partNo, partNo),
                      _FieldRow(l10n.voter_boothAddress, boothAddr),
                    ]),
                  const SizedBox(height: 24),
                ]))),
        ]));
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;
  const _SectionCard({required this.title, required this.icon, required this.children});

  @override
  Widget build(BuildContext context) {
    final nonEmpty = children.whereType<_FieldRow>().where((w) => w.value.isNotEmpty).toList();
    if (nonEmpty.isEmpty) return const SizedBox.shrink();
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppTheme.primaryDark, size: 18),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              ]),
            const Divider(height: 20),
            ...nonEmpty,
          ])));
  }
}

class _FieldRow extends StatelessWidget {
  final String label;
  final String value;
  const _FieldRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: Colors.grey))),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600))),
        ]));
  }
}
