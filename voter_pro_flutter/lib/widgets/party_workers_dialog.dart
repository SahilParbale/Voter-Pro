import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/providers/voter_provider.dart';
import 'package:voter_pro_flutter/tenant/tenant_provider.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

/// Opens the tenant-scoped `party_workers` CRUD dialog/sheet.
Future<void> showPartyWorkersDialog(BuildContext context, WidgetRef ref) {
  return showDialog<void>(
    context: context,
    builder: (_) => const _PartyWorkersDialog(),
  );
}

class _PartyWorkersDialog extends ConsumerStatefulWidget {
  const _PartyWorkersDialog();

  @override
  ConsumerState<_PartyWorkersDialog> createState() =>
      _PartyWorkersDialogState();
}

class _PartyWorkersDialogState extends ConsumerState<_PartyWorkersDialog> {
  final _nameCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _addrCtrl = TextEditingController();

  List<Map<String, dynamic>> _workers = [];
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mobileCtrl.dispose();
    _areaCtrl.dispose();
    _addrCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({bool forceRefresh = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await ref
          .read(voterServiceProvider)
          .getPartyWorkers(forceRefresh: forceRefresh);
      if (!mounted) return;
      setState(() {
        _workers = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _add() async {
    final name = _nameCtrl.text.trim();
    final mobile = _mobileCtrl.text.trim();
    if (name.isEmpty || mobile.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Name and mobile number are required.'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(voterServiceProvider).addPartyWorker(
            name: name,
            mobile: mobile,
            address: _addrCtrl.text.trim(),
            allocationArea: _areaCtrl.text.trim(),
          );
      _nameCtrl.clear();
      _mobileCtrl.clear();
      _areaCtrl.clear();
      _addrCtrl.clear();
      await _load(forceRefresh: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add worker: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete(String id) async {
    setState(() => _saving = true);
    try {
      await ref.read(voterServiceProvider).deletePartyWorker(id);
      await _load(forceRefresh: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Delete failed: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = ref.watch(activeTenantProvider)?.canEditSurvey ?? true;

    return AlertDialog(
      backgroundColor: AppTheme.lightSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.brand50,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.groups_rounded,
              color: AppTheme.primaryDark,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Party Workers Directory',
              style: GoogleFonts.inter(
                fontSize: 16.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.inkPrimary,
              ),
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (canEdit) ...[
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Worker Name *',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final mobileField = TextField(
                        controller: _mobileCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Mobile *',
                          isDense: true,
                        ),
                      );
                      final areaField = TextField(
                        controller: _areaCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Allocation Area / Booth',
                          isDense: true,
                        ),
                      );
                      if (constraints.maxWidth < 340) {
                        return Column(
                          children: [
                            mobileField,
                            const SizedBox(height: 8),
                            areaField,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: mobileField),
                          const SizedBox(width: 8),
                          Expanded(child: areaField),
                        ],
                      );
                    },
                  ),
                const SizedBox(height: 8),
                TextField(
                  controller: _addrCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Address',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: _saving ? null : _add,
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
                  label: Text(_saving ? 'Adding...' : 'Add Party Worker'),
                ),
                const Divider(height: 22),
              ],
              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_error != null)
                AppErrorState(
                  message: _error!,
                  onRetry: () => _load(forceRefresh: true),
                )
              else if (_workers.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'No party workers recorded yet for this campaign.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppTheme.inkMuted,
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _workers.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final w = _workers[idx];
                      final area = (w['allocation_area'] ?? '').toString();
                      final addr = (w['address'] ?? '').toString();
                      return AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (w['name'] ?? '-').toString(),
                                    style: GoogleFonts.inter(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${w['mobile'] ?? ''}${area.isNotEmpty ? ' • $area' : ''}',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      color: AppTheme.primaryDark,
                                    ),
                                  ),
                                  if (addr.isNotEmpty)
                                    Text(
                                      addr,
                                      style: GoogleFonts.inter(
                                        fontSize: 11.5,
                                        color: AppTheme.inkMuted,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (canEdit)
                              IconButton(
                                tooltip: 'Delete worker',
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppTheme.errorColor,
                                  size: 20,
                                ),
                                onPressed: _saving
                                    ? null
                                    : () => _delete(w['id'].toString()),
                              ),
                          ],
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
      actions: [
        ElevatedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
