import 'dart:async';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

bool _sqliteInitialized = false;

/// Initializes WebAssembly SQLite in Chrome/Edge via OPFS (preferred for
/// large 70k+ databases) with automatic fallback to IndexedDB.
Future<bool> ensureSqlitePlatformInitialized() async {
  if (_sqliteInitialized) return true;
  bool useOpfs = false;
  try {
    useOpfs = await sqfliteFfiWebOpfsSupported().timeout(
      const Duration(seconds: 4),
    );
  } catch (_) {
    useOpfs = false;
  }
  databaseFactory = useOpfs ? databaseFactoryFfiWebOpfs : databaseFactoryFfiWeb;
  _sqliteInitialized = true;
  return true;
}

/// On Web, SQLite databases are identified by flat file name inside OPFS/IndexedDB.
Future<String?> resolveOfflineDbDirectoryPath() async => '';

Future<int> measureFileSizeBytes(String path) async => 0;

Future<void> deleteFileIfExists(String path) async {
  await ensureSqlitePlatformInitialized();
  try {
    await deleteDatabase(path);
  } catch (_) {}
}

Future<void> deleteDirectoryFilesWithPrefix(
  String dirPath,
  String prefix,
) async {}

/// Decompresses `.db.gz` in pure Dart and writes raw SQLite bytes into the
/// browser's OPFS / IndexedDB store via `databaseFactory.writeDatabaseBytes`.
Future<String?> writeDownloadedDbBytes(
  String targetPath,
  List<int> bytes, {
  required bool isGzipped,
}) async {
  await ensureSqlitePlatformInitialized();
  final decoded = isGzipped ? GZipDecoder().decodeBytes(bytes) : bytes;
  final data = decoded is Uint8List ? decoded : Uint8List.fromList(decoded);
  try {
    await databaseFactory.deleteDatabase(targetPath);
  } catch (_) {}
  await databaseFactory.writeDatabaseBytes(targetPath, data);
  return targetPath;
}

bool isOfflineNetworkError(Object error) {
  if (error is TimeoutException) return true;
  final msg = error.toString().toLowerCase();
  return msg.contains('failed to fetch') ||
      msg.contains('networkerror') ||
      msg.contains('xmlhttprequest') ||
      msg.contains('clientexception') ||
      msg.contains('network is unreachable');
}

