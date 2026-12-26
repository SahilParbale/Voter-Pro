import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/routes.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/voter_provider.dart';
import 'package:voter_pro_flutter/services/printer_service.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
import 'package:voter_pro_flutter/widgets/printer_dialog.dart';

enum _DetailFormMode { none, editExisting, updateMissing }

/// Shared quick-action & two-mode edit/update panel used by both Mobile
/// [UserDetailScreen] and Desktop [_DesktopVoterDetailPane]:
/// - **Edit Details**: edits information currently present on the voter record.
/// - **Update Details**: adds/fills information missing from the voter record.
class VoterActionAndEditPanel extends ConsumerStatefulWidget {
  final Map<String, dynamic> voter;
  final ValueChanged<Map<String, dynamic>>? onVoterUpdated;

  const VoterActionAndEditPanel({
    super.key,
    required this.voter,
    this.onVoterUpdated,
  });

  /// Normalizes user-entered or picked dates into ISO `YYYY-MM-DD` (or `''`
  /// when empty). Returns `null` when [raw] is not a valid calendar date.
  static String? normalizeBirthdayIso(String raw) {
    final normalized = L10nFormat.normalizeAsciiDigits(raw).trim();
    if (normalized.isEmpty || normalized.toLowerCase() == 'null') return '';

    int? year;
    int? month;
    int? day;

    final isoMatch =
        RegExp(r'^(\d{4})[-/](\d{1,2})[-/](\d{1,2})$').firstMatch(normalized);
    if (isoMatch != null) {
      year = int.tryParse(isoMatch.group(1)!);
      month = int.tryParse(isoMatch.group(2)!);
      day = int.tryParse(isoMatch.group(3)!);
    } else {
      final dmyMatch =
          RegExp(r'^(\d{1,2})[-/](\d{1,2})[-/](\d{4})$').firstMatch(normalized);
      if (dmyMatch != null) {
        day = int.tryParse(dmyMatch.group(1)!);
        month = int.tryParse(dmyMatch.group(2)!);
        year = int.tryParse(dmyMatch.group(3)!);
      }
    }

    if (year == null || month == null || day == null) return null;
    final maxYear = DateTime.now().year;
    if (year < 1900 || year > maxYear || month < 1 || month > 12 || day < 1) {
      return null;
    }
    final dt = DateTime(year, month, day);
    if (dt.year != year || dt.month != month || dt.day != day) return null;
    if (dt.isAfter(DateTime.now())) return null;

    final y = year.toString().padLeft(4, '0');
    final m = month.toString().padLeft(2, '0');
    final d = day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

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

  late final TextEditingController _fullNameLocalCtrl;
  late final TextEditingController _fullNameEngCtrl;
  late final TextEditingController _relationLocalCtrl;
  late final TextEditingController _relationEngCtrl;
  late final TextEditingController _ageCtrl;
  late final TextEditingController _genderCtrl;
  late final TextEditingController _houseCtrl;
  late final TextEditingController _partCtrl;
  late final TextEditingController _serialCtrl;
  late final TextEditingController _epicCtrl;
  late final TextEditingController _mobileCtrl;
  late final TextEditingController _workerCtrl;
  late final TextEditingController _casteCtrl;
  late final TextEditingController _nagarCtrl;
  late final TextEditingController _societyCtrl;
  late final TextEditingController _educationCtrl;
  late final TextEditingController _professionCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _birthdayCtrl;

  late Map<String, dynamic> _voter;
  String _favour = '';
  String _role = '';
  bool _hasVoted = false;
  bool _isVisited = false;
  bool _isSpecial = false;
  bool _isDead = false;
  _DetailFormMode _formMode = _DetailFormMode.none;
  bool _saving = false;
  bool _printing = false;
  bool _togglingSpecial = false;

  @override
  void initState() {
    super.initState();
    _voter = Map<String, dynamic>.from(widget.voter);
    _fullNameLocalCtrl = TextEditingController();
    _fullNameEngCtrl = TextEditingController();
    _relationLocalCtrl = TextEditingController();
    _relationEngCtrl = TextEditingController();
    _ageCtrl = TextEditingController();
    _genderCtrl = TextEditingController();
    _houseCtrl = TextEditingController();
    _partCtrl = TextEditingController();
    _serialCtrl = TextEditingController();
    _epicCtrl = TextEditingController();
    _mobileCtrl = TextEditingController();
    _workerCtrl = TextEditingController();
    _casteCtrl = TextEditingController();
    _nagarCtrl = TextEditingController();
    _societyCtrl = TextEditingController();
    _educationCtrl = TextEditingController();
    _professionCtrl = TextEditingController();
    _addressCtrl = TextEditingController();
    _birthdayCtrl = TextEditingController();
    _syncFromVoter(_voter);
  }

  @override
  void didUpdateWidget(covariant VoterActionAndEditPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.voter['id'] != widget.voter['id'] ||
        oldWidget.voter != widget.voter) {
      if (oldWidget.voter['id'] != widget.voter['id']) {
        _formMode = _DetailFormMode.none;
      }
      _voter = Map<String, dynamic>.from(widget.voter);
      _syncFromVoter(_voter);
    }
  }

