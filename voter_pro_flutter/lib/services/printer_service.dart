import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

enum PrinterPaperSize {
  thermal58('58 mm Thermal'),
  thermal80('80 mm Thermal'),
  a4Grid('A4 Slip Sheet');

  final String label;
  const PrinterPaperSize(this.label);
}

final printerServiceProvider = ChangeNotifierProvider<PrinterService>((ref) {
  return PrinterService()..init();
});

/// Cross-platform printer & election slip manager:
/// - Bluetooth ESC/POS thermal printer pairing/printing on Android & iOS
/// - System/USB/Wi-Fi/PDF printing via `printing` on Windows, macOS, Linux, Web & mobile
class PrinterService extends ChangeNotifier {
  static const _kMacKey = 'vp_printer_mac';
  static const _kNameKey = 'vp_printer_name';
  static const _kPaperKey = 'vp_printer_paper';
  static const _kHeaderKey = 'vp_slip_header';
  static const String defaultSlipHeader = 'विधानसभा मतदारसंघ निवडणूक';

  bool _initialized = false;
  bool _isScanning = false;
  bool _isConnecting = false;
  bool _isConnected = false;
  String? _connectedMac;
  String? _connectedName;
  String _slipHeader = defaultSlipHeader;
  PrinterPaperSize _paperSize = PrinterPaperSize.thermal80;
  List<BluetoothInfo> _pairedDevices = const [];
  String? _lastError;

