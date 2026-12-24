import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/routes.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

/// Displays resolved family/household members for a voter profile, inferring
/// each member's relationship while filtering out unrelated plot/chawl neighbors.
class VoterFamilySection extends ConsumerStatefulWidget {
  final Map<String, dynamic> voter;
  final ValueChanged<Map<String, dynamic>>? onMemberTap;

  const VoterFamilySection({
    super.key,
    required this.voter,
    this.onMemberTap,
  });

  @override
  ConsumerState<VoterFamilySection> createState() => _VoterFamilySectionState();
}

class _VoterFamilySectionState extends ConsumerState<VoterFamilySection> {
  List<Map<String, dynamic>> _members = const [];
  bool _loading = true;
  String? _loadedVoterKey;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant VoterFamilySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldKey = (oldWidget.voter['id'] ?? oldWidget.voter['epic_number'] ?? '').toString();
    final newKey = (widget.voter['id'] ?? widget.voter['epic_number'] ?? '').toString();
    if (oldKey != newKey) {
      _load();
    }
  }

  Future<void> _load() async {
    final key = (widget.voter['id'] ?? widget.voter['epic_number'] ?? '').toString();
    _loadedVoterKey = key;
    if (mounted) {
      setState(() {
        _loading = true;
        _members = const [];
      });
    }
    final epoch = ref.read(tenantEpochProvider);
    try {
      final rows = await ref
          .read(voterServiceProvider)
          .getFamilyMembersForVoter(widget.voter);
      if (!mounted ||
          key != _loadedVoterKey ||
          epoch != ref.read(tenantEpochProvider)) {
        return;
      }
      setState(() {
        _members = rows;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || key != _loadedVoterKey) return;
      setState(() {
        _members = const [];
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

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
                  child: const Icon(
                    Icons.family_restroom_rounded,
                    color: AppTheme.primaryDark,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.voter_familyMembers,
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.inkPrimary,
                        ),
                      ),
                      if (!_loading && _members.isNotEmpty)
                        () {
                          final all = [widget.voter, ..._members];
                          final head = all.firstWhere(
                            (m) => m['role_key'] == 'head',
                            orElse: () => widget.voter,
                          );
                          final headName = L10nFormat.voterName(context, head);
                          return Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              '${l10n.voter_relHead}: $headName',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.primaryDark,
                              ),
                            ),
                          );
                        }(),
                    ],
                  ),
                ),
                if (!_loading && _members.isNotEmpty)
                  AppStatusPill(
                    label: L10nFormat.digits(context, '${_members.length}'),
                    color: AppTheme.primaryDark,
                  ),
              ],
            ),
            const Divider(height: 22),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            else if (_members.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  l10n.voter_noFamilyMembers,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppTheme.inkMuted,
                  ),
                ),
              )
            else
              Column(
                children: _members.map((m) {
                  final name = L10nFormat.voterName(context, m);
                  final relKey = VoterService.inferFamilyRelationKey(widget.voter, m);
                  final relLabel = L10nFormat.familyRoleLabel(context, relKey);
                  final age = L10nFormat.digits(context, (m['age'] ?? '').toString());
                  final genderRaw = (m['gender'] ?? '').toString();
                  final gender = genderRaw.isNotEmpty
                      ? L10nFormat.gender(context, genderRaw)
                      : '';
                  final epic = (m['epic_number'] ?? '').toString();
                  final house = L10nFormat.digits(
                    context,
                    (m['house_number'] ?? '').toString(),
                  );

                  final metaParts = <String>[
                    if (age.isNotEmpty) l10n.voter_ageYears(age),
                    if (gender.isNotEmpty) gender,
                    if (house.isNotEmpty) house,
                    if (epic.isNotEmpty) epic,
                  ];

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        if (widget.onMemberTap != null) {
                          widget.onMemberTap!(m);
                        } else {
                          context.push(AppRoutes.userDetail, extra: m);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceSubtle,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.lightBorder),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.inter(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.inkPrimary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      AppStatusPill(
                                        label: relLabel,
                                        color: AppTheme.primaryDark,
                                      ),
                                    ],
                                  ),
                                  if (metaParts.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      metaParts.join(' • '),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        color: AppTheme.inkMuted,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: AppTheme.inkMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }
}

