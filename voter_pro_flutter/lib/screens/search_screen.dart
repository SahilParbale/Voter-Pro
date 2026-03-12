import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/router.dart';
import 'package:voter_pro_flutter/core/theme.dart';

class SearchScreen extends ConsumerStatefulWidget {
  final String searchType;
  final List<Map<String, dynamic>>? voters; // pre-loaded voters from group views

  const SearchScreen({super.key, required this.searchType, this.voters});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _supabase = Supabase.instance.client;
  final _searchCtrl = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _debounce;

  List<Map<String, dynamic>> _voters = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _error;

  final int _pageSize = 50;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    if (widget.voters != null) {
      _voters = widget.voters!;
      _hasMore = false; // Disable infinite scroll if using pre-filtered static list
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
      setState(() {
        _isLoadingMore = true;
      });
    }

    try {
      final start = page * _pageSize;
      final end = start + _pageSize - 1;

      dynamic dbQuery = _supabase.from('voters').select();

      // Apply initial filters based on searchType
      if (widget.searchType == 'mobile') {
        dbQuery = dbQuery.not('mobile_no', 'is', null).neq('mobile_no', ''); 
      } else if (widget.searchType == 'dead') {
        dbQuery = dbQuery.eq('is_dead', true);
      } else if (widget.searchType == 'birthday') {
        dbQuery = dbQuery.not('birthday', 'is', null);
      } else if (widget.searchType == 'visited') {
        dbQuery = dbQuery.not('survey_status', 'is', null).neq('survey_status', '').neq('survey_status', 'pending');
      } else if (widget.searchType == 'nonvoters' || widget.searchType == 'voting-pending') {
        dbQuery = dbQuery.or('favor_status.is.null,favor_status.neq.voted');
      } else if (widget.searchType == 'favourwise') {
        dbQuery = dbQuery.not('favor_status', 'is', null).neq('favor_status', '');
      } else if (widget.searchType == 'partyworker') {
        dbQuery = dbQuery.not('party_worker', 'is', null).neq('party_worker', '');
      }

      // Search query using ILIKE for Postgres
      final rawSearchTerm = query ?? _searchCtrl.text;
      final safeSearchTerm = rawSearchTerm.replaceAll(',', '').trim();
      
      if (safeSearchTerm.isNotEmpty) {
        dbQuery = dbQuery.or('applicant_full_name.ilike.%$safeSearchTerm%,voter_id.ilike.%$safeSearchTerm%,mobile_no.ilike.%$safeSearchTerm%');
      }

      dbQuery = dbQuery.order('applicant_full_name', ascending: true);

      // Fetch the explicit range
      final response = await dbQuery.range(start, end);
      final data = List<Map<String, dynamic>>.from(response as List);

      if (mounted) {
        setState(() {
          if (isFirstPage) {
            _voters = data;
          } else {
            _voters.addAll(data);
          }
          _currentPage = page;
          _hasMore = data.length == _pageSize; // if 50 returned, there might be more
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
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
    // If a pre-filtered list was passed down, do a fast local search
    if (widget.voters != null) {
      setState(() {
        final q = query.toLowerCase();
        if (q.isEmpty) {
          _voters = widget.voters!;
        } else {
          _voters = widget.voters!.where((v) {
            final name = ((v['applicant_full_name'] as String?) ?? (v['applicant_full_name_l1'] as String?) ?? '').toLowerCase();
            final voterId = (v['voter_id'] as String? ?? '').toLowerCase();
            final mobile = (v['mobile_no'] as String? ?? '').toLowerCase();
            return name.contains(q) || voterId.contains(q) || mobile.contains(q);
          }).toList();
        }
      });
      return;
    }

    // Otherwise, do a live Debounced Postgres Search
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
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
    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Stack(
        children: [
          // Background Curve
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 220,
            child: Container(
              decoration: const BoxDecoration(
                color: AppTheme.primaryColor,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
            ),
          ),
          
          SafeArea(
            child: Column(
              children: [
                // Custom AppBar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'VOTER DIRECTORY',
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Search bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: _onSearch,
                      style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w500),
                      decoration: InputDecoration(
                        hintText: 'Search by name, ID, or mobile...',
                        hintStyle: GoogleFonts.inter(fontSize: 15, color: Colors.black38),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.primaryColor),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, color: Colors.black38),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  _onSearch('');
                                })
                            : null,
                      ),
                    ),
                  ),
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
                          'SHOWING ${_voters.length}${_hasMore ? '+' : ''} RECORDS',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                            color: AppTheme.primaryColor,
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
                      ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
                      : _error != null
                          ? Center(child: Text('Error: $_error'))
                          : _voters.isEmpty
                              ? Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.search_off_rounded, size: 64, color: Colors.black12),
                                      const SizedBox(height: 16),
                                      Text(
                                        'No results found', 
                                        style: GoogleFonts.inter(fontSize: 16, color: Colors.black38, fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                )
                              : ListView.builder(
                                  controller: _scrollController,
                                  itemCount: _voters.length + (_hasMore ? 1 : 0),
                                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                  itemBuilder: (ctx, i) {
                                    if (i == _voters.length) {
                                      // Loading indicator at the bottom
                                      return const Padding(
                                        padding: EdgeInsets.symmetric(vertical: 32),
                                        child: Center(child: CircularProgressIndicator(color: AppTheme.primaryColor)),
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
    final name    = voter['applicant_full_name'] as String? ?? voter['applicant_full_name_l1'] as String? ?? 'Unknown';
    final voterId = voter['voter_id'] as String? ?? '';
    final mobile  = voter['mobile_no'] as String? ?? '';
    final age     = voter['age']?.toString() ?? '';
    final gender  = voter['gender'] as String? ?? '';
    final partNo  = voter['part_no']?.toString() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : '?',
                      style: GoogleFonts.inter(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 22,
                      ),
                    ),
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
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Chips row
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (voterId.isNotEmpty) _Chip(voterId, AppTheme.primaryColor),
                          if (age.isNotEmpty) _Chip('$age YRS', Colors.black54),
                          if (gender.isNotEmpty) _Chip(gender.toUpperCase(), Colors.black54),
                          if (partNo.isNotEmpty) _Chip('PART $partNo', Colors.black54),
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
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.black26),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color color;
  const _Chip(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label, 
        style: GoogleFonts.inter(
          fontSize: 10, 
          fontWeight: FontWeight.bold,
          color: color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
