import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/services/excel_service.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/advanced_filter_card.dart';
import 'package:voter_pro_flutter/widgets/age_gender_filter_bar.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
import 'package:voter_pro_flutter/widgets/voter_action_panel.dart';

/// Master-Detail split desktop search & voter profile view.
class DesktopSearchView extends ConsumerStatefulWidget {
  final String searchType;
  final String? title;
  final List<Map<String, dynamic>>? voters;
  final AdvancedSearchFilters? initialFilters;

  const DesktopSearchView({
    super.key,
    required this.searchType,
    this.title,
    this.voters,
    this.initialFilters,
  });

  @override
  ConsumerState<DesktopSearchView> createState() => _DesktopSearchViewState();
}

class _DesktopSearchViewState extends ConsumerState<DesktopSearchView> {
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
  final _scrollController = ScrollController();
  Timer? _debounce;
  Timer? _filterDebounce;

  List<Map<String, dynamic>> _voters = [];
  List<Map<String, dynamic>> _addressSuggestions = const [];
  List<Map<String, dynamic>> _houseNoSuggestions = const [];
  List<Map<String, dynamic>> _casteSuggestions = const [];
  Map<String, dynamic>? _selectedVoter;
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
      if (_voters.isNotEmpty) _selectedVoter = _voters.first;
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

  @override
  void didUpdateWidget(covariant DesktopSearchView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.searchType != widget.searchType ||
        oldWidget.initialFilters != widget.initialFilters ||
        oldWidget.voters != widget.voters ||
        oldWidget.title != widget.title) {
      _debounce?.cancel();
      _filterDebounce?.cancel();
      _requestGeneration++;
      _searchCtrl.clear();
      _addressCtrl.clear();
      _houseNoCtrl.clear();
      _ageRangeCtrl.clear();
      _ageFromCtrl.clear();
      _ageToCtrl.clear();
      _firstNameCtrl.clear();
      _lastNameCtrl.clear();
      _cardNoCtrl.clear();
      _boothNoCtrl.clear();
      _srNoCtrl.clear();
      _casteCtrl.clear();
      _societyCtrl.clear();
      _nagarCtrl.clear();
      _searchText = '';
      _customFilters = null;
      _selectedGender = 'all';
      _selectedFavour = '';
      _showAdvancedFilters = false;
      _cursorOrderVal = null;
      _cursorId = null;
      _lastPrefetchSig = null;

      if (widget.voters != null) {
        setState(() {
          _voters = widget.voters!;
          _selectedVoter = _voters.isNotEmpty ? _voters.first : null;
          _hasMore = false;
        });
      } else {
        _fetchPage(0);
      }
    }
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
          _selectedVoter = data.isNotEmpty ? data.first : null;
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
        _selectedVoter = _voters.isNotEmpty ? _voters.first : null;
      });
      return;
    }

    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _fetchPage(0, query: query);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(tenantEpochProvider, (prev, next) {
      if (prev != null && prev != next && mounted) {
        _requestGeneration++;
        setState(() {
          _voters = [];
          _selectedVoter = null;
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
    final r = DesktopResponsive.of(context);
    final countLabel =
        '${L10nFormat.number(context, _voters.length)}${_hasMore ? '+' : ''}';

    return Padding(
      padding: r.screenPadding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isStacked = constraints.maxWidth < 680;
          final masterPane = AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: AppSearchBar(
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
                          if (widget.voters == null && !_isAgeWise) ...[
                            const SizedBox(width: 8),
                            IconButton.outlined(
                              tooltip: 'Multi-Field Filters',
                              onPressed: () => setState(
                                () => _showAdvancedFilters = !_showAdvancedFilters,
                              ),
                              icon: Icon(
                                _showAdvancedFilters
                                    ? Icons.filter_alt_off_rounded
                                    : Icons.tune_rounded,
                                size: 18,
                              ),
                            ),
                          ],
                          if (_voters.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            IconButton.outlined(
                              tooltip: l10n.common_export,
                              onPressed: _exporting ? null : _exportCurrent,
                              icon: _exporting
                                  ? const SizedBox(
                                      width: 15,
                                      height: 15,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Icon(Icons.download_rounded, size: 18),
                            ),
                          ],
                        ],
                      ),
                      if (_showAdvancedFilters && widget.voters == null && !_isAgeWise) ...[
                        const SizedBox(height: 10),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 280),
                          child: SingleChildScrollView(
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
                              onApply: _applyCustomFiltersNow,
                              onReset: () {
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
                        ),
                      ],
                      if (_isAgeWise) ...[
                        const SizedBox(height: 10),
                        AgeGenderFilterBar(
                          compact: true,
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
                      ],
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: AppStatusPill(
                              label: l10n.search_showingRecords(countLabel),
                              color: AppTheme.primaryDark,
                              icon: Icons.badge_outlined,
                            ),
                          ),
                          if (_isLoading && _voters.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            const SizedBox(
                              width: 16,
                              height: 16,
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
                const Divider(height: 1),
                Expanded(
                  child: _isLoading && _voters.isEmpty
                      ? const AppListShimmer(itemCount: 6, cardHeight: 88)
                      : _error != null
                          ? AppErrorState(
                              message: l10n.search_unableToLoad(_error!),
                              retryLabel: l10n.common_retry,
                              onRetry: () => _fetchPage(0),
                            )
                          : _voters.isEmpty
                              ? AppEmptyState(
                                  icon: Icons.person_search_rounded,
                                  title: l10n.search_noResults,
                                  subtitle: l10n.search_emptySubtitle,
                                )
                              : ListView.separated(
                                  controller: _scrollController,
                                  padding: const EdgeInsets.all(12),
                                  itemCount: _voters.length + (_hasMore ? 1 : 0),
                                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                                  itemBuilder: (ctx, i) {
                                    if (i == _voters.length) {
                                      return const Padding(
                                        padding: EdgeInsets.symmetric(vertical: 16),
                                        child: Center(
                                          child: CircularProgressIndicator(
                                            color: AppTheme.primaryDark,
                                          ),
                                        ),
                                      );
                                    }
                                    final voter = _voters[i];
                                    final isSelected = _selectedVoter == voter ||
                                        (_selectedVoter?['id'] != null &&
                                            _selectedVoter?['id'] == voter['id']);
                                    return _VoterRowTile(
                                      voter: voter,
                                      isSelected: isSelected,
                                      onTap: () => setState(() => _selectedVoter = voter),
                                    );
                                  },
                                ),
                ),
              ],
            ),
          );

          final detailPane = _selectedVoter == null
              ? AppCard(
                  child: AppEmptyState(
                    icon: Icons.person_outline_rounded,
                    title: l10n.desktop_selectVoterTitle,
                    subtitle: l10n.desktop_selectVoterSubtitle,
                  ),
                )
              : _DesktopVoterDetailPane(
                  voter: _selectedVoter!,
                  onVoterUpdated: (updated) {
                    setState(() {
                      _selectedVoter = updated;
                      final idx = _voters.indexWhere((v) => v['id'] == updated['id']);
                      if (idx >= 0) _voters[idx] = updated;
                    });
                  },
                );

          if (isStacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 5, child: masterPane),
                const SizedBox(height: 12),
                Expanded(flex: 6, child: detailPane),
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 4, child: masterPane),
              const SizedBox(width: 16),
              Expanded(flex: 5, child: detailPane),
            ],
          );
        },
      ),
    );
  }
}

