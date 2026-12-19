import 'package:shared_preferences/shared_preferences.dart';

const bool supportsFilesystem = false;
bool get isTestEnvironment => false;

const String _webVaultPrefix = 'mymoney_web_vfs_';

Future<void> ensureDir(String path) async {}

Future<bool> dirExists(String path) async => true;

Future<bool> fileExists(String path) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.containsKey('$_webVaultPrefix$path');
}

Future<int> fileLength(String path) async {
  final raw = await readFile(path);
  return raw?.length ?? 0;
}

Future<String?> readFile(String path) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('$_webVaultPrefix$path');
}

Future<void> writeFile(String path, String contents) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('$_webVaultPrefix$path', contents);
}

Future<void> copyFile(String source, String destination) async {
  final raw = await readFile(source);
  if (raw != null) {
    await writeFile(destination, raw);
  }
}

Future<void> deleteDir(String path) async {
  final prefs = await SharedPreferences.getInstance();
  final prefix = '$_webVaultPrefix$path';
  final keys = prefs.getKeys().where((k) => k.startsWith(prefix)).toList();
  for (final k in keys) {
    await prefs.remove(k);
  }
}
