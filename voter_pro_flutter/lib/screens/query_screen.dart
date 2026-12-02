import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/auth_provider.dart';
<<<<<<< HEAD
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
=======
import 'package:voter_pro_flutter/widgets/app_ui.dart';
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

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

<<<<<<< HEAD
  final List<String> _categories = ['bug', 'feature', 'enhancement', 'support'];
  final List<String> _priorities = ['low', 'medium', 'high', 'critical'];
=======
  final List<String> _categories = const ['bug', 'feature', 'enhancement', 'support'];
  final List<String> _priorities = const ['low', 'medium', 'high', 'critical'];
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String _localizedCategory(AppLocalizations l10n, String category) {
    switch (category.toLowerCase()) {
      case 'bug':
        return l10n.query_catBug;
      case 'feature':
        return l10n.query_catFeature;
      case 'enhancement':
        return l10n.query_catEnhancement;
      case 'support':
        return l10n.query_catSupport;
      case 'general':
        return l10n.query_generalCategory;
      default:
        return category;
    }
  }

  String _localizedPriority(AppLocalizations l10n, String priority) {
    switch (priority.toLowerCase()) {
      case 'low':
        return l10n.query_prioLow;
      case 'medium':
        return l10n.query_prioMedium;
      case 'high':
        return l10n.query_prioHigh;
      case 'critical':
        return l10n.query_prioCritical;
      default:
        return priority;
    }
  }

  String _localizedStatus(AppLocalizations l10n, String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return l10n.query_statusCompleted;
      case 'in progress':
        return l10n.query_statusInProgress;
      case 'under review':
        return l10n.query_statusUnderReview;
      default:
        return status;
    }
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
    final user = ref.read(authProvider).user;
    if (user == null) return;
<<<<<<< HEAD
    final l10n = AppLocalizations.of(context)!;
=======
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

    setState(() => _isLoading = true);
    try {
      final realId = await _getRealUserId(user.mobileNumber);
<<<<<<< HEAD
      if (realId == null) throw Exception(l10n.query_userNotSynced);
=======
      if (realId == null) throw Exception('User not synced to database yet.');
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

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
<<<<<<< HEAD
          SnackBar(
            content: Text(l10n.query_errorFetching('$e')),
            backgroundColor: AppTheme.errorColor,
          ),
=======
          SnackBar(content: Text('Error fetching queries: $e'), backgroundColor: AppTheme.errorColor),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submitQuery() async {
<<<<<<< HEAD
    final l10n = AppLocalizations.of(context)!;
    if (_titleController.text.isEmpty ||
=======
    if (_titleController.text.trim().isEmpty ||
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
        _category == null ||
        _descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
<<<<<<< HEAD
        SnackBar(
          content: Text(l10n.query_fillRequired),
=======
        const SnackBar(
          content: Text('Please fill all required fields'),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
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
<<<<<<< HEAD
      if (realId == null) throw Exception(l10n.query_userNotSynced);
=======
      if (realId == null) throw Exception('User not synced to database yet.');
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

      await _supabase.from('queries').insert({
        'title': _titleController.text.trim(),
        'category': _category,
        'priority': _priority ?? 'low',
        'description': _descriptionController.text.trim(),
        'user_id': realId,
        'user_name': user.name.isEmpty ? 'Unknown' : user.name,
        'status': 'Under Review',
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
<<<<<<< HEAD
          SnackBar(
            content: Text(l10n.query_submitSuccess),
            backgroundColor: AppTheme.successColor,
          ),
        );
        // Clear form
=======
          const SnackBar(
            content: Text('Query submitted successfully!'),
            backgroundColor: AppTheme.successColor,
          ),
        );
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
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
<<<<<<< HEAD
          SnackBar(
            content: Text(l10n.query_errorSubmitting('$e')),
            backgroundColor: AppTheme.errorColor,
          ),
=======
          SnackBar(content: Text('Error submitting query: $e'), backgroundColor: AppTheme.errorColor),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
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

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: 'Support & Queries',
            subtitle: 'Submit feedback or track official responses',
            bottom: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  _segmentButton(
                    label: 'Submit Query',
                    active: _activeView == 'submit',
                    onTap: () => setState(() => _activeView = 'submit'),
                  ),
                  _segmentButton(
                    label: 'My Queries',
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
<<<<<<< HEAD

          SafeArea(
            child: Column(
              children: [
                // AppBar area
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                      ),
                    ],
                  ),
                ),

                // Custom Tab Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _activeView = 'submit'),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: _activeView == 'submit' ? Colors.white : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: _activeView == 'submit'
                                    ? [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4, offset: const Offset(0, 2))]
                                    : [],
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                l10n.query_submitTab,
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.bold,
                                  color: _activeView == 'submit' ? AppTheme.primaryDark : Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() => _activeView = 'list');
                              if (_queries.isEmpty) _fetchQueries();
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: _activeView == 'list' ? Colors.white : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: _activeView == 'list'
                                    ? [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4, offset: const Offset(0, 2))]
                                    : [],
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                l10n.query_myQueriesTab,
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.bold,
                                  color: _activeView == 'list' ? AppTheme.primaryDark : Colors.white,
                                ),
                              ),
                            ),
                          ),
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
=======
          Expanded(
            child: _activeView == 'submit' ? _buildSubmitView() : _buildListView(),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
          ),
        ],
      ),
    );
  }

