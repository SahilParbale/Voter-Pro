import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/routes.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/providers/voter_provider.dart';
import 'package:voter_pro_flutter/services/printer_service.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
import 'package:voter_pro_flutter/widgets/printer_dialog.dart';

/// Shared quick-action & inline edit panel used by both Mobile [UserDetailScreen]
/// and Desktop [_DesktopVoterDetailPane] to print slips, pair Bluetooth printers,
/// message/call voters, and persist survey/contact edits per tenant RBAC.
class VoterActionAndEditPanel extends ConsumerStatefulWidget {
  final Map<String, dynamic> voter;
  final ValueChanged<Map<String, dynamic>>? onVoterUpdated;

  const VoterActionAndEditPanel({
    super.key,
    required this.voter,
    this.onVoterUpdated,
  });

  @override
  ConsumerState<VoterActionAndEditPanel> createState() =>
      _VoterActionAndEditPanelState();
}

class _VoterActionAndEditPanelState
    extends ConsumerState<VoterActionAndEditPanel> {
  static const List<String> _favourOptions = [
    '',
    'Favour (Our Party)',
    'Neutral / Swing',
    'Opponent',
    'Undecided',
    'Voted',
  ];

  static const List<String> _roleOptions = [
    '',
    'polling_agent',
    'booth_coordinator',
    'party_worker',
    'page_president',
    'booth_president',
    'social_media_team',
    'well_wisher',
    'political_leader',
    'community_member',
    'local_business_person',
    'society_community_member',
    'other',
  ];

  late final TextEditingController _mobileCtrl;
  late final TextEditingController _workerCtrl;
  late final TextEditingController _casteCtrl;
  late final TextEditingController _nagarCtrl;
  late final TextEditingController _societyCtrl;
  late final TextEditingController _educationCtrl;
  late final TextEditingController _professionCtrl;
  late final TextEditingController _addressCtrl;

  String _favour = '';
  String _role = '';
  bool _hasVoted = false;
  bool _isVisited = false;
  bool _isSpecial = false;
  bool _isDead = false;
  bool _showEditForm = false;
  bool _saving = false;
  bool _printing = false;

  @override
  void initState() {
    super.initState();
    _mobileCtrl = TextEditingController();
    _workerCtrl = TextEditingController();
    _casteCtrl = TextEditingController();
    _nagarCtrl = TextEditingController();
    _societyCtrl = TextEditingController();
    _educationCtrl = TextEditingController();
    _professionCtrl = TextEditingController();
    _addressCtrl = TextEditingController();
    _syncFromVoter(widget.voter);
  }

  @override
  void didUpdateWidget(covariant VoterActionAndEditPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.voter['id'] != widget.voter['id'] ||
        oldWidget.voter != widget.voter) {
      _syncFromVoter(widget.voter);
    }
  }

  void _syncFromVoter(Map<String, dynamic> v) {
    _mobileCtrl.text = (v['mobile_number'] ?? v['mobile_no'] ?? '').toString();
    _workerCtrl.text = (v['visited_by'] ?? v['party_worker'] ?? '').toString();
    _casteCtrl.text = (v['caste'] ?? v['caste_name'] ?? '').toString();
    _nagarCtrl.text = (v['nagar'] ?? '').toString();
    _societyCtrl.text = (v['society'] ?? '').toString();
    _educationCtrl.text = (v['education'] ?? '').toString();
    _professionCtrl.text = (v['profession'] ?? '').toString();
    _addressCtrl.text = (v['v_address'] ?? v['v_address_l1'] ?? '').toString();

    final rawFav = (v['favor_status'] ?? '').toString().trim();
    _favour = _favourOptions.contains(rawFav) ? rawFav : '';

    final rawParty = (v['party'] ?? v['role'] ?? '').toString().trim();
    _role = _roleOptions.contains(rawParty) ? rawParty : '';

    _hasVoted = v['has_voted'] == true || rawFav == 'voted' || rawFav == 'Voted';
    _isVisited = (v['survey_status'] ?? '').toString().toLowerCase() == 'visited' ||
        (v['visited_by'] ?? '').toString().isNotEmpty;
    _isSpecial = v['is_special'] == true;
    _isDead = v['is_dead'] == true;
  }

  @override
  void dispose() {
    _mobileCtrl.dispose();
    _workerCtrl.dispose();
    _casteCtrl.dispose();
    _nagarCtrl.dispose();
    _societyCtrl.dispose();
    _educationCtrl.dispose();
    _professionCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? AppTheme.errorColor : AppTheme.successColor,
      ),
    );
  }

  Future<void> _printSingle() async {
    await showSlipPrintPreview(
      context,
      ref,
      voters: [widget.voter],
      title: 'Voter_Slip',
    );
  }

  Future<void> _printFamilySlip() async {
    final part = (widget.voter['part_no'] ?? '').toString().trim();
    final house = (widget.voter['house_number'] ?? '').toString().trim();
    setState(() => _printing = true);
    try {
      final service = ref.read(voterServiceProvider);
      final members = (part.isNotEmpty && house.isNotEmpty)
          ? await service.fetchVotersByHouse(partNo: part, houseNumber: house)
          : <Map<String, dynamic>>[];
      final targets = members.isNotEmpty ? members : [widget.voter];
      final missingParts = targets
          .where(
            (v) => (v['booth_address'] ?? v['booth_address_l1'] ?? '')
                .toString()
                .trim()
                .isEmpty,
          )
          .map((v) => (v['part_no'] ?? '').toString().trim())
          .where((p) => p.isNotEmpty)
          .toSet();
      final booths = missingParts.isNotEmpty
          ? await service.getBoothAddressesForParts(missingParts)
          : null;
      if (!mounted) return;
      await showSlipPrintPreview(
        context,
        ref,
        voters: targets,
        boothLookup: booths,
        title: 'Family_Slip_${part}_$house',
      );
    } catch (e) {
      _snack('Could not load family slip: $e', error: true);
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  Future<void> _sendSmsDialog() async {
    final mobile = _mobileCtrl.text.trim();
    final ctrl = TextEditingController(text: mobile.isNotEmpty ? mobile : '+91');
    final printer = ref.read(printerServiceProvider);
    final slipBody = printer.buildSlipMessage([widget.voter]);

    final targetPhone = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Send Election Slip via SMS'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Mobile Number',
            hintText: '+91...',
            prefixIcon: Icon(Icons.phone_outlined),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Send SMS'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (targetPhone == null || targetPhone.isEmpty) return;
    await printer.launchSms(targetPhone, slipBody);
  }

  Future<void> _saveEdits() async {
    final voterId = widget.voter['id']?.toString() ?? '';
    if (voterId.isEmpty) return;
    final tenant = ref.read(activeTenantProvider);
    final canEdit = tenant?.canEditSurvey ?? true;
    final canManage = tenant?.canEditRoll ?? false;
    if (!canEdit) {
      _snack('Operator or higher role required to edit voter details.', error: true);
      return;
    }

    setState(() => _saving = true);
    try {
      final currentAddr =
          (widget.voter['v_address'] ?? widget.voter['v_address_l1'] ?? '').toString().trim();
      final newAddr = _addressCtrl.text.trim();

      final payload = <String, dynamic>{
        'mobile_number': _mobileCtrl.text.trim(),
        'visited_by': _workerCtrl.text.trim(),
        'caste': _casteCtrl.text.trim(),
        'nagar': _nagarCtrl.text.trim(),
        'society': _societyCtrl.text.trim(),
        'education': _educationCtrl.text.trim(),
        'profession': _professionCtrl.text.trim(),
        'favor_status': _favour,
        'survey_status': _isVisited ? 'visited' : 'pending',
        'is_special': _isSpecial,
        'is_dead': _isDead,
        if (_role.isNotEmpty) 'party': _role,
        if (canManage && newAddr != currentAddr) 'v_address': newAddr,
      };

      final service = ref.read(voterServiceProvider);
      await service.updateVoter(voterId, payload);

      if (_hasVoted !=
          (widget.voter['has_voted'] == true ||
              widget.voter['favor_status'] == 'voted')) {
        await service.markPollStatus(voterId, hasVoted: _hasVoted);
        ref.invalidate(votedCountProvider);
      }
      ref.invalidate(voterCountProvider);
      ref.invalidate(voterStatisticsProvider);

      final updated = <String, dynamic>{
        ...widget.voter,
        ...payload,
        'has_voted': _hasVoted,
      };
      widget.onVoterUpdated?.call(updated);
      _snack('Voter details updated');
      if (mounted) setState(() => _showEditForm = false);
    } catch (e) {
      _snack('Save failed: $e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final printer = ref.watch(printerServiceProvider);
    final tenant = ref.watch(activeTenantProvider);
    final canEdit = tenant?.canEditSurvey ?? true;
    final canManage = tenant?.canEditRoll ?? false;
    final rawMobile =
        (widget.voter['mobile_number'] ?? widget.voter['mobile_no'] ?? '').toString().trim();
    final boothQuery = L10nFormat.voterBoothAddress(context, widget.voter);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Print, Connect Printer & Outreach Actions Card
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: AppTheme.brand50,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.bolt_rounded,
                      size: 18,
                      color: AppTheme.primaryDark,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Slip Printing & Outreach Actions',
                      style: GoogleFonts.inter(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.inkPrimary,
                      ),
                    ),
                  ),
                  if (_printing)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _ActionTile(
                    icon: printer.isConnected
                        ? Icons.bluetooth_connected_rounded
                        : Icons.bluetooth_searching_rounded,
                    label: printer.isConnected
                        ? (printer.connectedName ?? 'Printer Ready')
                        : 'Connect Printer',
                    accent: printer.isConnected
                        ? AppTheme.successColor
                        : AppTheme.primaryDark,
                    onTap: () => showPrinterConnectionSheet(context, ref),
                  ),
                  _ActionTile(
                    icon: Icons.print_rounded,
                    label: 'Print Slip',
                    accent: AppTheme.primaryDark,
                    onTap: _printing ? null : _printSingle,
                  ),
                  _ActionTile(
                    icon: Icons.receipt_long_rounded,
                    label: 'Family Slip',
                    accent: AppTheme.brand700,
                    onTap: _printing ? null : _printFamilySlip,
                  ),
                  _ActionTile(
                    icon: Icons.chat_rounded,
                    label: 'WhatsApp',
                    accent: AppTheme.successColor,
                    onTap: () => ref.read(printerServiceProvider).shareSlipsWhatsApp(
                          [widget.voter],
                          phoneNumber: rawMobile,
                        ),
                  ),
                  _ActionTile(
                    icon: Icons.sms_outlined,
                    label: 'SMS',
                    accent: AppTheme.primaryColor,
                    onTap: _sendSmsDialog,
                  ),
                  _ActionTile(
                    icon: Icons.call_rounded,
                    label: 'Call',
                    accent: AppTheme.successColor,
                    onTap: () async {
                      if (rawMobile.isEmpty) {
                        _snack('No mobile number saved for this voter.', error: true);
                        return;
                      }
                      final ok = await ref
                          .read(printerServiceProvider)
                          .launchPhoneCall(rawMobile);
                      if (!ok) _snack('Could not open dialer for $rawMobile', error: true);
                    },
                  ),
                  if (boothQuery.isNotEmpty)
                    _ActionTile(
                      icon: Icons.map_outlined,
                      label: 'Booth Map',
                      accent: AppTheme.brand700,
                      onTap: () => ref
                          .read(printerServiceProvider)
                          .launchBoothMap(boothQuery),
                    ),
                  _ActionTile(
                    icon: Icons.assignment_outlined,
                    label: 'Survey',
                    accent: AppTheme.primaryDark,
                    onTap: () => context.push(
                      AppRoutes.surveyForm,
                      extra: [widget.voter],
                    ),
                  ),
                  if (canEdit)
                    _ActionTile(
                      icon: _showEditForm ? Icons.close_rounded : Icons.edit_rounded,
                      label: _showEditForm ? 'Hide Edit' : 'Edit Details',
                      accent: AppTheme.warningDark,
                      onTap: () => setState(() => _showEditForm = !_showEditForm),
                    ),
                ],
              ),
            ],
          ),
        ),

        if (_showEditForm && canEdit) ...[
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Edit Voter & Survey Status',
                  style: GoogleFonts.inter(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    FilterChip(
                      label: const Text('Has Voted'),
                      selected: _hasVoted,
                      onSelected: (v) => setState(() => _hasVoted = v),
                    ),
                    FilterChip(
                      label: const Text('Visited'),
                      selected: _isVisited,
                      onSelected: (v) => setState(() => _isVisited = v),
                    ),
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
                const SizedBox(height: 12),
                TextField(
                  controller: _mobileCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Mobile Number',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final twoCol = constraints.maxWidth >= 340;
                    Widget pair(Widget a, Widget b) {
                      if (!twoCol) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [a, const SizedBox(height: 10), b],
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
                            controller: _workerCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Visited By / Worker',
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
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
                        const SizedBox(height: 10),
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
                const SizedBox(height: 10),
                AppDropdownField<String>(
                  initialValue: _favour,
                  labelText: 'Favour Status',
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
                const SizedBox(height: 10),
                AppDropdownField<String>(
                  initialValue: _role,
                  labelText: 'Role / Wing Tag',
                  prefixIcon: const Icon(Icons.badge_outlined),
                  items: _roleOptions
                      .map(
                        (r) => DropdownMenuItem(
                          value: r,
                          child: Text(
                            r.isEmpty
                                ? 'None'
                                : r
                                    .split('_')
                                    .map((w) => w.isEmpty
                                        ? ''
                                        : '${w[0].toUpperCase()}${w.substring(1)}')
                                    .join(' '),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _role = v ?? ''),
                ),
                if (canManage) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: _addressCtrl,
                    decoration: const InputDecoration(labelText: 'Address'),
                  ),
                ],
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: _saving ? null : _saveEdits,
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
                  label: Text(_saving ? 'Saving...' : 'Save Changes'),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback? onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: accent.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: accent.withValues(alpha: 0.22)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: accent),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
