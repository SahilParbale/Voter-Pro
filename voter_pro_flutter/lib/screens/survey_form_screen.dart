import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/voter_provider.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

/// Batch or single-voter field survey editor persisting directly to Supabase via
/// [VoterService.updateVoter] under tenant RBAC.
class SurveyFormScreen extends ConsumerStatefulWidget {
  final List<Map<String, dynamic>> voters;
  const SurveyFormScreen({super.key, required this.voters});

  @override
  ConsumerState<SurveyFormScreen> createState() => _SurveyFormScreenState();
}

class _SurveyFormScreenState extends ConsumerState<SurveyFormScreen> {
  static const List<String> _favourOptions = [
    '',
    'Favour (Our Party)',
    'Neutral / Swing',
    'Opponent',
    'Undecided',
    'Voted',
  ];

  late List<Map<String, dynamic>> _voters;
  int _activeIndex = 0;
  bool _saving = false;

  late final TextEditingController _mobileCtrl;
  late final TextEditingController _casteCtrl;
  late final TextEditingController _nagarCtrl;
  late final TextEditingController _societyCtrl;
  late final TextEditingController _educationCtrl;
  late final TextEditingController _professionCtrl;
  late final TextEditingController _visitedByCtrl;

  String _favour = '';
  bool _isDead = false;
  bool _isSpecial = false;

  @override
  void initState() {
    super.initState();
    _voters = widget.voters.map((v) => Map<String, dynamic>.from(v)).toList();
    _mobileCtrl = TextEditingController();
    _casteCtrl = TextEditingController();
    _nagarCtrl = TextEditingController();
    _societyCtrl = TextEditingController();
    _educationCtrl = TextEditingController();
    _professionCtrl = TextEditingController();
    _visitedByCtrl = TextEditingController();
    if (_voters.isNotEmpty) {
      _loadVoter(_voters.first);
    }
  }

  @override
  void dispose() {
    _mobileCtrl.dispose();
    _casteCtrl.dispose();
    _nagarCtrl.dispose();
    _societyCtrl.dispose();
    _educationCtrl.dispose();
    _professionCtrl.dispose();
    _visitedByCtrl.dispose();
    super.dispose();
  }

  void _loadVoter(Map<String, dynamic> v) {
    _mobileCtrl.text = (v['mobile_number'] ?? v['mobile_no'] ?? '').toString();
    _casteCtrl.text = (v['caste'] ?? v['caste_name'] ?? '').toString();
    _nagarCtrl.text = (v['nagar'] ?? '').toString();
    _societyCtrl.text = (v['society'] ?? '').toString();
    _educationCtrl.text = (v['education'] ?? '').toString();
    _professionCtrl.text = (v['profession'] ?? '').toString();
    _visitedByCtrl.text = (v['visited_by'] ?? v['party_worker'] ?? '').toString();

    final rawFav = (v['favor_status'] ?? '').toString().trim();
    _favour = _favourOptions.contains(rawFav) ? rawFav : '';
    _isDead = v['is_dead'] == true;
    _isSpecial = v['is_special'] == true;
  }

