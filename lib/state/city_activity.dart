import 'dart:async';

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/account/account_api.dart';
import '../domain/city_activity.dart';
import '../domain/ride.dart';
import '../domain/ride_pending.dart';
import 'city.dart';
import 'environment.dart';
import 'services.dart';
import 'session.dart';

part 'city_activity.g.dart';

// The signed-in cities the user is not looking at: their ride, booking or
// unsettled write stays visible from the city on screen. The account
// providers of the city on screen (lib/state/account.dart, ride.dart) are
// not involved: these read each city with its own session.

/// The account API of [contract]'s session, whichever city is on screen;
/// null when that city has no session. Its requests carry the identity of
/// [contract] only (`ApiClient` picks it from the path).
@riverpod
AccountApi? cityAccountApi(Ref ref, String contract) {
  final session = ref.watch(citySessionsProvider.select((s) => s.byContract[contract]));
  if (session == null) return null;
  return AccountApi(ref.watch(apiClientProvider), contract: contract, accountId: session.accountId);
}

/// What the account of [contract] has going on, read while listened, every
/// [idlePollPeriod] ([failedPollPeriod] after a failure). Null when that
/// city has no session or nothing is going on. Bookings are read only in
/// the contracts that offer them, and only when no ride is in progress.
@riverpod
Future<CityActivity?> cityAccountActivity(Ref ref, String contract) async {
  final api = ref.watch(cityAccountApiProvider(contract));
  if (api == null) return null;
  final offersBooking = contractOffersBooking(
    ref.watch(
      contractsProvider.select(
        (all) =>
            all?.firstWhereOrNull((c) => c.name == contract)?.feature('bike.booking.duration'),
      ),
    ),
  );
  Timer? timer;
  ref.onDispose(() => timer?.cancel());
  try {
    final pending = PendingWriteStore(ref.read(preferencesProvider))
        .forAccount(contract, api.accountId);
    final ongoing = await api.ongoingTrips();
    final booking = ongoing.isEmpty && offersBooking
        ? runningBooking(await api.bookings(), clock.now())
        : null;
    if (ref.mounted) timer = Timer(idlePollPeriod, ref.invalidateSelf);
    return cityActivity(ongoing: ongoing, pending: pending, booking: booking);
  } catch (_) {
    if (ref.mounted) timer = Timer(failedPollPeriod, ref.invalidateSelf);
    rethrow;
  }
}

/// The other signed-in city with something going on, the strongest first
/// (`activityElsewhere`); null when none.
@riverpod
({String contract, CityActivity activity})? otherCityActivity(Ref ref) {
  final current = ref.watch(cityChoiceProvider);
  final others = ref.watch(citySessionsProvider).others(current);
  return activityElsewhere(current, {
    for (final s in others) s.contract: ref.watch(cityAccountActivityProvider(s.contract)).value,
  });
}
