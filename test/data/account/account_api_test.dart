import 'dart:typed_data';

import 'package:biclou/core/error/error_codes.dart';
import 'package:biclou/core/error/failure.dart';
import 'package:biclou/core/json.dart';
import 'package:biclou/data/account/account_api.dart';
import 'package:biclou/data/account/models/account.dart';
import 'package:biclou/data/account/models/booking.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/offer.dart';
import 'package:biclou/data/account/models/payment.dart';
import 'package:biclou/data/account/models/process.dart';
import 'package:biclou/data/account/models/rewards.dart';
import 'package:biclou/data/account/models/stats.dart';
import 'package:biclou/data/account/models/subscription.dart';
import 'package:biclou/data/account/models/support.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/data/api/media_types.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_api.dart';

const _base = '/contracts/toulouse/accounts/acc-1';

const _unlockBody = UnlockRequest(stationNumber: 2002, standNumber: 12, bikeNumber: 20449);

const _bookingRequest = BookingRequest(
  stationId: '88888888-8888-4888-8888-888888888888',
  stationNumber: 2002,
  standNumber: 12,
  subscriptionId: '22222222-2222-4222-8222-222222222222',
  bikeId: '99999999-9999-4999-8999-999999999999',
);

Matcher _failureWith({FailureKind? kind, String? code, ApiError? apiError}) => isA<AppFailure>()
    .having((f) => kind == null || f.kind == kind, 'kind ${kind?.name}', isTrue)
    .having((f) => code == null || f.code == code, 'code $code', isTrue)
    .having((f) => apiError == null || f.apiError == apiError, 'apiError $apiError', isTrue);

Json _trip(String id) => {'id': id, 'status': 'FINISHED', 'duration': 3};

/// The app and other tests replace the wrapper with `implements`.
final class _FakeAccountApi implements AccountApi {
  @override
  String get contract => 'toulouse';

  @override
  String get accountId => 'acc-1';

  @override
  Future<RewardsBalance> rewards() async => const RewardsBalance(balance: 42);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('a fake can stand in for AccountApi', () async {
    final AccountApi fake = _FakeAccountApi();
    expect((await fake.rewards()).balance, 42);
  });

  late FakeAdapter adapter;
  late AccountApi api;
  late Responder respond;

  setUp(() {
    respond = (_) => FakeResponse.json(null);
    adapter = FakeAdapter((r) => respond(r));
    api = AccountApi(fakeClient(adapter), contract: 'toulouse', accountId: 'acc-1');
  });

  group('account id', () {
    test('resolves the email with the identity, as a JSON string', () async {
      respond = (_) => FakeResponse.json('11111111-1111-4111-8111-111111111111');
      final id = await AccountApi.resolveAccountId(
        fakeClient(adapter),
        'toulouse',
        ' camille.exemple@example.org ',
      );
      expect(id, '11111111-1111-4111-8111-111111111111');
      final r = adapter.last;
      expect(r.method, 'GET');
      expect(r.path, '/contracts/toulouse/accounts/camille.exemple%40example.org/id');
      expect(r.header('accept'), MediaType.json);
      expect(r.header('authorization'), 'Taknv1 client-token');
      expect(r.header('identity'), 'identity-token');
    });

    test('a non-string answer is a bad response', () async {
      respond = (_) => FakeResponse.json({'id': 'x'});
      await expectLater(
        AccountApi.resolveAccountId(fakeClient(adapter), 'toulouse', 'a@b.c'),
        throwsA(_failureWith(kind: FailureKind.badResponse)),
      );
    });
  });

