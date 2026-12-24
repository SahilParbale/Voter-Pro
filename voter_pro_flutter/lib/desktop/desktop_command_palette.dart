import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';

class _CommandEntry {
  final String key;
  final String title;
  final String category;
  final IconData icon;
  final String? searchType;

  const _CommandEntry({
    required this.key,
    required this.title,
    required this.category,
    required this.icon,
    this.searchType,
  });
}

class DesktopCommandPalette extends ConsumerStatefulWidget {
  final void Function(String key, {String? searchType, String? title}) onSelect;

  const DesktopCommandPalette({super.key, required this.onSelect});

  static Future<void> show(
    BuildContext context,
    void Function(String key, {String? searchType, String? title}) onSelect,
  ) {
    return showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) => DesktopCommandPalette(onSelect: onSelect),
    );
  }

  @override
  ConsumerState<DesktopCommandPalette> createState() =>
      _DesktopCommandPaletteState();
}

class _DesktopCommandPaletteState extends ConsumerState<DesktopCommandPalette> {
  final _searchCtrl = TextEditingController();
  final _focusNode = FocusNode();
  final _keyboardFocusNode = FocusNode();
  int _selectedIndex = 0;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _focusNode.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  List<_CommandEntry> _buildEntries(BuildContext context, AppLocalizations l10n) {
    final ward27 = L10nFormat.digits(context, '27');
    return [
      _CommandEntry(key: 'dashboard', title: l10n.dashboard_title, category: l10n.desktop_catCore, icon: Icons.dashboard_rounded),
      _CommandEntry(key: 'search', title: l10n.search_title, category: l10n.desktop_catCore, icon: Icons.person_search_rounded),
      _CommandEntry(key: 'booth_management', title: l10n.dashboard_boothMgt, category: l10n.desktop_catCore, icon: Icons.how_to_vote_rounded),
      _CommandEntry(key: 'election_management', title: l10n.dashboard_electionMgt, category: l10n.desktop_catCore, icon: Icons.ballot_rounded),
      _CommandEntry(key: 'reports', title: l10n.dashboard_reports, category: l10n.desktop_catCore, icon: Icons.insert_chart_rounded),
      _CommandEntry(key: 'statistics', title: l10n.dashboard_statistics, category: l10n.desktop_catCore, icon: Icons.pie_chart_rounded),
      _CommandEntry(key: 'users', title: l10n.dashboard_users, category: l10n.desktop_catCore, icon: Icons.group_rounded),
      _CommandEntry(key: 'booth_wise', title: l10n.reports_boothWise, category: l10n.desktop_catReports, icon: Icons.apartment_rounded),
      _CommandEntry(key: 'address_wise', title: l10n.reports_addressWise, category: l10n.desktop_catReports, icon: Icons.location_on_outlined),
      _CommandEntry(key: 'house_num_wise', title: l10n.reports_houseNumberWise, category: l10n.desktop_catReports, icon: Icons.home_outlined),
      _CommandEntry(key: 'nagar_wise', title: l10n.reports_nagarWise, category: l10n.desktop_catReports, icon: Icons.location_city_rounded),
      _CommandEntry(key: 'society_wise', title: l10n.reports_societyWise, category: l10n.desktop_catReports, icon: Icons.holiday_village_outlined),
      _CommandEntry(key: 'caste_wise', title: l10n.reports_casteWise, category: l10n.desktop_catReports, icon: Icons.people_outline_rounded),
      _CommandEntry(key: 'education_wise', title: l10n.reports_educationWise, category: l10n.desktop_catReports, icon: Icons.school_outlined),
      _CommandEntry(key: 'profession_wise', title: l10n.reports_professionWise, category: l10n.desktop_catReports, icon: Icons.work_outline_rounded),
      _CommandEntry(key: 'last_name_wise', title: l10n.reports_lastNameWise, category: l10n.desktop_catReports, icon: Icons.badge_outlined),
      _CommandEntry(key: 'duplicate_voters', title: l10n.reports_duplicate, category: l10n.desktop_catReports, icon: Icons.content_copy_rounded),
      _CommandEntry(key: 'special_voters', title: l10n.reports_special, category: l10n.desktop_catReports, icon: Icons.star_outline_rounded),
      _CommandEntry(key: 'search', title: l10n.reports_deadVoters, category: l10n.desktop_catFilter, icon: Icons.person_off_rounded, searchType: 'dead'),
      _CommandEntry(key: 'search', title: l10n.reports_birthday, category: l10n.desktop_catFilter, icon: Icons.cake_rounded, searchType: 'birthday'),
      _CommandEntry(key: 'search', title: l10n.reports_visited, category: l10n.desktop_catFilter, icon: Icons.verified_rounded, searchType: 'visited'),
      _CommandEntry(key: 'survey', title: l10n.dashboard_survey, category: l10n.desktop_catTools, icon: Icons.assignment_outlined),
      _CommandEntry(key: 'ward_map', title: l10n.map_wardTitle(ward27), category: l10n.desktop_catTools, icon: Icons.map_outlined),
      _CommandEntry(key: 'query', title: l10n.query_headerTitle, category: l10n.desktop_catTools, icon: Icons.support_agent_rounded),
      _CommandEntry(key: 'notifications', title: l10n.notification_title, category: l10n.desktop_catSystem, icon: Icons.notifications_outlined),
      _CommandEntry(key: 'about', title: l10n.dashboard_about, category: l10n.desktop_catSystem, icon: Icons.info_outline_rounded),
      _CommandEntry(key: 'settings', title: l10n.dashboard_settings, category: l10n.desktop_catSystem, icon: Icons.settings_outlined),
    ];
  }

