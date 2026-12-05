import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/screens/election_management/caste_allocation_view.dart';
import 'package:voter_pro_flutter/screens/election_management/favour_allocation_view.dart';
import 'package:voter_pro_flutter/screens/election_management/field_allocation_view.dart';
import 'package:voter_pro_flutter/screens/election_management/prabhag_problems_view.dart';
import 'package:voter_pro_flutter/screens/election_management/send_message_view.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

enum _ElectionTool {
  caste,
  education,
  profession,
  favour,
  problems,
  sendMessage,
}

class _ToolMeta {
  final _ElectionTool tool;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _ToolMeta({
    required this.tool,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
  });
}

class ElectionManagementScreen extends ConsumerStatefulWidget {
  const ElectionManagementScreen({super.key});

  @override
  ConsumerState<ElectionManagementScreen> createState() =>
      _ElectionManagementScreenState();
}

class _ElectionManagementScreenState
    extends ConsumerState<ElectionManagementScreen> {
  _ElectionTool? _activeTool;

  List<_ToolMeta> _tools(AppLocalizations l10n) => [
        const _ToolMeta(
          tool: _ElectionTool.caste,
          title: 'Caste Allocation',
          subtitle: 'Assign caste by surnames & first names',
          icon: Icons.groups_rounded,
          color: AppTheme.primaryDark,
        ),
        const _ToolMeta(
          tool: _ElectionTool.education,
          title: 'Education Allocation',
          subtitle: 'Tag voters with missing education levels',
          icon: Icons.school_rounded,
          color: Color(0xFF7C3AED),
        ),
        const _ToolMeta(
          tool: _ElectionTool.profession,
          title: 'Profession Allocation',
          subtitle: 'Tag voters with missing occupation data',
          icon: Icons.work_rounded,
          color: AppTheme.successColor,
        ),
        _ToolMeta(
          tool: _ElectionTool.favour,
          title: l10n.reports_favourWise,
          subtitle: 'Track party support & bulk assign leanings',
          icon: Icons.thumbs_up_down_rounded,
          color: AppTheme.warningDark,
        ),
        const _ToolMeta(
          tool: _ElectionTool.problems,
          title: 'Prabhag Problems',
          subtitle: 'Log and resolve local ward & booth issues',
          icon: Icons.report_problem_rounded,
          color: AppTheme.errorColor,
        ),
        const _ToolMeta(
          tool: _ElectionTool.sendMessage,
          title: 'Send Message',
          subtitle: 'Compose & share personalized voter broadcasts',
          icon: Icons.chat_rounded,
          color: Color(0xFF4F46E5),
        ),
      ];

  Widget _buildToolContent(_ElectionTool tool) {
    switch (tool) {
      case _ElectionTool.caste:
        return const CasteAllocationView();
      case _ElectionTool.education:
        return const FieldAllocationView(mode: AllocationFieldMode.education);
      case _ElectionTool.profession:
        return const FieldAllocationView(mode: AllocationFieldMode.profession);
      case _ElectionTool.favour:
        return const FavourAllocationView();
      case _ElectionTool.problems:
        return const PrabhagProblemsView();
      case _ElectionTool.sendMessage:
        return const SendMessageView();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final r = DesktopResponsive.of(context);
    final isDesktop = DesktopResponsive.isDesktopMode(context);
    final tools = _tools(l10n);

    final activeTool = isDesktop ? (_activeTool ?? _ElectionTool.caste) : _activeTool;
    final activeMeta = activeTool == null
        ? null
        : tools.firstWhere((t) => t.tool == activeTool);

    if (isDesktop) {
      return Padding(
        padding: r.screenPadding,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1280),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: tools.map((meta) {
                      final isSelected = activeTool == meta.tool;
                      return Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: ChoiceChip(
                          avatar: Icon(
                            meta.icon,
                            size: 17,
                            color: isSelected ? Colors.white : meta.color,
                          ),
                          label: Text(meta.title),
                          selected: isSelected,
                          selectedColor: AppTheme.primaryDark,
                          labelStyle: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? Colors.white : AppTheme.inkPrimary,
                          ),
                          onSelected: (_) => setState(() => _activeTool = meta.tool),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(child: _buildToolContent(activeTool!)),
              ],
            ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: activeTool == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && activeTool != null) {
          setState(() => _activeTool = null);
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.lightBg,
        body: Column(
          children: [
            AppCurvedHeader(
              showBack: true,
              onBack: () {
                if (activeTool != null) {
                  setState(() => _activeTool = null);
                } else {
                  Navigator.of(context).pop();
                }
              },
              title: activeMeta?.title ?? l10n.dashboard_electionMgt,
              subtitle: activeMeta?.subtitle ??
                  'Bulk allocations, campaign outreach & ward issue tracking',
            ),
            Expanded(
              child: activeTool != null
                  ? Padding(
                      padding: const EdgeInsets.all(AppTheme.pagePadding),
                      child: _buildToolContent(activeTool),
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final w = constraints.maxWidth;
                        final cols = w < 310 ? 1 : (w < 580 ? 2 : 3);
                        final extent = w < 310 ? 132.0 : 154.0;
                        return GridView.builder(
                          padding: const EdgeInsets.all(AppTheme.pagePadding),
                          itemCount: tools.length,
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            mainAxisExtent: extent,
                          ),
                          itemBuilder: (context, idx) {
                            final meta = tools[idx];
                            return AppCard(
                              onTap: () => setState(() => _activeTool = meta.tool),
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: meta.color.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(meta.icon, color: meta.color, size: 22),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        meta.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.inkPrimary,
                                          height: 1.2,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        meta.subtitle,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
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
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