  group('profile', () {
    test('reads the account with its media type and identity', () async {
      respond = (_) => FakeResponse.json(fixtureJson('account.json'));
      final a = await api.account();
      expect(a.firstName, 'Camille');
      expect(adapter.last.path, _base);
      expect(adapter.last.header('accept'), MediaType.account);
      expect(adapter.last.header('identity'), 'identity-token');
    });

    test('bookmarks come from the profile', () async {
      respond = (_) => FakeResponse.json(fixtureJson('account.json'));
      expect(await api.stationBookmarks(), [2002, 45, 12, 7]);
    });

    test('update sends only the fields set', () async {
      respond = (_) => FakeResponse.json(fixtureJson('account.json'));
      final res = await api.updateAccount(const AccountPatch(phoneNumber: '+33600000001'));
      expect(res, isA<WriteOk<Account>>());
      final r = adapter.last;
      expect(r.method, 'PATCH');
      expect(r.header('content-type'), MediaType.account);
      expect(r.header('accept'), MediaType.any);
      expect(r.json, {'phoneNumber': '+33600000001'});
    });

    test('a refused phone number is a certain business failure', () async {
      respond = (_) => FakeResponse.error(400, 'accounts.exception.validation.failed');
      final res = await api.updateAccount(const AccountPatch(phoneNumber: '12'));
      expect(res, isA<WriteFailed<Account>>().having((f) => f.certain, 'certain', isTrue));
      expect(
        (res as WriteFailed<Account>).failure,
        _failureWith(kind: FailureKind.business, apiError: ApiError.accountValidationFailed),
      );
    });

    test('alerts and terms state', () async {
      respond = (r) => r.path.endsWith('/alerts')
          ? FakeResponse.json(fixtureJson('alerts.json'))
          : FakeResponse.json({'vlsCgauValidated': true});
      expect(await api.alerts(), hasLength(3));
      expect(adapter.last.path, '$_base/alerts');
      expect((await api.cgauState()).vls, isTrue);
      expect(adapter.last.path, '$_base/cgau');
    });

    test(
      'bookmarks go out as the Toulouse website sends them, account type in Content-Type',
      () async {
        // Content-Type application/json: 500 on both, on two Toulouse accounts;
        // the account type: 200 and 204 (measured 2026-12-13, docs/api.md §10.1
        // point 22).
        respond = (r) =>
            r.method == 'DELETE' ? const FakeResponse(204, '') : FakeResponse.json(2002);
        expect(await api.addStationBookmark(2002), isA<WriteOk<void>>());
        expect(adapter.last.method, 'POST');
        expect(adapter.last.path, '$_base/stationbookmarks/2002');
        expect(adapter.last.header('accept'), MediaType.account);
        expect(adapter.last.header('content-type'), MediaType.account);
        expect(adapter.last.json, <String, Object?>{});
        expect(await api.removeStationBookmark(2002), isA<WriteOk<void>>());
        expect(adapter.last.method, 'DELETE');
        expect(adapter.last.path, '$_base/stationbookmarks/2002');
        expect(adapter.last.header('accept'), MediaType.account);
        expect(adapter.last.header('content-type'), MediaType.account);
      },
    );
  });

  group('subscriptions', () {
    test('usable subscriptions: current and unlocked, then the usable filter', () async {
      respond = (_) => FakeResponse.json(fixtureJson('subscriptions.json'));
      final subs = await api.usableSubscriptions();
      expect(subs.map((s) => s.id), ['22222222-2222-4222-8222-222222222222']);
      final r = adapter.last;
      expect(r.path, '$_base/subscriptions');
      expect(r.header('accept'), MediaType.subscription);
      // No typeList: the Android filter ST/LT would drop the CT tickets of
      // Toulouse (docs/api.md §6.1 step 3); the types are filtered here.
      expect(r.query, {
        'periods': ['CURRENT'],
        'isLocked': ['false'],
      });
    });

    test('usable subscriptions keep ST, LT and CT tickets, not the others', () async {
      Json s(String id, String type) => {
        'id': id,
        'type': type,
        'isLocked': false,
        'periods': [
          {'id': 'p-$id'},
        ],
        'statuses': <Object?>[],
      };
      respond = (_) => FakeResponse.json([
        s('st', 'ST'),
        s('lt', 'LT'),
        s('ct', 'CT'),
        s('park', 'PARKING'),
        s('bat', 'BATTERY'),
      ]);
      final subs = await api.usableSubscriptions();
      expect(subs.map((s) => s.id), ['st', 'lt', 'ct']);
    });

    test('periods comma-joined, excluded statuses repeated, sort', () async {
      respond = (_) => FakeResponse.json(<Object?>[]);
      await api.subscriptions(
        periods: const {PeriodFilter.current, PeriodFilter.past},
        excludeStatuses: const {SubscriptionStatus.closed, SubscriptionStatus.expired},
        newestFirst: true,
      );
      expect(adapter.last.query, {
        'periods': ['CURRENT,PAST'],
        'noStatus': ['CLOSED', 'EXPIRED'],
        'sort': ['DESC'],
      });
    });

    test('one subscription, its statuses, a period receipt', () async {
      respond = (r) {
        if (r.path.endsWith('/statuses')) {
          return FakeResponse.json([
            {'value': 'EXPIRED', 'locking': true},
          ]);
        }
        if (r.path.endsWith('/reports')) return FakeResponse.json(fixtureJson('cgau_file.json'));
        return FakeResponse.json((fixtureJson('subscriptions.json')! as List).first);
      };
      expect((await api.subscription('sub 1')).displayRef, 'S0AB');
      expect(adapter.last.path, '$_base/subscriptions/sub%201');
      expect((await api.subscriptionStatuses('s')).single.status, SubscriptionStatus.expired);
      final receipt = (await api.periodReceipt('s', 'p')).valueOrThrow;
      expect(receipt.isPdf, isTrue);
      expect(adapter.last.method, 'POST');
      expect(adapter.last.path, '$_base/subscriptions/s/periods/p/reports');
      expect(adapter.last.header('accept'), MediaType.json);
      expect(adapter.last.body, anyOf(isNull, isEmpty));
    });
  });