class _VoterRowTile extends StatelessWidget {
  final Map<String, dynamic> voter;
  final bool isSelected;
  final VoidCallback onTap;

  const _VoterRowTile({
    required this.voter,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final name = L10nFormat.voterName(context, voter);
    final voterId = L10nFormat.digits(
      context,
      (voter['voter_id'] ?? voter['epic_number'] ?? '').toString(),
    );
    final age = L10nFormat.digits(context, voter['age']?.toString() ?? '');
    final rawGender = (voter['gender'] ?? '').toString();
    final partNo = L10nFormat.digits(context, voter['part_no']?.toString() ?? '');
    final isFemale = rawGender.toUpperCase().startsWith('F');

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.brand50 : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primaryDark : AppTheme.lightBorder,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.primaryDark : AppTheme.brand50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isFemale ? Icons.person_3_rounded : Icons.person_rounded,
                size: 20,
                color: isSelected ? Colors.white : AppTheme.primaryDark,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (voterId.isNotEmpty)
                        AppStatusPill(label: voterId, color: AppTheme.primaryDark),
                      if (age.isNotEmpty)
                        AppStatusPill(label: l10n.voter_ageYears(age), color: AppTheme.inkSecondary),
                      if (partNo.isNotEmpty)
                        AppStatusPill(label: l10n.voter_partChip(partNo), color: AppTheme.primaryColor),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 18, color: AppTheme.inkMuted),
          ],
        ),
      ),
    );
  }
}

class _DesktopVoterDetailPane extends StatelessWidget {
  final Map<String, dynamic> voter;
  final ValueChanged<Map<String, dynamic>>? onVoterUpdated;

