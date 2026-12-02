import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/router.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class SpecialVotersScreen extends StatefulWidget {
  const SpecialVotersScreen({super.key});

  @override
  State<SpecialVotersScreen> createState() => _SpecialVotersScreenState();
}

class _SpecialVotersScreenState extends State<SpecialVotersScreen> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _voters = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchSpecialVoters();
  }

  Future<void> _fetchSpecialVoters() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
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
        setState(() {
          _isLoading = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _removeSpecialStatus(String voterId) async {
    try {
      await _supabase.from('voters').update({'is_special': false}).eq('id', voterId);

      setState(() {
        _voters.removeWhere((v) => v['id'] == voterId);
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Removed from special voters')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error removing: $e'), backgroundColor: AppTheme.errorColor),
        );
      }
    }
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
            title: l10n.reports_special,
            subtitle: _isLoading
                ? 'Loading priority voters...'
                : '${_voters.length} priority voters marked',
          ),
          Expanded(
            child: _isLoading
                ? const AppListShimmer(itemCount: 6, cardHeight: 120)
                : _error != null
                    ? AppErrorState(
                        message: 'Unable to load special voters.',
                        onRetry: _fetchSpecialVoters,
                      )
                    : _voters.isEmpty
                        ? const AppEmptyState(
                            icon: Icons.star_outline_rounded,
                            title: 'No special voters found',
                            subtitle: 'Voters marked as priority or VIP will appear here.',
                          )
                        : RefreshIndicator(
                            color: AppTheme.primaryDark,
                            onRefresh: _fetchSpecialVoters,
                            child: ListView.separated(
                              padding: const EdgeInsets.all(AppTheme.pagePadding),
                              itemCount: _voters.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final voter = _voters[index];
                                final name = voter['applicant_full_name']?.toString() ?? 'Unknown';
                                final serial = voter['slnoinpart']?.toString() ?? '-';
                                final partNo = voter['part_no']?.toString() ?? '-';
                                final age = voter['age']?.toString() ?? '-';
                                final gender = voter['gender']?.toString() ?? '-';
                                final address = voter['v_address']?.toString() ?? '-';
                                final isVoted = voter['favor_status']?.toString() == 'voted';

                                return AppCard(
                                  borderColor: AppTheme.brand200,
                                  onTap: () => context.push(AppRoutes.userDetail, extra: voter),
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
                                              style: GoogleFonts.inter(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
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
                                            onPressed: () =>
                                                _removeSpecialStatus(voter['id'].toString()),
                                            tooltip: 'Remove Special Status',
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          AppStatusPill(
                                            label: 'Serial: $serial',
                                            color: AppTheme.primaryDark,
                                          ),
                                          AppStatusPill(
                                            label: 'Part: $partNo',
                                            color: AppTheme.inkSecondary,
                                          ),
                                          AppStatusPill(
                                            label: isVoted ? 'Voted' : 'Pending',
                                            color: isVoted
                                                ? AppTheme.successColor
                                                : AppTheme.primaryColor,
                                            icon: isVoted
                                                ? Icons.check_circle_rounded
                                                : Icons.schedule_rounded,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        address,
                                        style: GoogleFonts.inter(
                                          color: AppTheme.inkSecondary,
                                          fontSize: 13,
                                          height: 1.4,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Age: $age  •  Gender: $gender',
                                        style: GoogleFonts.inter(
                                          color: AppTheme.inkMuted,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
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
