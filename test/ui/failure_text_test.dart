import 'package:biclou/core/error/failure.dart';
import 'package:biclou/l10n/generated/app_localizations.dart';
import 'package:biclou/ui/failure_text.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final l = lookupL10n(const Locale('fr'));

  test('a connection cut during the exchange does not blame the Wi-Fi', () {
    // The login form failed on a closed connection while the Wi-Fi worked,
    // and the app said to check it (user report, 2026-12-13).
    final t = describeFailure(l, AppFailure(FailureKind.connectionLost), brand: 'vélôToulouse');
    expect(t.title, l.failConnectionLostTitle);
    expect(t.body, l.failConnectionLostBody('vélôToulouse'));
    expect('${t.title} ${t.body}', isNot(contains('Wi-Fi')));
  });

  group('a 5xx', () {
    test('a gateway or an unavailable service does not answer', () {
      for (final status in [502, 503, 504]) {
        final t = describeFailure(
          l,
          AppFailure(FailureKind.serviceDown, status: status),
          brand: 'vélôToulouse',
        );
        expect(t.title, l.failServiceDownTitle('vélôToulouse'), reason: '$status');
      }
    });

    test('a 500 answered: the service failed on this request', () {
      // Tomcat's 500 page on POST stationbookmarks, 257 ms, while every other
      // request answered 200 (user report, 2026-12-13).
      final t = describeFailure(
        l,
        AppFailure(FailureKind.serviceDown, status: 500),
        brand: 'vélôToulouse',
      );
      expect(t.title, l.failServerErrorTitle('vélôToulouse'));
      expect(t.body, l.failServerErrorBody);
      expect('${t.title} ${t.body}', isNot(contains('ne répond pas')));
    });

    test('a 5xx with no status keeps the outage text', () {
      final t = describeFailure(l, AppFailure(FailureKind.serviceDown), brand: 'Vélov');
      expect(t.title, l.failServiceDownTitle('Vélov'));
    });
  });
}