  group('trips', () {
    test('history filter as repeated status', () async {
      respond = (_) => FakeResponse.json(fixtureJson('trips.json'));
      final trips = await api.trips();
      expect(trips, hasLength(3));
      expect(adapter.last.path, '$_base/trips');
      expect(adapter.last.header('accept'), MediaType.trip);
      expect(adapter.last.query, {
        'status': ['FINISHED', 'ERROR', 'REVERSED'],
      });
    });

    test('ongoing trips', () async {
      respond = (_) => FakeResponse.json(fixtureJson('trips_ongoing.json'));
      expect((await api.ongoingTrips()).single.bikeNumber, 20449);
      expect(adapter.last.path, '$_base/trips/ongoing');
    });

    test('history walks the pages until a short page', () async {
      final pages = [
        [_trip('a'), _trip('b')],
        [_trip('c'), _trip('d')],
        [_trip('e')],
      ];
      respond = (r) => FakeResponse.json(pages[int.parse(r.query['page']!.single)]);
      final h = await api.tripHistory(pageSize: 2);
      expect(h.complete, isTrue);
      expect(h.trips.map((t) => t.id), ['a', 'b', 'c', 'd', 'e']);
      expect(adapter.requests, hasLength(3));
      expect(adapter.last.query['size'], ['2']);
    });

    test('history stops when the server ignores the page', () async {
      respond = (_) => FakeResponse.json([_trip('a'), _trip('b')]);
      final h = await api.tripHistory(pageSize: 2);
      expect(h.complete, isTrue);
      expect(h.trips.map((t) => t.id), ['a', 'b']);
      expect(adapter.requests, hasLength(2));
    });

    test('history marks itself incomplete at the page limit', () async {
      respond = (r) {
        final p = r.query['page']!.single;
        return FakeResponse.json([_trip('${p}a'), _trip('${p}b')]);
      };
      final h = await api.tripHistory(pageSize: 2, maxPages: 3);
      expect(h.complete, isFalse);
      expect(h.trips, hasLength(6));
    });

    test('rating: echoed back, or the request when the body is empty', () async {
      respond = (r) => FakeResponse.json(r.json);
      final rating = TripRating.discourage(bikeNumber: 20449, contract: 'toulouse', rating: 60);
      final res = await api.rateTrip('t-1', rating);
      expect(res.valueOrThrow.rating, 60);
      expect(adapter.last.path, '$_base/trips/t-1/rate');
      expect(adapter.last.header('content-type'), MediaType.trip);
      expect(adapter.last.json, rating.toJson());
      respond = (_) => FakeResponse.json(null);
      expect((await api.rateTrip('t-1', rating)).valueOrThrow, same(rating));
    });

    test('stats: bounds in UTC, types repeated, 404 as empty', () async {
      respond = (_) => FakeResponse.json(fixtureJson('stats.json'));
      final series = await api.stats(
        period: StatsPeriod.week,
        start: DateTime.utc(2026, 3, 1, 23),
        end: DateTime.utc(2026, 3, 8, 22, 59, 59),
        types: const {StatsType.tripsCountsMechanical, StatsType.tripsDurations},
      );
      expect(series, hasLength(3));
      expect(adapter.last.path, '$_base/stats');
      expect(adapter.last.header('accept'), MediaType.stats);
      expect(adapter.last.query, {
        'startDate': ['2026-03-01T23:00:00'],
        'endDate': ['2026-03-08T22:59:59'],
        'period': ['WEEK'],
        'statsType': ['TRIPS_COUNTS_MECA', 'TRIPS_DURATIONS'],
      });

      respond = (_) => FakeResponse.error(404, 'stats.exception.stats.not.found');
      expect(
        await api.stats(
          period: StatsPeriod.month,
          start: DateTime.utc(2026),
          end: DateTime.utc(2026, 2),
        ),
        isEmpty,
      );
    });

    test('stats: another 404 still throws', () async {
      respond = (_) => FakeResponse.error(404, 'accounts.exception.notfound.contract.account');
      await expectLater(
        api.stats(period: StatsPeriod.week, start: DateTime.utc(2026), end: DateTime.utc(2026, 2)),
        throwsA(_failureWith(apiError: ApiError.accountNotFound)),
      );
    });
  });

