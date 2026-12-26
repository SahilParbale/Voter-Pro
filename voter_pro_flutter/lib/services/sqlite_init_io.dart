import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

bool _sqliteInitialized = false;

/// Initializes SQLite cleanly across Android, iOS, macOS, Windows, and Linux.
Future<bool> ensureSqlitePlatformInitialized() async {
  if (_sqliteInitialized) return true;
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  _sqliteInitialized = true;
  return true;
}

Future<String?> resolveOfflineDbDirectoryPath() async {
  final dir = await getApplicationSupportDirectory();
  final sub = Directory('${dir.path}${Platform.pathSeparator}offline_voters');
  if (!await sub.exists()) {
    await sub.create(recursive: true);
  }
  return sub.path;
}

Future<int> measureFileSizeBytes(String path) async {
  final f = File(path);
  if (!await f.exists()) return 0;
  return f.length();
}

Future<void> deleteFileIfExists(String path) async {
  for (final suffix in ['', '-wal', '-shm', '-journal']) {
    final f = File('$path$suffix');
    if (await f.exists()) {
      await f.delete();
    }
  }
}

Future<void> deleteDirectoryFilesWithPrefix(
  String dirPath,
  String prefix,
) async {
  final dir = Directory(dirPath);
  if (!await dir.exists()) return;
  await for (final entity in dir.list()) {
    if (entity is File) {
      final name = entity.uri.pathSegments.isNotEmpty
          ? entity.uri.pathSegments.last
          : '';
      if (name.startsWith(prefix)) {
        try {
          await entity.delete();
        } catch (_) {}
      }
    }
  }
}

/// Atomically decompresses (if `.db.gz`) and writes a downloaded SQLite snapshot
/// to [targetPath]. Runs gzip decode safely before replacing any prior `.db`.
Future<String?> writeDownloadedDbBytes(
  String targetPath,
  List<int> bytes, {
  required bool isGzipped,
}) async {
  final decoded = isGzipped ? gzip.decode(bytes) : bytes;
  final tmpFile = File('$targetPath.tmp');
  await tmpFile.parent.create(recursive: true);
  await tmpFile.writeAsBytes(decoded, flush: true);
  await deleteFileIfExists(targetPath);
  await tmpFile.rename(targetPath);
  return targetPath;
}

bool isOfflineNetworkError(Object error) {
  return error is SocketException || error is TimeoutException;
}

