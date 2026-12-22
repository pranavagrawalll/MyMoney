class TransactionSelectionLogic {
  const TransactionSelectionLogic._();

  static bool areAllVisibleSelected({
    required Set<String> selectedIds,
    required Iterable<String> visibleIds,
  }) {
    final visible = visibleIds.toSet();
    return visible.isNotEmpty && visible.every(selectedIds.contains);
  }

  static Set<String> toggleVisible({
    required Set<String> selectedIds,
    required Iterable<String> visibleIds,
  }) {
    final visible = visibleIds.toSet();
    if (visible.isNotEmpty && visible.every(selectedIds.contains)) {
      return <String>{};
    }
    return visible;
  }
}