  const _DesktopVoterDetailPane({
    required this.voter,
    this.onVoterUpdated,
  });

  void _copy(BuildContext context, String label, String rawValue) {
    final l10n = AppLocalizations.of(context)!;
    Clipboard.setData(ClipboardData(text: rawValue));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          l10n.voter_valueCopied(label, L10nFormat.digits(context, rawValue)),
        ),
      ),
    );
  }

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
    final address = L10nFormat.voterAddress(context, voter);
    final partNo = L10nFormat.digits(context, voter['part_no']?.toString() ?? '');
    final serialNo = L10nFormat.digits(context, voter['slnoinpart']?.toString() ?? '');
    final caste = L10nFormat.digits(
      context,
      (voter['caste_name'] ?? voter['caste'] ?? '').toString(),
    );
    final education = L10nFormat.digits(context, (voter['education'] ?? '').toString());
    final profession = L10nFormat.digits(context, (voter['profession'] ?? '').toString());
    final boothAddr = L10nFormat.voterBoothAddress(context, voter);
    final houseNo = L10nFormat.digits(context, (voter['house_number'] ?? '').toString());
    final nagar = L10nFormat.digits(context, (voter['nagar'] ?? '').toString());
    final society = L10nFormat.digits(context, (voter['society'] ?? '').toString());
    final isFemale = rawGender.toUpperCase().startsWith('F');

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: AppTheme.primaryDark,
              borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.white,
                  child: Icon(
                    isFemale ? Icons.person_3_rounded : Icons.person_rounded,
                    size: 28,
                    color: AppTheme.primaryDark,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (voterId.isNotEmpty)
                            _badge(
                              '${l10n.voter_id}: $voterId',
                              onTap: () => _copy(context, l10n.voter_id, rawVoterId),
                            ),
                          if (age.isNotEmpty) _badge(l10n.voter_ageYears(age)),
                          if (gender.isNotEmpty) _badge(gender),
                          if (partNo.isNotEmpty) _badge(l10n.voter_partChip(partNo)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                VoterActionAndEditPanel(
                  voter: voter,
                  onVoterUpdated: onVoterUpdated,
                ),
                const SizedBox(height: 16),
                _section(l10n.voter_personalInfo, Icons.person_outline_rounded, [
                  _row(l10n.voter_age, age),
                  _row(l10n.voter_gender, gender),
                  _row(
                    l10n.voter_mobile,
                    mobile,
                    onTap: mobile.isNotEmpty
                        ? () => _copy(context, l10n.voter_mobile, rawMobile)
                        : null,
                  ),
                  _row(l10n.voter_caste, caste),
                  _row(l10n.voter_education, education),
                  _row(l10n.voter_profession, profession),
                ]),
                const SizedBox(height: 16),
                _section(l10n.voter_residentialAddress, Icons.location_on_outlined, [
                  _row(l10n.voter_address, address),
                  _row(l10n.voter_houseNumber, houseNo),
                  _row(l10n.voter_nagar, nagar),
                  _row(l10n.voter_society, society),
                ]),
                const SizedBox(height: 16),
                _section(l10n.desktop_electoralDetails, Icons.how_to_vote_outlined, [
                  _row(
                    l10n.voter_id,
                    voterId,
                    onTap: voterId.isNotEmpty
                        ? () => _copy(context, l10n.voter_id, rawVoterId)
                        : null,
                  ),
                  _row(l10n.voter_serialNo, serialNo),
                  _row(l10n.voter_partNo, partNo),
                  _row(l10n.voter_boothAddress, boothAddr),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String label, {VoidCallback? onTap}) {
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
      ),
    );
    return onTap != null ? GestureDetector(onTap: onTap, child: child) : child;
  }

  Widget _section(String title, IconData icon, List<Widget> rows) {
    final visible = rows.where((w) => w is! SizedBox).toList();
    if (visible.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: AppTheme.primaryDark),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.inkPrimary,
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          ...visible,
        ],
      ),
    );
  }

  Widget _row(String label, String value, {VoidCallback? onTap}) {
    if (value.isEmpty) return const SizedBox.shrink();
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 92, maxWidth: 120),
            child: Text(
              label,
              style: GoogleFonts.inter(fontSize: 13, color: AppTheme.inkMuted),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: AppTheme.inkPrimary,
              ),
            ),
          ),
          if (onTap != null)
            const Icon(Icons.copy_rounded, size: 14, color: AppTheme.primaryColor),
        ],
      ),
    );
    return onTap != null ? InkWell(onTap: onTap, child: content) : content;
  }
}
