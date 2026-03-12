import 'package:flutter/material.dart';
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
  List<Map<String, dynamic>> _voters = [];
  List<Map<String, dynamic>> _filtered = [];
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.voters != null) {
      _voters = widget.voters!;
      _filtered = _voters;
    } else {
      _loadVoters();
    }
  }

  Future<void> _loadVoters() async {
    setState(() => _isLoading = true);
    try {
      dynamic query = _supabase.from('voters').select();

      // Apply initial filters based on searchType (matching React logic)
      if (widget.searchType == 'mobile') {
        query = query.not('mobile_no', 'is', null).neq('mobile_no', ''); // Note: flutter uses mobile_no instead of mobile_number sometimes, let me check flutter card. It uses mobile_no.
      } else if (widget.searchType == 'dead') {
        query = query.eq('is_dead', true);
      } else if (widget.searchType == 'birthday') {
        query = query.not('birthday', 'is', null);
      } else if (widget.searchType == 'visited') {
        query = query.not('survey_status', 'is', null).neq('survey_status', '').neq('survey_status', 'pending');
      } else if (widget.searchType == 'nonvoters' || widget.searchType == 'voting-pending') {
        query = query.or('favor_status.is.null,favor_status.neq.voted');
      } else if (widget.searchType == 'favourwise') {
        query = query.not('favor_status', 'is', null).neq('favor_status', '');
      } else if (widget.searchType == 'partyworker') {
        query = query.not('party_worker', 'is', null).neq('party_worker', '');
      }

      // Order differently for 'name' / 'alphabetical' if we want, but alphabetical is usually by name.
      if (widget.searchType == 'name' || widget.searchType == 'alphabetical') {
        query = query.order('applicant_full_name', ascending: true);
      } else {
        query = query.order('applicant_full_name', ascending: true);
      }
      
      final response = await query.limit(200);
      _voters = List<Map<String, dynamic>>.from(response as List);
      _filtered = _voters;
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onSearch(String query) {
    final q = query.toLowerCase();
    setState(() {
      _filtered = _voters.where((v) {
        final name    = ((v['applicant_full_name'] as String?) ?? (v['applicant_full_name_l1'] as String?) ?? '').toLowerCase();
        final voterId = (v['voter_id'] as String? ?? '').toLowerCase();
        final mobile  = (v['mobile_no'] as String? ?? '').toLowerCase();
        return name.contains(q) || voterId.contains(q) || mobile.contains(q);
      }).toList();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Search Voters'),
        leading: const BackButton(),
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearch,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search by name, voter ID, mobile...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          _onSearch('');
                        },
                      )
                    : null,
              ),
            ),
          ),

          // Count bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_filtered.length} voters',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text('Error: $_error'))
                    : _filtered.isEmpty
                        ? const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.search_off_rounded, size: 48, color: Colors.grey),
                                SizedBox(height: 12),
                                Text('No voters found', style: TextStyle(color: Colors.grey)),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: _filtered.length,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemBuilder: (ctx, i) => _VoterCard(
                              voter: _filtered[i],
                              onTap: () => context.push(
                                AppRoutes.userDetail,
                                extra: _filtered[i],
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
    final name    = voter['applicant_full_name'] as String? ?? voter['applicant_full_name_l1'] as String? ?? 'Unknown';
    final voterId = voter['voter_id'] as String? ?? '';
    final mobile  = voter['mobile_no'] as String? ?? '';
    final age     = voter['age']?.toString() ?? '';
    final gender  = voter['gender'] as String? ?? '';
    final partNo  = voter['part_no']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Avatar
              CircleAvatar(
                radius: 22,
                backgroundColor: AppTheme.primaryColor.withOpacity(0.12),
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: const TextStyle(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      children: [
                        if (voterId.isNotEmpty) _Chip(voterId),
                        if (age.isNotEmpty) _Chip('$age yrs'),
                        if (gender.isNotEmpty) _Chip(gender),
                        if (partNo.isNotEmpty) _Chip('Part $partNo'),
                      ],
                    ),
                    if (mobile.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            const Icon(Icons.phone, size: 12, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(mobile, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  const _Chip(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
    );
  }
}
