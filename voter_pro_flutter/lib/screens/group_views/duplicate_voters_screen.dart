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
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class DuplicateVotersScreen extends ConsumerStatefulWidget {
  const DuplicateVotersScreen({super.key});

  @override
  ConsumerState<DuplicateVotersScreen> createState() => _DuplicateVotersScreenState();
}

class _DuplicateVotersScreenState extends ConsumerState<DuplicateVotersScreen> {
  VoterService get _voterService => ref.read(voterServiceProvider);
  final _scrollController = ScrollController();
  final int _pageSize = 25;

  List<Map<String, dynamic>> _groups = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _legacyPage = 0;
  bool _legacyMode = false;
  int? _summaryVersion;
  int? _cursorCount;
  int? _cursorId;
  int _requestGeneration = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _fetchFirstPage();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoading && !_isLoadingMore && _hasMore) {
        _fetchNextPage();
      }
    }
  }

  List<Map<String, dynamic>> _groupLegacyVoters(List<Map<String, dynamic>> voters) {
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (final voter in voters) {
      final rawName =
          (voter['applicant_full_name'] ?? voter['applicant_full_name_l1'] ?? '')
              .toString()
              .trim()
              .replaceAll(RegExp(r'\s+'), ' ')
              .toLowerCase();
      if (rawName.isEmpty) continue;
      grouped.putIfAbsent(rawName, () => []).add(voter);
    }
    final entries = grouped.entries.where((e) => e.value.length > 1).toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    return entries.map((e) {
      final first = e.value.first;
      return <String, dynamic>{
        'display_name_mr': first['applicant_full_name'] ?? first['applicant_full_name_l1'],
        'display_name_en': first['applicant_full_name_en'],
        'voter_count': e.value.length,
        'members': e.value,
      };
    }).toList();
  }

  Future<void> _fetchFirstPage({bool forceRefresh = false}) async {
    final epoch = ref.read(tenantEpochProvider);
    final gen = ++_requestGeneration;
    setState(() {
      _isLoading = true;
      _isLoadingMore = false;
      _error = null;
      _legacyPage = 0;
      _legacyMode = false;
      _summaryVersion = null;
      _cursorCount = null;
      _cursorId = null;
    });

    try {
      final res = await _voterService.getDuplicateGroupsPage(
        limit: _pageSize,
        forceRefresh: forceRefresh,
      );
      if (!mounted ||
          gen != _requestGeneration ||
          epoch != ref.read(tenantEpochProvider)) {
        return;
      }

      if (res.status == 'LEGACY') {
        final legacyRows = await _voterService.getDuplicateVotersPage(
          page: 0,
          pageSize: 50,
          forceRefresh: forceRefresh,
        );
        if (!mounted ||
            gen != _requestGeneration ||
            epoch != ref.read(tenantEpochProvider)) {
          return;
        }
        setState(() {
          _legacyMode = true;
          _groups = _groupLegacyVoters(legacyRows);
          _hasMore = legacyRows.length == 50;
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _summaryVersion = res.summaryVersion;
        _groups = res.groups;
        _cursorCount = res.nextCursorCount;
        _cursorId = res.nextCursorId;
        _hasMore = res.groups.length >= _pageSize && res.nextCursorId != null;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted ||
          gen != _requestGeneration ||
          epoch != ref.read(tenantEpochProvider)) {
        return;
      }
      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _fetchNextPage() async {
    if (_isLoadingMore || !_hasMore) return;
    final epoch = ref.read(tenantEpochProvider);
    final gen = _requestGeneration;
    setState(() => _isLoadingMore = true);

    try {
      if (_legacyMode) {
        final nextPage = _legacyPage + 1;
        final chunk = await _voterService.getDuplicateVotersPage(
          page: nextPage,
          pageSize: 50,
        );
        if (!mounted ||
            gen != _requestGeneration ||
            epoch != ref.read(tenantEpochProvider)) {
          return;
        }
        final existingMembers = _groups
            .expand((g) => List<Map<String, dynamic>>.from(g['members'] as List? ?? const []))
            .toList()
          ..addAll(chunk);
        setState(() {
          _legacyPage = nextPage;
          _groups = _groupLegacyVoters(existingMembers);
          _hasMore = chunk.length == 50;
          _isLoadingMore = false;
        });
        return;
      }

      final res = await _voterService.getDuplicateGroupsPage(
        expectedSummaryVersion: _summaryVersion,
        cursorCount: _cursorCount,
        cursorId: _cursorId,
        limit: _pageSize,
      );
      if (!mounted ||
          gen != _requestGeneration ||
          epoch != ref.read(tenantEpochProvider)) {
        return;
      }

      if (res.isStaleCursor) {
        await _fetchFirstPage(forceRefresh: true);
        return;
      }

      setState(() {
        _summaryVersion = res.summaryVersion;
        _groups.addAll(res.groups);
        _cursorCount = res.nextCursorCount;
        _cursorId = res.nextCursorId;
        _hasMore = res.groups.length >= _pageSize && res.nextCursorId != null;
        _isLoadingMore = false;
      });
    } catch (_) {
      if (mounted &&
          gen == _requestGeneration &&
          epoch == ref.read(tenantEpochProvider)) {
        setState(() => _isLoadingMore = false);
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
    ref.listen<int>(tenantEpochProvider, (prev, next) {
      if (prev != null && prev != next && mounted) {
        _requestGeneration++;
        setState(() => _groups = []);
        _fetchFirstPage();
      }
    });

    final l10n = AppLocalizations.of(context)!;
    final r = DesktopResponsive.of(context);

    Widget buildBody() {
      if (_isLoading) return const AppListShimmer(itemCount: 5, cardHeight: 140);
      if (_error != null && _groups.isEmpty) {
        return AppErrorState(
          message: l10n.duplicate_unableToFetch,
          retryLabel: l10n.common_retry,
          onRetry: () => _fetchFirstPage(forceRefresh: true),
        );
      }
      if (_groups.isEmpty) {
        return AppEmptyState(
          icon: Icons.verified_rounded,
          title: l10n.duplicate_noFound,
          subtitle: l10n.duplicate_allUnique,
        );
      }

      return RefreshIndicator(
        color: AppTheme.primaryDark,
        onRefresh: () => _fetchFirstPage(forceRefresh: true),
        child: ListView.separated(
          controller: _scrollController,
          padding: EdgeInsets.all(r.isDesktop ? 0 : AppTheme.pagePadding),
          itemCount: _groups.length + (_hasMore ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index == _groups.length) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: CircularProgressIndicator(color: AppTheme.primaryDark),
                ),
              );
            }
            final group = _groups[index];
            final voters = List<Map<String, dynamic>>.from(
              group['members'] as List? ?? const [],
            );
            final isEnglish = Localizations.localeOf(context).languageCode == 'en';
            final groupNameEn = (group['display_name_en']?.toString() ?? '').trim();
            final groupNameMr = (group['display_name_mr']?.toString() ?? '').trim();
            final rootName = (isEnglish && groupNameEn.isNotEmpty)
                ? groupNameEn
                : (groupNameMr.isNotEmpty
                    ? groupNameMr
                    : (voters.isNotEmpty ? L10nFormat.voterName(context, voters.first) : '—'));

            final groupRelEn = (group['display_relation_en']?.toString() ?? '').trim();
            final groupRelMr = (group['display_relation_mr']?.toString() ?? '').trim();
            final relFromGroup = (isEnglish && groupRelEn.isNotEmpty) ? groupRelEn : groupRelMr;
            final distinctRelations = voters
                .map((v) => L10nFormat.voterRelationName(context, v))
                .where((s) => s.trim().isNotEmpty)
                .toSet()
                .toList();
            final rootRelation = l10n.duplicate_relation(
              relFromGroup.isNotEmpty
                  ? relFromGroup
                  : (distinctRelations.length == 1
                      ? distinctRelations.first
                      : distinctRelations.join(' / ')),
            );
            final entryCount =
                (group['voter_count'] as num?)?.toInt() ?? voters.length;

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
                            L10nFormat.number(context, entryCount),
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
                        L10nFormat.number(context, _groups.length),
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
                    L10nFormat.number(context, _groups.length),
                  ),
          ),
          Expanded(child: buildBody()),
        ],
      ),
    );
  }
}
