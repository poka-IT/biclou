import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/account/contract_content_api.dart';
import 'package:biclou/data/account/models/cgau.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/content.dart';
import 'package:biclou/data/api/media_types.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_api.dart';

const _base = '/contracts/toulouse';

/// The app and other tests replace the wrapper with `implements`.
final class _FakeContent implements ContractContentApi {
  @override
  String get contract => 'toulouse';

  @override
  Future<List<Faq>> faqs(FaqTopic topic, {String language = 'fr'}) async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('a fake can stand in for ContractContentApi', () async {
    final ContractContentApi fake = _FakeContent();
    expect(await fake.faqs(FaqTopic.ride), isEmpty);
  });

  late FakeAdapter adapter;
  late ContractContentApi api;
  late Responder respond;

  setUp(() {
    respond = (_) => FakeResponse.json(null);
    adapter = FakeAdapter((r) => respond(r));
    api = ContractContentApi(fakeClient(adapter), contract: 'toulouse');
  });

  test('events: one page of 100, client token only', () async {
    respond = (_) => FakeResponse.json(fixtureJson('events.json'));
    final page = await api.events();
    expect(page.items, hasLength(2));
    final r = adapter.last;
    expect(r.path, '$_base/events');
    expect(r.query, {
      'page': ['0'],
      'size': ['100'],
    });
    expect(r.header('accept'), MediaType.any);
    expect(r.header('authorization'), 'Taknv1 client-token');
    expect(r.header('identity'), isNull);
  });

  group('news', () {
    test('reads the RSS feed with the RSS Accept', () async {
      respond = (_) => FakeResponse(200, fixture('news.xml'), contentType: 'application/rss+xml');
      final items = await api.news();
      expect(items, hasLength(3));
      expect(adapter.last.path, '$_base/news/feed/MOBILE');
      expect(adapter.last.header('accept'), 'application/rss+xml');
    });

    test('an empty feed (Lyon) is an empty list', () async {
      respond = (_) => const FakeResponse(200, '', contentType: 'application/rss+xml');
      expect(await api.news(), isEmpty);
    });

    test('malformed XML is a bad response', () async {
      respond = (_) =>
          const FakeResponse(200, '<rss><channel>', contentType: 'application/rss+xml');
      await expectLater(
        api.news(),
        throwsA(isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.badResponse)),
      );
    });
  });

  group('faqs', () {
    test('POST with the Android body and the client token', () async {
      respond = (_) => FakeResponse.json(fixtureJson('faqs.json'));
      final faqs = await api.faqs(FaqTopic.ride);
      expect(faqs, hasLength(2));
      final r = adapter.last;
      expect(r.method, 'POST');
      expect(r.path, '$_base/faqs/search');
      expect(r.json, {'topicId': null, 'language': 'fr', 'code': 'RIDE'});
      expect(r.header('content-type'), MediaType.json);
      expect(r.header('accept'), MediaType.any);
      expect(r.header('identity'), isNull);
    });

    test('a refusal is thrown', () async {
      respond = (_) => FakeResponse.error(400, 'faqs.exception.bad.request');
      await expectLater(api.faqs(FaqTopic.payment), throwsA(isA<AppFailure>()));
    });
  });

  test('offers, one offer, groups and their offers', () async {
    respond = (r) => switch (r.path) {
      '$_base/offers' => FakeResponse.json(fixtureJson('offers.json')),
      '$_base/offers/1100801' => FakeResponse.json((fixtureJson('offers.json')! as List)[1]),
      '$_base/offerGroups' => FakeResponse.json(fixtureJson('offer_groups.json')),
      _ => FakeResponse.json(fixtureJson('offers.json')),
    };
    expect(await api.offers(), hasLength(3));
    expect(adapter.last.header('accept'), MediaType.offer);
    expect((await api.offer(1100801)).price, 100);
    expect(await api.offerGroups(), hasLength(3));
    expect(adapter.last.query, {
      'platform': ['MOBILE'],
    });
    await api.offerGroups(platform: null);
    expect(adapter.last.query, isEmpty);
    expect(await api.offerGroupOffers(1100251), hasLength(3));
    expect(adapter.last.path, '$_base/offerGroups/1100251/offers');
  });

  test('rewards configuration needs the versioned Accept', () async {
    respond = (_) => FakeResponse.json(fixtureJson('rewards_configurations.json'));
    expect((await api.rewardsConfiguration()).promocodeCost, 50);
    expect(adapter.last.path, '$_base/rewards/configurations');
    expect(adapter.last.header('accept'), MediaType.rewards);
  });

  test('defect type groups query', () async {
    respond = (_) => FakeResponse.json(fixtureJson('defect_type_groups.json'));
    expect(await api.defectTypeGroups(), hasLength(9));
    final r = adapter.last;
    expect(r.path, '$_base/defect-type-groups');
    expect(r.query, {
      'locale': ['fr'],
      'withDefectTypes': ['true'],
    });
    expect(r.header('accept'), MediaType.defectTypeGroup);
  });

  test('terms: valid version, all versions, the PDF', () async {
    respond = (r) => switch (r.path) {
      '$_base/cgau/VLS/valid' => FakeResponse.json((fixtureJson('cgau_list.json')! as List).first),
      '$_base/cgau/VLS/valid/file' => FakeResponse.json(fixtureJson('cgau_file.json')),
      _ => FakeResponse.json(fixtureJson('cgau_list.json')),
    };
    expect((await api.validCgau()).version, '6.1');
    expect(adapter.last.header('accept'), MediaType.cgau);
    expect(await api.cgauVersions(), hasLength(7));
    expect(adapter.last.path, '$_base/cgau');
    expect((await api.validCgauFile()).isPdf, isTrue);
    await api.validCgau(type: CgauType.parking).then((_) {}, onError: (_) {});
    expect(adapter.last.path, '$_base/cgau/PARKING/valid');
  });

  test('a list endpoint answering an object is a bad response', () async {
    respond = (_) => FakeResponse.json({'unexpected': true});
    await expectLater(
      api.offers(),
      throwsA(isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.badResponse)),
    );
  });

  test('platform enum stays aligned with the API values', () {
    expect(Platform.fromApi('TERMINAL'), Platform.terminal);
    expect(Platform.fromApi('KIOSK'), Platform.unknown);
  });
}
