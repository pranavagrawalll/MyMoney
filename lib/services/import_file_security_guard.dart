import 'dart:convert';
import 'dart:typed_data';

class ImportFileValidationResult {
  final bool isValid;
  final String? errorMessage;
  final String? extension;

  const ImportFileValidationResult._({
    required this.isValid,
    this.errorMessage,
    this.extension,
  });

  const ImportFileValidationResult.ok(String extension)
    : this._(isValid: true, extension: extension);

  const ImportFileValidationResult.blocked(String message, {String? extension})
    : this._(isValid: false, errorMessage: message, extension: extension);
}

/// Strict allowlist and magic-byte anti-malware guard for bank/CAS statement imports.
///
/// Permits only `.pdf`, `.xls`, `.xlsx`, `.csv`, and `.cas` files and blocks
/// executables, scripts, spoofed extensions, and dangerous embedded payloads.
class ImportFileSecurityGuard {
  const ImportFileSecurityGuard._();

  static const Set<String> allowedExtensions = {
    'pdf',
    'xls',
    'xlsx',
    'csv',
    'cas',
  };

  static const List<String> allowedExtensionsList = [
    'pdf',
    'xls',
    'xlsx',
    'csv',
    'cas',
  ];

  static const int maxFileBytes = 20 * 1024 * 1024; // 20 MB

  static final RegExp _dangerousDoubleExt = RegExp(
    r'\.(exe|dll|bat|cmd|sh|bash|zsh|ps1|vbs|vbe|js|jse|mjs|cjs|py|rb|php|jar|apk|ipa|dmg|app|msi|scr|pif|com|reg|hta|svg|html?)\.',
    caseSensitive: false,
  );

  static final RegExp _scriptPayload = RegExp(
    r'<\s*script\b|javascript\s*:|vbscript\s*:|onerror\s*=|onload\s*=|<\s*iframe\b|<\s*object\b|powershell\s+-',
    caseSensitive: false,
  );

  static ImportFileValidationResult validate({
    required String fileName,
    required Uint8List bytes,
  }) {
    final trimmedName = fileName.trim();
    if (trimmedName.isEmpty) {
      return const ImportFileValidationResult.blocked(
        'File name is missing. Please select a valid PDF, XLS, XLSX, CSV, or CAS file.',
      );
    }

    if (_dangerousDoubleExt.hasMatch(trimmedName)) {
      return const ImportFileValidationResult.blocked(
        'Blocked suspicious file with multiple/executable extensions. Only PDF, XLS, XLSX, CSV, and CAS files are allowed.',
      );
    }

    final dotIndex = trimmedName.lastIndexOf('.');
    if (dotIndex <= 0 || dotIndex == trimmedName.length - 1) {
      return const ImportFileValidationResult.blocked(
        'Unsupported file type. Allowed formats: PDF, XLS, XLSX, CSV, CAS.',
      );
    }
    final ext = trimmedName.substring(dotIndex + 1).toLowerCase();
    if (!allowedExtensions.contains(ext)) {
      return ImportFileValidationResult.blocked(
        'File type ".$ext" is blocked for security. Only PDF, XLS, XLSX, CSV, and CAS statement files are allowed.',
        extension: ext,
      );
    }

    if (bytes.isEmpty) {
      return ImportFileValidationResult.blocked(
        'The selected file is empty.',
        extension: ext,
      );
    }

    if (bytes.length > maxFileBytes) {
      return ImportFileValidationResult.blocked(
        'Statement file exceeds the 20 MB security limit.',
        extension: ext,
      );
    }

    // Block known executable / script binary magic headers regardless of extension.
    if (_hasExecutableMagicBytes(bytes)) {
      return ImportFileValidationResult.blocked(
        'Security block: this file contains executable binary signatures disguised as ".$ext".',
        extension: ext,
      );
    }

    // Format-specific structural validation.
    if (ext == 'pdf' || ext == 'cas') {
      final isPdfHeader = _startsWithAscii(bytes, '%PDF-');
      final isPlainCas =
          ext == 'cas' && !_hasNullBytes(bytes) && _looksSafeText(bytes);
      if (!isPdfHeader && !isPlainCas) {
        return ImportFileValidationResult.blocked(
          'Security block: invalid ".$ext" file signature. Please upload an authentic statement file.',
          extension: ext,
        );
      }
      return ImportFileValidationResult.ok(ext);
    }

    if (ext == 'xlsx') {
      if (!_isZipMagic(bytes)) {
        return const ImportFileValidationResult.blocked(
          'Security block: invalid .xlsx archive signature. Export the file cleanly as .xlsx or .csv.',
          extension: 'xlsx',
        );
      }
      return const ImportFileValidationResult.ok('xlsx');
    }

    if (ext == 'xls') {
      // Allow real OLE2 binary .xls, ZIP-based .xlsx renamed .xls, or safe XML/HTML bank tables.
      if (_isOle2Magic(bytes) || _isZipMagic(bytes)) {
        return const ImportFileValidationResult.ok('xls');
      }
      final sample = _sampleUtf8(bytes, 65536);
      if (_scriptPayload.hasMatch(sample)) {
        return const ImportFileValidationResult.blocked(
          'Security block: script content detected inside the .xls file.',
          extension: 'xls',
        );
      }
      final lower = sample.toLowerCase();
      if (lower.contains('<table') ||
          lower.contains('<workbook') ||
          lower.contains('date') ||
          lower.contains('amount')) {
        return const ImportFileValidationResult.ok('xls');
      }
      return const ImportFileValidationResult.blocked(
        'Security block: unrecognized .xls file format.',
        extension: 'xls',
      );
    }

    if (ext == 'csv') {
      if (_hasNullBytes(bytes)) {
        return const ImportFileValidationResult.blocked(
          'Security block: binary data detected inside a .csv file.',
          extension: 'csv',
        );
      }
      final sample = _sampleUtf8(bytes, 65536);
      if (_scriptPayload.hasMatch(sample)) {
        return const ImportFileValidationResult.blocked(
          'Security block: embedded script content detected inside the .csv file.',
          extension: 'csv',
        );
      }
      return const ImportFileValidationResult.ok('csv');
    }

    return ImportFileValidationResult.ok(ext);
  }

