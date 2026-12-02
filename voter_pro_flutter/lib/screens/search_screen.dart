import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:voter_pro_flutter/core/router.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
<<<<<<< HEAD
import 'package:voter_pro_flutter/utils/l10n_format.dart';
=======
import 'package:voter_pro_flutter/services/voter_service.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

class SearchScreen extends ConsumerStatefulWidget {
  final String searchType;
  final String? title;
  final List<Map<String, dynamic>>? voters;

  const SearchScreen({super.key, required this.searchType, this.title, this.voters});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _voterService = VoterService();
  final _searchCtrl = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final _numFmt = NumberFormat.decimalPattern();
  Timer? _debounce;

  List<Map<String, dynamic>> _voters = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _error;
  String _searchText = '';

  final int _pageSize = 50;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    if (widget.voters != null) {
      _voters = widget.voters!;
      _hasMore = false;
    } else {
      _fetchPage(0);
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoading && !_isLoadingMore && _hasMore) {
        _fetchPage(_currentPage + 1);
      }
    }
  }

  Future<void> _fetchPage(int page, {String? query}) async {
    if (!mounted) return;
    final isFirstPage = page == 0;

    if (isFirstPage) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    } else {
      setState(() => _isLoadingMore = true);
    }

    try {
      final rawSearchTerm = query ?? _searchCtrl.text;
      final searchTerm = rawSearchTerm.replaceAll(',', '').trim();

      final needsSpecialFilter = [
        'dead',
        'birthday',
        'visited',
        'nonvoters',
        'favourwise',
        'partyworker',
        'mobile',
      ].contains(widget.searchType);

      final isNameSearch =
          widget.searchType == 'name' || widget.searchType == 'alphabetical';

      List<Map<String, dynamic>> data;

      if (needsSpecialFilter && searchTerm.isEmpty) {
        data = await _voterService.getSpecialVoters(
          filterType: widget.searchType,
          pageSize: _pageSize,
        );

        final start = page * _pageSize;
        final end = start + _pageSize;
        final total = data.length;

        if (start >= total) {
          data = [];
        } else {
          data = data.sublist(start, end > total ? total : end);
        }

        if (mounted) {
          setState(() {
            if (isFirstPage) {
              _voters = data;
            } else {
              _voters.addAll(data);
            }
            _currentPage = page;
            _hasMore = end < total;
          });
        }
      } else if (isNameSearch) {
        data = await _voterService.searchVotersAdvanced(
          filters: AdvancedSearchFilters(term: searchTerm),
          pageSize: _pageSize,
          page: page,
          orderBy: 'applicant_full_name',
        );

        if (mounted) {
          setState(() {
            if (isFirstPage) {
              _voters = data;
            } else {
              _voters.addAll(data);
            }
            _currentPage = page;
            _hasMore = data.length == _pageSize;
          });
        }
      } else if (searchTerm.isNotEmpty) {
        data = await _voterService.searchVoters(
          searchTerm: searchTerm,
          pageSize: _pageSize,
          page: page,
        );

        if (mounted) {
          setState(() {
            if (isFirstPage) {
              _voters = data;
            } else {
              _voters.addAll(data);
            }
            _currentPage = page;
            _hasMore = data.length == _pageSize;
          });
        }
      } else {
        data = await _voterService.fetchPage(
          page: page,
          pageSize: _pageSize,
        );

        if (mounted) {
          setState(() {
            if (isFirstPage) {
              _voters = data;
            } else {
              _voters.addAll(data);
            }
            _currentPage = page;
            _hasMore = data.length == _pageSize;
          });
        }
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  void _onSearch(String query) {
    setState(() => _searchText = query);

    if (widget.voters != null) {
      setState(() {
        final q = query.toLowerCase();
        if (q.isEmpty) {
          _voters = widget.voters!;
        } else {
          _voters = widget.voters!.where((v) {
            final name = ((v['applicant_full_name'] as String?) ??
                    (v['applicant_full_name_l1'] as String?) ??
                    '')
                .toLowerCase();
            final voterId = (v['voter_id'] as String? ?? '').toLowerCase();
            final mobile = (v['mobile_no'] as String? ?? '').toLowerCase();
            return name.contains(q) || voterId.contains(q) || mobile.contains(q);
          }).toList();
        }
      });
      return;
    }

    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      _fetchPage(0, query: query);
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollController.dispose();
    _debounce?.cancel();
    super.dispose();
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
            title: widget.title ?? l10n.search_title,
            subtitle: 'Search by voter name, EPIC ID, or mobile number',
            bottom: AppSearchBar(
              controller: _searchCtrl,
              hintText: l10n.search_placeholder,
              hasText: _searchText.isNotEmpty,
              onChanged: _onSearch,
              onClear: () => _onSearch(''),
            ),
          ),

          // Count Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(AppTheme.pagePadding, 14, AppTheme.pagePadding, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AppStatusPill(
                  label:
                      '${_numFmt.format(_voters.length)}${_hasMore ? '+' : ''} RECORDS',
                  color: AppTheme.primaryDark,
                  icon: Icons.badge_outlined,
                ),
                if (_isLoading && _voters.isNotEmpty)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.primaryDark,
                    ),
                  ),