  group('unlock', () {
    Future<WriteResult<ReleaseState>> unlockWith(FakeResponse answer) {
      respond = (_) => answer;
      return api.unlock('sub-1', _unlockBody);
    }

    test('sends the trip type in Content-Type alone, as the Android app', () async {
      final res = await unlockWith(FakeResponse.json({'transactionState': 'OK'}));
      expect(res, isA<WriteOk<ReleaseState>>().having((o) => o.value, 'value', ReleaseState.ok));
      final r = adapter.last;
      expect(r.method, 'POST');
      expect(r.path, '$_base/subscriptions/sub-1/trips');
      expect(r.header('content-type'), MediaType.trip);
      // No Accept in the Android app (DC §5.6); */* is the same request
      // (RFC 9110 §12.5.1).
      expect(r.header('accept'), MediaType.any);
      expect(r.header('identity'), 'identity-token');
      expect(r.json, _unlockBody.toJson());
    });

    for (final (state, error) in [
      ('NOK', ApiError.releaseRefused),
      ('ABORT', ApiError.releaseAborted),
      ('NOT_CONNECTED', ApiError.releaseNoBikeAtStand),
    ]) {
      test('$state is a certain failure', () async {
        final res = await unlockWith(FakeResponse.json({'transactionState': state}));
        expect(res, isA<WriteFailed<ReleaseState>>().having((f) => f.certain, 'certain', isTrue));
        final f = (res as WriteFailed<ReleaseState>).failure;
        expect(f, _failureWith(kind: FailureKind.business, code: 'transactionState.$state'));
        expect(f.apiError, error);
        expect(f.status, 200);
        expect(f.operation, 'unlock');
      });
    }

    for (final (body, code) in [
      ({'transactionState': 'TIME_OUT'}, 'transactionState.TIME_OUT'),
      ({'transactionState': 'RUNNING'}, 'transactionState.RUNNING'),
      ({'transactionState': 'UNKNOW'}, 'transactionState.UNKNOW'),
      ({'transactionState': 'SOMETHING_NEW'}, 'transactionState.missing'),
      (<String, Object?>{}, 'transactionState.missing'),
    ]) {
      test('$body leaves the outcome uncertain', () async {
        final res = await unlockWith(FakeResponse.json(body));
        expect(res, isA<WriteFailed<ReleaseState>>().having((f) => f.certain, 'certain', isFalse));
        expect(
          (res as WriteFailed<ReleaseState>).failure,
          _failureWith(kind: FailureKind.uncertain, code: code),
        );
      });
    }

    test('TIME_OUT maps to its catalogued code', () async {
      final res = await unlockWith(FakeResponse.json({'transactionState': 'TIME_OUT'}));
      expect((res as WriteFailed<ReleaseState>).failure.apiError, ApiError.releaseDockTimeout);
    });

    test('a 4xx with a code is a certain failure', () async {
      final res = await unlockWith(
        FakeResponse.error(400, 'trips.exception.invalid.customer.credit'),
      );
      expect(res, isA<WriteFailed<ReleaseState>>().having((f) => f.certain, 'certain', isTrue));
      expect((res as WriteFailed<ReleaseState>).failure.apiError, ApiError.insufficientCredit);
    });

    test('a 502 is uncertain and is not retried', () async {
      final res = await unlockWith(const FakeResponse(502, ''));
      expect(res, isA<WriteFailed<ReleaseState>>().having((f) => f.certain, 'certain', isFalse));
      expect(adapter.requests, hasLength(1));
    });

    test('an unreadable 2xx is uncertain', () async {
      final res = await unlockWith(FakeResponse.json(['not', 'an', 'object']));
      expect(res, isA<WriteFailed<ReleaseState>>().having((f) => f.certain, 'certain', isFalse));
    });

    test('classifyUnlock passes failures through', () {
      final failed = WriteFailed<ReleaseState>(AppFailure(FailureKind.offline), certain: true);
      expect(AccountApi.classifyUnlock(failed), same(failed));
    });
  });

