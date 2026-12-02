import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/router.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class DuplicateVotersScreen extends StatefulWidget {
  const DuplicateVotersScreen({super.key});

  @override
  State<DuplicateVotersScreen> createState() => _DuplicateVotersScreenState();
}

class _DuplicateVotersScreenState extends State<DuplicateVotersScreen> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _voters = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchDuplicateVoters();
  }

  Future<void> _fetchDuplicateVoters() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final response = await _supabase.rpc('get_duplicate_voters');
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final Map<String, List<Map<String, dynamic>>> groups = {};
    for (final voter in _voters) {
      final key = '${voter['applicant_full_name']}-${voter['relation_full_name']}';
      groups.putIfAbsent(key, () => []).add(voter);
    }

    final sortedGroups = groups.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: l10n.reports_duplicate,
            subtitle: _isLoading
                ? l10n.duplicate_scanning
                : l10n.duplicate_clustersIdentified(
                    L10nFormat.number(context, sortedGroups.length),
                  ),
          ),
          Expanded(
            child: _isLoading
                ? const AppListShimmer(itemCount: 5, cardHeight: 140)
                : _error != null
                    ? AppErrorState(
                        message: l10n.duplicate_unableToFetch,
                        retryLabel: l10n.common_retry,
                        onRetry: _fetchDuplicateVoters,
                      )
                    : _voters.isEmpty
                        ? AppEmptyState(
                            icon: Icons.verified_rounded,
                            title: l10n.duplicate_noFound,
                            subtitle: l10n.duplicate_allUnique,
                          )
                        : RefreshIndicator(
                            color: AppTheme.primaryDark,
                            onRefresh: _fetchDuplicateVoters,
                            child: ListView.separated(
                              padding: const EdgeInsets.all(AppTheme.pagePadding),
                              itemCount: sortedGroups.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final voters = sortedGroups[index].value;
                                final rootName = L10nFormat.voterName(context, voters.first);
                                final rootRelation = L10nFormat.voterRelationName(context, voters.first);

                                return Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: AppTheme.errorColor.withValues(alpha: 0.25),
                                      width: 1,
                                    ),
                                    boxShadow: AppTheme.cardShadow,
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Container(
                                        color: AppTheme.errorColor.withValues(alpha: 0.06),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    rootName,
                                                    style: GoogleFonts.inter(
                                                      fontSize: 15.5,
                                                      fontWeight: FontWeight.w700,
                                                      color: AppTheme.inkPrimary,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    l10n.duplicate_relation(rootRelation),
                                                    style: GoogleFonts.inter(
                                                      fontSize: 12.5,
                                                      color: AppTheme.inkSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            AppStatusPill(
                                              label: l10n.duplicate_entriesCount(
                                                L10nFormat.number(context, voters.length),
                                              ),
                                              color: AppTheme.errorColor,
                                            ),
                                          ],
                                        ),
                                      ),
                                      ...voters.asMap().entries.map((entry) {
                                        final vIdx = entry.key;
                                        final voter = entry.value;
                                        final serial = L10nFormat.digits(
                                          context,
                                          voter['slnoinpart']?.toString() ?? '-',
                                        );
                                        final partNo = L10nFormat.digits(
                                          context,
                                          voter['part_no']?.toString() ?? '-',
                                        );
                                        final rawAddress = L10nFormat.voterAddress(context, voter);
                                        final address = rawAddress.isNotEmpty ? rawAddress : '-';
                                        final age = L10nFormat.digits(
                                          context,
                                          voter['age']?.toString() ?? '-',
                                        );

                                        return Column(
                                          children: [
                                            if (vIdx > 0) const Divider(height: 1),
                                            InkWell(
                                              onTap: () =>
                                                  context.push(AppRoutes.userDetail, extra: voter),
                                              child: Padding(
                                                padding: const EdgeInsets.all(14),
                                                child: Row(
                                                  children: [
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment.start,
                                                        children: [
                                                          Wrap(
                                                            spacing: 6,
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
                                                                label: l10n.special_age(age),
                                                                color: AppTheme.inkMuted,
                                                              ),
                                                            ],
                                                          ),
                                                          const SizedBox(height: 8),
                                                          Text(
                                                            address,
                                                            style: GoogleFonts.inter(
                                                              color: AppTheme.inkSecondary,
                                                              fontSize: 13,
                                                              height: 1.35,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    const Icon(
                                                      Icons.chevron_right_rounded,
                                                      size: 18,
                                                      color: AppTheme.inkMuted,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        );
                                      }),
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
