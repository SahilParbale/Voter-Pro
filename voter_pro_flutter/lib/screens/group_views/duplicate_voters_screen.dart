import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
<<<<<<< HEAD
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/core/router.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
=======
import 'package:voter_pro_flutter/core/router.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

class DuplicateVotersScreen extends StatefulWidget {
  const DuplicateVotersScreen({super.key});

  @override
  State<DuplicateVotersScreen> createState() => _DuplicateVotersScreenState();
}

class _DuplicateVotersScreenState extends State<DuplicateVotersScreen> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _voters = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchDuplicateVoters();
  }

  Future<void> _fetchDuplicateVoters() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final response = await _supabase.rpc('get_duplicate_voters');
<<<<<<< HEAD

=======
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

<<<<<<< HEAD
    // Group by applicant_full_name + relation_full_name
=======
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
    final Map<String, List<Map<String, dynamic>>> groups = {};
    for (final voter in _voters) {
      final key = '${voter['applicant_full_name']}-${voter['relation_full_name']}';
      groups.putIfAbsent(key, () => []).add(voter);
    }

    final sortedGroups = groups.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));

    return Scaffold(
<<<<<<< HEAD
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(l10n.reports_duplicate)),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _voters.isEmpty
              ? Center(child: Text(l10n.duplicate_noFound, style: const TextStyle(fontSize: 16, color: Colors.grey)))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
                  itemCount: sortedGroups.length,
                  itemBuilder: (context, index) {
                    final group = sortedGroups[index];
                    final voters = group.value;
                    final rootName = L10nFormat.voterName(context, voters.first);
                    final rootRelation = L10nFormat.voterRelationName(context, voters.first);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.red.withValues(alpha: 0.2), width: 1.5)),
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
                                    fontWeight: FontWeight.bold)),
                                const SizedBox(height: 4),
                                Text(
                                  l10n.duplicate_relation(rootRelation),
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade700)),
                              ])),
                          ...voters.map((voter) {
                            final serial = L10nFormat.digits(context, voter['slnoinpart']?.toString() ?? '-');
                            final partNo = L10nFormat.digits(context, voter['part_no']?.toString() ?? '-');
                            final rawAddress = L10nFormat.voterAddress(context, voter);
                            final address = rawAddress.isNotEmpty ? rawAddress : '-';
                            final age = L10nFormat.digits(context, voter['age']?.toString() ?? '-');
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
                                        borderRadius: BorderRadius.circular(12)),
                                      child: Text(
                                        l10n.duplicate_serialPart(serial, partNo),
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                                    const SizedBox(height: 8),
                                    Text(address, style: const TextStyle(color: Color(0xFF475569), fontSize: 13)),
                                    const SizedBox(height: 4),
                                    Text(l10n.special_age(age), style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                  ])));
                          }),
                        ]));
                  }));
=======
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: l10n.reports_duplicate,
            subtitle: _isLoading
                ? 'Scanning voter rolls for duplicate entries...'
                : '${sortedGroups.length} duplicate clusters identified',
          ),
          Expanded(
            child: _isLoading
                ? const AppListShimmer(itemCount: 5, cardHeight: 140)
                : _error != null
                    ? AppErrorState(
                        message: 'Unable to fetch duplicate voters.',
                        onRetry: _fetchDuplicateVoters,
                      )
                    : _voters.isEmpty
                        ? const AppEmptyState(
                            icon: Icons.verified_rounded,
                            title: 'No duplicate voters found',
                            subtitle: 'All voter entries appear unique.',
                          )
                        : RefreshIndicator(
                            color: AppTheme.primaryDark,
                            onRefresh: _fetchDuplicateVoters,
                            child: ListView.separated(
                              padding: const EdgeInsets.all(AppTheme.pagePadding),
                              itemCount: sortedGroups.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final voters = sortedGroups[index].value;
                                final rootName =
                                    voters.first['applicant_full_name']?.toString() ?? 'Unknown';
                                final rootRelation =
                                    voters.first['relation_full_name']?.toString() ?? 'Unknown';

                                return Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: AppTheme.errorColor.withValues(alpha: 0.25),
                                      width: 1,
                                    ),
                                    boxShadow: AppTheme.cardShadow,
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Container(
                                        color: AppTheme.errorColor.withValues(alpha: 0.06),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    rootName,
                                                    style: GoogleFonts.inter(
                                                      fontSize: 15.5,
                                                      fontWeight: FontWeight.w700,
                                                      color: AppTheme.inkPrimary,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    'Relation: $rootRelation',
                                                    style: GoogleFonts.inter(
                                                      fontSize: 12.5,
                                                      color: AppTheme.inkSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            AppStatusPill(
                                              label: '${voters.length} Entries',
                                              color: AppTheme.errorColor,
                                            ),
                                          ],
                                        ),
                                      ),
                                      ...voters.asMap().entries.map((entry) {
                                        final vIdx = entry.key;
                                        final voter = entry.value;
                                        final serial = voter['slnoinpart']?.toString() ?? '-';
                                        final partNo = voter['part_no']?.toString() ?? '-';
                                        final address = voter['v_address']?.toString() ?? '-';
                                        final age = voter['age']?.toString() ?? '-';

                                        return Column(
                                          children: [
                                            if (vIdx > 0) const Divider(height: 1),
                                            InkWell(
                                              onTap: () =>
                                                  context.push(AppRoutes.userDetail, extra: voter),
                                              child: Padding(
                                                padding: const EdgeInsets.all(14),
                                                child: Row(
                                                  children: [
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment.start,
                                                        children: [
                                                          Wrap(
                                                            spacing: 6,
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
                                                                label: 'Age: $age',
                                                                color: AppTheme.inkMuted,
                                                              ),
                                                            ],
                                                          ),
                                                          const SizedBox(height: 8),
                                                          Text(
                                                            address,
                                                            style: GoogleFonts.inter(
                                                              color: AppTheme.inkSecondary,
                                                              fontSize: 13,
                                                              height: 1.35,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    const Icon(
                                                      Icons.chevron_right_rounded,
                                                      size: 18,
                                                      color: AppTheme.inkMuted,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        );
                                      }),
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
