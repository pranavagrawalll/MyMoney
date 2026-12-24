class CircuitBreaker {
  final int failureThreshold;
  final Duration openDuration;
  final DateTime Function() _now;

  int _consecutiveFailures = 0;
  DateTime? _openedUntil;

  CircuitBreaker({
    this.failureThreshold = 3,
    this.openDuration = const Duration(seconds: 30),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    if (failureThreshold < 1) {
      throw ArgumentError.value(failureThreshold, 'failureThreshold');
    }
    if (openDuration <= Duration.zero) {
      throw ArgumentError.value(openDuration, 'openDuration');
    }
  }

  bool get isOpen => _openedUntil != null && _now().isBefore(_openedUntil!);

  Future<T> run<T>(
    Future<T> Function() operation, {
    bool Function(T result)? isFailure,
  }) async {
    if (isOpen) throw const CircuitBreakerOpenException();

    try {
      final result = await operation();
      if (isFailure?.call(result) ?? false) {
        _recordFailure();
      } else {
        _consecutiveFailures = 0;
        _openedUntil = null;
      }
      return result;
    } catch (_) {
      _recordFailure();
      rethrow;
    }
  }

  void _recordFailure() {
    _consecutiveFailures++;
    if (_consecutiveFailures >= failureThreshold) {
      _openedUntil = _now().add(openDuration);
    }
  }
}

class CircuitBreakerOpenException implements Exception {
  const CircuitBreakerOpenException();

  @override
  String toString() => 'Circuit breaker is open; retry after its cooldown.';
}
