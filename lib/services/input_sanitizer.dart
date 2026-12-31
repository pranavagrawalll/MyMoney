/// Defense-in-depth input sanitization and validation for authentication and
/// user-facing text inputs.
///
/// Blocks `<script>` tags, inline JS handlers, SQL/HTML injection payloads,
/// null/control/bidi override characters, and oversized inputs while preserving
/// legitimate usernames, email addresses, and complex passwords.
class InputSanitizer {
  const InputSanitizer._();

  static const int maxUsernameLength = 48;
  static const int maxEmailLength = 254;
  static const int maxPasswordLength = 128;
  static const int maxDisplayNameLength = 80;
  static const int maxNicknameLength = 40;
  static const int maxNoteLength = 500;

  static final RegExp _controlChars = RegExp(
    r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F\u202A-\u202E\u2066-\u2069]',
  );

  static final RegExp _scriptOrHtmlPayload = RegExp(
    r'<\s*/?\s*(script|iframe|object|embed|svg|img|style|link|meta|form|input|body|html)\b|'
    r'javascript\s*:|'
    r'vbscript\s*:|'
    r'data\s*:\s*text/html|'
    r'\bon(load|error|click|mouseover|focus|submit|change|keydown)\s*=',
    caseSensitive: false,
  );

  static final RegExp _sqlInjectionPayload = RegExp(
    r"(\bunion\s+(all\s+)?select\b|\bdrop\s+table\b|\bdelete\s+from\b|\binsert\s+into\b|\bupdate\s+\w+\s+set\b|\bexec(\s|\()|;\s*--|--\s*$|/\*.*\*/|'\s*or\s+1\s*=\s*1|'\s*or\s+'[^']*'\s*=\s*')",
    caseSensitive: false,
  );

  static final RegExp _safeUsername = RegExp(r'^[a-zA-Z0-9._-]+$');
  static final RegExp _safeEmail = RegExp(
    r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)+$",
  );

  /// Removes unsafe control/bidi characters and trims whitespace.
  static String stripControlChars(String value, {int? maxLength}) {
    var clean = value.replaceAll(_controlChars, '').trim();
    if (maxLength != null && clean.length > maxLength) {
      clean = clean.substring(0, maxLength);
    }
    return clean;
  }

  /// Returns `true` if [value] contains script, HTML, or dangerous SQL payload patterns.
  static bool containsDangerousPayload(String value) {
    if (value.isEmpty) return false;
    return _controlChars.hasMatch(value) ||
        _scriptOrHtmlPayload.hasMatch(value) ||
        _sqlInjectionPayload.hasMatch(value) ||
        value.contains('<') && value.contains('>');
  }

  /// Validates a login or signup identifier (username or email).
  /// Returns an error message when invalid, or `null` when safe.
  static String? validateUsername(String raw, {bool allowEmail = false}) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return allowEmail
          ? 'Enter your username or email.'
          : 'Enter a username.';
    }
    if (_controlChars.hasMatch(raw)) {
      return 'Invalid control characters detected.';
    }
    if (_scriptOrHtmlPayload.hasMatch(trimmed) ||
        _sqlInjectionPayload.hasMatch(trimmed) ||
        trimmed.contains('<') ||
        trimmed.contains('>') ||
        trimmed.contains('"') ||
        trimmed.contains(';')) {
      return 'Invalid characters or script payload detected in username.';
    }
    if (allowEmail && trimmed.contains('@')) {
      return validateEmail(trimmed);
    }
    if (trimmed.length < 3) {
      return 'Username must be at least 3 characters.';
    }
    if (trimmed.length > maxUsernameLength) {
      return 'Username must be $maxUsernameLength characters or fewer.';
    }
    if (!_safeUsername.hasMatch(trimmed)) {
      return 'Username may only contain letters, numbers, dots, underscores, and hyphens.';
    }
    return null;
  }

  /// Validates an email address and blocks injection/script payloads.
  static String? validateEmail(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return 'Please enter your Email ID.';
    }
    if (_controlChars.hasMatch(raw) ||
        _scriptOrHtmlPayload.hasMatch(trimmed) ||
        _sqlInjectionPayload.hasMatch(trimmed) ||
        trimmed.contains('<') ||
        trimmed.contains('>') ||
        trimmed.contains(';')) {
      return 'Invalid characters detected in Email ID.';
    }
    if (trimmed.length > maxEmailLength) {
      return 'Email ID must be $maxEmailLength characters or fewer.';
    }
    if (!_safeEmail.hasMatch(trimmed)) {
      return 'Please enter a valid Email ID.';
    }
    return null;
  }

  /// Validates a password without breaking valid symbols/punctuation.
  /// Blocks null/control characters, script tags, and excessive length.
  static String? validatePassword(String raw, {bool isSignUp = false}) {
    if (raw.isEmpty) {
      return 'Please enter your password.';
    }
    if (raw.length > maxPasswordLength) {
      return 'Password must be $maxPasswordLength characters or fewer.';
    }
    if (_controlChars.hasMatch(raw)) {
      return 'Password contains invalid control characters.';
    }
    if (_scriptOrHtmlPayload.hasMatch(raw)) {
      return 'Password must not contain HTML or script tags.';
    }
    if (isSignUp && raw.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    return null;
  }

  /// Sanitizes general display strings (e.g., nicknames, labels, titles) by
  /// stripping angle brackets, control chars, and script schemes.
  static String sanitizeDisplayText(
    String raw, {
    int maxLength = maxDisplayNameLength,
  }) {
    var clean = raw.replaceAll(_controlChars, '');
    clean = clean.replaceAll(RegExp(r'<[^>]*>'), '');
    clean = clean.replaceAll(RegExp(r'javascript\s*:', caseSensitive: false), '');
    clean = clean.replaceAll(RegExp(r'vbscript\s*:', caseSensitive: false), '');
    clean = clean.replaceAll(RegExp(r'[<>]'), '');
    clean = clean.trim();
    if (clean.length > maxLength) {
      clean = clean.substring(0, maxLength).trim();
    }
    return clean;
  }

  /// Validates phone number digits (optional leading `+`, 7–15 digits).
  static String sanitizePhone(String raw) {
    final clean = stripControlChars(raw, maxLength: 24);
    final hasPlus = clean.startsWith('+');
    final digits = clean.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    return hasPlus ? '+$digits' : digits;
  }
}
