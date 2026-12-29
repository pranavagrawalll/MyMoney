/// Extended typo-tolerant fuzzy search utility for MyMoney.
///
/// Supports:
/// - Exact and substring matching
/// - Word-prefix matching
/// - Damerau-Levenshtein edit distance (insertions, deletions, substitutions,
///   and adjacent transpositions) allowing 1–2 character typos per token
/// - Multi-token queries ranked by relevance score
class FuzzySearch {
  const FuzzySearch._();

  static final RegExp _separatorRe = RegExp(r'[^a-z0-9\u0900-\u097F]+');

  /// Normalizes text for comparison: lowercased, punctuation collapsed.
  static String normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll(_separatorRe, ' ')
        .trim();
  }

  /// Splits normalized text into non-empty searchable tokens.
  static List<String> tokenize(String input) {
    final norm = normalize(input);
    if (norm.isEmpty) return const [];
    return norm.split(' ').where((t) => t.isNotEmpty).toList(growable: false);
  }

  /// Maximum tolerated edit distance for a query token of [length].
  ///
  /// - 1–2 chars: exact/prefix only (0 edits to avoid noisy matches)
  /// - 3–4 chars: up to 1 edit
  /// - 5+ chars: up to 2 edits
  static int maxEditsForLength(int length) {
    if (length >= 5) return 2;
    if (length >= 3) return 1;
    return 0;
  }

  /// Optimal string alignment (restricted Damerau-Levenshtein) distance.
  ///
  /// Counts single-character insertions, deletions, substitutions, and
  /// adjacent transpositions as cost 1. Stops early when [maxDistance] is
  /// exceeded.
  static int damerauLevenshtein(
    String a,
    String b, {
    int maxDistance = 2,
  }) {
    if (a == b) return 0;
    final lenA = a.length;
    final lenB = b.length;
    if ((lenA - lenB).abs() > maxDistance) return maxDistance + 1;
    if (lenA == 0) return lenB;
    if (lenB == 0) return lenA;

    var prevPrev = List<int>.filled(lenB + 1, 0);
    var prev = List<int>.generate(lenB + 1, (j) => j);
    var curr = List<int>.filled(lenB + 1, 0);

    for (var i = 1; i <= lenA; i++) {
      curr[0] = i;
      var rowMin = curr[0];
      final ca = a.codeUnitAt(i - 1);

      for (var j = 1; j <= lenB; j++) {
        final cb = b.codeUnitAt(j - 1);
        final cost = ca == cb ? 0 : 1;

        var val = prev[j] + 1; // deletion
        final ins = curr[j - 1] + 1; // insertion
        if (ins < val) val = ins;
        final sub = prev[j - 1] + cost; // substitution
        if (sub < val) val = sub;

        // Adjacent transposition
        if (i > 1 &&
            j > 1 &&
            ca == b.codeUnitAt(j - 2) &&
            a.codeUnitAt(i - 2) == cb) {
          final trans = prevPrev[j - 2] + 1;
          if (trans < val) val = trans;
        }

        curr[j] = val;
        if (val < rowMin) rowMin = val;
      }

      if (rowMin > maxDistance) {
        return maxDistance + 1;
      }

      final tmp = prevPrev;
      prevPrev = prev;
      prev = curr;
      curr = tmp;
    }

    return prev[lenB];
  }

  /// Returns a relevance score (> 0 if [query] matches [fields], 0 otherwise).
  ///
  /// Higher score means stronger match:
  /// - 100+: exact / substring full-query match
  /// - 80+: all query tokens match via prefix or exact
  /// - 40+: all query tokens match including 1–2 edit typo tolerance
  static int score({
    required String query,
    required Iterable<String> fields,
  }) {
    final normQuery = normalize(query);
    if (normQuery.isEmpty) return 1;

    final rawQueryLower = query.trim().toLowerCase();
    final queryTokens = normQuery.split(' ').where((t) => t.isNotEmpty).toList();
    if (queryTokens.isEmpty) return 1;

    // Fast path: exact substring match across any field (also catches numeric
    // punctuation like "540.00").
    var joinedNorm = '';
    final fieldTokens = <String>[];
    for (final raw in fields) {
      if (raw.isEmpty) continue;
      final lower = raw.toLowerCase();
      if (lower == rawQueryLower) return 140;
      if (lower.contains(rawQueryLower)) {
        return lower.startsWith(rawQueryLower) ? 125 : 110;
      }
      final n = normalize(raw);
      if (n.isEmpty) continue;
      if (n.contains(normQuery)) {
        return n.startsWith(normQuery) ? 120 : 105;
      }
      if (joinedNorm.isEmpty) {
        joinedNorm = n;
      } else {
        joinedNorm = '$joinedNorm $n';
      }
      fieldTokens.addAll(n.split(' ').where((t) => t.isNotEmpty));
    }

    if (joinedNorm.isEmpty || fieldTokens.isEmpty) return 0;

    // Single-token fuzzy match against full compact word or any token
    if (queryTokens.length == 1) {
      final qt = queryTokens.first;
      return _bestTokenScore(qt, fieldTokens);
    }

    // Multi-token match: every query token must match some field token
    var totalScore = 0;
    for (final qt in queryTokens) {
      final s = _bestTokenScore(qt, fieldTokens);
      if (s == 0) {
        // Fallback: try fuzzy match on compact joined string if short query
        final maxEdits = maxEditsForLength(normQuery.length);
        if (maxEdits > 0 &&
            (joinedNorm.length - normQuery.length).abs() <= maxEdits) {
          final d = damerauLevenshtein(
            normQuery,
            joinedNorm,
            maxDistance: maxEdits,
          );
          if (d <= maxEdits) return 45 - d * 10;
        }
        return 0;
      }
      totalScore += s;
    }

    return (totalScore / queryTokens.length).round();
  }

  static int _bestTokenScore(String queryToken, List<String> candidates) {
    var best = 0;
    final maxEdits = maxEditsForLength(queryToken.length);

    for (final cand in candidates) {
      if (cand == queryToken) return 100;
      if (cand.startsWith(queryToken)) {
        if (88 > best) best = 88;
        continue;
      }
      if (queryToken.length >= 3 && cand.contains(queryToken)) {
        if (76 > best) best = 76;
        continue;
      }
      if (maxEdits == 0) continue;

      // Full-token typo tolerance (1–2 edits)
      final dist = damerauLevenshtein(
        queryToken,
        cand,
        maxDistance: maxEdits,
      );
      if (dist <= maxEdits) {
        final s = dist == 1 ? 65 : 48;
        if (s > best) best = s;
        continue;
      }

      // Typo-tolerant prefix match (e.g. "budgt" matching "budgeting")
      if (cand.length > queryToken.length + 1 && queryToken.length >= 4) {
        final prefix = cand.substring(0, queryToken.length);
        final prefixDist = damerauLevenshtein(
          queryToken,
          prefix,
          maxDistance: maxEdits,
        );
        if (prefixDist <= maxEdits) {
          final s = prefixDist == 1 ? 58 : 42;
          if (s > best) best = s;
        }
      }
    }

    return best;
  }

  /// Returns `true` if [query] matches [fields] (exact, prefix, or 1–2 edit typo).
  static bool matches({
    required String query,
    required Iterable<String> fields,
  }) =>
      score(query: query, fields: fields) > 0;

  /// Filters and sorts [items] by fuzzy relevance score descending.
  static List<T> filterAndRank<T>({
    required String query,
    required Iterable<T> items,
    required Iterable<String> Function(T item) fieldsOf,
  }) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return items.toList();

    final scored = <(T, int)>[];
    for (final item in items) {
      final s = score(query: trimmed, fields: fieldsOf(item));
      if (s > 0) {
        scored.add((item, s));
      }
    }
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    return scored.map((e) => e.$1).toList();
  }
}
