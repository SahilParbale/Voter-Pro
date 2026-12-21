import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/providers/auth_provider.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class PrabhagProblemsView extends ConsumerStatefulWidget {
  const PrabhagProblemsView({super.key});

  @override
  ConsumerState<PrabhagProblemsView> createState() => _PrabhagProblemsViewState();
}

class _PrabhagProblemsViewState extends ConsumerState<PrabhagProblemsView> {
  final _prabhagCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  static const int _pageSize = 30;
  List<Map<String, dynamic>> _problems = [];
  String _statusFilter = 'All';
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  bool _saving = false;
  int _gen = 0;
  String? _cursorCreatedAt;
  String? _cursorId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchProblems(loadMore: false);
  }

  @override
  void dispose() {
    _prabhagCtrl.dispose();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchProblems({bool loadMore = false}) async {
    final isFirst = !loadMore;
    final epoch = ref.read(tenantEpochProvider);
    final gen = isFirst ? ++_gen : _gen;
    setState(() {
      if (isFirst) {
        _loading = true;
        _error = null;
        _cursorCreatedAt = null;
        _cursorId = null;
      } else {
        _loadingMore = true;
      }
    });
    try {
      final res = await ref.read(voterServiceProvider).getPrabhagProblemsPage(
            status: _statusFilter,
            cursorCreatedAt: isFirst ? null : _cursorCreatedAt,
            cursorId: isFirst ? null : _cursorId,
            pageSize: _pageSize,
          );
      if (!mounted || gen != _gen || epoch != ref.read(tenantEpochProvider)) return;
      setState(() {
        if (isFirst) {
          _problems = res.items;
        } else {
          _problems.addAll(res.items);
        }
        _cursorCreatedAt = res.nextCursorText;
        _cursorId = res.nextCursorId?.toString();
        _hasMore = res.hasMore(_pageSize);
        _loading = false;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted || gen != _gen || epoch != ref.read(tenantEpochProvider)) return;
      setState(() {
        _error = e.toString();
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  Future<void> _addProblem() async {
    if (_prabhagCtrl.text.trim().isEmpty || _descCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter both Prabhag / Ward and Problem Description.'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final user = ref.read(authProvider).user;
      await ref.read(voterServiceProvider).addPrabhagProblem(
            prabhag: _prabhagCtrl.text,
            title: _titleCtrl.text,
            description: _descCtrl.text,
            reporterName: user?.name,
          );
      if (!mounted) return;
      _prabhagCtrl.clear();
      _titleCtrl.clear();
      _descCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Prabhag problem logged successfully.'),
          backgroundColor: AppTheme.successColor,
        ),
      );
      await _fetchProblems();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _showStatusDialog(Map<String, dynamic> problem) async {
    final canEdit = ref.read(activeTenantProvider)?.canEditSurvey ?? true;
    final canDelete = ref.read(activeTenantProvider)?.canDeleteVoters ?? false;
    if (!canEdit && !canDelete) return;

    final user = ref.read(authProvider).user;
    final solvedCtrl = TextEditingController(
      text: problem['solved_by']?.toString() ?? user?.name ?? 'Admin',
    );
    final currentStatus = problem['status']?.toString() ?? 'Pending';

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          problem['prabhag']?.toString() ?? 'Prabhag Problem',
          style: GoogleFonts.inter(fontWeight: FontWeight.w600),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if ((problem['title']?.toString() ?? '').isNotEmpty) ...[
              Text(
                problem['title'].toString(),
                style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              const SizedBox(height: 6),
            ],
            Text(problem['description']?.toString() ?? ''),
            if (canEdit && currentStatus != 'Solved') ...[
              const SizedBox(height: 14),
              TextField(
                controller: solvedCtrl,
                decoration: const InputDecoration(
                  labelText: 'Solved By',
                  hintText: 'Official / worker name',
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (canDelete)
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  await ref
                      .read(voterServiceProvider)
                      .deletePrabhagProblem(problem['id'].toString());
                  if (mounted) _fetchProblems();
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(e.toString().replaceAll('Exception: ', '')),
                        backgroundColor: AppTheme.errorColor,
                      ),
                    );
                  }
                }
              },
              child: const Text('Delete', style: TextStyle(color: AppTheme.errorColor)),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          if (canEdit && currentStatus != 'Pending')
            OutlinedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  await ref.read(voterServiceProvider).updatePrabhagProblemStatus(
                        id: problem['id'].toString(),
                        status: 'Pending',
                      );
                  if (mounted) _fetchProblems();
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(e.toString().replaceAll('Exception: ', '')),
                        backgroundColor: AppTheme.errorColor,
                      ),
                    );
                  }
                }
              },
              child: const Text('Mark Pending'),
            ),
          if (canEdit && currentStatus != 'Solved')
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.successColor,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final solvedBy = solvedCtrl.text;
                Navigator.pop(ctx);
                try {
                  await ref.read(voterServiceProvider).updatePrabhagProblemStatus(
                        id: problem['id'].toString(),
                        status: 'Solved',
                        solvedBy: solvedBy,
                      );
                  if (mounted) _fetchProblems();
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(e.toString().replaceAll('Exception: ', '')),
                        backgroundColor: AppTheme.errorColor,
                      ),
                    );
                  }
                }
              },
              child: const Text('Mark Solved'),
            ),
        ],
      ),
    );
    solvedCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(tenantEpochProvider, (prev, next) {
      if (prev != null && prev != next && mounted) {
        _fetchProblems();
      }
    });

    final canEdit = ref.watch(activeTenantProvider)?.canEditSurvey ?? true;
    final visible = _problems;

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        if (canEdit)
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Report Prabhag Problem',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    SizedBox(
                      width: 240,
                      child: TextField(
                        controller: _prabhagCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Prabhag / Ward *',
                          hintText: 'e.g. Prabhag 12',
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 280,
                      child: TextField(
                        controller: _titleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Short Title (Optional)',
                          hintText: 'e.g. Streetlight repair',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Problem Description *',
                    hintText: 'Describe the civic / booth issue...',
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _saving ? null : _addProblem,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryDark,
                    foregroundColor: Colors.white,
                  ),
                  icon: _saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add Problem'),
                ),
              ],
            ),
          ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          children: ['All', 'Pending', 'Solved'].map((status) {
            return ChoiceChip(
              label: Text(status),
              selected: _statusFilter == status,
              onSelected: (_) {
                setState(() => _statusFilter = status);
                _fetchProblems(loadMore: false);
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        if (_loading)
          const AppListShimmer(itemCount: 4, cardHeight: 96)
        else if (_error != null)
          AppErrorState(
            message: _error!,
            retryLabel: 'Retry',
            onRetry: _fetchProblems,
          )
        else if (visible.isEmpty)
          const AppEmptyState(
            icon: Icons.report_problem_outlined,
            title: 'No Problems Recorded',
            subtitle: 'Use the form above to track local ward or booth issues.',
          )
        else
          ...visible.map((p) {
            final isSolved = p['status']?.toString() == 'Solved';
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                padding: const EdgeInsets.all(14),
                onTap: () => _showStatusDialog(p),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p['prabhag']?.toString() ?? '-',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              color: AppTheme.inkPrimary,
                            ),
                          ),
                          if ((p['title']?.toString() ?? '').isNotEmpty)
                            Text(
                              p['title'].toString(),
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w500,
                                fontSize: 13.5,
                              ),
                            ),
                          const SizedBox(height: 4),
                          Text(
                            p['description']?.toString() ?? '',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: AppTheme.inkSecondary,
                            ),
                          ),
                          if (isSolved && (p['solved_by']?.toString() ?? '').isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                'Solved by: ${p['solved_by']}',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: AppTheme.successColor,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    AppStatusPill(
                      label: p['status']?.toString() ?? 'Pending',
                      color: isSolved ? AppTheme.successColor : AppTheme.errorColor,
                    ),
                  ],
                ),
              ),
            );
          }),
        if (_hasMore && !_loading && _problems.isNotEmpty)
          Center(
            child: OutlinedButton(
              onPressed: _loadingMore ? null : () => _fetchProblems(loadMore: true),
              child: _loadingMore
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Load More Problems'),
            ),
          ),
      ],
    );
  }
}