  group('bookings', () {
    test('an empty body reads as no booking', () async {
      expect(await api.bookings(), isEmpty);
      expect(adapter.last.path, '$_base/bookings');
      expect(adapter.last.header('accept'), MediaType.any);
    });

    test('book: the answer for this bike is a success', () async {
      respond = (_) => FakeResponse.json(fixtureJson('booking.json'));
      final res = await api.book(_bookingRequest);
      expect(res.valueOrThrow.standNumber, 12);
      final r = adapter.last;
      expect(r.method, 'POST');
      expect(r.header('content-type'), MediaType.json);
      expect(r.text, startsWith('{"stationId":'));
      expect(r.json, _bookingRequest.toJson());
    });

    test('book: an answer for another bike is uncertain', () async {
      final other = fixtureJson('booking.json')! as Json;
      other['bikeId'] = 'another-bike';
      respond = (_) => FakeResponse.json(other);
      final res = await api.book(_bookingRequest);
      expect(res, isA<WriteFailed<Booking>>().having((f) => f.certain, 'certain', isFalse));
      expect(
        (res as WriteFailed<Booking>).failure,
        _failureWith(kind: FailureKind.uncertain, code: 'booking.unconfirmed'),
      );
    });

    test('book: a refusal stays certain', () async {
      respond = (_) => FakeResponse.error(409, 'booking.exception.bike.already.reserved');
      final res = await api.book(_bookingRequest);
      expect(res, isA<WriteFailed<Booking>>().having((f) => f.certain, 'certain', isTrue));
      expect((res as WriteFailed<Booking>).failure.apiError, ApiError.bikeAlreadyReserved);
    });
  });

  group('rewards', () {
    test('balance; a new account is empty', () async {
      respond = (_) => FakeResponse.json(fixtureJson('rewards.json'));
      expect((await api.rewards()).balance, 6);
      expect(adapter.last.header('accept'), MediaType.rewards);
      respond = (_) => FakeResponse.error(404, 'rewards.exception.notfound.account');
      expect(await api.rewards(), RewardsBalance.empty);
    });

    test('history page; a new account is an empty last page', () async {
      respond = (_) => FakeResponse.json(fixtureJson('rewards_history.json'));
      expect((await api.rewardsHistory()).items, hasLength(3));
      expect(adapter.last.path, '$_base/rewards/history');
      expect(adapter.last.query, {
        'page': ['0'],
      });
      respond = (_) => FakeResponse.error(404, 'rewards.exception.notfound.account');
      final empty = await api.rewardsHistory(page: 2);
      expect(empty.items, isEmpty);
      expect(empty.number, 2);
      expect(empty.isLast, isTrue);
    });

    test('auto spend and promocode', () async {
      respond = (r) => r.path.endsWith('/promocode')
          ? FakeResponse.json({'promoCode': 'ABC', 'offerId': 1100801, 'badgeId': 1100401})
          : FakeResponse.json(fixtureJson('rewards.json'));
      expect((await api.setAutoSpend(false)).valueOrThrow.balance, 6);
      expect(adapter.last.method, 'PATCH');
      expect(adapter.last.header('content-type'), MediaType.rewards);
      expect(adapter.last.json, {'autoSpend': false});
      expect((await api.consumePromocode()).valueOrThrow.promoCode, 'ABC');
      expect(adapter.last.path, '$_base/rewards/consume/promocode');
    });
  });

