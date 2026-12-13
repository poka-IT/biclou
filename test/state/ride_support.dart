import 'package:biclou/core/error/failure.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/data/account/account_api.dart';
import 'package:biclou/data/account/models/account.dart';
import 'package:biclou/data/account/models/booking.dart';
import 'package:biclou/data/account/models/offer.dart';
import 'package:biclou/data/account/models/payment.dart';
import 'package:biclou/data/account/models/process.dart';
import 'package:biclou/data/account/models/rewards.dart';
import 'package:biclou/data/account/models/subscription.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/state/account.dart';
import 'package:biclou/state/environment.dart';
import 'package:biclou/state/session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

/// An [AccountApi] whose ride endpoints answer what the test sets, and
/// which counts every call. Unset endpoints throw.
final class FakeRideApi implements AccountApi {
  FakeRideApi({this.contract = 'toulouse', this.accountId = 'acc-1'});

  @override
  final String contract;

  @override
  final String accountId;

  List<Subscription> subscriptionList = const [];
  List<OngoingTrip> ongoing = const [];
  List<Trip> finished = const [];
  List<Booking> bookingList = const [];
  RewardsBalance points = const RewardsBalance(balance: 50);

  /// Answer of the next unlock; [onUnlock] runs before it is returned.
  WriteResult<ReleaseState> unlockAnswer = const WriteOk(ReleaseState.ok);
  void Function()? onUnlock;
  WriteResult<Booking>? bookAnswer;
  WriteResult<TripRating>? rateAnswer;
  WriteResult<ProcessResult>? processAnswer;

  /// When set, reads of the trips throw it.
  AppFailure? readFailure;

  final unlocks = <(String, UnlockRequest)>[];
  final bookingsSent = <BookingRequest>[];
  final ratings = <(String, TripRating)>[];
  final processes = <ProcessRequest>[];
  int ongoingReads = 0;
  int finishedReads = 0;
  int bookingReads = 0;

  /// Delay of the subscription and points reads, as over a real network.
  Duration latency = Duration.zero;

  @override
  Future<List<Subscription>> usableSubscriptions() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return subscriptionList;
  }

  @override
  Future<List<OngoingTrip>> ongoingTrips() async {
    ongoingReads++;
    if (readFailure != null) throw readFailure!;
    return ongoing;
  }

  @override
  Future<List<Trip>> trips({
    Set<TripStatus> statuses = TripStatus.history,
    int? page,
    int? size,
  }) async {
    finishedReads++;
    if (readFailure != null) throw readFailure!;
    return finished;
  }

  @override
  Future<WriteResult<ReleaseState>> unlock(String subscriptionId, UnlockRequest request) async {
    unlocks.add((subscriptionId, request));
    onUnlock?.call();
    return unlockAnswer;
  }

  @override
  Future<List<Booking>> bookings() async {
    bookingReads++;
    if (readFailure != null) throw readFailure!;
    return bookingList;
  }

  @override
  Future<WriteResult<Booking>> book(BookingRequest request) async {
    bookingsSent.add(request);
    return bookAnswer!;
  }

  @override
  Future<RewardsBalance> rewards() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return points;
  }

  @override
  Future<WriteResult<TripRating>> rateTrip(String tripId, TripRating rating) async {
    ratings.add((tripId, rating));
    return rateAnswer ?? WriteOk(rating);
  }

  @override
  Future<WriteResult<ProcessResult>> runProcess(ProcessRequest request) async {
    processes.add(request);
    final answer = processAnswer ?? const WriteOk(ProcessResult());
    onProcess?.call(request);
    return answer;
  }

  /// Runs once a process is sent, before its answer returns.
  void Function(ProcessRequest)? onProcess;

  /// The registered card, valid by default.
  PaymentMethodInfo card = const PaymentMethodInfo(isValid: true);
  final quotes = <int>[];

  @override
  Future<PaymentMethodInfo> paymentMethod() async => card;

  @override
  Future<Account> account() async => Account(id: accountId);

  @override
  Future<WriteResult<Quote>> quote({
    required int offerId,
    required int badgeId,
    required QuoteRequest request,
  }) async {
    quotes.add(offerId);
    return WriteOk(Quote(offerId: offerId, initialPrice: 100, finalPrice: 100));
  }

  /// Answer of "inviter un ami" (docs/api.md §6.7).
  WriteResult<PromocodeReward> promocodeAnswer = const WriteOk(
    PromocodeReward(promoCode: 'AMI-123', offerId: 579060, badgeId: 7, badgeType: 'QR'),
  );
  int promocodes = 0;

  @override
  Future<WriteResult<PromocodeReward>> consumePromocode() async {
    promocodes++;
    return promocodeAnswer;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Overrides for a signed-in account served by [api].
List<Override> rideOverrides(FakeRideApi api, {KeyValueStore? prefs}) => [
  preferencesProvider.overrideWithValue(prefs ?? MemoryKeyValueStore()),
  accountKeyProvider.overrideWithValue((contract: api.contract, accountId: api.accountId)),
  accountApiProvider.overrideWithValue(api),
];

ProviderContainer rideContainer(FakeRideApi api, {KeyValueStore? prefs}) => ProviderContainer(
  overrides: rideOverrides(api, prefs: prefs),
  retry: (_, _) => null,
);
