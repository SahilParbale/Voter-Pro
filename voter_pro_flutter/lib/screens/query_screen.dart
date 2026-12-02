import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/auth_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class QueryScreen extends ConsumerStatefulWidget {
  const QueryScreen({super.key});

  @override
  ConsumerState<QueryScreen> createState() => _QueryScreenState();
}

class _QueryScreenState extends ConsumerState<QueryScreen> {
  final _supabase = Supabase.instance.client;
  String _activeView = 'submit';
  bool _isLoading = false;

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  String? _category;
  String? _priority;

  List<Map<String, dynamic>> _queries = [];

  final List<String> _categories = const ['bug', 'feature', 'enhancement', 'support'];
  final List<String> _priorities = const ['low', 'medium', 'high', 'critical'];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<String?> _getRealUserId(String mobileNumber) async {
    try {
      final response = await _supabase
          .from('admins')
          .select('id')
          .eq('mobile_number', mobileNumber)
          .maybeSingle();
      if (response != null) {
        return response['id'].toString();
      }
    } catch (_) {}
    return null;
  }

  Future<void> _fetchQueries() async {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.read(authProvider).user;
    if (user == null) return;

    setState(() => _isLoading = true);
    try {
      final realId = await _getRealUserId(user.mobileNumber);
      if (realId == null) throw Exception(l10n.query_userNotSynced);

      final response = await _supabase
          .from('queries')
          .select()
          .eq('user_id', realId)
          .order('created_at', ascending: false);
      setState(() {
        _queries = List<Map<String, dynamic>>.from(response);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.query_errorFetching(e.toString())),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submitQuery() async {
    final l10n = AppLocalizations.of(context)!;
    if (_titleController.text.trim().isEmpty ||
        _category == null ||
        _descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.query_fillRequired),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    final user = ref.read(authProvider).user;
    if (user == null) return;

    setState(() => _isLoading = true);
    try {
      final realId = await _getRealUserId(user.mobileNumber);
      if (realId == null) throw Exception(l10n.query_userNotSynced);

      await _supabase.from('queries').insert({
        'title': _titleController.text.trim(),
        'category': _category,
        'priority': _priority ?? 'low',
        'description': _descriptionController.text.trim(),
        'user_id': realId,
        'user_name': user.name.isEmpty ? l10n.users_unknown : user.name,
        'status': 'Under Review',
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.query_submitSuccess),
            backgroundColor: AppTheme.successColor,
          ),
        );
        _titleController.clear();
        _descriptionController.clear();
        setState(() {
          _category = null;
          _priority = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.query_errorSubmitting(e.toString())),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _categoryLabel(AppLocalizations l10n, String c) {
    switch (c.toLowerCase()) {
      case 'bug':
        return l10n.query_catBug;
      case 'feature':
        return l10n.query_catFeature;
      case 'enhancement':
        return l10n.query_catEnhancement;
      case 'support':
        return l10n.query_catSupport;
      default:
        return l10n.query_generalCategory;
    }
  }

  String _priorityLabel(AppLocalizations l10n, String p) {
    switch (p.toLowerCase()) {
      case 'critical':
        return l10n.query_prioCritical;
      case 'high':
        return l10n.query_prioHigh;
      case 'medium':
        return l10n.query_prioMedium;
      default:
        return l10n.query_prioLow;
    }
  }

  String _statusLabel(AppLocalizations l10n, String s) {
    final lower = s.toLowerCase();
    if (lower == 'completed') return l10n.query_statusCompleted;
    if (lower == 'in progress') return l10n.query_statusInProgress;
    return l10n.query_statusUnderReview;
  }

  Color _getStatusColor(String status) {
    final s = status.toLowerCase();
    if (s == 'completed') return AppTheme.successColor;
    if (s == 'in progress') return AppTheme.warningDark;
    return AppTheme.primaryDark;
  }

  IconData _getStatusIcon(String status) {
    final s = status.toLowerCase();
    if (s == 'completed') return Icons.check_circle_rounded;
    if (s == 'in progress') return Icons.schedule_rounded;
    return Icons.mark_chat_unread_rounded;
  }

  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
      case 'critical':
        return AppTheme.errorColor;
      case 'medium':
        return AppTheme.warningDark;
      case 'low':
        return AppTheme.successColor;
      default:
        return AppTheme.inkMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final r = DesktopResponsive.of(context);

    if (r.isDesktop) {
      return Padding(
        padding: r.screenPadding,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: r.formMaxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      _desktopSegmentButton(
                        label: l10n.query_submitTab,
                        active: _activeView == 'submit',
                        onTap: () => setState(() => _activeView = 'submit'),
                      ),
                      const SizedBox(width: 8),
                      _desktopSegmentButton(
                        label: l10n.query_myQueriesTab,
                        active: _activeView == 'list',
                        onTap: () {
                          setState(() => _activeView = 'list');
                          if (_queries.isEmpty) _fetchQueries();
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: _activeView == 'submit'
                      ? _buildSubmitView(l10n, isDesktop: true)
                      : _buildListView(l10n, isDesktop: true),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: l10n.query_headerTitle,
            subtitle: l10n.query_headerSubtitle,
            bottom: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  _segmentButton(
                    label: l10n.query_submitTab,
                    active: _activeView == 'submit',
                    onTap: () => setState(() => _activeView = 'submit'),
                  ),
                  _segmentButton(
                    label: l10n.query_myQueriesTab,
                    active: _activeView == 'list',
                    onTap: () {
                      setState(() => _activeView = 'list');
                      if (_queries.isEmpty) _fetchQueries();
                    },
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: _activeView == 'submit' ? _buildSubmitView(l10n) : _buildListView(l10n),
          ),
        ],
      ),
    );
  }

  Widget _desktopSegmentButton({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? AppTheme.primaryDark : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w500,
              fontSize: 13,
              color: active ? Colors.white : AppTheme.inkSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _segmentButton({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w500,
              fontSize: 13,
              color: active ? AppTheme.primaryDark : Colors.white.withValues(alpha: 0.9),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubmitView(AppLocalizations l10n, {bool isDesktop = false}) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(isDesktop ? 0 : AppTheme.pagePadding),
      child: AppCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.brand50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.help_outline_rounded, color: AppTheme.primaryDark),
                ),
                const SizedBox(width: 12),
                Text(
                  l10n.query_submitNewTitle,
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.inkPrimary,
                  ),
                ),
              ],
            ),
            const Divider(height: 28),
            Text(
              '${l10n.query_titleLabel} *',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w500,
                fontSize: 13,
                color: AppTheme.inkSecondary,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _titleController,
              decoration: InputDecoration(hintText: l10n.query_titleHint),
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final categoryCol = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${l10n.query_categoryLabel} *',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                        color: AppTheme.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    AppDropdownField<String>(
                      initialValue: _category,
                      hint: Text(
                        l10n.common_select,
                        style: GoogleFonts.inter(color: AppTheme.inkMuted),
                      ),
                      items: _categories
                          .map((c) => DropdownMenuItem(
                                value: c,
                                child: Text(_categoryLabel(l10n, c)),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _category = v),
                    ),
                  ],
                );
                final priorityCol = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.query_priorityLabel,
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                        color: AppTheme.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    AppDropdownField<String>(
                      initialValue: _priority,
                      hint: Text(
                        l10n.common_select,
                        style: GoogleFonts.inter(color: AppTheme.inkMuted),
                      ),
                      items: _priorities
                          .map((p) => DropdownMenuItem(
                                value: p,
                                child: Text(_priorityLabel(l10n, p)),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _priority = v),
                    ),
                  ],
                );

                if (constraints.maxWidth < 420) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      categoryCol,
                      const SizedBox(height: 16),
                      priorityCol,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: categoryCol),
                    const SizedBox(width: 12),
                    Expanded(child: priorityCol),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            Text(
              '${l10n.query_descriptionLabel} *',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w500,
                fontSize: 13,
                color: AppTheme.inkSecondary,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _descriptionController,
              maxLines: 5,
              decoration: InputDecoration(hintText: l10n.query_descriptionHint),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _submitQuery,
                icon: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.send_rounded, size: 18),
                label: Text(_isLoading ? l10n.query_submitting : l10n.query_submitTab),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListView(AppLocalizations l10n, {bool isDesktop = false}) {
    if (_isLoading) {
      return const AppListShimmer(itemCount: 4, cardHeight: 140);
    }

    if (_queries.isEmpty) {
      return AppEmptyState(
        icon: Icons.mark_chat_read_rounded,
        title: l10n.query_noQueriesFound,
        subtitle: l10n.query_noQueriesDesc,
        actionLabel: l10n.query_submitFirst,
        onAction: () => setState(() => _activeView = 'submit'),
      );
    }

    return RefreshIndicator(
      color: AppTheme.primaryDark,
      onRefresh: _fetchQueries,
      child: ListView.separated(
        padding: EdgeInsets.all(isDesktop ? 0 : AppTheme.pagePadding),
        itemCount: _queries.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final query = _queries[index];
          final status = query['status']?.toString() ?? 'Under Review';
          final priority = query['priority']?.toString() ?? 'low';
          final createdAt = DateTime.tryParse(query['created_at'].toString())?.toLocal();
          final dateString = createdAt != null ? L10nFormat.date(context, createdAt) : '';

          return AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        L10nFormat.digits(
                          context,
                          query['title']?.toString() ?? l10n.query_noTitle,
                        ),
                        style: GoogleFonts.inter(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.inkPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    AppStatusPill(
                      label: _statusLabel(l10n, status),
                      color: _getStatusColor(status),
                      icon: _getStatusIcon(status),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  L10nFormat.digits(context, query['description']?.toString() ?? ''),
                  style: GoogleFonts.inter(
                    color: AppTheme.inkSecondary,
                    fontSize: 13.5,
                    height: 1.45,
                  ),
                ),
                const Divider(height: 22),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (dateString.isNotEmpty)
                      AppStatusPill(
                        label: dateString,
                        color: AppTheme.inkMuted,
                        icon: Icons.event_rounded,
                      ),
                    AppStatusPill(
                      label: _priorityLabel(l10n, priority).toUpperCase(),
                      color: _getPriorityColor(priority),
                    ),
                    AppStatusPill(
                      label: _categoryLabel(
                        l10n,
                        query['category']?.toString() ?? '',
                      ).toUpperCase(),
                      color: AppTheme.primaryDark,
                    ),
                  ],
                ),
                if (query['response'] != null && query['response'].toString().isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 14),
                    padding: const EdgeInsets.all(14),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppTheme.successColor.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.successColor.withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.support_agent_rounded,
                              size: 16,
                              color: AppTheme.successColor,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              l10n.query_officialResponse,
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w500,
                                fontSize: 12,
                                color: AppTheme.successColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          L10nFormat.digits(context, query['response'].toString()),
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: AppTheme.inkPrimary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
