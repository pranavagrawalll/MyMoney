import 'local_fs_stub.dart' if (dart.library.io) 'local_fs_io.dart' as impl;

/// Platform-safe filesystem wrapper so macOS/Android store per-user vaults
/// in physical directories while Flutter Web safely uses in-browser storage.
abstract final class LocalVaultFs {
  static bool get supportsFilesystem => impl.supportsFilesystem;
  static bool get isTestEnvironment => impl.isTestEnvironment;

  static Future<void> ensureDir(String path) => impl.ensureDir(path);

  static Future<bool> fileExists(String path) => impl.fileExists(path);

  static Future<int> fileLength(String path) => impl.fileLength(path);

  static Future<String?> readFile(String path) => impl.readFile(path);

  static Future<void> writeFile(String path, String contents) =>
      impl.writeFile(path, contents);

  static Future<void> copyFile(String source, String destination) =>
      impl.copyFile(source, destination);

  static Future<void> deleteDir(String path) => impl.deleteDir(path);

  static Future<bool> dirExists(String path) => impl.dirExists(path);
}
