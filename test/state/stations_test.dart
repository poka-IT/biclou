import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/stations/bike.dart';
import 'package:biclou/data/stations/station.dart';
import 'package:biclou/data/stations/stations_api.dart';
import 'package:biclou/state/stations.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

/// A stations API whose catalogue fails [failures] times, then answers, and
/// whose terminal list fails [terminalFailures] times, then lists station 1.
final class _FlakyCatalogue implements StationsApi {
  _FlakyCatalogue(this.failures, {this.terminalFailures = 0});

  int failures;
  int terminalFailures;
  int catalogueReads = 0;
  int terminalReads = 0;

  @override
  Future<List<Object?>> stationsRaw(String contract) async {
    catalogueReads++;
    if (failures > 0) {
      failures--;
      throw AppFailure(FailureKind.timeout);
    }
    return const [];
  }

  @override
  Future<Set<int>> cardTerminals(String contract) async {
    terminalReads++;
    if (terminalFailures > 0) {
      terminalFailures--;
      throw AppFailure(FailureKind.timeout);
    }
    return const {1};
  }

  @override
  Future<LiveFeed> live(String contract) async =>
      LiveFeed(byNumber: const {}, updatedAt: DateTime.utc(2026));

  @override
  Future<List<Object?>> contractsRaw() async => const [];

  @override
  Future<List<Bike>> bikes(String contract, int station) async => const [];

  @override
  Future<Station?> station(String contract, int number) async => null;
}

void main() {
  test('a failed catalogue is fetched again soon, then at the usual pace', () {
    fakeAsync((async) {
      final api = _FlakyCatalogue(1);
      final c = testContainer(overrides: testOverrides(stationsApi: api));
      final provider = networkCatalogProvider('toulouse');
      final sub = c.listen(provider, (_, _) {});
      async.flushMicrotasks();
      expect(api.catalogueReads, 1);
      expect(c.read(provider).hasError, isTrue);

      async.elapse(catalogRetry);
      expect(api.catalogueReads, 2);
      expect(c.read(provider).hasValue, isTrue);

      async.elapse(catalogRetry);
      expect(api.catalogueReads, 2, reason: 'back to the usual pace once it answers');
      async.elapse(catalogPeriod);
      expect(api.catalogueReads, 3);

      sub.close();
      c.dispose();
      async.flushTimers();
    });
  });

  test('a failed terminal list is fetched again soon, then once an hour', () {
    fakeAsync((async) {
      final api = _FlakyCatalogue(0, terminalFailures: 1);
      final c = testContainer(overrides: testOverrides(stationsApi: api));
      final provider = cardTerminalsProvider('toulouse');
      final sub = c.listen(provider, (_, _) {});
      async.flushMicrotasks();
      expect(api.terminalReads, 1);
      expect(c.read(provider).hasError, isTrue);

      async.elapse(catalogRetry);
      expect(api.terminalReads, 2);
      expect(c.read(provider).value, {1});

      async.elapse(terminalsPeriod - const Duration(minutes: 1));
      expect(api.terminalReads, 2);
      async.elapse(const Duration(minutes: 1));
      expect(api.terminalReads, 3);

      sub.close();
      c.dispose();
      async.flushTimers();
    });
  });

  test('no retry is armed once nobody listens', () {
    fakeAsync((async) {
      final api = _FlakyCatalogue(5);
      final c = testContainer(overrides: testOverrides(stationsApi: api));
      final sub = c.listen(networkCatalogProvider('toulouse'), (_, _) {});
      async.flushMicrotasks();
      sub.close();
      async.flushMicrotasks();
      async.elapse(catalogPeriod * 2);
      expect(api.catalogueReads, 1);
      c.dispose();
      async.flushTimers();
    });
  });
}
