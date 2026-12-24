import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

/// Shared detail sections rendered in both Mobile [UserDetailScreen] and
/// Desktop [_DesktopVoterDetailPane], displaying every non-empty field
/// available on the voter record across Personal, Address, Electoral, and
/// Survey/Campaign categories.
class VoterDetailsSections extends StatelessWidget {
  final Map<String, dynamic> voter;
  final void Function(String label, String rawValue) onCopyValue;
  final bool desktopCardStyle;

  const VoterDetailsSections({
    super.key,
    required this.voter,
    required this.onCopyValue,
    this.desktopCardStyle = false,
  });

  String _cleanStr(dynamic val) {
    final s = (val ?? '').toString().trim();
    return (s.isEmpty || s.toLowerCase() == 'null') ? '' : s;
  }

  String _formatRoleTag(String raw) {
    if (raw.isEmpty) return '';
    return raw
        .split('_')
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  String _localizedSurveyStatus(BuildContext context, AppLocalizations l10n, String raw) {
    final low = raw.toLowerCase();
    if (low == 'visited') return l10n.voter_visited;
    if (low == 'pending') return l10n.voter_notVisited;
    return L10nFormat.digits(context, raw);
  }

  String _localizedFavour(BuildContext context, AppLocalizations l10n, String raw) {
    final low = raw.toLowerCase();
    if (low == 'voted') return l10n.special_voted;
    return L10nFormat.digits(context, raw);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode;

    final primaryName = L10nFormat.voterName(context, voter);
    final rawNameEn = _cleanStr(voter['applicant_full_name_l1']);
    final rawNameLocal = _cleanStr(voter['applicant_full_name']);
    final secondaryNameRaw = (lang == 'mr' || lang == 'hi') ? rawNameEn : rawNameLocal;
    final secondaryName = (secondaryNameRaw.isNotEmpty &&
            secondaryNameRaw.toLowerCase() != primaryName.toLowerCase())
        ? L10nFormat.digits(context, secondaryNameRaw)
        : '';

    final rawVoterId = _cleanStr(voter['voter_id'] ?? voter['epic_number']);
    final voterId = L10nFormat.digits(context, rawVoterId);
    final rawMobile = _cleanStr(voter['mobile_no'] ?? voter['mobile_number']);
    final mobile = L10nFormat.digits(context, rawMobile);
    final age = L10nFormat.digits(context, _cleanStr(voter['age']));
    final rawGender = _cleanStr(voter['gender']);
    final gender = rawGender.isNotEmpty ? L10nFormat.gender(context, rawGender) : '';
    final relationName = L10nFormat.voterRelationOptional(context, voter);
    final relationType = L10nFormat.relationType(
      context,
      _cleanStr(voter['relation_type']),
    );
    final birthday = L10nFormat.digits(context, _cleanStr(voter['birthday']));

    final caste = L10nFormat.digits(
      context,
      _cleanStr(voter['caste_name'] ?? voter['caste']),
    );
    final education = L10nFormat.digits(context, _cleanStr(voter['education']));
    final profession = L10nFormat.digits(context, _cleanStr(voter['profession']));

    final address = L10nFormat.voterAddress(context, voter);
    final houseNo = L10nFormat.digits(context, _cleanStr(voter['house_number']));
    final nagar = L10nFormat.digits(context, _cleanStr(voter['nagar']));
    final society = L10nFormat.digits(context, _cleanStr(voter['society']));

    final serialNo = L10nFormat.digits(context, _cleanStr(voter['slnoinpart']));
    final partNo = L10nFormat.digits(context, _cleanStr(voter['part_no']));
    final acNo = L10nFormat.digits(context, _cleanStr(voter['ac_no']));
    final sectionNo = L10nFormat.digits(context, _cleanStr(voter['section_no']));
    final boothAddr = L10nFormat.voterBoothAddress(context, voter);

    final rawFavour = _cleanStr(voter['favor_status']);
    final hasVoted = voter['has_voted'] == true || rawFavour.toLowerCase() == 'voted';
    final hasVotedField = voter.containsKey('has_voted') || rawFavour.isNotEmpty;
    final votingStatus = hasVotedField
        ? (hasVoted ? l10n.special_voted : l10n.special_pending)
        : '';
    final favourStatus = rawFavour.isNotEmpty
        ? _localizedFavour(context, l10n, rawFavour)
        : '';
    final rawSurvey = _cleanStr(voter['survey_status']);
    final surveyStatus = rawSurvey.isNotEmpty
        ? _localizedSurveyStatus(context, l10n, rawSurvey)
        : '';
    final visitedBy = L10nFormat.digits(
      context,
      _cleanStr(voter['visited_by'] ?? voter['party_worker']),
    );
    final roleTag = _formatRoleTag(_cleanStr(voter['party'] ?? voter['role']));
    final specialStr = voter['is_special'] == true ? l10n.voter_yes : '';
    final deadStr = voter['is_dead'] == true ? l10n.voter_yes : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSection(
          title: l10n.voter_personalInfo,
          icon: Icons.person_outline_rounded,
          rows: [
            _DetailFieldRow(l10n.voter_name, primaryName),
            if (secondaryName.isNotEmpty)
              _DetailFieldRow(
                (lang == 'mr' || lang == 'hi')
                    ? l10n.voter_fullNameEng
                    : l10n.voter_fullNameLocal,
                secondaryName,
              ),
            _DetailFieldRow(l10n.voter_relation, relationName),
            _DetailFieldRow(l10n.voter_relationType, relationType),
            _DetailFieldRow(l10n.voter_age, age),
            _DetailFieldRow(l10n.voter_gender, gender),
            _DetailFieldRow(l10n.voter_birthday, birthday),
            _DetailFieldRow(
              l10n.voter_mobile,
              mobile,
              trailingIcon: mobile.isNotEmpty ? Icons.copy_rounded : null,
              onTap: mobile.isNotEmpty
                  ? () => onCopyValue(l10n.voter_mobile, rawMobile)
                  : null,
            ),
            _DetailFieldRow(l10n.voter_caste, caste),
            _DetailFieldRow(l10n.voter_education, education),
            _DetailFieldRow(l10n.voter_profession, profession),
          ],
        ),
        _buildSection(
          title: l10n.voter_residentialAddress,
          icon: Icons.location_on_outlined,
          rows: [
            _DetailFieldRow(l10n.voter_address, address),
            _DetailFieldRow(l10n.voter_houseNumber, houseNo),
            _DetailFieldRow(l10n.voter_nagar, nagar),
            _DetailFieldRow(l10n.voter_society, society),
          ],
        ),
        _buildSection(
          title: desktopCardStyle ? l10n.desktop_electoralDetails : l10n.voter_detailsTitle,
          icon: Icons.how_to_vote_outlined,
          rows: [
            _DetailFieldRow(
              l10n.voter_id,
              voterId,
              trailingIcon: voterId.isNotEmpty ? Icons.copy_rounded : null,
              onTap: voterId.isNotEmpty
                  ? () => onCopyValue(l10n.voter_id, rawVoterId)
                  : null,
            ),
            _DetailFieldRow(l10n.voter_serialNo, serialNo),
            _DetailFieldRow(l10n.voter_partNo, partNo),
            _DetailFieldRow(l10n.voter_acNo, acNo),
            _DetailFieldRow(l10n.voter_sectionNo, sectionNo),
            _DetailFieldRow(l10n.voter_boothAddress, boothAddr),
          ],
        ),
        _buildSection(
          title: l10n.voter_campaignSurveyTitle,
          icon: Icons.fact_check_outlined,
          rows: [
            _DetailFieldRow(l10n.voter_votingStatus, votingStatus),
            _DetailFieldRow(l10n.voter_favourStatus, favourStatus),
            _DetailFieldRow(l10n.voter_surveyStatus, surveyStatus),
            _DetailFieldRow(l10n.voter_visitedBy, visitedBy),
            _DetailFieldRow(l10n.voter_roleTag, roleTag),
            _DetailFieldRow(l10n.voter_specialVoter, specialStr),
            _DetailFieldRow(l10n.voter_deceased, deadStr),
          ],
        ),
      ],
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<_DetailFieldRow> rows,
  }) {
    final visible = rows.where((r) => r.value.isNotEmpty).toList();
    if (visible.isEmpty) return const SizedBox.shrink();

    final body = Column(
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
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: desktopCardStyle ? 14 : 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.inkPrimary,
                ),
              ),
            ),
          ],
        ),
        const Divider(height: 22),
        ...visible,
      ],
    );

    if (desktopCardStyle) {
      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceSubtle,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.lightBorder),
        ),
        child: body,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: body,
      ),
    );
  }
}

class _DetailFieldRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData? trailingIcon;
  final VoidCallback? onTap;

  const _DetailFieldRow(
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
            constraints: const BoxConstraints(minWidth: 96, maxWidth: 128),
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppTheme.inkMuted,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppTheme.inkPrimary,
                height: 1.35,
              ),
            ),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: 8),
            Icon(trailingIcon, size: 16, color: AppTheme.primaryColor),
          ],
        ],
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: row,
      );
    }
    return row;
  }
}

