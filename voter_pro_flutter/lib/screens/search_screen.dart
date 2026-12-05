import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/router.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/services/excel_service.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/advanced_filter_card.dart';
import 'package:voter_pro_flutter/widgets/age_gender_filter_bar.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class SearchScreen extends ConsumerStatefulWidget {
  final String searchType;
  final String? title;
  final List<Map<String, dynamic>>? voters;
  final AdvancedSearchFilters? initialFilters;

  const SearchScreen({
    super.key,
    required this.searchType,
    this.title,
    this.voters,
    this.initialFilters,
  });

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  VoterService get _voterService => ref.read(voterServiceProvider);
  final _searchCtrl = TextEditingController();
  final _ageFromCtrl = TextEditingController();
  final _ageToCtrl = TextEditingController();
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _cardNoCtrl = TextEditingController();
  final _boothNoCtrl = TextEditingController();
  final _srNoCtrl = TextEditingController();
  final _casteCtrl = TextEditingController();
  final _societyCtrl = TextEditingController();
  final _nagarCtrl = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _debounce;

  List<Map<String, dynamic>> _voters = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  bool _showAdvancedFilters = false;
  bool _exporting = false;
  String? _error;
  String _searchText = '';
  String _selectedGender = 'all';
  String _selectedFavour = '';
  AdvancedSearchFilters? _customFilters;

  final int _pageSize = 50;
  int _currentPage = 0;
  int? _cursorOrderVal;
  String? _cursorId;
  String? _lastPrefetchSig;
  int _requestGeneration = 0;

  bool get _isAgeWise => widget.searchType == 'age';

  bool get _isCursorFetchMode {
    final searchTerm = _searchCtrl.text.replaceAll(',', '').trim();
    final needsSpecialFilter = const [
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
    return widget.voters == null &&
        widget.initialFilters == null &&
        (_customFilters == null || _customFilters!.isEmpty) &&
        !needsSpecialFilter &&
        !_isAgeWise &&
        !isNameSearch &&
        searchTerm.isEmpty;
  }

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
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.maxScrollExtent > 0 &&
        pos.pixels >= pos.maxScrollExtent * 0.75 &&
        !_isLoading &&
        _hasMore &&
        _isCursorFetchMode) {
      final sig = '${_currentPage + 1}:$_cursorOrderVal:$_cursorId';
      if (_lastPrefetchSig != sig) {
        _lastPrefetchSig = sig;
        _voterService.prefetchVotersNextPage(
          nextPage: _currentPage + 1,
          pageSize: _pageSize,
          cursorOrderVal: _cursorOrderVal,
          cursorId: _cursorId,
        );
      }
    }
    if (pos.pixels >= pos.maxScrollExtent - 200) {
      if (!_isLoading && !_isLoadingMore && _hasMore) {
        _fetchPage(_currentPage + 1);
      }
    }
  }

  Future<void> _fetchPage(int page, {String? query}) async {
    if (!mounted) return;
    final isFirstPage = page == 0;
    final epoch = ref.read(tenantEpochProvider);
    final gen = isFirstPage ? ++_requestGeneration : _requestGeneration;

    if (isFirstPage) {
      _cursorOrderVal = null;
      _cursorId = null;
      _lastPrefetchSig = null;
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

      if (_customFilters != null && !_customFilters!.isEmpty) {
        data = await _voterService.searchVotersAdvanced(
          filters: _customFilters!.copyWith(
            term: searchTerm.isEmpty ? null : searchTerm,
          ),
          pageSize: _pageSize,
          page: page,
        );
      } else if (widget.initialFilters != null) {
        data = await _voterService.searchVotersAdvanced(
          filters: widget.initialFilters!.copyWith(
            term: searchTerm.isEmpty ? null : searchTerm,
          ),
          pageSize: _pageSize,
          page: page,
        );
      } else if (needsSpecialFilter) {
        data = await _voterService.getSpecialVotersPage(
          filterType: widget.searchType,
          searchTerm: searchTerm,
          page: page,
          pageSize: _pageSize,
        );
      } else if (_isAgeWise) {
        final ageFrom = int.tryParse(_ageFromCtrl.text.trim());
        final ageTo = int.tryParse(_ageToCtrl.text.trim());
        data = await _voterService.searchVotersAdvanced(
          filters: AdvancedSearchFilters(
            term: searchTerm.isEmpty ? null : searchTerm,
            ageFrom: ageFrom,
            ageTo: ageTo,
            gender: _selectedGender == 'all' ? null : _selectedGender,
          ),
          pageSize: _pageSize,
          page: page,
          orderBy: 'age',
        );
      } else if (isNameSearch) {
        data = await _voterService.searchVotersAdvanced(
          filters: AdvancedSearchFilters(term: searchTerm),
          pageSize: _pageSize,
          page: page,
          orderBy: 'applicant_full_name',
        );
      } else if (searchTerm.isNotEmpty) {
        data = await _voterService.searchVoters(
          searchTerm: searchTerm,
          pageSize: _pageSize,
          page: page,
        );
      } else {
        data = await _voterService.fetchPage(
          page: page,
          pageSize: _pageSize,
          cursorOrderVal: isFirstPage ? null : _cursorOrderVal,
          cursorId: isFirstPage ? null : _cursorId,
        );
        if (data.isNotEmpty) {
          final last = data.last;
          _cursorOrderVal = (last['slnoinpart'] as num?)?.toInt();
          _cursorId = last['id']?.toString();
        }
      }

      if (!mounted ||
          gen != _requestGeneration ||
          epoch != ref.read(tenantEpochProvider)) {
        return;
      }
      setState(() {
        if (isFirstPage) {
          _voters = data;
        } else {
          _voters.addAll(data);
        }
        _currentPage = page;
        _hasMore = data.length == _pageSize;
      });
    } catch (e) {
      if (mounted &&
          gen == _requestGeneration &&
          epoch == ref.read(tenantEpochProvider)) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted &&
          gen == _requestGeneration &&
          epoch == ref.read(tenantEpochProvider)) {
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
            final voterId = (v['voter_id'] as String? ?? v['epic_number'] as String? ?? '').toLowerCase();
            final mobile = (v['mobile_no'] as String? ?? v['mobile_number'] as String? ?? '').toLowerCase();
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
    _ageFromCtrl.dispose();
    _ageToCtrl.dispose();
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _cardNoCtrl.dispose();
    _boothNoCtrl.dispose();
    _srNoCtrl.dispose();
    _casteCtrl.dispose();
    _societyCtrl.dispose();
    _nagarCtrl.dispose();
    _scrollController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _exportCurrent() async {
    setState(() => _exporting = true);
    try {
      final msg = await ExcelService.exportVoters(_voters);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppTheme.successColor),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export error: $e'), backgroundColor: AppTheme.errorColor),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(tenantEpochProvider, (prev, next) {
      if (prev != null && prev != next && mounted) {
        _requestGeneration++;
        setState(() {
          _voters = [];
          _cursorOrderVal = null;
          _cursorId = null;
          _lastPrefetchSig = null;
        });
        if (widget.voters == null) {
          _fetchPage(0);
        }
      }
    });

    final l10n = AppLocalizations.of(context)!;
    final countLabel =
        '${L10nFormat.number(context, _voters.length)}${_hasMore ? '+' : ''}';
    final headerTitle =
        widget.title ?? (_isAgeWise ? l10n.reports_ageWise : l10n.search_title);

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: headerTitle,
            subtitle: l10n.search_subtitle,
            actions: [
              if (widget.voters == null && !_isAgeWise)
                AppHeaderActionButton(
                  icon: _showAdvancedFilters ? Icons.filter_alt_off_rounded : Icons.tune_rounded,
                  tooltip: 'Multi-Field Filters',
                  onTap: () => setState(() => _showAdvancedFilters = !_showAdvancedFilters),
                ),
              if (_voters.isNotEmpty) ...[
                const SizedBox(width: 8),
                AppHeaderActionButton(
                  icon: Icons.download_rounded,
                  tooltip: l10n.common_export,
                  onTap: _exporting ? () {} : _exportCurrent,
                ),
              ],
            ],
            bottom: AppSearchBar(
              controller: _searchCtrl,
              hintText: l10n.search_placeholder,
              hasText: _searchText.isNotEmpty,
              onChanged: _onSearch,
              onClear: () => _onSearch(''),
            ),
          ),

          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: CustomScrollView(
                  controller: _scrollController,
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        AppTheme.pagePadding,
                        12,
                        AppTheme.pagePadding,
                        24,
                      ),
                      sliver: SliverMainAxisGroup(
                        slivers: [
                          if (_showAdvancedFilters && widget.voters == null && !_isAgeWise) ...[
                            SliverToBoxAdapter(
                              child: AdvancedFilterCard(
                                firstNameCtrl: _firstNameCtrl,
                                lastNameCtrl: _lastNameCtrl,
                                cardNoCtrl: _cardNoCtrl,
                                boothNoCtrl: _boothNoCtrl,
                                srNoCtrl: _srNoCtrl,
                                casteCtrl: _casteCtrl,
                                societyCtrl: _societyCtrl,
                                nagarCtrl: _nagarCtrl,
                                ageFromCtrl: _ageFromCtrl,
                                ageToCtrl: _ageToCtrl,
                                selectedGender: _selectedGender,
                                selectedFavour: _selectedFavour,
                                onGenderChanged: (v) => setState(() => _selectedGender = v),
                                onFavourChanged: (v) => setState(() => _selectedFavour = v),
                                onApply: () {
                                  FocusScope.of(context).unfocus();
                                  final built = AdvancedSearchFilters(
                                    firstName: _firstNameCtrl.text.trim().isEmpty
                                        ? null
                                        : _firstNameCtrl.text.trim(),
                                    lastName: _lastNameCtrl.text.trim().isEmpty
                                        ? null
                                        : _lastNameCtrl.text.trim(),
                                    cardNo: _cardNoCtrl.text.trim().isEmpty
                                        ? null
                                        : _cardNoCtrl.text.trim(),
                                    boothNo: _boothNoCtrl.text.trim().isEmpty
                                        ? null
                                        : _boothNoCtrl.text.trim(),
                                    srNo: _srNoCtrl.text.trim().isEmpty
                                        ? null
                                        : _srNoCtrl.text.trim(),
                                    caste: _casteCtrl.text.trim().isEmpty
                                        ? null
                                        : _casteCtrl.text.trim(),
                                    society: _societyCtrl.text.trim().isEmpty
                                        ? null
                                        : _societyCtrl.text.trim(),
                                    nagar: _nagarCtrl.text.trim().isEmpty
                                        ? null
                                        : _nagarCtrl.text.trim(),
                                    ageFrom: int.tryParse(_ageFromCtrl.text.trim()),
                                    ageTo: int.tryParse(_ageToCtrl.text.trim()),
                                    gender: _selectedGender == 'all' ? null : _selectedGender,
                                    favour: _selectedFavour.isEmpty ? null : _selectedFavour,
                                  );
                                  setState(() => _customFilters = built);
                                  _fetchPage(0);
                                },
                                onReset: () {
                                  FocusScope.of(context).unfocus();
                                  _firstNameCtrl.clear();
                                  _lastNameCtrl.clear();
                                  _cardNoCtrl.clear();
                                  _boothNoCtrl.clear();
                                  _srNoCtrl.clear();
                                  _casteCtrl.clear();
                                  _societyCtrl.clear();
                                  _nagarCtrl.clear();
                                  _ageFromCtrl.clear();
                                  _ageToCtrl.clear();
                                  setState(() {
                                    _selectedGender = 'all';
                                    _selectedFavour = '';
                                    _customFilters = null;
                                  });
                                  _fetchPage(0);
                                },
                              ),
                            ),
                            const SliverToBoxAdapter(child: SizedBox(height: 10)),
                          ],
                          if (_isAgeWise) ...[
                            SliverToBoxAdapter(
                              child: AgeGenderFilterBar(
                                ageFromController: _ageFromCtrl,
                                ageToController: _ageToCtrl,
                                selectedGender: _selectedGender,
                                onGenderChanged: (val) {
                                  setState(() => _selectedGender = val);
                                  _fetchPage(0);
                                },
                                onApply: () {
                                  FocusScope.of(context).unfocus();
                                  _fetchPage(0);
                                },
                                onReset: () {
                                  FocusScope.of(context).unfocus();
                                  _ageFromCtrl.clear();
                                  _ageToCtrl.clear();
                                  setState(() => _selectedGender = 'all');
                                  _fetchPage(0);
                                },
                              ),
                            ),
                            const SliverToBoxAdapter(child: SizedBox(height: 10)),
                          ],
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  AppStatusPill(
                                    label: l10n.search_showingRecords(countLabel),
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
                                ],
                              ),
                            ),
                          ),
                          if (_isLoading && _voters.isEmpty)
                            const SliverToBoxAdapter(
                              child: AppListShimmer(itemCount: 6, cardHeight: 112),
                            )
                          else if (_error != null)
                            SliverToBoxAdapter(
                              child: AppErrorState(
                                message: l10n.search_unableToLoad(_error!),
                                retryLabel: l10n.common_retry,
                                onRetry: () => _fetchPage(0),
                              ),
                            )
                          else if (_voters.isEmpty)
                            SliverToBoxAdapter(
                              child: AppEmptyState(
                                icon: Icons.person_search_rounded,
                                title: l10n.search_noResults,
                                subtitle: l10n.search_emptySubtitle,
                              ),
                            )
                          else
                            SliverList.separated(
                              itemCount: _voters.length + (_hasMore ? 1 : 0),
                              separatorBuilder: (_, _) => const SizedBox(height: 10),
                              itemBuilder: (ctx, i) {
                                if (i == _voters.length) {
                                  return const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 20),
                                    child: Center(
                                      child: CircularProgressIndicator(
                                        color: AppTheme.primaryDark,
                                      ),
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
                        ],
                      ),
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

class _VoterCard extends StatelessWidget {
  final Map<String, dynamic> voter;
  final VoidCallback onTap;

  const _VoterCard({required this.voter, required this.onTap});

  @override
  Widget build(BuildContext context) {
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
    final isFemale = rawGender.toUpperCase().startsWith('F');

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
                Text(
                  name,
                  style: GoogleFonts.inter(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.inkPrimary,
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
                      AppStatusPill(label: l10n.voter_ageYears(age), color: AppTheme.inkSecondary),
                    if (gender.isNotEmpty)
                      AppStatusPill(label: gender, color: AppTheme.inkSecondary),
                    if (partNo.isNotEmpty)
                      AppStatusPill(label: l10n.voter_partChip(partNo), color: AppTheme.primaryColor),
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
                          color: AppTheme.inkPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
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
