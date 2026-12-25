import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/router.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/voter_provider.dart';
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
  final Future<void> Function(Map<String, dynamic> voter)? onSelectVoter;
  final Future<void> Function(List<Map<String, dynamic>> voters)?
      onSelectMultipleVoters;
  final String? selectButtonLabel;

  const SearchScreen({
    super.key,
    required this.searchType,
    this.title,
    this.voters,
    this.initialFilters,
    this.onSelectVoter,
    this.onSelectMultipleVoters,
    this.selectButtonLabel,
  });

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  VoterService get _voterService => ref.read(voterServiceProvider);
  final _searchCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _houseNoCtrl = TextEditingController();
  final _ageRangeCtrl = TextEditingController();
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
  Timer? _filterDebounce;

  List<Map<String, dynamic>> _voters = [];
  List<Map<String, dynamic>> _addressSuggestions = const [];
  List<Map<String, dynamic>> _houseNoSuggestions = const [];
  List<Map<String, dynamic>> _casteSuggestions = const [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  bool _showAdvancedFilters = false;
  bool _exporting = false;
  String? _selectingVoterId;
  bool _submittingMultiple = false;
  final Map<String, Map<String, dynamic>> _selectedVoters = {};
  String? _error;
  String _searchText = '';
  String _selectedGender = 'all';
  String _selectedFavour = '';
  AdvancedSearchFilters? _customFilters;

  final int _pageSize = 50;
  static const int _searchPageSize = 20;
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
      _loadFilterSuggestions();
      _fetchPage(0);
    }
  }

  Future<void> _loadFilterSuggestions() async {
    final epoch = ref.read(tenantEpochProvider);
    try {
      final results = await Future.wait([
        _voterService.getFilterSuggestions(groupType: 'address'),
        _voterService.getFilterSuggestions(groupType: 'house_number'),
        _voterService.getFilterSuggestions(groupType: 'caste'),
      ]);
      if (!mounted || epoch != ref.read(tenantEpochProvider)) return;
      setState(() {
        _addressSuggestions = results[0];
        _houseNoSuggestions = results[1];
        _casteSuggestions = results[2];
      });
    } catch (_) {}
  }

  AdvancedSearchFilters _buildCustomFilters() {
    final ages = AdvancedFilterCard.parseAgeRange(
      _ageRangeCtrl.text,
      rawFrom: _ageFromCtrl.text,
      rawTo: _ageToCtrl.text,
    );
    String? opt(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    return AdvancedSearchFilters(
      address: opt(_addressCtrl),
      houseNo: opt(_houseNoCtrl),
      caste: opt(_casteCtrl),
      firstName: opt(_firstNameCtrl),
      lastName: opt(_lastNameCtrl),
      cardNo: opt(_cardNoCtrl),
      boothNo: opt(_boothNoCtrl),
      srNo: opt(_srNoCtrl),
      society: opt(_societyCtrl),
      nagar: opt(_nagarCtrl),
      ageFrom: ages.from,
      ageTo: ages.to,
      gender: _selectedGender == 'all' ? null : _selectedGender,
      favour: _selectedFavour.isEmpty ? null : _selectedFavour,
    );
  }

  void _applyCustomFiltersNow() {
    _filterDebounce?.cancel();
    final built = _buildCustomFilters();
    setState(() => _customFilters = built.isEmpty ? null : built);
    _fetchPage(0);
  }

  void _scheduleFilterApply() {
    _filterDebounce?.cancel();
    _filterDebounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) _applyCustomFiltersNow();
    });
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
      final searchTerm = L10nFormat.normalizeAsciiDigits(rawSearchTerm)
          .replaceAll(',', '')
          .trim();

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

      final hasActiveSearch =
          searchTerm.isNotEmpty ||
          (_customFilters != null && !_customFilters!.isEmpty) ||
          widget.initialFilters != null;
      final effectivePageSize = hasActiveSearch ? _searchPageSize : _pageSize;

      List<Map<String, dynamic>> data;

      if ((_customFilters != null && !_customFilters!.isEmpty) ||
          widget.initialFilters != null) {
        final base = widget.initialFilters;
        final custom = (_customFilters != null && !_customFilters!.isEmpty)
            ? _customFilters!
            : null;
        final mergedFilters = custom == null
            ? base!.copyWith(term: searchTerm.isEmpty ? null : searchTerm)
            : AdvancedSearchFilters(
                term: searchTerm.isEmpty ? base?.term : searchTerm,
                firstName: custom.firstName ?? base?.firstName,
                lastName: custom.lastName ?? base?.lastName,
                middleName: custom.middleName ?? base?.middleName,
                cardNo: custom.cardNo ?? base?.cardNo,
                boothNo: custom.boothNo ?? base?.boothNo,
                srNo: custom.srNo ?? base?.srNo,
                houseNo: custom.houseNo ?? base?.houseNo,
                ageFrom: custom.ageFrom ?? base?.ageFrom,
                ageTo: custom.ageTo ?? base?.ageTo,
                gender: custom.gender ?? base?.gender,
                caste: custom.caste ?? base?.caste,
                society: custom.society ?? base?.society,
                nagar: custom.nagar ?? base?.nagar,
                favour: custom.favour ?? base?.favour,
                address: custom.address ?? base?.address,
                groupColumn: base?.groupColumn,
                groupValue: base?.groupValue,
                groupIlike: base?.groupIlike ?? false,
              );
        data = await _voterService.searchVotersAdvanced(
          filters: mergedFilters,
          pageSize: effectivePageSize,
          page: page,
        );
      } else if (needsSpecialFilter) {
        data = await _voterService.getSpecialVotersPage(
          filterType: widget.searchType,
          searchTerm: searchTerm,
          page: page,
          pageSize: effectivePageSize,
        );
      } else if (_isAgeWise) {
        final ageFrom = int.tryParse(
          L10nFormat.normalizeAsciiDigits(_ageFromCtrl.text).trim(),
        );
        final ageTo = int.tryParse(
          L10nFormat.normalizeAsciiDigits(_ageToCtrl.text).trim(),
        );
        data = await _voterService.searchVotersAdvanced(
          filters: AdvancedSearchFilters(
            term: searchTerm.isEmpty ? null : searchTerm,
            ageFrom: ageFrom,
            ageTo: ageTo,
            gender: _selectedGender == 'all' ? null : _selectedGender,
          ),
          pageSize: effectivePageSize,
          page: page,
          orderBy: 'age',
        );
      } else if (isNameSearch) {
        data = await _voterService.searchVotersAdvanced(
          filters: AdvancedSearchFilters(term: searchTerm),
          pageSize: effectivePageSize,
          page: page,
          orderBy: 'applicant_full_name',
        );
      } else if (searchTerm.isNotEmpty) {
        data = await _voterService.searchVoters(
          searchTerm: searchTerm,
          pageSize: effectivePageSize,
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
          _cursorOrderVal = int.tryParse(last['slnoinpart']?.toString() ?? '');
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
        _hasMore = data.length == effectivePageSize;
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
        final q = query.trim();
        if (q.isEmpty) {
          _voters = widget.voters!;
        } else {
          _voters = widget.voters!
              .where((v) => VoterService.matchesLocalSearchQuery(v, q))
              .toList();
        }
      });
      return;
    }

    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _fetchPage(0, query: query);
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _addressCtrl.dispose();
    _houseNoCtrl.dispose();
    _ageRangeCtrl.dispose();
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
    _filterDebounce?.cancel();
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
    ref.listen<int>(voterRevisionProvider, (prev, next) {
      if (prev != null && prev != next && mounted && widget.voters == null) {
        _fetchPage(0);
      }
    });

    final l10n = AppLocalizations.of(context)!;
    final hasMultiSelect = widget.onSelectMultipleVoters != null;
    final isSelectionMode = widget.onSelectVoter != null || hasMultiSelect;
    final countLabel =
        '${L10nFormat.number(context, _voters.length)}${_hasMore ? '+' : ''}';
    final headerTitle =
        widget.title ?? (_isAgeWise ? l10n.reports_ageWise : l10n.search_title);

    final allLoadedSelected = hasMultiSelect &&
        _voters.isNotEmpty &&
        _voters.every((v) => _selectedVoters.containsKey(v['id']?.toString() ?? ''));

    Future<void> submitMultiple() async {
      if (_submittingMultiple || _selectedVoters.isEmpty) return;
      setState(() => _submittingMultiple = true);
      try {
        await widget.onSelectMultipleVoters!(_selectedVoters.values.toList());
      } finally {
        if (mounted) setState(() => _submittingMultiple = false);
      }
    }

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      bottomNavigationBar: (hasMultiSelect && _selectedVoters.isNotEmpty)
          ? SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppTheme.lightBorder)),
                  boxShadow: AppTheme.floatingShadow,
                ),
                child: Row(
                  children: [
                    TextButton.icon(
                      onPressed: _submittingMultiple
                          ? null
                          : () => setState(() => _selectedVoters.clear()),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: Text(l10n.map_clear),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _submittingMultiple ? null : submitMultiple,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryDark,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: _submittingMultiple
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.person_add_alt_1_rounded, size: 18),
                        label: Text(
                          l10n.special_addSelectedCount(
                            L10nFormat.number(context, _selectedVoters.length),
                          ),
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            onBack: isSelectionMode ? () => Navigator.of(context).pop() : null,
            title: headerTitle,
            subtitle: l10n.search_subtitle,
            actions: [
              if (widget.voters == null && !_isAgeWise)
                AppHeaderActionButton(
                  icon: _showAdvancedFilters ? Icons.filter_alt_off_rounded : Icons.tune_rounded,
                  tooltip: 'Multi-Field Filters',
                  onTap: () => setState(() => _showAdvancedFilters = !_showAdvancedFilters),
                ),
              if (!isSelectionMode && _voters.isNotEmpty) ...[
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
              onSubmitted: (q) {
                _debounce?.cancel();
                setState(() => _searchText = q);
                if (widget.voters != null) {
                  _onSearch(q);
                } else {
                  _fetchPage(0, query: q);
                }
              },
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
                                addressCtrl: _addressCtrl,
                                houseNoCtrl: _houseNoCtrl,
                                ageRangeCtrl: _ageRangeCtrl,
                                casteCtrl: _casteCtrl,
                                firstNameCtrl: _firstNameCtrl,
                                lastNameCtrl: _lastNameCtrl,
                                cardNoCtrl: _cardNoCtrl,
                                boothNoCtrl: _boothNoCtrl,
                                srNoCtrl: _srNoCtrl,
                                societyCtrl: _societyCtrl,
                                nagarCtrl: _nagarCtrl,
                                ageFromCtrl: _ageFromCtrl,
                                ageToCtrl: _ageToCtrl,
                                selectedGender: _selectedGender,
                                selectedFavour: _selectedFavour,
                                addressSuggestions: _addressSuggestions,
                                houseNoSuggestions: _houseNoSuggestions,
                                casteSuggestions: _casteSuggestions,
                                onGenderChanged: (v) {
                                  setState(() => _selectedGender = v);
                                  _applyCustomFiltersNow();
                                },
                                onFavourChanged: (v) {
                                  setState(() => _selectedFavour = v);
                                  _applyCustomFiltersNow();
                                },
                                onFilterInputChanged: _scheduleFilterApply,
                                onApply: () {
                                  FocusScope.of(context).unfocus();
                                  _applyCustomFiltersNow();
                                },
                                onReset: () {
                                  FocusScope.of(context).unfocus();
                                  _filterDebounce?.cancel();
                                  _addressCtrl.clear();
                                  _houseNoCtrl.clear();
                                  _ageRangeCtrl.clear();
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
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (hasMultiSelect && _voters.isNotEmpty)
                                        TextButton.icon(
                                          onPressed: _submittingMultiple
                                              ? null
                                              : () {
                                                  setState(() {
                                                    if (allLoadedSelected) {
                                                      for (final v in _voters) {
                                                        _selectedVoters.remove(
                                                          v['id']?.toString() ?? '',
                                                        );
                                                      }
                                                    } else {
                                                      for (final v in _voters) {
                                                        final k = v['id']?.toString() ?? '';
                                                        if (k.isNotEmpty) {
                                                          _selectedVoters[k] = v;
                                                        }
                                                      }
                                                    }
                                                  });
                                                },
                                          icon: Icon(
                                            allLoadedSelected
                                                ? Icons.deselect_rounded
                                                : Icons.select_all_rounded,
                                            size: 17,
                                          ),
                                          label: Text(
                                            allLoadedSelected
                                                ? l10n.map_clear
                                                : l10n.special_selectLoaded,
                                            style: GoogleFonts.inter(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      if (_isLoading && _voters.isNotEmpty) ...[
                                        const SizedBox(width: 6),
                                        const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppTheme.primaryDark,
                                          ),
                                        ),
                                      ],
                                    ],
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
                                final voter = _voters[i];
                                final vid = voter['id']?.toString() ?? '';
                                final isSelectingThis =
                                    vid.isNotEmpty && _selectingVoterId == vid;
                                final isChecked =
                                    vid.isNotEmpty && _selectedVoters.containsKey(vid);

                                void toggleChecked(bool? checked) {
                                  if (vid.isEmpty || _submittingMultiple) return;
                                  setState(() {
                                    if (checked == true) {
                                      _selectedVoters[vid] = voter;
                                    } else {
                                      _selectedVoters.remove(vid);
                                    }
                                  });
                                }

                                Future<void> handleSingleAdd() async {
                                  if (_selectingVoterId != null ||
                                      _submittingMultiple) {
                                    return;
                                  }
                                  if (widget.onSelectVoter != null) {
                                    setState(() => _selectingVoterId = vid);
                                    try {
                                      await widget.onSelectVoter!(voter);
                                    } finally {
                                      if (mounted) {
                                        setState(() => _selectingVoterId = null);
                                      }
                                    }
                                  } else if (hasMultiSelect) {
                                    toggleChecked(!isChecked);
                                  }
                                }

                                return _VoterCard(
                                  voter: voter,
                                  showCheckbox: hasMultiSelect,
                                  isSelected: isChecked,
                                  onSelectionChanged:
                                      hasMultiSelect ? toggleChecked : null,
                                  actionLabel: widget.onSelectVoter != null
                                      ? (widget.selectButtonLabel ??
                                          l10n.special_addBtn)
                                      : null,
                                  actionLoading: isSelectingThis,
                                  onActionTap: widget.onSelectVoter != null
                                      ? handleSingleAdd
                                      : null,
                                  onTap: hasMultiSelect
                                      ? () => toggleChecked(!isChecked)
                                      : (isSelectionMode
                                          ? handleSingleAdd
                                          : () => context.push(
                                                AppRoutes.userDetail,
                                                extra: voter,
                                              )),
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
  final String? actionLabel;
  final bool actionLoading;
  final VoidCallback? onActionTap;
  final bool showCheckbox;
  final bool isSelected;
  final ValueChanged<bool?>? onSelectionChanged;

  const _VoterCard({
    required this.voter,
    required this.onTap,
    this.actionLabel,
    this.actionLoading = false,
    this.onActionTap,
    this.showCheckbox = false,
    this.isSelected = false,
    this.onSelectionChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final name = L10nFormat.voterName(context, voter);
    final rawVoterId = (voter['voter_id'] ?? voter['epic_number'] ?? '').toString();
    final voterId = L10nFormat.digits(context, rawVoterId);
    final rawMobile = (voter['mobile_no'] ?? voter['mobile_number'] ?? '').toString();
    final mobile = L10nFormat.digits(context, rawMobile);
    final age = L10nFormat.digits(context, voter['age']?.toString() ?? '');
    final rawGender = (voter['gender'] ?? '').toString();
    final gender = rawGender.isNotEmpty ? L10nFormat.gender(context, rawGender) : '';
    final partNo = L10nFormat.digits(context, voter['part_no']?.toString() ?? '');
    final isFemale = rawGender.toUpperCase().startsWith('F');

    return AppCard(
      padding: const EdgeInsets.all(14),
      borderColor: isSelected ? AppTheme.primaryDark : null,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showCheckbox) ...[
            Padding(
              padding: const EdgeInsets.only(top: 6, right: 4),
              child: Checkbox(
                value: isSelected,
                activeColor: AppTheme.primaryDark,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: onSelectionChanged,
              ),
            ),
          ],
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
          if (actionLabel != null)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 8),
              child: ElevatedButton.icon(
                onPressed: actionLoading ? null : (onActionTap ?? onTap),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryDark,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  minimumSize: const Size(0, 34),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: actionLoading
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.add_rounded, size: 16),
                label: Text(
                  actionLabel!,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          else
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