  Future<void> _saveCurrentVoter() async {
    if (_voters.isEmpty) return;
    final canEdit = ref.read(activeTenantProvider)?.canEditSurvey ?? true;
    if (!canEdit) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Operator or higher role required to save survey data.'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    final current = _voters[_activeIndex];
    final voterId = current['id']?.toString() ?? '';
    if (voterId.isEmpty) return;

    setState(() => _saving = true);
    try {
      final payload = <String, dynamic>{
        'mobile_number': _mobileCtrl.text.trim(),
        'caste': _casteCtrl.text.trim(),
        'nagar': _nagarCtrl.text.trim(),
        'society': _societyCtrl.text.trim(),
        'education': _educationCtrl.text.trim(),
        'profession': _professionCtrl.text.trim(),
        'visited_by': _visitedByCtrl.text.trim(),
        'favor_status': _favour,
        'survey_status': 'completed',
        'is_dead': _isDead,
        'is_special': _isSpecial,
      };
      await ref.read(voterServiceProvider).updateVoter(voterId, payload);
      ref.invalidate(voterCountProvider);
      ref.invalidate(voterStatisticsProvider);

      setState(() {
        _voters[_activeIndex] = {...current, ...payload};
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Survey saved for ${L10nFormat.voterName(context, _voters[_activeIndex])}',
          ),
          backgroundColor: AppTheme.successColor,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save survey: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDesktop = DesktopResponsive.isDesktopMode(context);

    final body = _voters.isEmpty
        ? AppEmptyState(
            icon: Icons.assignment_outlined,
            title: l10n.survey_genericFormTitle,
            subtitle: 'Select a voter from Search or Reports to record a field survey.',
          )
        : Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.all(AppTheme.pagePadding),
                children: [
                  if (_voters.length > 1) ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _voters.asMap().entries.map((entry) {
                          final selected = entry.key == _activeIndex;
                          final label = L10nFormat.voterName(context, entry.value);
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(label),
                              selected: selected,
                              onSelected: (_) {
                                setState(() {
                                  _activeIndex = entry.key;
                                  _loadVoter(_voters[_activeIndex]);
                                });
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  AppCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppTheme.brand50,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.how_to_reg_rounded,
                                color: AppTheme.primaryDark,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    L10nFormat.voterName(
                                      context,
                                      _voters[_activeIndex],
                                    ),
                                    style: GoogleFonts.inter(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.inkPrimary,
                                    ),
                                  ),
                                  Text(
                                    'Booth ${(_voters[_activeIndex]['part_no'] ?? '-')} • Sr ${(_voters[_activeIndex]['slnoinpart'] ?? '-')}',
                                    style: GoogleFonts.inter(
                                      fontSize: 12.5,
                                      color: AppTheme.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 22),
                        TextField(
                          controller: _mobileCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Mobile Number',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final twoCol = constraints.maxWidth >= 340;
                            Widget pair(Widget a, Widget b) {
                              if (!twoCol) {
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [a, const SizedBox(height: 12), b],
                                );
                              }
                              return Row(
                                children: [
                                  Expanded(child: a),
                                  const SizedBox(width: 10),
                                  Expanded(child: b),
                                ],
                              );
                            }

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                pair(
                                  TextField(
                                    controller: _casteCtrl,
                                    decoration: const InputDecoration(labelText: 'Caste'),
                                  ),
                                  TextField(
                                    controller: _visitedByCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'Visited By / Worker',
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                pair(
                                  TextField(
                                    controller: _nagarCtrl,
                                    decoration: const InputDecoration(labelText: 'Nagar'),
                                  ),
                                  TextField(
                                    controller: _societyCtrl,
                                    decoration: const InputDecoration(labelText: 'Society'),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                pair(
                                  TextField(
                                    controller: _educationCtrl,
                                    decoration: const InputDecoration(labelText: 'Education'),
                                  ),
                                  TextField(
                                    controller: _professionCtrl,
                                    decoration: const InputDecoration(labelText: 'Profession'),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        AppDropdownField<String>(
                          initialValue: _favour,
                          labelText: 'Favour Party / Preference',
                          prefixIcon: const Icon(Icons.flag_outlined),
                          items: _favourOptions
                              .map(
                                (o) => DropdownMenuItem(
                                  value: o,
                                  child: Text(o.isEmpty ? 'Not Set' : o),
                                ),
                              )
                              .toList(),
                          onChanged: (v) => setState(() => _favour = v ?? ''),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          children: [
                            FilterChip(
                              label: const Text('Special Voter'),
                              selected: _isSpecial,
                              onSelected: (v) => setState(() => _isSpecial = v),
                            ),
                            FilterChip(
                              label: const Text('Deceased'),
                              selected: _isDead,
                              onSelected: (v) => setState(() => _isDead = v),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        ElevatedButton.icon(
                          onPressed: _saving ? null : _saveCurrentVoter,
                          icon: _saving
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_rounded, size: 18),
                          label: Text(_saving ? 'Saving Survey...' : 'Save Survey'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );

    if (isDesktop) return body;
    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: l10n.survey_genericFormTitle,
            subtitle: l10n.surveyForm_subtitle,
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}
