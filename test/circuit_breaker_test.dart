import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/services/circuit_breaker.dart';

void main() {
  test(
    'opens after consecutive failures and allows a request after cooldown',
    () async {
      var now = DateTime.utc(2026, 12, 25);
      final breaker = CircuitBreaker(
        failureThreshold: 2,
        openDuration: const Duration(seconds: 10),
        now: () => now,
      );

      Future<void> fail() =>
          breaker.run<void>(() async => throw StateError('offline'));

      await expectLater(fail(), throwsStateError);
      await expectLater(fail(), throwsStateError);
      expect(breaker.isOpen, isTrue);
      await expectLater(
        breaker.run<void>(() async {}),
        throwsA(isA<CircuitBreakerOpenException>()),
      );

      now = now.add(const Duration(seconds: 11));
      await expectLater(breaker.run<void>(() async {}), completes);
      expect(breaker.isOpen, isFalse);
    },
  );

  test('counts failed responses and resets on a successful response', () async {
    final breaker = CircuitBreaker(failureThreshold: 2);

    await breaker.run<int>(
      () async => 503,
      isFailure: (status) => status >= 500,
    );
    expect(breaker.isOpen, isFalse);
    await breaker.run<int>(
      () async => 200,
      isFailure: (status) => status >= 500,
    );
    await breaker.run<int>(
      () async => 502,
      isFailure: (status) => status >= 500,
    );
    expect(breaker.isOpen, isFalse);
    await breaker.run<int>(
      () async => 503,
      isFailure: (status) => status >= 500,
    );
    expect(breaker.isOpen, isTrue);
  });
}
