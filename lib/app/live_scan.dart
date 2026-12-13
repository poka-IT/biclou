import 'dart:async';

import 'package:clock/clock.dart';

import '../core/log/log.dart';
import '../data/account/account_api.dart';
import '../data/account/contract_content_api.dart';
import '../data/account/models/account.dart';
import '../data/account/models/common.dart';
import '../data/account/models/content.dart';
import '../data/account/models/offer.dart';
import '../data/account/models/payment.dart';
import '../data/account/models/stats.dart';
import '../data/api/api_client.dart';
import '../data/stations/stations_api.dart';
import '../domain/activity.dart';
import '../domain/offers.dart';

/// What one route of [Routes] answered during a live scan.
final class ScanResult {
  const ScanResult(this.route, {this.exchange, this.skipped});

  final ApiRoute route;

  /// The last exchange the client reported for this route.
  final Exchange? exchange;

  /// Why the route was not sent.
  final String? skipped;

  /// The server understood the request: a 2xx, or a 404 that names the
  /// missing thing with an error code. A 5xx, a 406, a 415, an HTML page
  /// or a bare 4xx is a request shape to investigate.
  bool get ok {
    final e = exchange;
    if (skipped != null || e == null || e.html) return false;
    final status = e.status;
    if (status == null) return false;
    return (status >= 200 && status < 300) || (status == 404 && e.errorCode != null);
  }

  /// The route's shape and the answer: no path, no value, nothing personal.
  Map<String, Object?> toJson() => {
    'method': route.method,
    'template': route.template,
    'accept': route.accept,
    'contentType': route.contentType,
    'body': route.body.name,
    if (skipped != null) 'skipped': skipped,
    if (exchange != null) ...{
      'status': exchange!.status,
      'errorCode': exchange!.errorCode,
      if (exchange!.html) 'html': true,
      if (exchange!.failure != null) 'failure': exchange!.failure,
    },
    'ok': ok,
  };
}

/// Sends every route of [Routes] that leaves no trace, in the exact shape
/// Biclou sends it, through the app's own API classes, and reports what the
/// server answered (docs/api.md §4.6).
///
/// Reads go as the screens send them. Writes go only when they change
/// nothing or are undone at once: a favourite added then removed, the
/// rewards and profile values set to what they already are, a receipt, a
/// quote, an FAQ search. The client refuses every [Scan.never] route for
/// the length of the scan, so a bug here cannot unlock a bike, book one,
/// spend points, buy or write to customer service.
///
/// Debug builds only, started by `--dart-define=BICLOU_LIVE_SCAN=true`
/// (`lib/app/live_scan_runner.dart`).
class LiveScan {
  LiveScan({
    required this.client,
    required this.stations,
    required this.content,
    required this.account,
  });

  final ApiClient client;
  final StationsApi stations;
  final ContractContentApi content;
  final AccountApi account;

  final _seen = <String, Exchange>{};
  final _skipped = <String, String>{};

  /// Runs the scan and returns its report, `tool/api_reference/live_scan.json`.
  Future<Map<String, Object?>> run({required String appVersion}) async {
    final previous = client.observer;
    client.observer = (e) {
      _seen[e.route.name] = e;
      previous?.call(e);
    };
    client.refuseIrreversible = true;
    try {
      await _public();
      await _account();
    } finally {
      client.observer = previous;
      client.refuseIrreversible = false;
    }
    final results = [
      for (final r in Routes.all)
        ScanResult(
          r,
          exchange: _seen[r.name],
          skipped: _seen.containsKey(r.name)
              ? null
              : r.scan == Scan.never
              ? 'not sent by the scan'
              : _skipped[r.name] ?? 'not reached',
        ),
    ];
    return {
      'scanned': clock.now().toIso8601String().substring(0, 10),
      'app': appVersion,
      'contract': account.contract,
      'routes': {for (final r in results) r.route.name: r.toJson()},
    };
  }

  void _skip(ApiRoute route, String why) => _skipped[route.name] = why;

  /// Runs [step]; a failure is already in the report through the observer.
  Future<T?> _try<T>(Future<T> Function() step) async {
    try {
      return await step();
    } catch (e) {
      log.d('scan', 'step failed', {'error': '$e'});
      return null;
    }
  }

  Future<void> _public() async {
    final contract = account.contract;
    await _try(stations.contractsRaw);
    final raw = await _try(() => stations.stationsRaw(contract));
    final numbers = [for (final s in parseStations(raw ?? const [])) s.number];
    await _try(() => stations.live(contract));
    await _try(() => stations.cardTerminals(contract));
    if (numbers.isEmpty) {
      _skip(Routes.station, 'no station');
      _skip(Routes.bikes, 'no station');
    } else {
      await _try(() => stations.station(contract, numbers.first));
      await _try(() => stations.bikes(contract, numbers.first));
    }

    await _try(content.events);
    await _try(content.news);
    await _try(() => content.faqs(FaqTopic.ride));
    final offers = await _try(content.offers) ?? const <Offer>[];
    if (offers.isEmpty) {
      _skip(Routes.offer, 'no offer');
    } else {
      await _try(() => content.offer(offers.first.id));
    }
    final groups = await _try(content.offerGroups) ?? const <OfferGroup>[];
    if (groups.isEmpty) {
      _skip(Routes.offerGroupOffers, 'no offer group');
    } else {
      await _try(() => content.offerGroupOffers(groups.first.id));
    }
    await _try(content.rewardsConfiguration);
    await _try(content.defectTypeGroups);
    await _try(content.validCgau);
    await _try(content.cgauVersions);
    await _try(content.validCgauFile);
  }