  String _clean(dynamic val) {
    final s = (val ?? '').toString().trim();
    return (s.isEmpty || s.toLowerCase() == 'null') ? '' : s;
  }

  void _syncFromVoter(Map<String, dynamic> v) {
    _fullNameLocalCtrl.text = _clean(v['applicant_full_name']);
    _fullNameEngCtrl.text = _clean(v['applicant_full_name_l1']);
    _relationLocalCtrl.text = _clean(v['relation_full_name']);
    _relationEngCtrl.text = _clean(v['relation_full_name_l1']);
    _ageCtrl.text = _clean(v['age']);
    _genderCtrl.text = _clean(v['gender']);
    _houseCtrl.text = _clean(v['house_number']);
    _partCtrl.text = _clean(v['part_no']);
    _serialCtrl.text = _clean(v['slnoinpart']);
    _epicCtrl.text = _clean(v['epic_number'] ?? v['voter_id']);

    _mobileCtrl.text = _clean(v['mobile_number'] ?? v['mobile_no']);
    _workerCtrl.text = _clean(v['visited_by'] ?? v['party_worker']);
    _casteCtrl.text = _clean(v['caste'] ?? v['caste_name']);
    _nagarCtrl.text = _clean(v['nagar']);
    _societyCtrl.text = _clean(v['society']);
    _educationCtrl.text = _clean(v['education']);
    _professionCtrl.text = _clean(v['profession']);
    _addressCtrl.text = _clean(v['v_address_l1']).isNotEmpty
        ? _clean(v['v_address_l1'])
        : _clean(v['v_address']);
    _birthdayCtrl.text = _clean(v['birthday']);

    final rawFav = _clean(v['favor_status']);
    _favour = _favourOptions.contains(rawFav) ? rawFav : '';

    final rawParty = _clean(v['party'] ?? v['role']);
    _role = _roleOptions.contains(rawParty) ? rawParty : '';

    _hasVoted = v['has_voted'] == true || rawFav.toLowerCase() == 'voted';
    _isVisited = _clean(v['survey_status']).toLowerCase() == 'visited' ||
        _clean(v['visited_by']).isNotEmpty;
    _isSpecial = v['is_special'] == true;
    _isDead = v['is_dead'] == true;
  }