  group('payment', () {
    test('method, balance, transactions', () async {
      respond = (r) => switch (r.path) {
        '$_base/payment' => FakeResponse.json(fixtureJson('payment.json')),
        '$_base/balance' => FakeResponse.json({'due': 0, 'dueToControl': 0, 'credit': 0}),
        '$_base/transactions' => FakeResponse.json(fixtureJson('transactions.json')),
        _ => FakeResponse.json((fixtureJson('transactions.json')! as List).last),
      };
      expect((await api.paymentMethod()).cardLast4, '4242');
      expect(adapter.last.header('accept'), MediaType.payment);
      expect(await api.balance(), const Balance());
      expect(adapter.last.header('accept'), MediaType.balance);
      expect(await api.transactions(), hasLength(2));
      expect(adapter.last.header('accept'), MediaType.transaction);
      expect(adapter.last.query, {
        'showRegulationId': ['true'],
      });
      expect((await api.transaction('tx-2')).sales, hasLength(2));
      expect(adapter.last.path, '$_base/transactions/tx-2');
    });

    test('the bill comes back as raw bytes, with the transaction content type', () async {
      const pdf = [0x25, 0x50, 0x44, 0x46, 0x2d, 0xe2, 0xff];
      respond = (_) => FakeResponse.bytes(pdf, contentType: 'application/pdf');
      expect(await api.transactionBill('tx-1'), pdf);
      expect(adapter.last.path, '$_base/transactions/tx-1/bill');
      expect(adapter.last.header('Accept'), '*/*');
      expect(adapter.last.header('content-type'), contains('vnd.transaction.v1'));
      expect(adapter.last.header('Identity'), isNotNull);
    });

    test('sales query of the disputable trips', () async {
      respond = (_) => FakeResponse.json(fixtureJson('sales.json'));
      final after = DateTime(2025, 9, 2, 8, 30);
      final sales = await api.sales(
        infoType: SaleInfoType.trip,
        natures: const {TransactionNature.consumption},
        after: after,
        statuses: const {PaymentStatus.paid, PaymentStatus.toInvoice, PaymentStatus.toControl},
        direction: Direction.debit,
      );
      expect(sales, hasLength(2));
      expect(adapter.last.header('accept'), MediaType.sale);
      expect(adapter.last.query, {
        'infoType': ['TRIP'],
        'natures': ['CONSUMPTION'],
        'saleDateAfter': ['2025-09-02T08:30:00'],
        'status': ['PAID', 'TO_INVOICE', 'TO_CONTROL'],
        'direction': ['DEBIT'],
      });
    });

    test('checkout', () async {
      respond = (_) => FakeResponse.json({'id': 'chk-1', 'redirectUrl': 'https://pay.example/x'});
      final res = await api.openCheckout(const CheckoutRequest(returnUrl: 'biclou://checkout'));
      expect(res.valueOrThrow.id, 'chk-1');
      final r = adapter.last;
      expect(r.path, '$_base/pay/checkout');
      expect(r.header('content-type'), MediaType.pay);
      expect(r.header('accept'), MediaType.pay);
      expect(r.json, {
        'paymentMethods': ['CB'],
        'returnUrl': 'biclou://checkout',
      });
    });
  });

  group('offers', () {
    test('available offer ids accept numbers, strings and objects', () async {
      respond = (_) => FakeResponse.json([
        1100801,
        '1100752',
        {'id': 1101353},
        'x',
      ]);
      expect(await api.availableOfferIds(platforms: const {Platform.mobile, Platform.web}), [
        1100801,
        1100752,
        1101353,
      ]);
      expect(adapter.last.path, '$_base/offers');
      expect(adapter.last.query, {
        'platform': ['MOBILE,WEB'],
      });
    });

    test('eligibility of a group', () async {
      respond = (_) => FakeResponse.json([
        {'offerId': 1101353, 'eligible': false, 'eligibilityDetails': 'OFFER_AGE_INVALID'},
      ]);
      expect((await api.offerGroupEligibility(1100151)).single.eligible, isFalse);
      expect(adapter.last.path, '$_base/offerGroups/1100151/offers');
    });

    test('quote on the contract route, with the identity', () async {
      respond = (_) => FakeResponse.json(fixtureJson('quote.json'));
      final res = await api.quote(
        offerId: 1100801,
        badgeId: 1100401,
        request: QuoteRequest(subscriptionStart: DateTime(2026, 3, 1, 10)),
      );
      expect(res.valueOrThrow.finalPrice, 100);
      final r = adapter.last;
      expect(r.path, '/contracts/toulouse/offers/1100801/supplements/badges/1100401/packages');
      expect(r.header('identity'), 'identity-token');
      expect(r.header('accept'), MediaType.any);
      expect((r.json! as Map)['subscriptionStart'], '2026-03-01T10:00:00');
    });
  });

