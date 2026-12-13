import 'package:biclou/data/api/rate_limiter.dart';
import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Starts [count] acquisitions at once and records when each one passed,
  /// in milliseconds of fake time.
  List<int> passTimes(
    FakeAsync async,
    RateLimiter limiter,
    int count, {
    Duration run = const Duration(minutes: 1),
  }) {
    final start = clock.now();
    final passed = <int>[];
    for (var i = 0; i < count; i++) {
      limiter.acquire().then((_) => passed.add(clock.now().difference(start).inMilliseconds));
    }
    async.elapse(run);
    return passed;
  }

  test('lets max requests through at once', () {
    fakeAsync((async) {
      final times = passTimes(async, RateLimiter(max: 3, window: const Duration(seconds: 10)), 3);
      expect(times, [0, 0, 0]);
    });
  });

  test('holds the next request until the oldest leaves the window', () {
    fakeAsync((async) {
      final times = passTimes(async, RateLimiter(max: 3, window: const Duration(seconds: 10)), 5);
      expect(times.take(3), [0, 0, 0]);
      expect(times.skip(3), everyElement(inInclusiveRange(10000, 10100)));
      expect(times, hasLength(5));
    });
  });

  test('never lets more than max through in any window', () {
    fakeAsync((async) {
      const window = Duration(seconds: 8);
      final times = passTimes(
        async,
        RateLimiter(max: 9, window: window),
        40,
        run: const Duration(minutes: 2),
      );
      expect(times, hasLength(40));
      for (final t in times) {
        final inWindow = times.where((u) => u >= t && u < t + window.inMilliseconds).length;
        expect(inWindow, lessThanOrEqualTo(9), reason: 'window starting at $t ms');
      }
      // Batches of nine, one window apart.
      expect(times.last, greaterThanOrEqualTo(4 * window.inMilliseconds));
    });
  });

  test('the window slides: slots free up as their own request ages', () {
    fakeAsync((async) {
      final limiter = RateLimiter(max: 2, window: const Duration(seconds: 10));
      final start = clock.now();
      final passed = <int>[];
      void go() =>
          limiter.acquire().then((_) => passed.add(clock.now().difference(start).inMilliseconds));

      go();
      async.elapse(const Duration(seconds: 4));
      go();
      go();
      async.elapse(const Duration(seconds: 30));

      expect(passed[0], 0);
      expect(passed[1], 4000);
      // The third waits for the first to leave the window (10 s), not the second.
      expect(passed[2], inInclusiveRange(10000, 10100));
    });
  });

  test('a quiet limiter does not delay', () {
    fakeAsync((async) {
      final limiter = RateLimiter(max: 1, window: const Duration(seconds: 5));
      var done = 0;
      limiter.acquire().then((_) => done++);
      async.elapse(const Duration(seconds: 6));
      limiter.acquire().then((_) => done++);
      async.flushMicrotasks();
      expect(done, 2);
    });
  });
}