  void _activateSelected(List<_CommandEntry> filtered) {
    if (filtered.isEmpty) return;
    final item = filtered[_selectedIndex.clamp(0, filtered.length - 1)];
    Navigator.of(context).pop();
    widget.onSelect(
      item.key,
      searchType: item.searchType,
      title: item.searchType != null ? item.title : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final activeTenant = ref.watch(activeTenantProvider);
    final rawEntries = _buildEntries(context, l10n);
    final allEntries = [
      ...rawEntries.where((e) {
        if (e.searchType != null) {
          return (activeTenant?.hasFeature('reports') ?? true) ||
              (activeTenant?.hasFeature('search') ?? true);
        }
        return activeTenant?.hasFeature(e.key) ?? true;
      }),
      if (activeTenant?.canManageMembers ?? false)
        _CommandEntry(
          key: 'my_team',
          title: l10n.team_title,
          category: l10n.desktop_catSystem,
          icon: Icons.admin_panel_settings_rounded,
        ),
    ];
    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? allEntries
        : allEntries
            .where(
              (e) =>
                  e.title.toLowerCase().contains(query) ||
                  e.category.toLowerCase().contains(query),
            )
            .toList();

    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: KeyboardListener(
        focusNode: _keyboardFocusNode,
        onKeyEvent: (event) {
          if (event is KeyDownEvent) {
            if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
              setState(() {
                _selectedIndex =
                    (_selectedIndex + 1).clamp(0, (filtered.length - 1).clamp(0, 999));
              });
            } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
              setState(() {
                _selectedIndex = (_selectedIndex - 1).clamp(0, 999);
              });
            } else if (event.logicalKey == LogicalKeyboardKey.enter) {
              _activateSelected(filtered);
            }
          }
        },
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 560,
            maxHeight: (MediaQuery.sizeOf(context).height * 0.75).clamp(280.0, 480.0),
          ),
          child: SizedBox(
            width: double.maxFinite,
            child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 12),
                child: Row(
                  children: [
                    const Icon(Icons.search_rounded, color: AppTheme.primaryDark, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        focusNode: _focusNode,
                        onChanged: (_) => setState(() => _selectedIndex = 0),
                        onSubmitted: (_) => _activateSelected(filtered),
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.inkPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: l10n.desktop_paletteHint,
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, size: 18, color: AppTheme.inkMuted),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          l10n.desktop_noMatchingModules,
                          style: GoogleFonts.inter(color: AppTheme.inkMuted, fontSize: 14),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(10),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final selected = index == _selectedIndex;
                          return InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              _selectedIndex = index;
                              _activateSelected(filtered);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: selected ? AppTheme.brand50 : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: selected ? AppTheme.primaryDark : AppTheme.surfaceSubtle,
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: Icon(
                                      item.icon,
                                      size: 18,
                                      color: selected ? Colors.white : AppTheme.primaryDark,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      item.title,
                                      style: GoogleFonts.inter(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: AppTheme.inkPrimary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    item.category,
                                    style: GoogleFonts.inter(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w400,
                                      color: AppTheme.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }
}