<<<<<<< HEAD
  Widget _buildSubmitView(AppLocalizations l10n) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.all(24),
=======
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
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: active ? AppTheme.primaryDark : Colors.white.withValues(alpha: 0.9),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubmitView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.pagePadding),
      child: AppCard(
        padding: const EdgeInsets.all(20),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
<<<<<<< HEAD
                    color: AppTheme.primaryDark.withValues(alpha: 0.1),
=======
                    color: AppTheme.brand50,
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.help_outline_rounded, color: AppTheme.primaryDark),
                ),
                const SizedBox(width: 12),
                Text(
<<<<<<< HEAD
                  l10n.query_submitNewTitle,
                  style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Title
            Text(l10n.query_titleLabel, style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.black54)),
            const SizedBox(height: 8),
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                hintText: l10n.query_titleHint,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppTheme.lightBorder)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              ),
=======
                  'Submit New Query',
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.inkPrimary,
                  ),
                ),
              ],
            ),
            const Divider(height: 28),
            Text(
              'Query Title *',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: AppTheme.inkSecondary,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(hintText: 'Brief title for your query'),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
<<<<<<< HEAD
                      Text(l10n.query_categoryLabel, style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.black54)),
=======
                      Text(
                        'Category *',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: AppTheme.inkSecondary,
                        ),
                      ),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _category,
                        isExpanded: true,
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: AppTheme.primaryDark,
                        ),
<<<<<<< HEAD
                        hint: Text(l10n.common_select, style: GoogleFonts.inter(color: Colors.black54, fontWeight: FontWeight.normal)),
                        items: _categories.map((c) => DropdownMenuItem(
                          value: c,
                          child: Text(_localizedCategory(l10n, c)))).toList(),
=======
                        style: GoogleFonts.inter(
                          color: AppTheme.inkPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                        dropdownColor: Colors.white,
                        hint: Text('Select', style: GoogleFonts.inter(color: AppTheme.inkMuted)),
                        items: _categories
                            .map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c[0].toUpperCase() + c.substring(1)),
                                ))
                            .toList(),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                        onChanged: (v) => setState(() => _category = v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
<<<<<<< HEAD
                      Text(l10n.query_priorityLabel, style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.black54)),
=======
                      Text(
                        'Priority',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: AppTheme.inkSecondary,
                        ),
                      ),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _priority,
                        isExpanded: true,
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: AppTheme.primaryDark,
                        ),
<<<<<<< HEAD
                        hint: Text(l10n.common_select, style: GoogleFonts.inter(color: Colors.black54, fontWeight: FontWeight.normal)),
                        items: _priorities.map((p) => DropdownMenuItem(
                          value: p,
                          child: Text(_localizedPriority(l10n, p)))).toList(),
=======
                        style: GoogleFonts.inter(
                          color: AppTheme.inkPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                        dropdownColor: Colors.white,
                        hint: Text('Select', style: GoogleFonts.inter(color: AppTheme.inkMuted)),
                        items: _priorities
                            .map((p) => DropdownMenuItem(
                                  value: p,
                                  child: Text(p[0].toUpperCase() + p.substring(1)),
                                ))
                            .toList(),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                        onChanged: (v) => setState(() => _priority = v),
                      ),
                    ],
                  ),
                ),
              ],
            ),
<<<<<<< HEAD
            const SizedBox(height: 20),

            // Description
            Text(l10n.query_descriptionLabel, style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.black54)),
            const SizedBox(height: 8),
            TextField(
              controller: _descriptionController,
              maxLines: 6,
              decoration: InputDecoration(
                hintText: l10n.query_descriptionHint,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppTheme.lightBorder)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              ),
=======
            const SizedBox(height: 16),
            Text(
              'Detailed Description *',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: AppTheme.inkSecondary,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _descriptionController,
              maxLines: 5,
              decoration: const InputDecoration(hintText: 'Please describe your query in detail...'),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _submitQuery,
                icon: _isLoading
<<<<<<< HEAD
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send_rounded),
                label: Text(
                  _isLoading ? l10n.query_submitting : l10n.query_submitTab,
                  style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold),
                ),
