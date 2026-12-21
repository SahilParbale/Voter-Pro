import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/routes.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/desktop_nav_provider.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class SurveyScreen extends ConsumerStatefulWidget {
  const SurveyScreen({super.key});

  @override
  ConsumerState<SurveyScreen> createState() => _SurveyScreenState();
}

class _SurveyScreenState extends ConsumerState<SurveyScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _showForm = false;

  final _formKey = GlobalKey<FormState>();
  final Map<String, dynamic> _surveyData = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _submitSurvey() async {
    final l10n = AppLocalizations.of(context)!;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _formKey.currentState?.save();

    final voterName = (_surveyData['name'] ?? '').toString().trim();
    final mobile = (_surveyData['mobile'] ?? '').toString().trim();
    final address = (_surveyData['address'] ?? '').toString().trim();
    final profession = (_surveyData['profession'] ?? '').toString().trim();
    final pref = (_surveyData['politicalPreference'] ?? '').toString().trim();
    final likely = (_surveyData['likelyToVote'] ?? '').toString().trim();
    final issues = (_surveyData['issues'] ?? '').toString().trim();
    final suggestions = (_surveyData['suggestions'] ?? '').toString().trim();

    try {
      await ref.read(voterServiceProvider).submitTenantQuery(
            title: 'Non-Voter Survey: $voterName',
            category: 'survey',
            priority: 'normal',
            userName: ref.read(activeTenantProvider)?.name ?? 'Field Worker',
            description: [
              'Name: $voterName',
              if (mobile.isNotEmpty) 'Mobile: $mobile',
              if (address.isNotEmpty) 'Address: $address',
              if (profession.isNotEmpty) 'Profession: $profession',
              if (pref.isNotEmpty) 'Preference: $pref',
              if (likely.isNotEmpty) 'Likely To Vote: $likely',
              if (issues.isNotEmpty) 'Issues: $issues',
              if (suggestions.isNotEmpty) 'Suggestions: $suggestions',
            ].join(' | '),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.survey_submitSuccess),
          backgroundColor: AppTheme.successColor,
        ),
      );
      setState(() {
        _showForm = false;
        _surveyData.clear();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to submit survey: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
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
            constraints: BoxConstraints(maxWidth: _showForm ? r.formMaxWidth : 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  padding: const EdgeInsets.all(10),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompactBar = constraints.maxWidth < 600;
                      final actionBtn = !_showForm
                          ? ElevatedButton.icon(
                              onPressed: () => setState(() => _showForm = true),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: Text(l10n.survey_newSurveyBtn),
                            )
                          : OutlinedButton(
                              onPressed: () => setState(() => _showForm = false),
                              child: Text(l10n.survey_backToSurveys),
                            );

                      final leading = !_showForm
                          ? TabBar(
                              controller: _tabController,
                              isScrollable: true,
                              tabAlignment: TabAlignment.start,
                              dividerColor: Colors.transparent,
                              indicatorSize: TabBarIndicatorSize.tab,
                              indicator: BoxDecoration(
                                color: AppTheme.primaryDark,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              labelColor: Colors.white,
                              unselectedLabelColor: AppTheme.inkSecondary,
                              labelStyle: GoogleFonts.inter(
                                fontWeight: FontWeight.w500,
                                fontSize: 13,
                              ),
                              tabs: [
                                Tab(text: l10n.survey_tabNonVoter),
                                Tab(text: l10n.survey_tabNameWise),
                                Tab(text: l10n.survey_tabSocietyWise),
                              ],
                            )
                          : Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: Text(
                                l10n.survey_createFormTitle,
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.inkPrimary,
                                ),
                              ),
                            );

                      if (isCompactBar) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            leading,
                            const SizedBox(height: 10),
                            Align(alignment: Alignment.centerRight, child: actionBtn),
                          ],
                        );
                      }

                      return Row(
                        children: [
                          Expanded(child: leading),
                          const SizedBox(width: 10),
                          actionBtn,
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: _showForm
                      ? _buildSurveyForm(l10n, isDesktop: true)
                      : TabBarView(
                          physics: const NeverScrollableScrollPhysics(),
                          controller: _tabController,
                          children: [
                            _buildNonVoterTab(l10n, isDesktop: true),
                            _buildLauncherTab(
                              icon: Icons.people_outline_rounded,
                              title: l10n.survey_nameWiseTitle,
                              subtitle: 'Pick a voter by name and open their live field survey form.',
                              buttonLabel: 'Open Name-Wise Survey List',
                              onPressed: () => ref.read(desktopNavProvider.notifier).setScreen(
                                    'search',
                                    searchType: 'name',
                                    title: l10n.survey_nameWiseTitle,
                                  ),
                            ),
                            _buildLauncherTab(
                              icon: Icons.business_rounded,
                              title: l10n.survey_societyWiseTitle,
                              subtitle: 'Browse housing societies and record member-by-member surveys.',
                              buttonLabel: 'Browse Societies',
                              onPressed: () => ref.read(desktopNavProvider.notifier).setScreen(
                                    'society_wise',
                                    title: l10n.survey_societyWiseTitle,
                                  ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: !_showForm,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _showForm) {
          setState(() => _showForm = false);
        }
      },
      child: Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            onBack: () {
              if (_showForm) {
                setState(() => _showForm = false);
              } else {
                navigateBackOrHome(context);
              }
            },
            title: _showForm ? l10n.survey_newVoterSurvey : l10n.dashboard_survey,
            subtitle: _showForm
                ? l10n.survey_formSubtitle
                : l10n.survey_dashboardSubtitle,
            actions: [
              if (!_showForm)
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _showForm = true),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.add_rounded, color: AppTheme.primaryDark, size: 18),
                          const SizedBox(width: 4),
                          Text(
                            l10n.survey_newBtn,
                            style: GoogleFonts.inter(
                              color: AppTheme.primaryDark,
                              fontWeight: FontWeight.w500,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
            bottom: _showForm
                ? null
                : Container(
                    height: 44,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      dividerColor: Colors.transparent,
                      indicatorSize: TabBarIndicatorSize.tab,
                      indicator: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      labelColor: AppTheme.primaryDark,
                      unselectedLabelColor: Colors.white.withValues(alpha: 0.9),
                      labelStyle: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 12.5),
                      unselectedLabelStyle:
                          GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 12.5),
                      tabs: [
                        Tab(text: l10n.survey_tabNonVoter),
                        Tab(text: l10n.survey_tabNameWise),
                        Tab(text: l10n.survey_tabSocietyWise),
                      ],
                    ),
                  ),
          ),
          Expanded(
            child: _showForm
                ? _buildSurveyForm(l10n)
                : TabBarView(
                    physics: const NeverScrollableScrollPhysics(),
                    controller: _tabController,
                    children: [
                      _buildNonVoterTab(l10n),
                      _buildLauncherTab(
                        icon: Icons.people_outline_rounded,
                        title: l10n.survey_nameWiseTitle,
                        subtitle: 'Pick a voter by name and open their live field survey form.',
                        buttonLabel: 'Open Name-Wise Survey List',
                        onPressed: () => context.push(
                          AppRoutes.search,
                          extra: <String, dynamic>{
                            'searchType': 'name',
                            'title': l10n.survey_nameWiseTitle,
                          },
                        ),
                      ),
                      _buildLauncherTab(
                        icon: Icons.business_rounded,
                        title: l10n.survey_societyWiseTitle,
                        subtitle: 'Browse housing societies and record member-by-member surveys.',
                        buttonLabel: 'Browse Societies',
                        onPressed: () => context.push(AppRoutes.societyWise),
                      ),
                    ],
                  ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildNonVoterTab(AppLocalizations l10n, {bool isDesktop = false}) {
    return ListView(
      padding: EdgeInsets.all(isDesktop ? 0 : AppTheme.pagePadding),
      children: [
        AppCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppTheme.brand50,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.brand200),
                ),
                child: const Icon(
                  Icons.assignment_add,
                  size: 30,
                  color: AppTheme.primaryDark,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.survey_startTitle,
                style: GoogleFonts.inter(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.survey_startDesc,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  color: AppTheme.inkMuted,
                  fontSize: 13.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => setState(() => _showForm = true),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(l10n.survey_createBtn),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        AppSectionHeader(
          title: l10n.survey_recentActivity,
          subtitle: l10n.survey_latestSubmissions,
        ),
        const SizedBox(height: 12),
        _buildRecentActivityItem(
          l10n,
          l10n.survey_mockName1,
          l10n.survey_hoursAgo(L10nFormat.number(context, 2)),
          l10n.survey_completedVolunteer,
        ),
        const SizedBox(height: 10),
        _buildRecentActivityItem(
          l10n,
          l10n.survey_mockName2,
          l10n.survey_dayAgo(L10nFormat.number(context, 1)),
          l10n.survey_completedFieldWorker,
        ),
        const SizedBox(height: 10),
        _buildRecentActivityItem(
          l10n,
          l10n.survey_mockName3,
          l10n.survey_daysAgo(L10nFormat.number(context, 2)),
          l10n.survey_pendingReview,
          isPending: true,
        ),
      ],
    );
  }

  Widget _buildRecentActivityItem(
    AppLocalizations l10n,
    String name,
    String time,
    String status, {
    bool isPending = false,
  }) {
    final badgeColor = isPending ? AppTheme.primaryColor : AppTheme.successColor;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppTheme.brand50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.brand200),
            ),
            child: const Icon(Icons.person_rounded, color: AppTheme.primaryDark, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w500,
                    fontSize: 14.5,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  status,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    color: AppTheme.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AppStatusPill(
                label: isPending ? l10n.survey_statusPending : l10n.common_done,
                color: badgeColor,
                icon: isPending ? Icons.schedule_rounded : Icons.check_circle_rounded,
              ),
              const SizedBox(height: 5),
              Text(
                time,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  color: AppTheme.inkMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSurveyForm(AppLocalizations l10n, {bool isDesktop = false}) {
    return ListView(
      padding: EdgeInsets.all(isDesktop ? 0 : AppTheme.pagePadding),
      children: [
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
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
                        Icons.assignment_outlined,
                        color: AppTheme.primaryDark,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      l10n.survey_formTitle,
                      style: GoogleFonts.inter(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.inkPrimary,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 28),
                _buildTextField(l10n, l10n.survey_voterNameRequired, 'voterName', required: true),
                const SizedBox(height: 14),
                _buildTextField(l10n, l10n.survey_mobileRequired, 'mobile', required: true, isPhone: true),
                const SizedBox(height: 14),
                _buildTextField(l10n, l10n.survey_addressRequired, 'address', required: true, maxLines: 2),
                const SizedBox(height: 14),
                _buildTextField(l10n, l10n.survey_profession, 'profession'),
                const SizedBox(height: 14),
                _buildDropdown(
                  l10n.survey_politicalPreference,
                  'politicalPreference',
                  [
                    l10n.survey_partyA,
                    l10n.survey_partyB,
                    l10n.survey_independent,
                    l10n.survey_undecided,
                  ],
                ),
                const SizedBox(height: 14),
                _buildDropdown(
                  l10n.survey_likelyToVote,
                  'likelyToVote',
                  [
                    l10n.survey_definitely,
                    l10n.survey_probably,
                    l10n.survey_maybe,
                    l10n.survey_unlikely,
                  ],
                ),
                const SizedBox(height: 14),
                _buildTextField(l10n, l10n.survey_issuesConcerns, 'issues', maxLines: 2),
                const SizedBox(height: 14),
                _buildTextField(l10n, l10n.survey_suggestions, 'suggestions', maxLines: 3),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _showForm = false),
                        child: Text(l10n.common_cancel),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.successColor,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _submitSurvey,
                        icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                        label: Text(l10n.survey_submitBtn),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLauncherTab({
    required IconData icon,
    required String title,
    required String subtitle,
    required String buttonLabel,
    required VoidCallback onPressed,
  }) {
    return ListView(
      padding: const EdgeInsets.all(AppTheme.pagePadding),
      children: [
        AppCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppTheme.brand50,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.brand200),
                ),
                child: Icon(icon, size: 30, color: AppTheme.primaryDark),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  color: AppTheme.inkMuted,
                  fontSize: 13.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: onPressed,
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: Text(buttonLabel),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(
    AppLocalizations l10n,
    String label,
    String key, {
    bool required = false,
    bool isPhone = false,
    int maxLines = 1,
  }) {
    return TextFormField(
      decoration: InputDecoration(labelText: label),
      keyboardType: isPhone ? TextInputType.phone : TextInputType.text,
      maxLines: maxLines,
      validator: required
          ? (v) => v == null || v.trim().isEmpty ? l10n.common_requiredField : null
          : null,
      onSaved: (v) => _surveyData[key] = v,
    );
  }

  Widget _buildDropdown(String label, String key, List<String> options) {
    return AppDropdownField<String>(
      labelText: label,
      items: options.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
      onChanged: (_) {},
      onSaved: (v) => _surveyData[key] = v,
    );
  }
}
