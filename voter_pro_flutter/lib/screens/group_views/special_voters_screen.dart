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

class SpecialVotersScreen extends ConsumerStatefulWidget {
  const SpecialVotersScreen({super.key});

  @override
  ConsumerState<SpecialVotersScreen> createState() => _SpecialVotersScreenState();
}

class _SpecialVotersScreenState extends ConsumerState<SpecialVotersScreen> {
  VoterService get _voterService => ref.read(voterServiceProvider);
  final _scrollController = ScrollController();
  final int _pageSize = 50;

  List<Map<String, dynamic>> _voters = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _currentPage = 0;
  int _requestGeneration = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _fetchSpecialVoters(0);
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
        _fetchSpecialVoters(_currentPage + 1);
      }
    }
  }

  Future<void> _fetchSpecialVoters(int page, {bool forceRefresh = false}) async {
    final isFirst = page == 0;
    final epoch = ref.read(tenantEpochProvider);
    final gen = isFirst ? ++_requestGeneration : _requestGeneration;
    if (isFirst) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    } else {
      setState(() => _isLoadingMore = true);
    }
    try {
      final chunk = await _voterService.getSpecialVotersPage(
        filterType: 'is_special',
        page: page,
        pageSize: _pageSize,
        forceRefresh: forceRefresh,
      );

      if (mounted &&
          gen == _requestGeneration &&
          epoch == ref.read(tenantEpochProvider)) {
        setState(() {
          if (isFirst) {
            _voters = chunk;
          } else {
            _voters.addAll(chunk);
          }
          _currentPage = page;
          _hasMore = chunk.length == _pageSize;
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      if (mounted &&
          gen == _requestGeneration &&
          epoch == ref.read(tenantEpochProvider)) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _removeSpecialStatus(String voterId) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await _voterService.updateVoter(voterId, {'is_special': false});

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
            content: Text(l10n.special_errorRemoving(e.toString())),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Widget _buildCard(Map<String, dynamic> voter, AppLocalizations l10n) {
    final name = L10nFormat.voterName(context, voter);
    final serial = L10nFormat.digits(context, voter['slnoinpart']?.toString() ?? '-');
    final partNo = L10nFormat.digits(context, voter['part_no']?.toString() ?? '-');
    final age = L10nFormat.digits(context, voter['age']?.toString() ?? '-');
    final rawGender = voter['gender']?.toString() ?? '';
    final gender = rawGender.isNotEmpty ? L10nFormat.gender(context, rawGender) : '-';
    final address = L10nFormat.voterAddress(context, voter);
    final isVoted = voter['favor_status']?.toString() == 'voted';

    return AppCard(
      borderColor: AppTheme.brand200,
      onTap: () {
        if (DesktopResponsive.isDesktopMode(context)) {
          ref.read(desktopNavProvider.notifier).setScreen(
                'search',
                voters: [voter],
                title: name,
              );
        } else {
          context.push(AppRoutes.userDetail, extra: voter);
        }
      },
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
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
                onPressed: () => _removeSpecialStatus(voter['id'].toString()),
                tooltip: l10n.special_removeTooltip,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              AppStatusPill(label: l10n.special_serial(serial), color: AppTheme.primaryDark),
              AppStatusPill(label: l10n.special_part(partNo), color: AppTheme.inkSecondary),
              AppStatusPill(
                label: isVoted ? l10n.special_voted : l10n.special_pending,
                color: isVoted ? AppTheme.successColor : AppTheme.primaryColor,
                icon: isVoted ? Icons.check_circle_rounded : Icons.schedule_rounded,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            address.isNotEmpty ? address : '-',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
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
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(tenantEpochProvider, (prev, next) {
      if (prev != null && prev != next && mounted) {
        _requestGeneration++;
        setState(() => _voters = []);
        _fetchSpecialVoters(0);
      }
    });

    final l10n = AppLocalizations.of(context)!;
    final r = DesktopResponsive.of(context);

    if (r.isDesktop) {
      return Padding(
        padding: r.screenPadding,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1360),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: AppStatusPill(
                      label: l10n.special_votersTitle(
                        L10nFormat.number(context, _voters.length),
                      ),
                      color: AppTheme.warningDark,
                      icon: Icons.star_rounded,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: _isLoading
                      ? const AppListShimmer(itemCount: 4, cardHeight: 140)
                      : _error != null && _voters.isEmpty
                          ? AppErrorState(
                              message: l10n.special_unableToLoad,
                              retryLabel: l10n.common_retry,
                              onRetry: () => _fetchSpecialVoters(0, forceRefresh: true),
                            )
                          : _voters.isEmpty
                              ? AppEmptyState(
                                  icon: Icons.star_outline_rounded,
                                  title: l10n.special_noFound,
                                  subtitle: l10n.special_emptySubtitle,
                                )
                              : LayoutBuilder(
                                  builder: (context, constraints) {
                                    final cols = constraints.maxWidth < 540
                                        ? 1
                                        : (constraints.maxWidth < 920 ? 2 : 3);
                                    return GridView.builder(
                                      controller: _scrollController,
                                      itemCount: _voters.length + (_hasMore ? 1 : 0),
                                      gridDelegate:
                                          SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: cols,
                                        crossAxisSpacing: 14,
                                        mainAxisSpacing: 14,
                                        mainAxisExtent: 214,
                                      ),
                                      itemBuilder: (_, index) {
                                        if (index == _voters.length) {
                                          return const Center(
                                            child: CircularProgressIndicator(
                                              color: AppTheme.primaryDark,
                                            ),
                                          );
                                        }
                                        return _buildCard(_voters[index], l10n);
                                      },
                                    );
                                  },
                                ),
                ),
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
            title: l10n.reports_special,
            subtitle: _isLoading
                ? l10n.special_loadingPriority
                : l10n.special_priorityCount(
                    L10nFormat.number(context, _voters.length),
                  ),
          ),
          Expanded(
            child: _isLoading
                ? const AppListShimmer(itemCount: 6, cardHeight: 120)
                : _error != null && _voters.isEmpty
                    ? AppErrorState(
                        message: l10n.special_unableToLoad,
                        retryLabel: l10n.common_retry,
                        onRetry: () => _fetchSpecialVoters(0, forceRefresh: true),
                      )
                    : _voters.isEmpty
                        ? AppEmptyState(
                            icon: Icons.star_outline_rounded,
                            title: l10n.special_noFound,
                            subtitle: l10n.special_emptySubtitle,
                          )
                        : RefreshIndicator(
                            color: AppTheme.primaryDark,
                            onRefresh: () => _fetchSpecialVoters(0, forceRefresh: true),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                if (constraints.maxWidth >= 620) {
                                  return GridView.builder(
                                    controller: _scrollController,
                                    padding: const EdgeInsets.all(AppTheme.pagePadding),
                                    itemCount: _voters.length + (_hasMore ? 1 : 0),
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      crossAxisSpacing: 12,
                                      mainAxisSpacing: 12,
                                      mainAxisExtent: 214,
                                    ),
                                    itemBuilder: (_, index) {
                                      if (index == _voters.length) {
                                        return const Center(
                                          child: CircularProgressIndicator(
                                            color: AppTheme.primaryDark,
                                          ),
                                        );
                                      }
                                      return _buildCard(_voters[index], l10n);
                                    },
                                  );
                                }
                                return ListView.separated(
                                  controller: _scrollController,
                                  padding: const EdgeInsets.all(AppTheme.pagePadding),
                                  itemCount: _voters.length + (_hasMore ? 1 : 0),
                                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                                  itemBuilder: (_, index) {
                                    if (index == _voters.length) {
                                      return const Padding(
                                        padding: EdgeInsets.symmetric(vertical: 16),
                                        child: Center(
                                          child: CircularProgressIndicator(
                                            color: AppTheme.primaryDark,
                                          ),
                                        ),
                                      );
                                    }
                                    return _buildCard(_voters[index], l10n);
                                  },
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
