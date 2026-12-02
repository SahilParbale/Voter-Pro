import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/router.dart';
<<<<<<< HEAD
import 'package:voter_pro_flutter/utils/l10n_format.dart';
=======
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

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
<<<<<<< HEAD
        setState(() => _isLoading = false);
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.common_errorWithDetails('$e'))));
=======
        setState(() {
          _isLoading = false;
          _error = e.toString();
        });
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
      }
    }
  }

  Future<void> _removeSpecialStatus(String voterId) async {
    final l10n = AppLocalizations.of(context)!;
    try {
<<<<<<< HEAD
      await _supabase
          .from('voters')
          .update({'is_special': false})
          .eq('id', voterId);
=======
      await _supabase.from('voters').update({'is_special': false}).eq('id', voterId);
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

      setState(() {
        _voters.removeWhere((v) => v['id'] == voterId);
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
<<<<<<< HEAD
          SnackBar(content: Text(l10n.special_removedSuccess)));
=======
          const SnackBar(content: Text('Removed from special voters')),
        );
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
<<<<<<< HEAD
          SnackBar(content: Text(l10n.special_errorRemoving('$e'))));
=======
          SnackBar(content: Text('Error removing: $e'), backgroundColor: AppTheme.errorColor),
        );
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
<<<<<<< HEAD
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(l10n.reports_special)),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _voters.isEmpty
              ? Center(child: Text(l10n.special_noFound, style: const TextStyle(fontSize: 16, color: Colors.grey)))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
                  itemCount: _voters.length,
                  itemBuilder: (context, index) {
                    final voter = _voters[index];
                    final name = L10nFormat.voterName(context, voter);
                    final serial = L10nFormat.digits(context, voter['slnoinpart']?.toString() ?? '-');
                    final partNo = L10nFormat.digits(context, voter['part_no']?.toString() ?? '-');
                    final age = L10nFormat.digits(context, voter['age']?.toString() ?? '-');
                    final rawGender = voter['gender']?.toString() ?? '';
                    final gender = rawGender.isNotEmpty ? L10nFormat.gender(context, rawGender) : '-';
                    final rawAddress = L10nFormat.voterAddress(context, voter);
                    final address = rawAddress.isNotEmpty ? rawAddress : '-';
                    final isVoted = voter['favor_status']?.toString() == 'voted';
                    final status = isVoted ? l10n.special_voted : l10n.special_pending;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: AppTheme.primaryDark.withValues(alpha: 0.3), width: 1.5, strokeAlign: BorderSide.strokeAlignInside)),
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
                                        fontWeight: FontWeight.bold))),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                                    onPressed: () => _removeSpecialStatus(voter['id'].toString()),
                                    tooltip: l10n.special_removeTooltip),
                                ]),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _buildChip(l10n.special_serial(serial)),
                                  _buildChip(l10n.special_part(partNo)),
                                ]),
                              const SizedBox(height: 12),
                              Text(address, style: const TextStyle(color: Color(0xFF475569))),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Text(l10n.special_age(age), style: const TextStyle(color: Colors.grey, fontSize: 13)),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 8),
                                    child: Text('•', style: TextStyle(color: Colors.grey))),
                                  Text(l10n.special_gender(gender), style: const TextStyle(color: Colors.grey, fontSize: 13)),
                                ]),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Icon(
                                    isVoted ? Icons.check_circle : Icons.schedule,
                                    size: 16,
                                    color: isVoted ? Colors.green : AppTheme.brand500),
                                  const SizedBox(width: 4),
                                  Text(
                                    l10n.special_voting(status),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: isVoted ? Colors.green : AppTheme.brand500)),
                                ]),
                            ]))));
                  }));
  }

  Widget _buildChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12)),
      child: Text(
        label,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF334155))));
=======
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
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
  }
}
