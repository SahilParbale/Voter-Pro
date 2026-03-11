import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/core/router.dart';

class SpecialVotersScreen extends StatefulWidget {
  const SpecialVotersScreen({super.key});

  @override
  State<SpecialVotersScreen> createState() => _SpecialVotersScreenState();
}

class _SpecialVotersScreenState extends State<SpecialVotersScreen> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _voters = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchSpecialVoters();
  }

  Future<void> _fetchSpecialVoters() async {
    try {
      final response = await _supabase
          .from('voters')
          .select()
          .eq('is_special', true)
          .order('applicant_full_name');
          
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

  Future<void> _removeSpecialStatus(String voterId) async {
    try {
      await _supabase
          .from('voters')
          .update({'is_special': false})
          .eq('id', voterId);
          
      setState(() {
        _voters.removeWhere((v) => v['id'] == voterId);
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Removed successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error removing: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(l10n.reports_special),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _voters.isEmpty
              ? const Center(child: Text('No special voters found', style: TextStyle(fontSize: 16, color: Colors.grey)))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _voters.length,
                  itemBuilder: (context, index) {
                    final voter = _voters[index];
                    final name = voter['applicant_full_name']?.toString() ?? 'Unknown';
                    final serial = voter['slnoinpart']?.toString() ?? '-';
                    final partNo = voter['part_no']?.toString() ?? '-';
                    final age = voter['age']?.toString() ?? '-';
                    final gender = voter['gender']?.toString() ?? '-';
                    final address = voter['v_address']?.toString() ?? '-';
                    final status = voter['favor_status']?.toString() == 'voted' ? 'Voted' : 'Pending';
                    final isVoted = status == 'Voted';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: AppTheme.primaryColor.withValues(alpha: 0.3), width: 1.5, strokeAlign: BorderSide.strokeAlignInside),
                      ),
                      child: InkWell(
                        onTap: () => context.push(AppRoutes.userDetail, extra: voter),
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      name,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF1E293B),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                                    onPressed: () => _removeSpecialStatus(voter['id'].toString()),
                                    tooltip: 'Remove Special Status',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _buildChip('Serial: $serial'),
                                  _buildChip('Part: $partNo'),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(address, style: const TextStyle(color: Color(0xFF475569))),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Text('Age: $age', style: const TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 8),
                                    child: Text('•', style: TextStyle(color: Colors.grey)),
                                  ),
                                  Text('Gender: $gender', style: const TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Icon(
                                    isVoted ? Icons.check_circle : Icons.schedule,
                                    size: 16,
                                    color: isVoted ? Colors.green : Colors.orange,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Voting: $status',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: isVoted ? Colors.green : Colors.orange,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  Widget _buildChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
      ),
    );
  }
}