=======
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.send_rounded, size: 18),
                label: Text(_isLoading ? 'Submitting...' : 'Submit Query'),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListView(AppLocalizations l10n) {
    if (_isLoading) {
      return const AppListShimmer(itemCount: 4, cardHeight: 140);
    }

    if (_queries.isEmpty) {
<<<<<<< HEAD
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 20, offset: const Offset(0, 10))],
              ),
              child: const Icon(Icons.mark_chat_read_rounded, size: 64, color: Colors.black12),
            ),
            const SizedBox(height: 24),
            Text(l10n.query_noQueriesFound, style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
            const SizedBox(height: 8),
            Text(l10n.query_noQueriesDesc, style: GoogleFonts.inter(color: Colors.black45)),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () => setState(() => _activeView = 'submit'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppTheme.primaryColor,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppTheme.primaryColor)
                )),
              child: Text(l10n.query_submitFirst, style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      itemCount: _queries.length,
      itemBuilder: (context, index) {
        final query = _queries[index];
        final rawStatus = query['status']?.toString() ?? 'Under Review';
        final status = _localizedStatus(l10n, rawStatus);
        final rawPriority = query['priority']?.toString() ?? 'low';
        final priority = _localizedPriority(l10n, rawPriority);
        final rawCategory = query['category']?.toString() ?? 'general';
        final category = _localizedCategory(l10n, rawCategory);
        final createdAt = DateTime.tryParse(query['created_at'].toString())?.toLocal();
        final dateString = createdAt != null ? L10nFormat.date(context, createdAt) : '';

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      query['title'] ?? l10n.query_noTitle,
                      style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
=======
      return AppEmptyState(
        icon: Icons.mark_chat_read_rounded,
        title: 'No Queries Found',
        subtitle: 'You have not submitted any queries yet.',
        actionLabel: 'Submit First Query',
        onAction: () => setState(() => _activeView = 'submit'),
      );
    }

    return RefreshIndicator(
      color: AppTheme.primaryDark,
      onRefresh: _fetchQueries,
      child: ListView.separated(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        itemCount: _queries.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final query = _queries[index];
          final status = query['status']?.toString() ?? 'Under Review';
          final priority = query['priority']?.toString() ?? 'Low';
          final createdAt = DateTime.tryParse(query['created_at'].toString())?.toLocal();
          final dateString = createdAt != null
              ? '${createdAt.day.toString().padLeft(2, '0')}/${createdAt.month.toString().padLeft(2, '0')}/${createdAt.year}'
              : '';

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
                        query['title']?.toString() ?? 'No Title',
                        style: GoogleFonts.inter(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.inkPrimary,
                        ),
                      ),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                    ),
                    const SizedBox(width: 8),
                    AppStatusPill(
                      label: status,
                      color: _getStatusColor(status),
                      icon: _getStatusIcon(status),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  query['description']?.toString() ?? '',
                  style: GoogleFonts.inter(
                    color: AppTheme.inkSecondary,
                    fontSize: 13.5,
                    height: 1.45,
                  ),
<<<<<<< HEAD
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getStatusColor(rawStatus).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
=======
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
                      label: priority.toUpperCase(),
                      color: _getPriorityColor(priority),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                    ),
                    AppStatusPill(
                      label: (query['category']?.toString() ?? 'General').toUpperCase(),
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
<<<<<<< HEAD
                        Icon(_getStatusIcon(rawStatus), size: 14, color: _getStatusColor(rawStatus)),
                        const SizedBox(width: 4),
=======
                        Row(
                          children: [
                            const Icon(
                              Icons.support_agent_rounded,
                              size: 16,
                              color: AppTheme.successColor,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Official Response',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                                color: AppTheme.successColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                        Text(
                          query['response'].toString(),
                          style: GoogleFonts.inter(
<<<<<<< HEAD
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: _getStatusColor(rawStatus),
=======
                            fontSize: 13,
                            color: AppTheme.inkPrimary,
                            height: 1.4,
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                          ),
                        ),
                      ],
                    ),
                  ),
<<<<<<< HEAD
                ],
              ),
              const SizedBox(height: 12),
              Text(
                query['description'] ?? '',
                style: GoogleFonts.inter(color: Colors.black54, fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 20),

              const Divider(color: AppTheme.lightBorder),
              const SizedBox(height: 12),

              // Meta info row
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (dateString.isNotEmpty)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.event, size: 14, color: Colors.black38),
                        const SizedBox(width: 4),
                        Text(dateString, style: GoogleFonts.inter(fontSize: 12, color: Colors.black45, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      border: Border.all(color: _getPriorityColor(rawPriority).withValues(alpha: 0.3)),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      priority.toUpperCase(),
                      style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: _getPriorityColor(rawPriority)),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      category.toUpperCase(),
                      style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black54),
                    ),
                  ),
                ],
              ),

              // Response block
              if (query['response'] != null && query['response'].toString().isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 16),
                  padding: const EdgeInsets.all(16),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppTheme.successColor.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.successColor.withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.support_agent_rounded, size: 16, color: AppTheme.successColor),
                          const SizedBox(width: 6),
                          Text(l10n.query_officialResponse, style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.successColor)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(query['response'], style: GoogleFonts.inter(fontSize: 13, color: Colors.black87, height: 1.4)),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
=======
              ],
            ),
          );
        },
      ),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
    );
  }
}
