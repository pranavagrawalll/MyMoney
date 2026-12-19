import 'dart:io';

const bool supportsFilesystem = true;
bool get isTestEnvironment => Platform.environment.containsKey('FLUTTER_TEST');

Future<void> ensureDir(String path) async {
  await Directory(path).create(recursive: true);
}

Future<bool> dirExists(String path) => Directory(path).exists();

Future<bool> fileExists(String path) => File(path).exists();

Future<int> fileLength(String path) async {
  final file = File(path);
  if (!await file.exists()) return 0;
  return file.length();
}

Future<String?> readFile(String path) async {
  final file = File(path);
  if (!await file.exists()) return null;
  return file.readAsString();
}

Future<void> writeFile(String path, String contents) async {
  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsString(contents);
}

Future<void> copyFile(String source, String destination) async {
  final src = File(source);
  if (!await src.exists()) return;
  final dst = File(destination);
  await dst.parent.create(recursive: true);
  await src.copy(destination);
}

Future<void> deleteDir(String path) async {
  final dir = Directory(path);
  if (await dir.exists()) {
    await dir.delete(recursive: true);
  }
}
