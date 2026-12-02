import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/theme.dart';
<<<<<<< HEAD
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
=======
import 'package:voter_pro_flutter/widgets/app_ui.dart';
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

class UserDetailScreen extends StatelessWidget {
  final Map<String, dynamic> voter;
  const UserDetailScreen({super.key, required this.voter});

  void _copyValue(BuildContext context, String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label copied: $value')),
    );
  }

  @override
  Widget build(BuildContext context) {
<<<<<<< HEAD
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
=======
    final name = voter['applicant_full_name'] as String? ??
        voter['applicant_full_name_l1'] as String? ??
        'Unknown';
    final voterId = voter['voter_id'] as String? ?? '';
    final mobile = voter['mobile_no'] as String? ?? '';
    final age = voter['age']?.toString() ?? '';
    final gender = voter['gender'] as String? ?? '';
    final address = voter['v_address'] as String? ?? '';
    final partNo = voter['part_no']?.toString() ?? '';
    final serialNo = voter['slnoinpart']?.toString() ?? '';
    final caste = voter['caste_name'] as String? ?? '';
    final education = voter['education'] as String? ?? '';
    final profession = voter['profession'] as String? ?? '';
    final boothAddr = voter['booth_address'] as String? ?? '';
    final houseNo = voter['house_number'] as String? ?? '';
    final nagar = voter['nagar'] as String? ?? '';
    final society = voter['society'] as String? ?? '';
    final isFemale = gender.toUpperCase().startsWith('F');

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            titleWidget: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Voter Profile',
                  style: GoogleFonts.inter(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
            bottom: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isFemale ? Icons.person_3_rounded : Icons.person_rounded,
                      size: 26,
                      color: AppTheme.primaryDark,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (voterId.isNotEmpty)
                          _HeroChip(
                            label: 'ID: $voterId',
                            icon: Icons.copy_rounded,
                            onTap: () => _copyValue(context, 'Voter ID', voterId),
                          ),
                        if (age.isNotEmpty) _HeroChip(label: '$age yrs'),
                        if (gender.isNotEmpty) _HeroChip(label: gender.toUpperCase()),
                        if (partNo.isNotEmpty) _HeroChip(label: 'Part $partNo'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.pagePadding,
                16,
                AppTheme.pagePadding,
                28,
              ),
              children: [
                _SectionCard(
                  title: 'Personal Information',
                  icon: Icons.person_outline_rounded,
                  children: [
                    _FieldRow('Age', age),
                    _FieldRow('Gender', gender),
                    _FieldRow(
                      'Mobile',
                      mobile,
                      trailingIcon: mobile.isNotEmpty ? Icons.copy_rounded : null,
                      onTap: mobile.isNotEmpty
                          ? () => _copyValue(context, 'Mobile', mobile)
                          : null,
                    ),
                    _FieldRow('Caste', caste),
                    _FieldRow('Education', education),
                    _FieldRow('Profession', profession),
                  ],
                ),
                _SectionCard(
                  title: 'Residential Address',
                  icon: Icons.location_on_outlined,
                  children: [
                    _FieldRow('Address', address),
                    _FieldRow('House No.', houseNo),
                    _FieldRow('Nagar', nagar),
                    _FieldRow('Society', society),
                  ],
                ),
                _SectionCard(
                  title: 'Electoral Details',
                  icon: Icons.how_to_vote_outlined,
                  children: [
                    _FieldRow(
                      'Voter ID',
                      voterId,
                      trailingIcon: voterId.isNotEmpty ? Icons.copy_rounded : null,
                      onTap: voterId.isNotEmpty
                          ? () => _copyValue(context, 'Voter ID', voterId)
                          : null,
                    ),
                    _FieldRow('Serial No.', serialNo),
                    _FieldRow('Part No.', partNo),
                    _FieldRow('Booth Address', boothAddr),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;

  const _HeroChip({required this.label, this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          if (icon != null) ...[
            const SizedBox(width: 5),
            Icon(icon, size: 12, color: Colors.white),
          ],
        ],
      ),
    );

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: child);
    }
    return child;
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final nonEmpty = children.whereType<_FieldRow>().where((w) => w.value.isNotEmpty).toList();
    if (nonEmpty.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: AppTheme.brand50,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, color: AppTheme.primaryDark, size: 18),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.inkPrimary,
                  ),
                ),
              ],
            ),
            const Divider(height: 22),
            ...nonEmpty,
          ],
        ),
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData? trailingIcon;
  final VoidCallback? onTap;

  const _FieldRow(
    this.label,
    this.value, {
    this.trailingIcon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();

    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppTheme.inkMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.inkPrimary,
                height: 1.35,
              ),
            ),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: 8),
            Icon(trailingIcon, size: 15, color: AppTheme.primaryColor),
          ],
        ],
      ),
    );

    if (onTap != null) {
      return InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: row,
      );
    }
    return row;
  }
}
