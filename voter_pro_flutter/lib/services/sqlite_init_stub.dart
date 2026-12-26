/// Web stub: local SQLite offline voter database is disabled on browser targets.
Future<bool> ensureSqlitePlatformInitialized() async => false;

Future<String?> resolveOfflineDbDirectoryPath() async => null;

Future<int> measureFileSizeBytes(String path) async => 0;

Future<void> deleteFileIfExists(String path) async {}

Future<void> deleteDirectoryFilesWithPrefix(
  String dirPath,
  String prefix,
) async {}

Future<String?> writeDownloadedDbBytes(
  String targetPath,
  List<int> bytes, {
  required bool isGzipped,
}) async =>
    null;

bool isOfflineNetworkError(Object error) => false;

