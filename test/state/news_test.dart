import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/account/models/content.dart';
import 'package:biclou/domain/stations_view.dart';
import 'package:biclou/state/news.dart';
import 'package:biclou/state/services.dart';
import 'package:biclou/state/stations.dart';
import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/builders.dart';
import '../support/fakes.dart';
import 'news_fakes.dart';

const _contract = 'toulouse';

void main() {
  final now = clock.now().toUtc();
  const day = Duration(days: 1);

  final events = [
    ContractEvent(
      id: 'works',
      type: EventType.closing,
      nature: EventNature.works,
      startDate: now.subtract(day),
      endDate: now.add(day),
      stations: const [EventStation(code: '7', label: '7 - IGNORED')],
    ),
    ContractEvent(id: 'next', type: EventType.closing, startDate: now.add(day * 3)),
    ContractEvent(
      id: 'done',
      type: EventType.closing,
      startDate: now.subtract(day * 9),
      endDate: now.subtract(day),
    ),
  ];

  late FakeContentApi api;

  setUp(() => api = FakeContentApi(eventList: events));

  ProviderContainer testContainerWith() {
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        contractContentApiProvider(_contract).overrideWithValue(api),
        stationsProvider(_contract).overrideWithValue(
          StationsView(stations: [station(7)], dataAt: now, fromCache: false, liveOk: true),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('the closings count is zero until the events load, then those in force', () async {
    final c = testContainerWith();
    c.listen(activeClosingsCountProvider(_contract), (_, _) {});
    expect(c.read(activeClosingsCountProvider(_contract)), 0);
    await c.read(stationEventsProvider(_contract).future);
    expect(c.read(activeClosingsCountProvider(_contract)), 1);
  });

  test('a failure leaves the count at zero', () async {
    api.failure = AppFailure(FailureKind.offline);
    final c = testContainerWith();
    c.listen(activeClosingsCountProvider(_contract), (_, _) {});
    await expectLater(c.read(stationEventsProvider(_contract).future), throwsA(isA<AppFailure>()));
    expect(c.read(activeClosingsCountProvider(_contract)), 0);
  });

  test('closings are sorted and named after the map stations', () async {
    final c = testContainerWith();
    c.listen(closingsProvider(_contract), (_, _) {});
    final closings = await c.read(closingsProvider(_contract).future);
    expect(closings.active.single.event.id, 'works');
    expect(closings.active.single.stations, ['Station 7']);
    expect(closings.upcoming.single.event.id, 'next');
  });

  test('the news feed is read from the contract', () async {
    api.newsList = [const NewsItem(id: '1', title: 'Nouvelles stations')];
    final c = testContainerWith();
    c.listen(newsFeedProvider(_contract), (_, _) {});
    final items = await c.read(newsFeedProvider(_contract).future);
    expect(items.single.title, 'Nouvelles stations');
    expect(api.newsCalls, 1);
  });
}