<<<<<<< HEAD
                ),

                // Count bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Text(
                          l10n.search_showingRecords(
                            L10nFormat.digits(
                              context,
                              '${_voters.length}${_hasMore ? '+' : ''}',
                            ),
                          ),
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                            color: AppTheme.primaryDark,
                          ),
                        ),
                      ),
                      
                      if (_isLoading)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                    ],
                  ),
                ),

                // List
                Expanded(
                  child: _isLoading && _voters.isEmpty
                      ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryDark))
                      : _error != null
                          ? Center(child: Text(l10n.common_errorWithDetails(_error!)))
                          : _voters.isEmpty
                              ? Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.search_off_rounded, size: 64, color: Colors.black12),
                                      const SizedBox(height: 16),
                                      Text(
                                        l10n.search_noResults, 
                                        style: GoogleFonts.inter(fontSize: 16, color: Colors.black38, fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                )
                              : ListView.builder(
                                  controller: _scrollController,
                                  itemCount: _voters.length + (_hasMore ? 1 : 0),
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                  itemBuilder: (ctx, i) {
                                    if (i == _voters.length) {
                                      // Loading indicator at the bottom
                                      return const Padding(
                                        padding: EdgeInsets.symmetric(vertical: 32),
                                        child: Center(child: CircularProgressIndicator(color: AppTheme.primaryDark)),
                                      );
                                    }
                                    
                                    return _VoterCard(
                                      voter: _voters[i],
                                      onTap: () => context.push(
                                        AppRoutes.userDetail,
                                        extra: _voters[i],
                                      ),
                                    );
                                  },
                                ),
                ),
=======
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
              ],
            ),
          ),

          // Results List
          Expanded(
            child: _isLoading && _voters.isEmpty
                ? const AppListShimmer(itemCount: 6, cardHeight: 112)
                : _error != null
                    ? AppErrorState(
                        message: 'Unable to load voter records.\n$_error',
                        onRetry: () => _fetchPage(0),
                      )
                    : _voters.isEmpty
                        ? AppEmptyState(
                            icon: Icons.person_search_rounded,
                            title: l10n.search_noResults,
                            subtitle: 'Try a different name, voter ID, or mobile number.',
                          )
                        : ListView.separated(
                            controller: _scrollController,
                            padding: const EdgeInsets.fromLTRB(
                              AppTheme.pagePadding,
                              4,
                              AppTheme.pagePadding,
                              24,
                            ),
                            itemCount: _voters.length + (_hasMore ? 1 : 0),
                            separatorBuilder: (_, _) => const SizedBox(height: 10),
                            itemBuilder: (ctx, i) {
                              if (i == _voters.length) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 20),
                                  child: Center(
                                    child: CircularProgressIndicator(color: AppTheme.primaryDark),
                                  ),
                                );
                              }
                              return _VoterCard(
                                voter: _voters[i],
                                onTap: () => context.push(
                                  AppRoutes.userDetail,
                                  extra: _voters[i],
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

class _VoterCard extends StatelessWidget {
  final Map<String, dynamic> voter;
  final VoidCallback onTap;

  const _VoterCard({required this.voter, required this.onTap});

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
    final partNo = L10nFormat.digits(context, voter['part_no']?.toString() ?? '');
=======
    final name = voter['applicant_full_name'] as String? ??
        voter['applicant_full_name_l1'] as String? ??
        'Unknown';
    final voterId = voter['voter_id'] as String? ?? '';
    final mobile = voter['mobile_no'] as String? ?? '';
    final age = voter['age']?.toString() ?? '';
    final gender = voter['gender'] as String? ?? '';
    final partNo = voter['part_no']?.toString() ?? '';
    final isFemale = gender.toUpperCase().startsWith('F');
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppTheme.brand50,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: AppTheme.brand200),
            ),
            child: Icon(
              isFemale ? Icons.person_3_rounded : Icons.person_rounded,
              color: AppTheme.primaryDark,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
<<<<<<< HEAD
                // Avatar
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryDark.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Icon(
                      rawGender.toUpperCase().startsWith('F') ? Icons.person_3 : Icons.person,
                      color: AppTheme.primaryDark,
                      size: 28,
                    ),
=======
                Text(
                  name,
                  style: GoogleFonts.inter(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.inkPrimary,
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (voterId.isNotEmpty)
                      AppStatusPill(label: voterId, color: AppTheme.primaryDark),
                    if (age.isNotEmpty)
                      AppStatusPill(label: '$age YRS', color: AppTheme.inkSecondary),
                    if (gender.isNotEmpty)
                      AppStatusPill(label: gender.toUpperCase(), color: AppTheme.inkSecondary),
                    if (partNo.isNotEmpty)
                      AppStatusPill(label: 'PART $partNo', color: AppTheme.primaryColor),
                  ],
                ),
                if (mobile.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppTheme.successColor.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.phone_rounded,
                          size: 12,
                          color: AppTheme.successColor,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        mobile,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: AppTheme.inkPrimary,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
<<<<<<< HEAD
                      const SizedBox(height: 8),
                      // Chips row
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (voterId.isNotEmpty) _Chip(voterId, AppTheme.primaryDark),
                          if (age.isNotEmpty) _Chip(l10n.voter_ageYears(age), Colors.black54),
                          if (gender.isNotEmpty) _Chip(gender, Colors.black54),
                          if (partNo.isNotEmpty) _Chip(l10n.voter_partChip(partNo), Colors.black54),
                        ],
                      ),
                      if (mobile.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: AppTheme.successColor.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.phone_rounded, size: 12, color: AppTheme.successColor),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                mobile, 
                                style: GoogleFonts.inter(
                                  fontSize: 13, 
                                  color: Colors.black87,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
=======
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                    ],
                  ),
                ],
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(top: 12, left: 6),
            child: Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppTheme.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}
