import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
import 'package:voter_pro_flutter/widgets/voter_action_panel.dart';

class UserDetailScreen extends StatefulWidget {
  final Map<String, dynamic> voter;
  const UserDetailScreen({super.key, required this.voter});

  @override
  State<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends State<UserDetailScreen> {
  late Map<String, dynamic> _voter;

  @override
  void initState() {
    super.initState();
    _voter = Map<String, dynamic>.from(widget.voter);
  }

  void _copyValue(BuildContext context, String label, String rawValue) {
    final l10n = AppLocalizations.of(context)!;
    Clipboard.setData(ClipboardData(text: rawValue));
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          l10n.voter_valueCopied(label, L10nFormat.digits(context, rawValue)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final voter = _voter;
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
    final serialNo = L10nFormat.digits(context, voter['slnoinpart']?.toString() ?? '');
    final caste = L10nFormat.digits(
      context,
      voter['caste_name'] as String? ?? voter['caste'] as String? ?? '',
    );
    final education = L10nFormat.digits(context, voter['education'] as String? ?? '');
    final profession = L10nFormat.digits(context, voter['profession'] as String? ?? '');
    final boothAddr = L10nFormat.voterBoothAddress(context, voter);
    final houseNo = L10nFormat.digits(context, voter['house_number'] as String? ?? '');
    final nagar = L10nFormat.digits(context, voter['nagar'] as String? ?? '');
    final society = L10nFormat.digits(context, voter['society'] as String? ?? '');
    final isFemale = rawGender.toUpperCase().startsWith('F');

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
                  l10n.voter_profileHeader,
                  style: GoogleFonts.inter(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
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
                    fontWeight: FontWeight.w600,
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
                            label: '${l10n.voter_id}: $voterId',
                            icon: Icons.copy_rounded,
                            onTap: () => _copyValue(context, l10n.voter_id, rawVoterId),
                          ),
                        if (age.isNotEmpty) _HeroChip(label: l10n.voter_ageYears(age)),
                        if (gender.isNotEmpty) _HeroChip(label: gender),
                        if (partNo.isNotEmpty) _HeroChip(label: l10n.voter_partChip(partNo)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.pagePadding,
                    16,
                    AppTheme.pagePadding,
                    28,
                  ),
                  children: [
                VoterActionAndEditPanel(
                  voter: voter,
                  onVoterUpdated: (updated) {
                    setState(() => _voter = updated);
                  },
                ),
                const SizedBox(height: 14),
                _SectionCard(
                  title: l10n.voter_personalInfo,
                  icon: Icons.person_outline_rounded,
                  children: [
                    _FieldRow(l10n.voter_age, age),
                    _FieldRow(l10n.voter_gender, gender),
                    _FieldRow(
                      l10n.voter_mobile,
                      mobile,
                      trailingIcon: mobile.isNotEmpty ? Icons.copy_rounded : null,
                      onTap: mobile.isNotEmpty
                          ? () => _copyValue(context, l10n.voter_mobile, rawMobile)
                          : null,
                    ),
                    _FieldRow(l10n.voter_caste, caste),
                    _FieldRow(l10n.voter_education, education),
                    _FieldRow(l10n.voter_profession, profession),
                  ],
                ),
                _SectionCard(
                  title: l10n.voter_residentialAddress,
                  icon: Icons.location_on_outlined,
                  children: [
                    _FieldRow(l10n.voter_address, address),
                    _FieldRow(l10n.voter_houseNumber, houseNo),
                    _FieldRow(l10n.voter_nagar, nagar),
                    _FieldRow(l10n.voter_society, society),
                  ],
                ),
                _SectionCard(
                  title: l10n.voter_detailsTitle,
                  icon: Icons.how_to_vote_outlined,
                  children: [
                    _FieldRow(
                      l10n.voter_id,
                      voterId,
                      trailingIcon: voterId.isNotEmpty ? Icons.copy_rounded : null,
                      onTap: voterId.isNotEmpty
                          ? () => _copyValue(context, l10n.voter_id, rawVoterId)
                          : null,
                    ),
                    _FieldRow(l10n.voter_serialNo, serialNo),
                    _FieldRow(l10n.voter_partNo, partNo),
                    _FieldRow(l10n.voter_boothAddress, boothAddr),
                  ],
                ),
              ],
            ),
          ),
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
              fontWeight: FontWeight.w500,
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
                    fontWeight: FontWeight.w600,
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
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 90, maxWidth: 116),
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppTheme.inkMuted,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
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