  group('processes', () {
    test('returns goes into the query; inError is a 200', () async {
      respond = (_) => FakeResponse.json((fixtureJson('process_results.json')! as Map)['selfcare']);
      final req = ProcessRequest.selfcareTripAmount(tripId: 't', subscriptionId: 's', saleId: 'v');
      final res = await api.runProcess(req);
      expect(res.valueOrThrow.result('incident_type'), 'PAID_AND_NO_INCIDENT');
      final r = adapter.last;
      expect(r.path, '$_base/processes');
      expect(r.query, {
        'returns': ['incident_type'],
      });
      expect(r.header('content-type'), MediaType.processes);
      expect(r.header('accept'), MediaType.processes);
      expect(r.json, req.toJson());
    });

    test('a failed process still comes back as a WriteOk to inspect', () async {
      respond = (_) =>
          FakeResponse.json((fixtureJson('process_results.json')! as Map)['checkoutCancelled']);
      final res = await api.runProcess(
        ProcessRequest.registerPaymentMethod(
          checkoutId: 'chk-1',
          browser: const BrowserInfo(screenWidth: 1, screenHeight: 1, timeZoneOffset: 0),
        ),
      );
      final result = res.valueOrThrow;
      expect(result.inError, isTrue);
      expect(result.failure('card')!.apiError, ApiError.checkoutNotFound);
      expect(adapter.last.query, isEmpty);
    });
  });

  group('accountExists, the read back of a deletion (docs/api.md §6.6)', () {
    test('the profile answers: the account is there', () async {
      respond = (_) => FakeResponse.json({'id': 'acc-1', 'email': 'ana@example.org'});
      expect(await api.accountExists(), isTrue);
      expect(adapter.last.method, 'GET');
      expect(adapter.last.path, _base);
      expect(adapter.last.header('accept'), MediaType.account);
      expect(adapter.last.header('identity'), 'identity-token');
    });

    test("Tomcat's 403 page with the identity: the account is deleted", () async {
      respond = (_) => const FakeResponse(
        403,
        '<html><body>HTTP Status 403</body></html>',
        contentType: 'text/html',
      );
      expect(await api.accountExists(), isFalse);
      expect(adapter.requests, hasLength(2), reason: 'once more with a fresh client token');
    });

    test('any other answer settles nothing and throws', () async {
      respond = (_) => FakeResponse.error(403, 'role.not.allowed');
      await expectLater(api.accountExists(), throwsA(_failureWith(kind: FailureKind.forbidden)));

      respond = (_) => const FakeResponse(500, '');
      await expectLater(api.accountExists(), throwsA(_failureWith(kind: FailureKind.serviceDown)));

      respond = (_) => const FakeResponse(200, '<html>Wifi</html>', contentType: 'text/html');
      await expectLater(
        api.accountExists(),
        throwsA(_failureWith(kind: FailureKind.captivePortal)),
      );
    });
  });

  test('support message is multipart with its attachments', () async {
    final res = await api.sendSupportMessage(
      SupportMessage(
        complaintType: ComplaintType.trip,
        message: 'Le vélo est resté bloqué',
        tripId: 'trip-1',
        amount: 100,
        status: '',
        attachments: [
          SupportAttachment(
            filename: 'photo.jpg',
            bytes: Uint8List.fromList([1, 2, 3]),
            contentType: 'image/jpeg',
          ),
        ],
      ),
    );
    expect(res, isA<WriteOk<void>>());
    final r = adapter.last;
    expect(r.path, '$_base/mail');
    expect(r.header('content-type'), startsWith('multipart/form-data'));
    expect(r.header('accept'), 'multipart/form-data');
    final text = r.text;
    expect(text, contains('name="complaintType"'));
    expect(text, contains('TRIP'));
    expect(text, contains('name="tripId"'));
    expect(text, contains('name="amount"'));
    expect(text, isNot(contains('name="status"')));
    expect(text, isNot(contains('name="subscriptionId"')));
    expect(text, contains('name="attachments"; filename="photo.jpg"'));
    expect(text, contains('image/jpeg'));
  });
}
