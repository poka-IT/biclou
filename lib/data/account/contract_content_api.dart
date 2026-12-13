import 'package:xml/xml.dart';

import '../../core/error/failure.dart';
import '../../core/log/log.dart';
import '../api/api_client.dart';
import '../api/media_types.dart';
import 'models/cgau.dart';
import 'models/common.dart';
import 'models/content.dart';
import 'models/defect.dart';
import 'models/document.dart';
import 'models/offer.dart';
import 'models/rewards.dart';

/// Contract-level content that needs only the client token
/// (docs/api.md §5.2, §5.6, §5.9, §5.12): station events, news, FAQ, offers, the
/// loyalty programme, defect types, terms of use.
///
/// Not `final`: tests and the app substitute fakes with `implements`.
class ContractContentApi {
  ContractContentApi(this._client, {required this.contract});

  final ApiClient _client;

  /// Contract name, `toulouse`.
  final String contract;

  String get _base => '/contracts/${Uri.encodeComponent(contract)}';

  /// Station events (closings), `GET /events?page=&size=`, a Spring page.
  /// The official app reads one page of 100 without an `Accept`.
  Future<ApiPage<ContractEvent>> events({int page = 0, int size = 100}) => _client.read(
    '$_base/events',
    query: {'page': page, 'size': size},
    accept: MediaType.any,
    op: 'events',
    parse: (json) => ApiPage.fromJson(json, ContractEvent.fromJson, 'event'),
  );

  /// The news RSS feed, `GET /news/feed/{platform}` (docs/api.md §5.2). Shown
  /// only when the contract's `news.activated.onmobile` feature is true
  /// (true at Toulouse, false at Lyon where the feed is empty).
  Future<List<NewsItem>> news({String platform = 'MOBILE'}) async {
    final text = await _client.readText(
      '$_base/news/feed/${Uri.encodeComponent(platform)}',
      accept: MediaType.rss,
      op: 'news',
    );
    try {
      return NewsItem.parseRss(text);
    } on XmlException catch (e, st) {
      final f = AppFailure(FailureKind.badResponse, operation: 'news', cause: e, stack: st);
      log.failure('content', f, 'news feed is not valid XML');
      throw f;
    }
  }

  /// FAQ entries of a topic, `POST /faqs/search` with the Android body
  /// `{ topicId: null, language, code }` and no `Accept` (docs/api.md §5.12).
  /// A read sent as a POST: never retried, and a failure is thrown.
  Future<List<Faq>> faqs(FaqTopic topic, {String language = 'fr'}) async {
    final result = await _client.write(
      'POST',
      '$_base/faqs/search',
      body: {'topicId': null, 'language': language, 'code': topic.api},
      contentType: MediaType.json,
      accept: MediaType.any,
      auth: Auth.client,
      idempotent: true,
      op: 'faqs',
      parse: (json) => parseList(json, Faq.fromJson, 'faq'),
    );
    return result.valueOrThrow;
  }

  /// Every offer of the contract, `GET /offers` in `vnd.offer.v2`, private
  /// and terminal ones included: filter on [Offer.platforms].
  Future<List<Offer>> offers() => _client.read(
    '$_base/offers',
    accept: MediaType.offer,
    op: 'offers',
    parse: (json) => parseList(json, Offer.fromJson, 'offer'),
  );

  /// `GET /offers/{id}`.
  Future<Offer> offer(int offerId) => _client.read(
    '$_base/offers/$offerId',
    accept: MediaType.offer,
    op: 'offer',
    parse: (json) => Offer.fromJson(requireObject(json, 'offer')),
  );

  /// Offer groups, `GET /offerGroups[?platform=MOBILE]`.
  Future<List<OfferGroup>> offerGroups({Platform? platform = Platform.mobile}) => _client.read(
    '$_base/offerGroups',
    query: {if (platform != null) 'platform': platform.api},
    accept: MediaType.offer,
    op: 'offerGroups',
    parse: (json) => parseList(json, OfferGroup.fromJson, 'offer group'),
  );

  /// The offers of a group, `GET /offerGroups/{g}/offers`.
  Future<List<Offer>> offerGroupOffers(int groupId) => _client.read(
    '$_base/offerGroups/$groupId/offers',
    accept: MediaType.offer,
    op: 'offerGroup.offers',
    parse: (json) => parseList(json, Offer.fromJson, 'offer'),
  );

  /// The loyalty programme, `GET /rewards/configurations`. Needs
  /// `vnd.rewards.v5`: `*/*` answers `415`, `application/json` `406`.
  Future<RewardsConfiguration> rewardsConfiguration() => _client.read(
    '$_base/rewards/configurations',
    accept: MediaType.rewards,
    op: 'rewards.configurations',
    parse: RewardsConfiguration.fromJson,
  );

  /// Defect types by group, for "je déconseille ce vélo",
  /// `GET /defect-type-groups?locale=&withDefectTypes=true` (docs/api.md §5.2).
  /// Refused to the website's client token (`403 role.not.allowed`); the
  /// Android token reads it.
  Future<List<DefectTypeGroup>> defectTypeGroups({String locale = 'fr'}) => _client.read(
    '$_base/defect-type-groups',
    query: {'locale': locale, 'withDefectTypes': true},
    accept: MediaType.defectTypeGroup,
    op: 'defectTypeGroups',
    parse: (json) => parseList(json, DefectTypeGroup.fromJson, 'defect type group'),
  );

  /// The terms in force for [type], `GET /cgau/{type}/valid`. Its version
  /// is the `cgauVersion` of subscription processes.
  Future<Cgau> validCgau({CgauType type = CgauType.vls}) => _client.read(
    '$_base/cgau/${type.api}/valid',
    accept: MediaType.cgau,
    op: 'cgau.valid',
    parse: (json) => Cgau.fromJson(requireObject(json, 'cgau')),
  );

  /// Every terms version, `GET /cgau`.
  Future<List<Cgau>> cgauVersions() => _client.read(
    '$_base/cgau',
    accept: MediaType.cgau,
    op: 'cgau.versions',
    parse: (json) => parseList(json, Cgau.fromJson, 'cgau'),
  );

  /// The PDF of the terms in force, `GET /cgau/{type}/valid/file`: a JSON
  /// envelope with the PDF in base64 (~450 KB).
  Future<EncodedDocument> validCgauFile({CgauType type = CgauType.vls}) => _client.read(
    '$_base/cgau/${type.api}/valid/file',
    accept: MediaType.cgau,
    op: 'cgau.file',
    parse: (json) => EncodedDocument.fromJson(requireObject(json, 'cgau file')),
  );
}
