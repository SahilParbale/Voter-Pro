import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/services/printer_service.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

/// Compact printer status & quick-connect pill button for headers and toolbars.
class PrinterStatusButton extends ConsumerWidget {
  final bool darkSurface;
  final bool compact;

  const PrinterStatusButton({
    super.key,
    this.darkSurface = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final printer = ref.watch(printerServiceProvider);
    final isBt = printer.isConnected && printer.connectedName != null;
    final label = isBt
        ? printer.connectedName!
        : (compact ? 'Printer' : 'Connect Printer');

    if (darkSurface) {
      return Material(
        color: isBt
            ? AppTheme.successColor.withValues(alpha: 0.25)
            : Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => showPrinterConnectionSheet(context, ref),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isBt ? Icons.bluetooth_connected_rounded : Icons.print_rounded,
                  size: 16,
                  color: Colors.white,
                ),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 110),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return OutlinedButton.icon(
      onPressed: () => showPrinterConnectionSheet(context, ref),
      icon: Icon(
        isBt ? Icons.bluetooth_connected_rounded : Icons.print_outlined,
        size: 17,
        color: isBt ? AppTheme.successColor : AppTheme.primaryDark,
      ),
      label: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 130),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: isBt ? AppTheme.successColor : AppTheme.primaryDark,
        side: BorderSide(
          color: isBt ? AppTheme.successColor : AppTheme.brand200,
        ),
        backgroundColor: isBt
            ? AppTheme.successColor.withValues(alpha: 0.08)
            : AppTheme.lightSurface,
      ),
    );
  }
}

/// Opens the in-app Print Preview dialog before sending [voters] slips to
/// Bluetooth thermal printer, System/PDF print dialog, or PDF share.
Future<void> showSlipPrintPreview(
  BuildContext context,
  WidgetRef ref, {
  required List<Map<String, dynamic>> voters,
  Map<String, Map<String, dynamic>>? boothLookup,
  String title = 'Election Voter Slip',
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _SlipPrintPreviewDialog(
      voters: voters,
      boothLookup: boothLookup,
      title: title,
    ),
  );
}

class _SlipPrintPreviewDialog extends ConsumerStatefulWidget {
  final List<Map<String, dynamic>> voters;
  final Map<String, Map<String, dynamic>>? boothLookup;
  final String title;

  const _SlipPrintPreviewDialog({
    required this.voters,
    this.boothLookup,
    required this.title,
  });

  @override
  ConsumerState<_SlipPrintPreviewDialog> createState() =>
      _SlipPrintPreviewDialogState();
}

