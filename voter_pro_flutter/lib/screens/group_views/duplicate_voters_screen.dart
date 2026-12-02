import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/routes.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/desktop_nav_provider.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class DuplicateVotersScreen extends ConsumerStatefulWidget {
  const DuplicateVotersScreen({super.key});

  @override
  ConsumerState<DuplicateVotersScreen> createState() => _DuplicateVotersScreenState();
}

class _DuplicateVotersScreenState extends ConsumerState<DuplicateVotersScreen> {
  final _voterService = VoterService();
  List<Map<String, dynamic>> _voters = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchDuplicateVoters();
  }

  Future<void> _fetchDuplicateVoters({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final response = await _voterService.getDuplicateVoters(forceRefresh: forceRefresh);
      if (mounted) {
        setState(() {
          _voters = response;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = e.toString();
        });
      }
    }
  }

  void _openVoter(Map<String, dynamic> voter) {
    if (DesktopResponsive.isDesktopMode(context)) {
      ref.read(desktopNavProvider.notifier).setScreen(
            'search',
            voters: [voter],
            title: L10nFormat.voterName(context, voter),
          );
    } else {
      context.push(AppRoutes.userDetail, extra: voter);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final r = DesktopResponsive.of(context);

    final Map<String, List<Map<String, dynamic>>> groups = {};
    for (final voter in _voters) {
      final rawName = (voter['applicant_full_name'] ?? voter['applicant_full_name_l1'] ?? '')
          .toString()
          .trim()
          .replaceAll(RegExp(r'\s+'), ' ')
          .toLowerCase();
      if (rawName.isEmpty) continue;
      groups.putIfAbsent(rawName, () => []).add(voter);
    }

    final sortedGroups = groups.entries.where((e) => e.value.length > 1).toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));

    Widget buildBody() {
      if (_isLoading) return const AppListShimmer(itemCount: 5, cardHeight: 140);
      if (_error != null) {
        return AppErrorState(
          message: l10n.duplicate_unableToFetch,
          retryLabel: l10n.common_retry,
          onRetry: () => _fetchDuplicateVoters(forceRefresh: true),
        );
      }
      if (sortedGroups.isEmpty) {
        return AppEmptyState(
          icon: Icons.verified_rounded,
          title: l10n.duplicate_noFound,
          subtitle: l10n.duplicate_allUnique,
        );
      }

      return RefreshIndicator(
        color: AppTheme.primaryDark,
        onRefresh: () => _fetchDuplicateVoters(forceRefresh: true),
        child: ListView.separated(
          padding: EdgeInsets.all(r.isDesktop ? 0 : AppTheme.pagePadding),
          itemCount: sortedGroups.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final voters = sortedGroups[index].value;
            final rootName = L10nFormat.voterName(context, voters.first);
            final distinctRelations = voters
                .map((v) => L10nFormat.voterRelationName(context, v))
                .toSet()
                .toList();
            final rootRelation = l10n.duplicate_relation(
              distinctRelations.length == 1
                  ? distinctRelations.first
                  : distinctRelations.join(' / '),
            );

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
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                                  fontWeight: FontWeight.w500,
                                  color: AppTheme.inkPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                rootRelation,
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
                    final address = L10nFormat.voterAddress(context, voter);
                    final age = L10nFormat.digits(
                      context,
                      voter['age']?.toString() ?? '-',
                    );

                    return Column(
                      children: [
                        if (vIdx > 0) const Divider(height: 1),
                        InkWell(
                          onTap: () => _openVoter(voter),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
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
                                        l10n.duplicate_relation(
                                          L10nFormat.voterRelationName(context, voter),
                                        ),
                                        style: GoogleFonts.inter(
                                          color: AppTheme.inkPrimary,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        address.isNotEmpty ? address : '-',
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
      );
    }

    if (r.isDesktop) {
      return Padding(
        padding: r.screenPadding,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: AppStatusPill(
                      label: l10n.duplicate_clustersTitle(
                        L10nFormat.number(context, sortedGroups.length),
                      ),
                      color: AppTheme.errorColor,
                      icon: Icons.content_copy_rounded,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(child: buildBody()),
              ],
            ),
          ),
        ),
      );
    }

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
          Expanded(child: buildBody()),
        ],
      ),
    );
  }
}