  Future<void> _account() async {
    final profile = await _try(account.account);
    final email = profile?.email;
    if (email == null || email.isEmpty) {
      _skip(Routes.accountId, 'no e-mail on the profile');
    } else {
      await _try(() => AccountApi.resolveAccountId(client, account.contract, email));
    }
    await _try(account.alerts);
    await _try(account.cgauState);

    final subs = await _try(account.subscriptions) ?? const [];
    if (subs.isEmpty) {
      _skip(Routes.subscription, 'no current subscription');
      _skip(Routes.subscriptionStatuses, 'no current subscription');
    } else {
      await _try(() => account.subscription(subs.first.id));
      await _try(() => account.subscriptionStatuses(subs.first.id));
    }

    await _try(account.ongoingTrips);
    await _try(() => account.trips(page: 0, size: 100));
    final now = clock.now();
    await _try(
      () => account.stats(
        period: StatsPeriod.month,
        start: now.subtract(const Duration(days: 30)),
        end: now,
      ),
    );
    await _try(account.bookings);
    final rewards = await _try(account.rewards);
    await _try(account.rewardsHistory);
    await _try(account.paymentMethod);
    await _try(account.balance);

    final transactions = await _try(account.transactions) ?? const [];
    if (transactions.isEmpty) {
      _skip(Routes.transaction, 'no transaction');
      _skip(Routes.transactionBill, 'no transaction');
    } else {
      await _try(() => account.transaction(transactions.first.id));
      await _try(() => account.transactionBill(transactions.first.id));
    }

    final periodSales = await _try(
      () => account.sales(
        infoType: SaleInfoType.period,
        natures: const {TransactionNature.subscription},
        statuses: const {PaymentStatus.paid},
      ),
    );
    final receipts = periodReceipts(periodSales ?? const []);
    if (receipts.isEmpty) {
      _skip(Routes.periodReceipt, 'no paid period');
    } else {
      await _try(
        () => account.periodReceipt(receipts.first.subscriptionId, receipts.first.periodId),
      );
    }

    await _try(account.availableOfferIds);
    final groups = await _try(content.offerGroups) ?? const <OfferGroup>[];
    if (groups.isEmpty) {
      _skip(Routes.accountOfferGroupOffers, 'no offer group');
    } else {
      await _try(() => account.offerGroupEligibility(groups.first.id));
    }

    await _quote();

    // Writes that leave the account as it was.
    if (rewards == null) {
      _skip(Routes.rewardsAutoSpend, 'rewards unread');
    } else {
      await _try(() => account.setAutoSpend(rewards.autoSpend));
    }
    await _sameProfile(profile);
    await _bookmarkRoundTrip(profile);
  }

  /// A quote for the first offer the app can sell; charges nothing.
  Future<void> _quote() async {
    final offers = await _try(content.offers) ?? const <Offer>[];
    for (final o in offers) {
      final badge = purchaseBadge(o);
      if (badge == null || !sellsInApp(o)) continue;
      await _try(
        () => account.quote(
          offerId: o.id,
          badgeId: badge.id,
          request: QuoteRequest(subscriptionStart: clock.now()),
        ),
      );
      return;
    }
    _skip(Routes.quote, 'no offer sold in the app');
  }

  /// `PATCH` of one profile field with the value it already has.
  Future<void> _sameProfile(Account? profile) async {
    final patch = switch (profile) {
      Account(:final String country) => AccountPatch(country: country),
      Account(:final String city) => AccountPatch(city: city),
      Account(:final String zipCode) => AccountPatch(zipCode: zipCode),
      Account(:final String sex) => AccountPatch(sex: sex),
      // Names are masked in the journal (lib/core/log/redact.dart).
      Account(:final String firstName) => AccountPatch(firstName: firstName),
      _ => null,
    };
    if (patch == null) {
      _skip(Routes.accountUpdate, 'no field to set to itself');
      return;
    }
    await _try(() => account.updateAccount(patch));
  }

  /// Adds a station that is not a favourite, then removes it, then checks
  /// the favourites are as they were.
  Future<void> _bookmarkRoundTrip(Account? profile) async {
    if (profile == null) {
      _skip(Routes.bookmarkAdd, 'profile unread');
      _skip(Routes.bookmarkRemove, 'profile unread');
      return;
    }
    final raw = await _try(() => stations.stationsRaw(account.contract)) ?? const [];
    final kept = profile.stationBookmarks.toSet();
    final free = [
      for (final s in parseStations(raw))
        if (!kept.contains(s.number)) s.number,
    ];
    if (free.isEmpty) {
      _skip(Routes.bookmarkAdd, 'no station outside the favourites');
      _skip(Routes.bookmarkRemove, 'no station outside the favourites');
      return;
    }
    final n = free.first;
    await _try(() => account.addStationBookmark(n));
    await _try(() => account.removeStationBookmark(n));
    final after = await _try(account.stationBookmarks);
    if (after == null || after.toSet().difference(kept).isNotEmpty) {
      // Removing is idempotent: one more try, then say it loudly.
      await _try(() => account.removeStationBookmark(n));
      log.e('scan', 'favourites not restored', data: {'station': n});
    }
  }
}