class _SlipPrintPreviewDialogState
    extends ConsumerState<_SlipPrintPreviewDialog> {
  bool _busy = false;

  Future<void> _executePrint({bool forceSystemPrint = false}) async {
    setState(() => _busy = true);
    try {
      final msg = await ref.read(printerServiceProvider).printVoterSlips(
            voters: widget.voters,
            boothLookup: widget.boothLookup,
            title: widget.title,
            forceSystemPrint: forceSystemPrint,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppTheme.successColor),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Print error: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final printer = ref.watch(printerServiceProvider);
    final canUseBluetooth =
        printer.isConnected && printer.paperSize != PrinterPaperSize.a4Grid;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compactHeader = screenWidth < 520;

    return Dialog(
      backgroundColor: AppTheme.lightSurface,
      insetPadding: EdgeInsets.all(screenWidth < 460 ? 8 : 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 780),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 10, 10),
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
                          Icons.preview_rounded,
                          color: AppTheme.primaryDark,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Print Preview (${widget.voters.length} slip${widget.voters.length == 1 ? '' : 's'})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.inkPrimary,
                              ),
                            ),
                            Text(
                              printer.slipHeader,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: AppTheme.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!compactHeader) ...[
                        SizedBox(
                          width: 158,
                          child: AppDropdown<PrinterPaperSize>(
                            value: printer.paperSize,
                            height: 38,
                            items: PrinterPaperSize.values
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(
                                      s.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) printer.setPaperSize(v);
                            },
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  if (compactHeader) ...[
                    const SizedBox(height: 8),
                    AppDropdown<PrinterPaperSize>(
                      value: printer.paperSize,
                      height: 38,
                      items: PrinterPaperSize.values
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text(
                                s.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) printer.setPaperSize(v);
                      },
                    ),
                  ],
                ],
              ),
            ),
            const Divider(height: 1),

            // Instant Native Paper-Sheet Slip Preview (Web, Desktop & Mobile safe)
            Expanded(
              child: Container(
                color: AppTheme.lightBg,
                child: _SlipPreviewCanvas(
                  voters: widget.voters,
                  boothLookup: widget.boothLookup,
                  paperSize: printer.paperSize,
                  headerTitle: printer.slipHeader,
                ),
              ),
            ),
            const Divider(height: 1),

            // Footer Actions
            Padding(
              padding: const EdgeInsets.all(14),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const PrinterStatusButton(compact: true),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _busy
                            ? null
                            : () async {
                                setState(() => _busy = true);
                                try {
                                  await ref.read(printerServiceProvider).shareSlipsPdf(
                                        voters: widget.voters,
                                        boothLookup: widget.boothLookup,
                                        title: widget.title,
                                      );
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('PDF share error: $e'),
                                        backgroundColor: AppTheme.errorColor,
                                      ),
                                    );
                                  }
                                } finally {
                                  if (mounted) setState(() => _busy = false);
                                }
                              },
                        icon: const Icon(Icons.share_rounded, size: 17),
                        label: const Text('Share PDF'),
                      ),
                      if (canUseBluetooth)
                        OutlinedButton.icon(
                          onPressed: _busy
                              ? null
                              : () => _executePrint(forceSystemPrint: true),
                          icon: const Icon(Icons.picture_as_pdf_outlined, size: 17),
                          label: const Text('System / PDF Print'),
                        ),
                      ElevatedButton.icon(
                        onPressed: _busy ? null : () => _executePrint(),
                        icon: _busy
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                canUseBluetooth
                                    ? Icons.bluetooth_connected_rounded
                                    : Icons.print_rounded,
                                size: 18,
                              ),
                        label: Text(
                          canUseBluetooth ? 'Print Thermal' : 'Print Now',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlipPreviewCanvas extends StatelessWidget {
  final List<Map<String, dynamic>> voters;
  final Map<String, Map<String, dynamic>>? boothLookup;
  final PrinterPaperSize paperSize;
  final String headerTitle;

  const _SlipPreviewCanvas({
    required this.voters,
    required this.boothLookup,
    required this.paperSize,
    required this.headerTitle,
  });

  @override
  Widget build(BuildContext context) {
    final isA4 = paperSize == PrinterPaperSize.a4Grid;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxAvail = (constraints.maxWidth - 24).clamp(220.0, 620.0);
        final sheetWidth = switch (paperSize) {
          PrinterPaperSize.thermal58 => maxAvail < 240.0 ? maxAvail : 240.0,
          PrinterPaperSize.thermal80 => maxAvail < 320.0 ? maxAvail : 320.0,
          PrinterPaperSize.a4Grid => maxAvail,
        };
        final sheetPadding = isA4 ? (sheetWidth < 420 ? 12.0 : 18.0) : 12.0;
        final a4Cols = sheetWidth >= 480 ? 2 : 1;
        final a4CardWidth = a4Cols == 2
            ? (sheetWidth - (sheetPadding * 2) - 12) / 2
            : sheetWidth - (sheetPadding * 2);

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          child: Center(
            child: Container(
              width: sheetWidth,
              padding: EdgeInsets.all(sheetPadding),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.lightBorder),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.07),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: isA4
                  ? Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: voters
                          .map(
                            (v) => SizedBox(
                              width: a4CardWidth,
                              child: _SlipPaperCard(
                                voter: v,
                                boothLookup: boothLookup,
                                headerTitle: headerTitle,
                                compact: false,
                              ),
                            ),
                          )
                          .toList(),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: voters.asMap().entries.map((entry) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _SlipPaperCard(
                              voter: entry.value,
                              boothLookup: boothLookup,
                              headerTitle: headerTitle,
                              compact: paperSize == PrinterPaperSize.thermal58,
                            ),
                            if (entry.key < voters.length - 1)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.content_cut_rounded,
                                      size: 13,
                                      color: AppTheme.inkMuted,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Divider(
                                        color: Colors.grey.shade400,
                                        thickness: 1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        );
                      }).toList(),
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _SlipPaperCard extends StatelessWidget {
  final Map<String, dynamic> voter;
  final Map<String, Map<String, dynamic>>? boothLookup;
  final String headerTitle;
  final bool compact;

  const _SlipPaperCard({
    required this.voter,
    required this.boothLookup,
    required this.headerTitle,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final f = PrinterService.resolveSlipFields(voter, boothLookup: boothLookup);
    final boothLabel = [
      if (f['ac_no']!.isNotEmpty) f['ac_no']!,
      if (f['part_no']!.isNotEmpty) f['part_no']!,
    ].join('-');
    final fontSize = compact ? 11.0 : 12.0;

    Widget row(String k, String v, {bool bold = false}) {
      if (v.trim().isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: compact ? 64 : 76,
              child: Text(
                k,
                style: GoogleFonts.inter(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.inkPrimary,
                ),
              ),
            ),
            Expanded(
              child: Text(
                v,
                style: GoogleFonts.inter(
                  fontSize: fontSize,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                  color: AppTheme.inkPrimary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: EdgeInsets.all(compact ? 10 : 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.grey.shade500, width: 0.9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            headerTitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: compact ? 11.5 : 12.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.inkPrimary,
            ),
          ),
          const Divider(height: 10, thickness: 0.8),
          row('बूथ नं :', boothLabel),
          row('अनु क्र. :', f['sr_no']!),
          row('नाव :', f['name_local']!, bold: true),
          if (f['age']!.isNotEmpty) row('वय :', f['age']!),
          row('कार्ड नं :', f['epic']!),
          if (f['house']!.isNotEmpty) row('घर नं :', f['house']!),
          if (f['booth_local']!.isNotEmpty) row('केंद्र :', f['booth_local']!),
        ],
      ),
    );
  }
}

/// Opens the Connect Printer & Paper Format modal sheet/dialog.
Future<void> showPrinterConnectionSheet(BuildContext context, WidgetRef ref) {
  return showDialog<void>(
    context: context,
    builder: (_) => const _PrinterConnectionDialog(),
  );
}

class _PrinterConnectionDialog extends ConsumerStatefulWidget {
  const _PrinterConnectionDialog();

  @override
  ConsumerState<_PrinterConnectionDialog> createState() =>
      _PrinterConnectionDialogState();
}

class _PrinterConnectionDialogState
    extends ConsumerState<_PrinterConnectionDialog> {
  late final TextEditingController _headerCtrl;
  bool _testingPrint = false;

  @override
  void initState() {
    super.initState();
    final printer = ref.read(printerServiceProvider);
    _headerCtrl = TextEditingController(text: printer.slipHeader);
    if (printer.supportsDirectBluetooth && printer.pairedDevices.isEmpty) {
      Future.microtask(() => printer.scanPairedPrinters());
    }
  }

  @override
  void dispose() {
    _headerCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleTestPrint() async {
    setState(() => _testingPrint = true);
    try {
      final msg = await ref.read(printerServiceProvider).printTestSlip();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: AppTheme.successColor,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Test print failed: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    } finally {
      if (mounted) setState(() => _testingPrint = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final printer = ref.watch(printerServiceProvider);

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
              Icons.print_rounded,
              color: AppTheme.primaryDark,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Connect Printer & Slip Setup',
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
        constraints: const BoxConstraints(maxWidth: 440),
        child: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Connection status card
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: printer.isConnected
                      ? AppTheme.successColor.withValues(alpha: 0.08)
                      : AppTheme.brand50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: printer.isConnected
                        ? AppTheme.successColor.withValues(alpha: 0.4)
                        : AppTheme.brand200,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      printer.isConnected
                          ? Icons.bluetooth_connected_rounded
                          : Icons.print_outlined,
                      color: printer.isConnected
                          ? AppTheme.successColor
                          : AppTheme.primaryDark,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            printer.isConnected
                                ? 'Connected: ${printer.connectedName ?? "Bluetooth Printer"}'
                                : (printer.supportsDirectBluetooth
                                    ? 'System PDF Print Active (or pair Bluetooth below)'
                                    : 'OS System Printer Active (USB / Wi-Fi / Bluetooth)'),
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.inkPrimary,
                            ),
                          ),
                          if (printer.connectedMac != null)
                            Text(
                              printer.connectedMac!,
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                color: AppTheme.inkMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (printer.isConnected)
                      TextButton(
                        onPressed: printer.disconnectBluetooth,
                        child: const Text('Disconnect'),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              Text(
                'Paper / Slip Format',
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.inkSecondary,
                ),
              ),
              const SizedBox(height: 6),
              AppDropdown<PrinterPaperSize>(
                value: printer.paperSize,
                prefixIcon: const Icon(Icons.receipt_long_rounded),
                items: PrinterPaperSize.values
                    .map(
                      (s) => DropdownMenuItem(
                        value: s,
                        child: Text(s.label),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) printer.setPaperSize(v);
                },
              ),
              const SizedBox(height: 14),

              TextField(
                controller: _headerCtrl,
                decoration: InputDecoration(
                  labelText: 'Slip Header Title',
                  hintText: PrinterService.defaultSlipHeader,
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.check_rounded, color: AppTheme.primaryDark),
                    tooltip: 'Save header',
                    onPressed: () {
                      printer.setSlipHeader(_headerCtrl.text);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Slip header saved')),
                      );
                    },
                  ),
                ),
                onSubmitted: printer.setSlipHeader,
              ),

              if (printer.supportsDirectBluetooth) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Paired Bluetooth Printers',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.inkSecondary,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: printer.isScanning ? null : printer.scanPairedPrinters,
                      icon: printer.isScanning
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Scan'),
                    ),
                  ],
                ),
                if (printer.lastError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      printer.lastError!,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppTheme.errorColor,
                      ),
                    ),
                  ),
                if (printer.pairedDevices.isEmpty && !printer.isScanning)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceSubtle,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.lightBorder),
                    ),
                    child: Text(
                      'No paired Bluetooth printers found. Pair your 58mm/80mm thermal printer in Android Bluetooth settings first, then tap Scan.',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppTheme.inkMuted,
                      ),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 190),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: printer.pairedDevices.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (ctx, idx) {
                        final dev = printer.pairedDevices[idx];
                        final active =
                            printer.isConnected && printer.connectedMac == dev.macAdress;
                        return ListTile(
                          dense: true,
                          tileColor: active ? AppTheme.brand50 : AppTheme.surfaceSubtle,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(
                              color: active ? AppTheme.primaryColor : AppTheme.lightBorder,
                            ),
                          ),
                          leading: Icon(
                            Icons.print_rounded,
                            color: active ? AppTheme.successColor : AppTheme.primaryDark,
                          ),
                          title: Text(
                            dev.name.isEmpty ? 'Unknown Printer' : dev.name,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            dev.macAdress,
                            style: GoogleFonts.inter(fontSize: 11.5),
                          ),
                          trailing: ElevatedButton(
                            onPressed: printer.isConnecting
                                ? null
                                : () => active
                                    ? printer.disconnectBluetooth()
                                    : printer.connectBluetooth(dev),
                            child: Text(active ? 'Connected' : 'Connect'),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ],
          ),
        ),
        ),
      ),
      actions: [
        OutlinedButton.icon(
          onPressed: _testingPrint ? null : _handleTestPrint,
          icon: _testingPrint
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.print_outlined, size: 17),
          label: const Text('Test Print'),
        ),
        ElevatedButton(
          onPressed: () {
            printer.setSlipHeader(_headerCtrl.text);
            Navigator.pop(context);
          },
          child: const Text('Done'),
        ),
      ],
    );
  }
}
