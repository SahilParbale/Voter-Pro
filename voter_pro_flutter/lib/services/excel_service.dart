import 'dart:io';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';

/// Cross-platform Excel export & import helpers backed by `excel` + `file_picker` + `share_plus`.
class ExcelService {
  ExcelService._();

  static Future<String> _saveOrShareBytes(
    List<int> bytes,
    String defaultFileName,
  ) async {
    if (kIsWeb) {
      await FilePicker.saveFile(
        dialogTitle: 'Save Excel File',
        fileName: defaultFileName,
        type: FileType.custom,
        allowedExtensions: const ['xlsx'],
        bytes: Uint8List.fromList(bytes),
      );
      return 'Downloaded $defaultFileName';
    }

    if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
      final path = await FilePicker.saveFile(
        dialogTitle: 'Save Excel File',
        fileName: defaultFileName,
        type: FileType.custom,
        allowedExtensions: const ['xlsx'],
      );
      if (path == null) return 'Export cancelled';
      final file = File(path.endsWith('.xlsx') ? path : '$path.xlsx');
      await file.writeAsBytes(bytes, flush: true);
      return 'Saved to ${file.path}';
    }

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$defaultFileName');
    await file.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles([XFile(file.path)], text: defaultFileName);
    return 'Exported $defaultFileName';
  }

  static Future<String> exportVoters(
    List<Map<String, dynamic>> voters, {
    String prefix = 'voters_export',
  }) async {
    if (voters.isEmpty) {
      throw StateError('No voter records available to export.');
    }
    final excel = Excel.createExcel();
    if (excel.tables.containsKey('Sheet1')) {
      excel.rename('Sheet1', 'Voters');
    }
    final sheet = excel['Voters'];
    excel.setDefaultSheet('Voters');

    const headers = [
      'SLNOINPART',
      'EPIC_NUMBER',
      'NAME',
      'NAME_ENG',
      'AGE',
      'GENDER',
      'AC_NO',
      'PART_NO',
      'HOUSE_NUMBER',
      'MOBILE_NUMBER',
      'CASTE',
      'EDUCATION',
      'PROFESSION',
      'FAVOR_STATUS',
      'HAS_VOTED',
      'ADDRESS',
      'BOOTH_ADDRESS',
    ];
    sheet.appendRow(headers.map((h) => TextCellValue(h)).toList());

    for (final v in voters) {
      sheet.appendRow([
        TextCellValue((v['slnoinpart'] ?? '').toString()),
        TextCellValue((v['epic_number'] ?? v['voter_id'] ?? '').toString()),
        TextCellValue((v['applicant_full_name'] ?? '').toString()),
        TextCellValue((v['applicant_full_name_l1'] ?? '').toString()),
        TextCellValue((v['age'] ?? '').toString()),
        TextCellValue((v['gender'] ?? '').toString()),
        TextCellValue((v['ac_no'] ?? '').toString()),
        TextCellValue((v['part_no'] ?? '').toString()),
        TextCellValue((v['house_number'] ?? '').toString()),
        TextCellValue((v['mobile_number'] ?? v['mobile_no'] ?? '').toString()),
        TextCellValue((v['caste'] ?? v['caste_name'] ?? '').toString()),
        TextCellValue((v['education'] ?? '').toString()),
        TextCellValue((v['profession'] ?? '').toString()),
        TextCellValue((v['favor_status'] ?? '').toString()),
        TextCellValue((v['has_voted'] == true || v['favor_status'] == 'voted') ? 'Yes' : 'No'),
        TextCellValue((v['v_address'] ?? v['v_address_l1'] ?? '').toString()),
        TextCellValue((v['booth_address'] ?? v['booth_address_l1'] ?? '').toString()),
      ]);
    }

    final bytes = excel.encode();
    if (bytes == null) throw StateError('Failed to encode Excel file.');
    final ts = DateTime.now().millisecondsSinceEpoch;
    return _saveOrShareBytes(bytes, '${prefix}_$ts.xlsx');
  }

  static Future<String> exportStatistics({
    required Map<String, dynamic> stats,
    required List<Map<String, dynamic>> favourCounts,
    required Map<String, dynamic> boothStats,
  }) async {
    final excel = Excel.createExcel();
    if (excel.tables.containsKey('Sheet1')) {
      excel.rename('Sheet1', 'Overview');
    }
    final overview = excel['Overview'];
    excel.setDefaultSheet('Overview');

    overview.appendRow([TextCellValue('Metric'), TextCellValue('Value')]);
    overview.appendRow([
      TextCellValue('Total Voters'),
      IntCellValue((stats['total'] as num?)?.toInt() ?? 0),
    ]);
    overview.appendRow([
      TextCellValue('Total Booths'),
      IntCellValue((stats['booths'] as num?)?.toInt() ?? 0),
    ]);
    overview.appendRow([
      TextCellValue('Voted Count'),
      IntCellValue((boothStats['voted_count'] as num?)?.toInt() ?? 0),
    ]);
    overview.appendRow([
      TextCellValue('Pending Count'),
      IntCellValue((boothStats['pending_count'] as num?)?.toInt() ?? 0),
    ]);

    final genderMap = stats['gender'] is Map ? stats['gender'] as Map : const {};
    for (final entry in genderMap.entries) {
      overview.appendRow([
        TextCellValue('Gender - ${entry.key}'),
        IntCellValue((entry.value as num?)?.toInt() ?? 0),
      ]);
    }

    final ageSheet = excel['Age Groups'];
    ageSheet.appendRow([TextCellValue('Age Range'), TextCellValue('Count')]);
    final ageMap = stats['ageGroups'] is Map ? stats['ageGroups'] as Map : const {};
    for (final entry in ageMap.entries) {
      ageSheet.appendRow([
        TextCellValue(entry.key.toString()),
        IntCellValue((entry.value as num?)?.toInt() ?? 0),
      ]);
    }

    final favourSheet = excel['Favour Breakdown'];
    favourSheet.appendRow([TextCellValue('Favour / Party'), TextCellValue('Voters')]);
    for (final row in favourCounts) {
      favourSheet.appendRow([
        TextCellValue((row['label'] ?? 'Unassigned').toString()),
        IntCellValue((row['voter_count'] as num?)?.toInt() ?? 0),
      ]);
    }

    final bytes = excel.encode();
    if (bytes == null) throw StateError('Failed to encode statistics Excel.');
    final ts = DateTime.now().millisecondsSinceEpoch;
    return _saveOrShareBytes(bytes, 'voter_statistics_$ts.xlsx');
  }

  /// Picks an `.xlsx` file, maps standard Election Commission / VoterPro columns,
  /// and inserts records into Supabase scoped to the active tenant.
  static Future<int?> pickAndImportVoters(VoterService service) async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['xlsx'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final picked = result.files.single;
    final bytes = picked.bytes ??
        (picked.path != null ? await File(picked.path!).readAsBytes() : null);
    if (bytes == null || bytes.isEmpty) {
      throw StateError('Selected Excel file is empty or unreadable.');
    }

    final excel = Excel.decodeBytes(bytes);
    if (excel.tables.isEmpty) {
      throw StateError('No sheets found inside workbook.');
    }
    final sheet = excel.tables.values.first;
    if (sheet.rows.length < 2) return 0;

    final headerRow = sheet.rows.first;
    final Map<String, int> colIndex = {};
    for (var i = 0; i < headerRow.length; i++) {
      final raw = headerRow[i]?.value?.toString().trim().toUpperCase() ?? '';
      if (raw.isNotEmpty) colIndex[raw] = i;
    }

    String? cellStr(List<Data?> row, String key) {
      final idx = colIndex[key];
      if (idx == null || idx >= row.length) return null;
      final val = row[idx]?.value?.toString().trim();
      return (val == null || val.isEmpty || val == 'null') ? null : val;
    }

    int? cellInt(List<Data?> row, String key) {
      final s = cellStr(row, key);
      if (s == null) return null;
      return int.tryParse(s) ?? double.tryParse(s)?.round();
    }

    final mapped = <Map<String, dynamic>>[];
    for (var r = 1; r < sheet.rows.length; r++) {
      final row = sheet.rows[r];
      if (row.every((c) => c?.value == null || c!.value.toString().trim().isEmpty)) {
        continue;
      }
      mapped.add({
        'ac_no': cellStr(row, 'AC_NO'),
        'part_no': cellStr(row, 'PART_NO'),
        'slnoinpart': cellInt(row, 'SLNOINPART'),
        'section_no': cellStr(row, 'SECTION_NO'),
        'house_number': cellStr(row, 'HOUSE_NUMBER'),
        'applicant_full_name_l1': cellStr(row, 'APPLICANT_FULL_NAME_L1'),
        'applicant_full_name': cellStr(row, 'APPLICANT_FULL_NAME'),
        'applicant_first_name_l1': cellStr(row, 'APPLICANT_FIRST_NAME_L1'),
        'applicant_first_name': cellStr(row, 'APPLICANT_FIRST_NAME'),
        'applicant_last_name_l1': cellStr(row, 'APPLICANT_LAST_NAME_L1'),
        'applicant_last_name': cellStr(row, 'APPLICANT_LAST_NAME'),
        'age': cellInt(row, 'AGE'),
        'gender': cellStr(row, 'GENDER'),
        'relation_type': cellStr(row, 'RELATION_TYPE'),
        'relation_full_name_l1': cellStr(row, 'RELATION_FULL_NAME_L1'),
        'relation_full_name': cellStr(row, 'RELATION_FULL_NAME'),
        'relation_last_name_l1': cellStr(row, 'RELATION_LAST_NAME_L1'),
        'epic_number': cellStr(row, 'EPIC_NUMBER'),
        'v_address_l1': cellStr(row, 'V_ADDRESS_L1'),
        'v_address': cellStr(row, 'V_ADDRESS'),
        'booth_address_l1': cellStr(row, 'BOOTH_ADDRESS_L1'),
        'booth_address': cellStr(row, 'BOOTH_ADDRESS'),
      });
    }
    if (mapped.isEmpty) return 0;
    return service.bulkInsertVoters(mapped);
  }
}
