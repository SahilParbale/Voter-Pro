import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/router.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class SpecialVotersScreen extends StatefulWidget {
  const SpecialVotersScreen({super.key});

  @override
  State<SpecialVotersScreen> createState() => _SpecialVotersScreenState();
}

class _SpecialVotersScreenState extends State<SpecialVotersScreen> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _voters = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchSpecialVoters();
  }

  Future<void> _fetchSpecialVoters() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final response = await _supabase
          .from('voters')
          .select()
          .eq('is_special', true)
          .order('applicant_full_name');

      setState(() {
        _voters = List<Map<String, dynamic>>.from(response as List);
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _removeSpecialStatus(String voterId) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await _supabase.from('voters').update({'is_special': false}).eq('id', voterId);

      setState(() {
        _voters.removeWhere((v) => v['id'] == voterId);
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.special_removedSuccess)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.special_errorRemoving('$e')),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: l10n.reports_special,
            subtitle: _isLoading
                ? l10n.special_loadingPriority
                : l10n.special_priorityCount(L10nFormat.number(context, _voters.length)),
          ),
          Expanded(
            child: _isLoading
                ? const AppListShimmer(itemCount: 6, cardHeight: 120)
                : _error != null
                    ? AppErrorState(
                        message: l10n.special_unableToLoad,
                        retryLabel: l10n.common_retry,
                        onRetry: _fetchSpecialVoters,
                      )
                    : _voters.isEmpty
                        ? AppEmptyState(
                            icon: Icons.star_outline_rounded,
                            title: l10n.special_noFound,
                            subtitle: l10n.special_emptySubtitle,
                          )
                        : RefreshIndicator(
                            color: AppTheme.primaryDark,
                            onRefresh: _fetchSpecialVoters,
                            child: ListView.separated(
                              padding: const EdgeInsets.all(AppTheme.pagePadding),
                              itemCount: _voters.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final voter = _voters[index];
                                final name = L10nFormat.voterName(context, voter);
                                final serial = L10nFormat.digits(
                                  context,
                                  voter['slnoinpart']?.toString() ?? '-',
                                );
                                final partNo = L10nFormat.digits(
                                  context,
                                  voter['part_no']?.toString() ?? '-',
                                );
                                final age = L10nFormat.digits(
                                  context,
                                  voter['age']?.toString() ?? '-',
                                );
                                final rawGender = voter['gender']?.toString() ?? '';
                                final gender = rawGender.isNotEmpty
                                    ? L10nFormat.gender(context, rawGender)
                                    : '-';
                                final rawAddress = L10nFormat.voterAddress(context, voter);
                                final address = rawAddress.isNotEmpty ? rawAddress : '-';
                                final isVoted = voter['favor_status']?.toString() == 'voted';

                                return AppCard(
                                  borderColor: AppTheme.brand200,
                                  onTap: () => context.push(AppRoutes.userDetail, extra: voter),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: AppTheme.warningColor.withValues(alpha: 0.14),
                                              borderRadius: BorderRadius.circular(11),
                                            ),
                                            child: const Icon(
                                              Icons.star_rounded,
                                              color: AppTheme.warningDark,
                                              size: 22,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              name,
                                              style: GoogleFonts.inter(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                                color: AppTheme.inkPrimary,
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.delete_outline_rounded,
                                              color: AppTheme.errorColor,
                                              size: 20,
                                            ),
                                            onPressed: () =>
                                                _removeSpecialStatus(voter['id'].toString()),
                                            tooltip: l10n.special_removeTooltip,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          AppStatusPill(
                                            label: l10n.special_serial(serial),
                                            color: AppTheme.primaryDark,
                                          ),
                                          AppStatusPill(
                                            label: l10n.special_part(partNo),
                                            color: AppTheme.inkSecondary,
                                          ),
                                          AppStatusPill(
                                            label: isVoted
                                                ? l10n.special_voted
                                                : l10n.special_pending,
                                            color: isVoted
                                                ? AppTheme.successColor
                                                : AppTheme.primaryColor,
                                            icon: isVoted
                                                ? Icons.check_circle_rounded
                                                : Icons.schedule_rounded,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        address,
                                        style: GoogleFonts.inter(
                                          color: AppTheme.inkSecondary,
                                          fontSize: 13,
                                          height: 1.4,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${l10n.special_age(age)}  •  ${l10n.special_gender(gender)}',
                                        style: GoogleFonts.inter(
                                          color: AppTheme.inkMuted,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