  static bool _hasExecutableMagicBytes(Uint8List b) {
    if (b.length >= 2 && b[0] == 0x4D && b[1] == 0x5A) return true; // PE / MZ (.exe/.dll)
    if (b.length >= 4 &&
        b[0] == 0x7F &&
        b[1] == 0x45 &&
        b[2] == 0x4C &&
        b[3] == 0x46) {
      return true; // ELF
    }
    if (b.length >= 4 &&
        ((b[0] == 0xFE && b[1] == 0xED && b[2] == 0xFA && (b[3] == 0xCE || b[3] == 0xCF)) ||
            (b[0] == 0xCF && b[1] == 0xFA && b[2] == 0xED && b[3] == 0xFE) ||
            (b[0] == 0xCE && b[1] == 0xFA && b[2] == 0xED && b[3] == 0xFE) ||
            (b[0] == 0xCA && b[1] == 0xFE && b[2] == 0xBA && b[3] == 0xBE))) {
      return true; // Mach-O / Java class
    }
    if (b.length >= 2 && b[0] == 0x23 && b[1] == 0x21) return true; // Shebang script (#!)
    return false;
  }

  static bool _isZipMagic(Uint8List b) =>
      b.length >= 4 &&
      b[0] == 0x50 &&
      b[1] == 0x4B &&
      (b[2] == 0x03 || b[2] == 0x05 || b[2] == 0x07) &&
      (b[3] == 0x04 || b[3] == 0x06 || b[3] == 0x08);

  static bool _isOle2Magic(Uint8List b) =>
      b.length >= 8 &&
      b[0] == 0xD0 &&
      b[1] == 0xCF &&
      b[2] == 0x11 &&
      b[3] == 0xE0 &&
      b[4] == 0xA1 &&
      b[5] == 0xB1 &&
      b[6] == 0x1A &&
      b[7] == 0xE1;

  static bool _startsWithAscii(Uint8List b, String prefix) {
    // Allow optional leading whitespace/BOM in PDF headers (first 1024 bytes).
    final limit = b.length < 1024 ? b.length : 1024;
    final header = latin1.decode(b.sublist(0, limit), allowInvalid: true);
    return header.contains(prefix);
  }

  static bool _hasNullBytes(Uint8List b) {
    final limit = b.length < 4096 ? b.length : 4096;
    for (var i = 0; i < limit; i++) {
      if (b[i] == 0) return true;
    }
    return false;
  }

  static String _sampleUtf8(Uint8List b, int maxBytes) {
    final end = b.length < maxBytes ? b.length : maxBytes;
    return utf8.decode(b.sublist(0, end), allowMalformed: true);
  }

  static bool _looksSafeText(Uint8List b) {
    return !_scriptPayload.hasMatch(_sampleUtf8(b, 65536));
  }
}
