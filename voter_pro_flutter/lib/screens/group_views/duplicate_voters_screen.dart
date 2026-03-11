import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/core/router.dart';

class DuplicateVotersScreen extends StatefulWidget {
  const DuplicateVotersScreen({super.key});

  @override
  State<DuplicateVotersScreen> createState() => _DuplicateVotersScreenState();
}

class _DuplicateVotersScreenState extends State<DuplicateVotersScreen> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _voters = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDuplicateVoters();
  }

  Future<void> _fetchDuplicateVoters() async {
    try {
      // get_duplicate_voters RPC returns actual voter rows
      final response = await _supabase.rpc('get_duplicate_voters');
          
      setState(() {
        _voters = List<Map<String, dynamic>>.from(response as List);
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    // Group by applicant_full_name + relation_full_name
    final Map<String, List<Map<String, dynamic>>> groups = {};
    for (final voter in _voters) {
      final key = '${voter['applicant_full_name']}-${voter['relation_full_name']}';
      if (!groups.containsKey(key)) {
        groups[key] = [];
      }
      groups[key]!.add(voter);
    }
    
    final sortedGroups = groups.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length)); // Most duplicates first

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(l10n.reports_duplicate),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _voters.isEmpty
              ? const Center(child: Text('No duplicate voters found', style: TextStyle(fontSize: 16, color: Colors.grey)))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: sortedGroups.length,
                  itemBuilder: (context, index) {
                    final group = sortedGroups[index];
                    final voters = group.value;
                    final rootName = voters.first['applicant_full_name']?.toString() ?? 'Unknown';
                    final rootRelation = voters.first['relation_full_name']?.toString() ?? 'Unknown';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.red.withValues(alpha: 0.2), width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            color: Colors.red.withValues(alpha: 0.1),
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  rootName,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Relation: $rootRelation',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ...voters.map((voter) {
                            final serial = voter['slnoinpart']?.toString() ?? '-';
                            final partNo = voter['part_no']?.toString() ?? '-';
                            final address = voter['v_address']?.toString() ?? '-';
                            final age = voter['age']?.toString() ?? '-';
                            return InkWell(
                              onTap: () => context.push(AppRoutes.userDetail, extra: voter),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade100,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        'Serial: $serial | Part: $partNo',
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(address, style: const TextStyle(color: Color(0xFF475569), fontSize: 13)),
                                    const SizedBox(height: 4),
                                    Text('Age: $age', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
