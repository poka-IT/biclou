import 'dart:async';
import 'dart:collection';

import 'package:clock/clock.dart';

/// Sliding-window limiter. Past about 30 `/bikes` reads in 30 s the API
/// answers 429 on every route; after such a burst one measuring machine
/// could not reach the platform for over an hour, cause not established
/// (docs/api.md §4.1). Requests wait for a free slot instead of being sent.
final class RateLimiter {
  RateLimiter({required this.max, required this.window});

  final int max;
  final Duration window;
  final _sent = Queue<DateTime>();

  Future<void> acquire() async {
    while (true) {
      final now = clock.now();
      while (_sent.isNotEmpty && now.difference(_sent.first) >= window) {
        _sent.removeFirst();
      }
      if (_sent.length < max) {
        _sent.addLast(now);
        return;
      }
      final wait = window - now.difference(_sent.first);
      await Future<void>.delayed(wait + const Duration(milliseconds: 20));
    }
  }
}
