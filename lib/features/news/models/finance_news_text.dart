class FinanceNewsText {
  const FinanceNewsText._();

  static String clean(String value) {
    var text = value.replaceAllMapped(
      RegExp(r'<!\[CDATA\[([\s\S]*?)\]\]>'),
      (match) => match.group(1) ?? '',
    );
    for (var pass = 0; pass < 3; pass++) {
      final decoded = _decodeEntities(text);
      if (decoded == text) break;
      text = decoded;
    }
    return text
        .replaceAll(
          RegExp(r'<(script|style)\b[^>]*>[\s\S]*?</\1>', caseSensitive: false),
          ' ',
        )
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll(
          RegExp(r'\b(?:https?://|www\.)\S+', caseSensitive: false),
          ' ',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String _decodeEntities(String value) => value
      .replaceAll(RegExp(r'&nbsp;|&#160;', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'&amp;', caseSensitive: false), '&')
      .replaceAll(RegExp(r'&quot;|&#34;', caseSensitive: false), '"')
      .replaceAll(RegExp(r'&#39;|&apos;|&#x27;', caseSensitive: false), "'")
      .replaceAll(RegExp(r'&lt;', caseSensitive: false), '<')
      .replaceAll(RegExp(r'&gt;', caseSensitive: false), '>')
      .replaceAllMapped(
        RegExp(r'&#(?:x([\da-f]{1,6})|(\d{1,7}));?', caseSensitive: false),
        (match) {
          final codePoint = int.tryParse(
            match.group(1) ?? match.group(2) ?? '',
            radix: match.group(1) == null ? 10 : 16,
          );
          if (codePoint == null ||
              codePoint < 0 ||
              codePoint > 0x10ffff ||
              (codePoint >= 0xd800 && codePoint <= 0xdfff)) {
            return ' ';
          }
          return String.fromCharCode(codePoint);
        },
      );
}