  @override
  void dispose() {
    _fullNameLocalCtrl.dispose();
    _fullNameEngCtrl.dispose();
    _relationLocalCtrl.dispose();
    _relationEngCtrl.dispose();
    _ageCtrl.dispose();
    _genderCtrl.dispose();
    _houseCtrl.dispose();
    _partCtrl.dispose();
    _serialCtrl.dispose();
    _epicCtrl.dispose();
    _mobileCtrl.dispose();
    _workerCtrl.dispose();
    _casteCtrl.dispose();
    _nagarCtrl.dispose();
    _societyCtrl.dispose();
    _educationCtrl.dispose();
    _professionCtrl.dispose();
    _addressCtrl.dispose();
    _birthdayCtrl.dispose();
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
      voters: [_voter],
      title: 'Voter_Slip',
    );
  }

  Future<void> _toggleSpecialStatus(AppLocalizations l10n) async {
    final voterId = _voter['id']?.toString() ?? '';
    if (voterId.isEmpty || _togglingSpecial) return;
    final tenant = ref.read(activeTenantProvider);
    if (!(tenant?.canEditSurvey ?? true)) {
      _snack('Operator or higher role required to edit voter details.', error: true);
      return;
    }

    final nextSpecial = !_isSpecial;
    setState(() => _togglingSpecial = true);
    try {
      await ref
          .read(voterServiceProvider)
          .updateVoter(voterId, {'is_special': nextSpecial});
      ref.invalidate(voterStatisticsProvider);
      ref.read(voterRevisionProvider.notifier).state++;

      final updated = <String, dynamic>{..._voter, 'is_special': nextSpecial};
      if (mounted) {
        setState(() {
          _voter = updated;
          _syncFromVoter(updated);
        });
      }
      widget.onVoterUpdated?.call(updated);
      _snack(
        nextSpecial ? l10n.special_addedSuccess : l10n.special_removedSuccess,
      );
    } catch (e) {
      _snack('Update failed: $e', error: true);
    } finally {
      if (mounted) setState(() => _togglingSpecial = false);
    }
  }

  Future<void> _printFamilySlip() async {
    final part = (_voter['part_no'] ?? '').toString().trim();
    final house = (_voter['house_number'] ?? '').toString().trim();
    setState(() => _printing = true);
    try {
      final service = ref.read(voterServiceProvider);
      final members = (part.isNotEmpty && house.isNotEmpty)
          ? await service.fetchVotersByHouse(partNo: part, houseNumber: house)
          : <Map<String, dynamic>>[];
      final targets = members.isNotEmpty ? members : [_voter];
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
    final slipBody = printer.buildSlipMessage([_voter]);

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

  bool _matchesMode(bool hasExistingValue) {
    return _formMode == _DetailFormMode.editExisting
        ? hasExistingValue
        : !hasExistingValue;
  }

  Future<void> _pickBirthday() async {
    final now = DateTime.now();
    final existingIso =
        VoterActionAndEditPanel.normalizeBirthdayIso(_birthdayCtrl.text);
    final parsed =
        existingIso != null && existingIso.isNotEmpty
            ? DateTime.tryParse(existingIso)
            : null;
    final ageYears = int.tryParse(_clean(_voter['age']));
    final estimated = (ageYears != null && ageYears > 0 && ageYears <= 120)
        ? DateTime(now.year - ageYears, 1, 1)
        : DateTime(1990, 1, 1);
    final initial = parsed ?? estimated;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(1900, 1, 1),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    final iso =
        '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    setState(() {
      _birthdayCtrl.text = iso;
    });
  }

  Future<void> _saveEdits(AppLocalizations l10n) async {
    final voterId = _voter['id']?.toString() ?? '';
    if (voterId.isEmpty) return;
    final tenant = ref.read(activeTenantProvider);
    final canEdit = tenant?.canEditSurvey ?? true;
    final canManage = tenant?.canEditRoll ?? false;
    if (!canEdit) {
      _snack('Operator or higher role required to edit voter details.', error: true);
      return;
    }

    final rawBirthday = _birthdayCtrl.text.trim();
    final normalizedBirthday =
        VoterActionAndEditPanel.normalizeBirthdayIso(rawBirthday);
    if (normalizedBirthday == null) {
      _snack('Invalid Date of Birth. Use YYYY-MM-DD or DD/MM/YYYY.', error: true);
      return;
    }

    final wasUpdateMissing = _formMode == _DetailFormMode.updateMissing;
    setState(() => _saving = true);
    try {
      final v = _voter;
      final existingBirthday = _clean(v['birthday']);
      final payload = <String, dynamic>{
        'mobile_number': L10nFormat.normalizeAsciiDigits(_mobileCtrl.text.trim()),
        'visited_by': _workerCtrl.text.trim(),
        'caste': _casteCtrl.text.trim(),
        'nagar': _nagarCtrl.text.trim(),
        'society': _societyCtrl.text.trim(),
        'education': _educationCtrl.text.trim(),
        'profession': _professionCtrl.text.trim(),
        if (normalizedBirthday != existingBirthday)
          'birthday': normalizedBirthday,
        'favor_status': _favour,
        'survey_status': _isVisited ? 'visited' : 'pending',
        'is_special': _isSpecial,
        'is_dead': _isDead,
        if (_role.isNotEmpty) 'party': _role,
      };

      if (canManage) {
        final newLocal = _fullNameLocalCtrl.text.trim();
        final newEng = _fullNameEngCtrl.text.trim();
        final newRelLocal = _relationLocalCtrl.text.trim();
        final newRelEng = _relationEngCtrl.text.trim();
        final newAge = L10nFormat.normalizeAsciiDigits(_ageCtrl.text.trim());
        final newGender = _genderCtrl.text.trim().toUpperCase();
        final newHouse = _houseCtrl.text.trim();
        final newPart = L10nFormat.normalizeAsciiDigits(_partCtrl.text.trim());
        final newSerial = L10nFormat.normalizeAsciiDigits(_serialCtrl.text.trim());
        final newEpic = _epicCtrl.text.trim().toUpperCase();
        final newAddr = _addressCtrl.text.trim();

        if (newLocal != _clean(v['applicant_full_name'])) {
          payload['applicant_full_name'] = newLocal;
          final parts = VoterService.splitNameParts(newLocal);
          payload['applicant_first_name'] = parts.first ?? '';
          payload['applicant_last_name'] = parts.last ?? '';
        }
        if (newEng != _clean(v['applicant_full_name_l1'])) {
          payload['applicant_full_name_l1'] = newEng;
          final parts = VoterService.splitNameParts(newEng);
          payload['applicant_first_name_l1'] = parts.first ?? '';
          payload['applicant_last_name_l1'] = parts.last ?? '';
        }
        if (newRelLocal != _clean(v['relation_full_name'])) {
          payload['relation_full_name'] = newRelLocal;
        }
        if (newRelEng != _clean(v['relation_full_name_l1'])) {
          payload['relation_full_name_l1'] = newRelEng;
        }
        if (newAge != _clean(v['age']) && int.tryParse(newAge) != null) {
          payload['age'] = newAge;
        }
        if (newGender != _clean(v['gender']) && newGender.isNotEmpty) {
          payload['gender'] = newGender;
        }
        if (newHouse != _clean(v['house_number'])) {
          payload['house_number'] = newHouse;
        }
        if (newPart != _clean(v['part_no'])) {
          payload['part_no'] = newPart;
        }
        if (newSerial != _clean(v['slnoinpart']) && int.tryParse(newSerial) != null) {
          payload['slnoinpart'] = newSerial;
        }
        if (newEpic != _clean(v['epic_number'] ?? v['voter_id']) && newEpic.isNotEmpty) {
          payload['epic_number'] = newEpic;
        }
        final oldAddr = _clean(v['v_address_l1']).isNotEmpty
            ? _clean(v['v_address_l1'])
            : _clean(v['v_address']);
        if (newAddr != oldAddr) {
          payload['v_address_l1'] = newAddr;
          payload['v_address'] = newAddr;
        }
      }

      final service = ref.read(voterServiceProvider);
      await service.updateVoter(voterId, payload);

      if (_hasVoted !=
          (_voter['has_voted'] == true ||
              _voter['favor_status'] == 'voted')) {
        await service.markPollStatus(voterId, hasVoted: _hasVoted);
        ref.invalidate(votedCountProvider);
      }
      ref.invalidate(voterCountProvider);
      ref.invalidate(voterStatisticsProvider);
      ref.read(voterRevisionProvider.notifier).state++;

      final updated = <String, dynamic>{
        ..._voter,
        ...payload,
        if (payload.containsKey('birthday'))
          'birthday': normalizedBirthday.isEmpty ? null : normalizedBirthday,
        'has_voted': _hasVoted,
      };
      if (mounted) {
        setState(() {
          _voter = updated;
          _syncFromVoter(updated);
          _formMode = wasUpdateMissing
              ? _DetailFormMode.editExisting
              : _DetailFormMode.none;
        });
      }
      widget.onVoterUpdated?.call(updated);
      _snack(l10n.voter_detailsUpdated);
    } catch (e) {
      _snack('Save failed: $e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final printer = ref.watch(printerServiceProvider);
    final tenant = ref.watch(activeTenantProvider);
    final canEdit = tenant?.canEditSurvey ?? true;
    final canManage = tenant?.canEditRoll ?? false;
    final v = _voter;
    final rawMobile = _clean(v['mobile_number'] ?? v['mobile_no']);
    final boothQuery = L10nFormat.voterBoothAddress(context, v);

    // Determine presence of editable fields on the current voter record
    final hasNameLocal = _clean(v['applicant_full_name']).isNotEmpty;
    final hasNameEng = _clean(v['applicant_full_name_l1']).isNotEmpty;
    final hasRelLocal = _clean(v['relation_full_name']).isNotEmpty;
    final hasRelEng = _clean(v['relation_full_name_l1']).isNotEmpty;
    final hasAge = _clean(v['age']).isNotEmpty;
    final hasGender = _clean(v['gender']).isNotEmpty;
    final hasHouse = _clean(v['house_number']).isNotEmpty;
    final hasPart = _clean(v['part_no']).isNotEmpty;
    final hasSerial = _clean(v['slnoinpart']).isNotEmpty;
    final hasEpic = _clean(v['epic_number'] ?? v['voter_id']).isNotEmpty;
    final hasAddr =
        _clean(v['v_address_l1']).isNotEmpty || _clean(v['v_address']).isNotEmpty;

    final hasMobile = rawMobile.isNotEmpty;
    final hasBirthday = _clean(v['birthday']).isNotEmpty;
    final hasWorker = _clean(v['visited_by'] ?? v['party_worker']).isNotEmpty;
    final hasCaste = _clean(v['caste'] ?? v['caste_name']).isNotEmpty;
    final hasNagar = _clean(v['nagar']).isNotEmpty;
    final hasSociety = _clean(v['society']).isNotEmpty;
    final hasEducation = _clean(v['education']).isNotEmpty;
    final hasProfession = _clean(v['profession']).isNotEmpty;
    final hasFavour = _clean(v['favor_status']).isNotEmpty;
    final hasRole = _clean(v['party'] ?? v['role']).isNotEmpty;
    final isEditOpen = _formMode == _DetailFormMode.editExisting;
    final isUpdateOpen = _formMode == _DetailFormMode.updateMissing;

    final formFields = <Widget>[
      if (canManage && _matchesMode(hasNameLocal))
        TextField(
          controller: _fullNameLocalCtrl,
          decoration: InputDecoration(
            labelText: l10n.voter_fullNameLocal,
            prefixIcon: const Icon(Icons.person_outline_rounded),
          ),
        ),
      if (canManage && _matchesMode(hasNameEng))
        TextField(
          controller: _fullNameEngCtrl,
          decoration: InputDecoration(
            labelText: l10n.voter_fullNameEng,
            prefixIcon: const Icon(Icons.person_outline_rounded),
          ),
        ),
      if (canManage && _matchesMode(hasRelLocal))
        TextField(
          controller: _relationLocalCtrl,
          decoration: InputDecoration(labelText: l10n.voter_relationLocal),
        ),
      if (canManage && _matchesMode(hasRelEng))
        TextField(
          controller: _relationEngCtrl,
          decoration: InputDecoration(labelText: l10n.voter_relationEng),
        ),
      if (canManage && _matchesMode(hasAge))
        TextField(
          controller: _ageCtrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: l10n.voter_age),
        ),
      if (canManage && _matchesMode(hasGender))
        TextField(
          controller: _genderCtrl,
          decoration: InputDecoration(labelText: l10n.voter_gender),
        ),
      if (_matchesMode(hasMobile))
        TextField(
          controller: _mobileCtrl,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: l10n.voter_mobile,
            prefixIcon: const Icon(Icons.phone_outlined),
          ),
        ),
      if (_matchesMode(hasBirthday))
        TextField(
          controller: _birthdayCtrl,
          keyboardType: TextInputType.datetime,
          decoration: InputDecoration(
            labelText: l10n.voter_birthday,
            hintText: 'YYYY-MM-DD',
            prefixIcon: const Icon(Icons.cake_outlined),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_birthdayCtrl.text.trim().isNotEmpty)
                  IconButton(
                    tooltip: l10n.map_clear,
                    icon: const Icon(Icons.clear_rounded, size: 18),
                    onPressed: () => setState(() => _birthdayCtrl.clear()),
                  ),
                IconButton(
                  tooltip: l10n.voter_birthday,
                  icon: const Icon(Icons.calendar_today_rounded, size: 18),
                  onPressed: _pickBirthday,
                ),
              ],
            ),
          ),
          onChanged: (_) => setState(() {}),
        ),
      if (_matchesMode(hasCaste))
        TextField(
          controller: _casteCtrl,
          decoration: InputDecoration(labelText: l10n.voter_caste),
        ),
      if (_matchesMode(hasWorker))
        TextField(
          controller: _workerCtrl,
          decoration: InputDecoration(labelText: l10n.voter_visitedBy),
        ),
      if (_matchesMode(hasEducation))
        TextField(
          controller: _educationCtrl,
          decoration: InputDecoration(labelText: l10n.voter_education),
        ),
      if (_matchesMode(hasProfession))
        TextField(
          controller: _professionCtrl,
          decoration: InputDecoration(labelText: l10n.voter_profession),
        ),
      if (_matchesMode(hasNagar))
        TextField(
          controller: _nagarCtrl,
          decoration: InputDecoration(labelText: l10n.voter_nagar),
        ),
      if (_matchesMode(hasSociety))
        TextField(
          controller: _societyCtrl,
          decoration: InputDecoration(labelText: l10n.voter_society),
        ),
      if (canManage && _matchesMode(hasHouse))
        TextField(
          controller: _houseCtrl,
          decoration: InputDecoration(labelText: l10n.voter_houseNumber),
        ),
      if (canManage && _matchesMode(hasPart))
        TextField(
          controller: _partCtrl,
          decoration: InputDecoration(labelText: l10n.voter_partNo),
        ),
      if (canManage && _matchesMode(hasSerial))
        TextField(
          controller: _serialCtrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: l10n.voter_serialNo),
        ),
      if (canManage && _matchesMode(hasEpic))
        TextField(
          controller: _epicCtrl,
          decoration: InputDecoration(labelText: l10n.voter_id),
        ),
      if (canManage && _matchesMode(hasAddr))
        TextField(
          controller: _addressCtrl,
          decoration: InputDecoration(labelText: l10n.voter_address),
        ),
      if (_matchesMode(hasFavour))
        AppDropdownField<String>(
          initialValue: _favour,
          labelText: l10n.voter_favourStatus,
          prefixIcon: const Icon(Icons.flag_outlined),
          items: _favourOptions
              .map(
                (o) => DropdownMenuItem(
                  value: o,
                  child: Text(o.isEmpty ? 'Not Set' : o),
                ),
              )
              .toList(),
          onChanged: (val) => setState(() => _favour = val ?? ''),
        ),
      if (_matchesMode(hasRole))
        AppDropdownField<String>(
          initialValue: _role,
          labelText: l10n.voter_roleTag,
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
          onChanged: (val) => setState(() => _role = val ?? ''),
        ),
    ];

    final showVotedChip = isEditOpen
        ? v['has_voted'] == true
        : v['has_voted'] != true;
    final showVisitedChip = isEditOpen ? _isVisited : !_isVisited;
    final showSpecialChip = isEditOpen ? _isSpecial : !_isSpecial;
    final showDeadChip = isEditOpen ? _isDead : !_isDead;
    final statusChips = <Widget>[
      if (showVotedChip)
        FilterChip(
          label: Text(l10n.special_voted),
          selected: _hasVoted,
          onSelected: (val) => setState(() => _hasVoted = val),
        ),
      if (showVisitedChip)
        FilterChip(
          label: Text(l10n.voter_visited),
          selected: _isVisited,
          onSelected: (val) => setState(() => _isVisited = val),
        ),
      if (showSpecialChip)
        FilterChip(
          label: Text(l10n.voter_specialVoter),
          selected: _isSpecial,
          onSelected: (val) => setState(() => _isSpecial = val),
        ),
      if (showDeadChip)
        FilterChip(
          label: Text(l10n.voter_deceased),
          selected: _isDead,
          onSelected: (val) => setState(() => _isDead = val),
        ),
    ];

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
                          [_voter],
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
                    onTap: () async {
                      await context.push(
                        AppRoutes.surveyForm,
                        extra: [_voter],
                      );
                      final id = (_voter['id'] ?? '').toString().trim();
                      if (id.isNotEmpty) {
                        try {
                          final fresh = await ref
                              .read(voterServiceProvider)
                              .getVoterById(id, forceRefresh: true);
                          if (mounted && fresh != null) {
                            final merged = <String, dynamic>{..._voter, ...fresh};
                            setState(() {
                              _voter = merged;
                              _syncFromVoter(merged);
                            });
                            widget.onVoterUpdated?.call(merged);
                          }
                        } catch (_) {}
                      }
                    },
                  ),
                  if (canEdit) ...[
                    _ActionTile(
                      icon: _isSpecial
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      label: _isSpecial
                          ? l10n.voter_removeFromSpecial
                          : l10n.voter_addToSpecial,
                      accent: AppTheme.warningDark,
                      onTap: _togglingSpecial
                          ? null
                          : () => _toggleSpecialStatus(l10n),
                    ),
                    _ActionTile(
                      icon: isEditOpen ? Icons.close_rounded : Icons.edit_rounded,
                      label: l10n.voter_editDetails,
                      accent: AppTheme.primaryDark,
                      onTap: () => setState(() {
                        _syncFromVoter(_voter);
                        _formMode = isEditOpen
                            ? _DetailFormMode.none
                            : _DetailFormMode.editExisting;
                      }),
                    ),
                    _ActionTile(
                      icon: isUpdateOpen
                          ? Icons.close_rounded
                          : Icons.add_circle_outline_rounded,
                      label: l10n.voter_updateDetails,
                      accent: AppTheme.warningDark,
                      onTap: () => setState(() {
                        _syncFromVoter(_voter);
                        _formMode = isUpdateOpen
                            ? _DetailFormMode.none
                            : _DetailFormMode.updateMissing;
                      }),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),

        if (_formMode != _DetailFormMode.none && canEdit) ...[
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isEditOpen
                      ? l10n.voter_editExistingTitle
                      : l10n.voter_updateMissingTitle,
                  style: GoogleFonts.inter(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  isEditOpen
                      ? l10n.voter_editExistingSubtitle
                      : l10n.voter_updateMissingSubtitle,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppTheme.inkMuted,
                  ),
                ),
                if (statusChips.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: statusChips,
                  ),
                ],
                if (formFields.isEmpty && statusChips.isEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    isEditOpen
                        ? l10n.voter_noExistingEditable
                        : l10n.voter_allFieldsFilled,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppTheme.inkMuted,
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 12),
                  for (var i = 0; i < formFields.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    formFields[i],
                  ],
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: _saving ? null : () => _saveEdits(l10n),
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
                    label: Text(_saving ? l10n.voter_saving : l10n.voter_saveChanges),
                  ),
                ],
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
