import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/voter_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
import 'package:voter_pro_flutter/widgets/voter_action_panel.dart';
import 'package:voter_pro_flutter/widgets/voter_details_sections.dart';
import 'package:voter_pro_flutter/widgets/voter_family_section.dart';

class UserDetailScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> voter;
  const UserDetailScreen({super.key, required this.voter});

  @override
  ConsumerState<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends ConsumerState<UserDetailScreen> {
  late Map<String, dynamic> _voter;

  @override
  void initState() {
    super.initState();
    _voter = Map<String, dynamic>.from(widget.voter);
    _hydrateIfNeeded();
  }

  Future<void> _hydrateIfNeeded() async {
    final id = (_voter['id'] ?? '').toString().trim();
    if (id.length != 36 || !id.contains('-')) return;
    if (_voter.containsKey('survey_status') && _voter.containsKey('ac_no')) return;
    try {
      final full = await ref.read(voterServiceProvider).getVoterById(id);
      if (mounted && full != null) {
        setState(() => _voter = {..._voter, ...full});
      }
    } catch (_) {}
  }

  Future<void> _reloadFromLocal() async {
    final id = (_voter['id'] ?? '').toString().trim();
    if (id.isEmpty) return;
    try {
      final full = await ref.read(voterServiceProvider).getVoterById(id);
      if (mounted && full != null) {
        setState(() => _voter = {..._voter, ...full});
      }
    } catch (_) {}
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
    ref.listen<int>(voterRevisionProvider, (prev, next) {
      if (prev != next) {
        _reloadFromLocal();
      }
    });
    final l10n = AppLocalizations.of(context)!;
    final voter = _voter;
    final name = L10nFormat.voterName(context, voter);
    final rawVoterId = (voter['voter_id'] ?? voter['epic_number'] ?? '').toString();
    final voterId = L10nFormat.digits(context, rawVoterId);
    final age = L10nFormat.digits(context, voter['age']?.toString() ?? '');
    final rawGender = (voter['gender'] ?? '').toString();
    final gender = rawGender.isNotEmpty ? L10nFormat.gender(context, rawGender) : '';
    final partNo = L10nFormat.digits(context, voter['part_no']?.toString() ?? '');
    final acNo = L10nFormat.digits(context, voter['ac_no']?.toString() ?? '');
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
                        if (acNo.isNotEmpty) _HeroChip(label: '${l10n.voter_acNo} $acNo'),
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
                VoterDetailsSections(
                  voter: voter,
                  onCopyValue: (label, raw) => _copyValue(context, label, raw),
                ),
                VoterFamilySection(voter: voter),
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