  bool get supportsDirectBluetooth =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);
  bool get isScanning => _isScanning;
  bool get isConnecting => _isConnecting;
  bool get isConnected => _isConnected;
  String? get connectedMac => _connectedMac;
  String? get connectedName => _connectedName;
  String get slipHeader => _slipHeader;
  PrinterPaperSize get paperSize => _paperSize;
  List<BluetoothInfo> get pairedDevices => _pairedDevices;
  String? get lastError => _lastError;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      _connectedMac = prefs.getString(_kMacKey);
      _connectedName = prefs.getString(_kNameKey);
      _slipHeader = prefs.getString(_kHeaderKey) ?? defaultSlipHeader;
      final savedPaper = prefs.getString(_kPaperKey);
      if (savedPaper != null) {
        _paperSize = PrinterPaperSize.values.firstWhere(
          (e) => e.name == savedPaper,
          orElse: () => PrinterPaperSize.thermal80,
        );
      }
      if (supportsDirectBluetooth && _connectedMac != null) {
        final status = await PrintBluetoothThermal.connectionStatus;
        _isConnected = status;
      }
    } catch (_) {
      // Safe no-op in headless unit tests.
    }
    notifyListeners();
  }

  Future<void> setPaperSize(PrinterPaperSize size) async {
    _paperSize = size;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kPaperKey, size.name);
    } catch (_) {}
  }

  Future<void> setSlipHeader(String header) async {
    final cleaned = header.trim().isEmpty ? defaultSlipHeader : header.trim();
    _slipHeader = cleaned;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kHeaderKey, cleaned);
    } catch (_) {}
  }

  Future<bool> _ensureBluetoothPermissions() async {
    if (!supportsDirectBluetooth) return false;
    if (!kIsWeb && Platform.isAndroid) {
      final statuses = await [
        Permission.bluetoothConnect,
        Permission.bluetoothScan,
      ].request();
      final connectOk =
          statuses[Permission.bluetoothConnect]?.isGranted ?? true;
      final scanOk = statuses[Permission.bluetoothScan]?.isGranted ?? true;
      if (!connectOk && !scanOk) {
        final legacy = await Permission.bluetooth.request();
        return legacy.isGranted;
      }
      return true;
    }
    return true;
  }

  Future<void> scanPairedPrinters() async {
    _lastError = null;
    if (!supportsDirectBluetooth) {
      _lastError =
          'Direct Bluetooth ESC/POS pairing is supported on Android & iOS. On Desktop/Web, use System Print dialog.';
      notifyListeners();
      return;
    }

    _isScanning = true;
    notifyListeners();
    try {
      final granted = await _ensureBluetoothPermissions();
      if (!granted) {
        _lastError = 'Bluetooth permission denied.';
        return;
      }
      final enabled = await PrintBluetoothThermal.bluetoothEnabled;
      if (!enabled) {
        _lastError = 'Please enable Bluetooth on your device first.';
        return;
      }
      final list = await PrintBluetoothThermal.pairedBluetooths;
      _pairedDevices = list;
      final status = await PrintBluetoothThermal.connectionStatus;
      _isConnected = status;
    } catch (e) {
      _lastError = e.toString();
    } finally {
      _isScanning = false;
      notifyListeners();
    }
  }

  Future<bool> connectBluetooth(BluetoothInfo device) async {
    _lastError = null;
    _isConnecting = true;
    notifyListeners();
    try {
      if (_isConnected) {
        await PrintBluetoothThermal.disconnect;
      }
      final ok = await PrintBluetoothThermal.connect(
        macPrinterAddress: device.macAdress,
      );
      _isConnected = ok;
      if (ok) {
        _connectedMac = device.macAdress;
        _connectedName = device.name;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_kMacKey, device.macAdress);
        await prefs.setString(_kNameKey, device.name);
      } else {
        _lastError = 'Could not connect to ${device.name}. Ensure printer is powered on.';
      }
      return ok;
    } catch (e) {
      _lastError = e.toString();
      _isConnected = false;
      return false;
    } finally {
      _isConnecting = false;
      notifyListeners();
    }
  }

  Future<void> disconnectBluetooth() async {
    try {
      if (supportsDirectBluetooth) {
        await PrintBluetoothThermal.disconnect;
      }
    } catch (_) {}
    _isConnected = false;
    _connectedMac = null;
    _connectedName = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kMacKey);
      await prefs.remove(_kNameKey);
    } catch (_) {}
    notifyListeners();
  }

  Future<bool> _ensureThermalConnected() async {
    if (!supportsDirectBluetooth) return false;
    try {
      final alive = await PrintBluetoothThermal.connectionStatus;
      if (alive) {
        _isConnected = true;
        return true;
      }
      if (_connectedMac != null && _connectedMac!.isNotEmpty) {
        final reconnected = await PrintBluetoothThermal.connect(
          macPrinterAddress: _connectedMac!,
        );
        _isConnected = reconnected;
        notifyListeners();
        return reconnected;
      }
    } catch (_) {}
    return false;
  }

  /// Prints [voters] either to a connected Bluetooth thermal printer (when active & thermal size selected)
  /// or via the cross-platform OS PDF print dialog (`Printing.layoutPdf`).
  Future<String> printVoterSlips({
    required List<Map<String, dynamic>> voters,
    Map<String, Map<String, dynamic>>? boothLookup,
    String title = 'Election Voter Slip',
    bool forceSystemPrint = false,
  }) async {
    if (voters.isEmpty) {
      throw StateError('No voters selected to print.');
    }

    if (!forceSystemPrint &&
        _paperSize != PrinterPaperSize.a4Grid &&
        await _ensureThermalConnected()) {
      final bytes = await _buildEscPosSlips(voters, boothLookup: boothLookup);
      final ok = await PrintBluetoothThermal.writeBytes(bytes);
      if (ok) {
        return 'Printed ${voters.length} slip(s) to ${_connectedName ?? "Bluetooth Printer"}';
      }
    }

    final pdfBytes = await buildPdfSlips(
      voters: voters,
      boothLookup: boothLookup,
      paperSize: _paperSize,
      headerTitle: _slipHeader,
    );
    final launched = await Printing.layoutPdf(
      name: '${title.replaceAll(' ', '_')}.pdf',
      onLayout: (_) async => pdfBytes,
    );
    return launched ? 'Sent ${voters.length} slip(s) to printer' : 'Print dialog closed';
  }

  /// Generates PDF bytes for previewing, system printing, or sharing [voters] slips.
  Future<Uint8List> buildPdfSlips({
    required List<Map<String, dynamic>> voters,
    PrinterPaperSize? paperSize,
    String? headerTitle,
    Map<String, Map<String, dynamic>>? boothLookup,
  }) =>
      _buildPdfSlips(
        voters: voters,
        paperSize: paperSize ?? _paperSize,
        headerTitle: headerTitle ?? _slipHeader,
        boothLookup: boothLookup,
      );

  Future<void> shareSlipsPdf({
    required List<Map<String, dynamic>> voters,
    Map<String, Map<String, dynamic>>? boothLookup,
    String title = 'Election_Voter_Slip',
  }) async {
    final pdfBytes = await buildPdfSlips(
      voters: voters,
      boothLookup: boothLookup,
    );
    await Printing.sharePdf(
      bytes: pdfBytes,
      filename: '${title.replaceAll(' ', '_')}.pdf',
    );
  }

  Future<String> printTestSlip() async {
    final sample = <Map<String, dynamic>>[
      {
        'ac_no': '101',
        'part_no': '12',
        'slnoinpart': '245',
        'applicant_full_name': 'रामेश्वर पाटील',
        'applicant_full_name_l1': 'Rameshwar Patil',
        'epic_number': 'ABC1234567',
        'age': 38,
        'gender': 'M',
        'house_number': '14-B',
        'booth_address': 'Z.P. Primary School, Room No. 2',
        'booth_address_l1': 'Z.P. Primary School, Room No. 2',
      },
    ];
    return printVoterSlips(voters: sample, title: 'VoterPro_Test_Slip');
  }

  static String _asciiSafe(String raw) {
    final cleaned = raw
        .replaceAll(RegExp(r'[^\x20-\x7E]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return cleaned.isEmpty ? '-' : cleaned;
  }

  static Map<String, String> resolveSlipFields(
    Map<String, dynamic> voter, {
    Map<String, Map<String, dynamic>>? boothLookup,
  }) {
    final part = (voter['part_no'] ?? '').toString().trim();
    final boothRow = boothLookup != null ? boothLookup[part] : null;
    final acNo = (voter['ac_no'] ?? boothRow?['ac_no'] ?? '').toString().trim();
    final srNo = (voter['slnoinpart'] ?? '').toString().trim();
    final epic = (voter['epic_number'] ?? voter['voter_id'] ?? '').toString().trim();
    final age = (voter['age'] ?? '').toString().trim();
    final house = (voter['house_number'] ?? '').toString().trim();
    final nameLocal = (voter['applicant_full_name'] ??
            voter['applicant_full_name_l1'] ??
            'Voter')
        .toString()
        .trim();
    final nameEn = (voter['applicant_full_name_l1'] ??
            voter['applicant_full_name_en'] ??
            voter['applicant_full_name'] ??
            'Voter')
        .toString()
        .trim();
    final boothLocal = (voter['booth_address'] ??
            voter['booth_address_l1'] ??
            boothRow?['booth_address'] ??
            boothRow?['booth_address_l1'] ??
            voter['v_address'] ??
            '')
        .toString()
        .trim();
    final boothEn = (voter['booth_address_l1'] ??
            boothRow?['booth_address_l1'] ??
            boothLocal)
        .toString()
        .trim();
    return {
      'ac_no': acNo,
      'part_no': part,
      'sr_no': srNo,
      'epic': epic,
      'age': age,
      'house': house,
      'name_local': nameLocal,
      'name_en': nameEn,
      'booth_local': boothLocal,
      'booth_en': boothEn,
    };
  }

  Future<List<int>> _buildEscPosSlips(
    List<Map<String, dynamic>> voters, {
    Map<String, Map<String, dynamic>>? boothLookup,
  }) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(
      _paperSize == PrinterPaperSize.thermal58
          ? PaperSize.mm58
          : PaperSize.mm80,
      profile,
    );
    final List<int> bytes = [];
    final asciiHeader = _asciiSafe(_slipHeader) == '-'
        ? 'ELECTION VOTER SLIP'
        : _asciiSafe(_slipHeader);

    for (final voter in voters) {
      final f = resolveSlipFields(voter, boothLookup: boothLookup);
      final boothDisplay = [
        if (f['ac_no']!.isNotEmpty) f['ac_no']!,
        if (f['part_no']!.isNotEmpty) f['part_no']!,
      ].join('-');

      bytes.addAll(generator.text(
        asciiHeader,
        styles: const PosStyles(
          align: PosAlign.center,
          bold: true,
          height: PosTextSize.size1,
        ),
      ));
      bytes.addAll(generator.hr());
      bytes.addAll(generator.text('Booth No : ${_asciiSafe(boothDisplay)}'));
      bytes.addAll(generator.text('Sr. No   : ${_asciiSafe(f['sr_no']!)}'));
      bytes.addAll(generator.text(
        'Name     : ${_asciiSafe(f['name_en']!)}',
        styles: const PosStyles(bold: true),
      ));
      if (f['age']!.isNotEmpty) {
        bytes.addAll(generator.text('Age      : ${_asciiSafe(f['age']!)}'));
      }
      bytes.addAll(generator.text('Card No  : ${_asciiSafe(f['epic']!)}'));
      if (f['house']!.isNotEmpty) {
        bytes.addAll(generator.text('House No : ${_asciiSafe(f['house']!)}'));
      }
      if (f['booth_en']!.isNotEmpty) {
        bytes.addAll(generator.text('Center   : ${_asciiSafe(f['booth_en']!)}'));
      }
      bytes.addAll(generator.hr());
      bytes.addAll(generator.feed(2));
    }
    bytes.addAll(generator.cut());
    return bytes;
  }

  Future<Uint8List> _buildPdfSlips({
    required List<Map<String, dynamic>> voters,
    required PrinterPaperSize paperSize,
    required String headerTitle,
    Map<String, Map<String, dynamic>>? boothLookup,
  }) async {
    pw.Font? regularFont;
    pw.Font? boldFont;
    try {
      regularFont = await PdfGoogleFonts.notoSansDevanagariRegular();
      boldFont = await PdfGoogleFonts.notoSansDevanagariBold();
    } catch (_) {
      // Offline fallback to default Helvetica (ASCII/Latin fields remain intact)
    }

    final doc = pw.Document(
      theme: (regularFont != null && boldFont != null)
          ? pw.ThemeData.withFont(base: regularFont, bold: boldFont)
          : null,
    );

    final bool hasUnicodeFont = regularFont != null;

    pw.Widget buildSlipCard(Map<String, dynamic> voter) {
      final f = resolveSlipFields(voter, boothLookup: boothLookup);
      final boothLabel = [
        if (f['ac_no']!.isNotEmpty) f['ac_no']!,
        if (f['part_no']!.isNotEmpty) f['part_no']!,
      ].join('-');

      final displayHeader = hasUnicodeFont
          ? headerTitle
          : (_asciiSafe(headerTitle) == '-' ? 'ELECTION VOTER SLIP' : _asciiSafe(headerTitle));
      final displayName =
          hasUnicodeFont ? f['name_local']! : _asciiSafe(f['name_en']!);
      final displayBooth =
          hasUnicodeFont ? f['booth_local']! : _asciiSafe(f['booth_en']!);

      pw.Widget line(String k, String v, {bool bold = false}) {
        if (v.trim().isEmpty || v == '-') return pw.SizedBox.shrink();
        return pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(
                width: 72,
                child: pw.Text(
                  k,
                  style: pw.TextStyle(
                    fontSize: 9.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Expanded(
                child: pw.Text(
                  v,
                  style: pw.TextStyle(
                    fontSize: 9.5,
                    fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
        );
      }

      return pw.Container(
        padding: const pw.EdgeInsets.all(10),
        margin: const pw.EdgeInsets.only(bottom: 8),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey600, width: 0.8),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            pw.Text(
              displayHeader,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                fontSize: 10.5,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.Divider(height: 8, thickness: 0.6),
            line(hasUnicodeFont ? 'बूथ नं :' : 'Booth No :', boothLabel),
            line(hasUnicodeFont ? 'अनु क्र. :' : 'Sr. No :', f['sr_no']!),
            line(hasUnicodeFont ? 'नाव :' : 'Name :', displayName, bold: true),
            if (f['age']!.isNotEmpty)
              line(hasUnicodeFont ? 'वय :' : 'Age :', f['age']!),
            line(hasUnicodeFont ? 'कार्ड नं :' : 'EPIC :', f['epic']!),
            if (f['house']!.isNotEmpty)
              line(hasUnicodeFont ? 'घर नं :' : 'House :', f['house']!),
            if (displayBooth.isNotEmpty)
              line(hasUnicodeFont ? 'केंद्र :' : 'Center :', displayBooth),
          ],
        ),
      );
    }

    if (paperSize == PrinterPaperSize.a4Grid) {
      // 6 slips per A4 page (2 columns x 3 rows)
      for (var i = 0; i < voters.length; i += 6) {
        final chunk = voters.skip(i).take(6).toList();
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(20),
            build: (_) => pw.Wrap(
              spacing: 12,
              runSpacing: 10,
              children: chunk
                  .map(
                    (v) => pw.SizedBox(
                      width: (PdfPageFormat.a4.width - 52) / 2,
                      child: buildSlipCard(v),
                    ),
                  )
                  .toList(),
            ),
          ),
        );
      }
    } else {
      final pageFmt = paperSize == PrinterPaperSize.thermal58
          ? PdfPageFormat.roll57
          : PdfPageFormat.roll80;
      for (final v in voters) {
        doc.addPage(
          pw.Page(
            pageFormat: pageFmt,
            margin: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            build: (_) => buildSlipCard(v),
          ),
        );
      }
    }

    return doc.save();
  }

  /// Builds WhatsApp/SMS formatted polling slip text for 1 or more voters.
  String buildSlipMessage(
    List<Map<String, dynamic>> voters, {
    Map<String, Map<String, dynamic>>? boothLookup,
  }) {
    return voters.map((voter) {
      final f = resolveSlipFields(voter, boothLookup: boothLookup);
      final boothDisplay = [
        if (f['ac_no']!.isNotEmpty) f['ac_no']!,
        if (f['part_no']!.isNotEmpty) f['part_no']!,
      ].join('-');
      return [
        _slipHeader,
        '------------------------------------',
        if (boothDisplay.isNotEmpty) '*बूथ नं* : $boothDisplay',
        if (f['sr_no']!.isNotEmpty) '*अनु क्र.* : ${f['sr_no']}',
        '*नाव* : ${f['name_local']}',
        if (f['age']!.isNotEmpty) '*वय* : ${f['age']}',
        if (f['epic']!.isNotEmpty) '*कार्ड नं* : ${f['epic']}',
        if (f['booth_local']!.isNotEmpty) '*मतदान केंद्र* : ${f['booth_local']}',
      ].join('\n');
    }).join('\n\n');
  }

  Future<void> shareSlipsWhatsApp(
    List<Map<String, dynamic>> voters, {
    String? phoneNumber,
    Map<String, Map<String, dynamic>>? boothLookup,
  }) async {
    final text = buildSlipMessage(voters, boothLookup: boothLookup);
    final digits = (phoneNumber ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isNotEmpty) {
      final cleanPhone = digits.length == 10 ? '91$digits' : digits;
      final uri = Uri.parse(
        'https://wa.me/$cleanPhone?text=${Uri.encodeComponent(text)}',
      );
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
    }
    await Share.share(text);
  }

  Future<bool> launchSms(String phoneNumber, String body) async {
    final clean = phoneNumber.trim();
    final uri = Uri.parse('sms:$clean?body=${Uri.encodeComponent(body)}');
    if (await canLaunchUrl(uri)) {
      return launchUrl(uri);
    }
    await Share.share(body);
    return false;
  }

  Future<bool> launchPhoneCall(String phoneNumber) async {
    final clean = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
    if (clean.isEmpty) return false;
    final uri = Uri(scheme: 'tel', path: clean);
    if (await canLaunchUrl(uri)) {
      return launchUrl(uri);
    }
    return false;
  }

  Future<bool> launchBoothMap(String query) async {
    final q = query.trim();
    if (q.isEmpty) return false;
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(q)}',
    );
    if (await canLaunchUrl(uri)) {
      return launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    return false;
  }
}
