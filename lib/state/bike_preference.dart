import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/log/log.dart';
import '../core/pref_keys.dart';
import '../domain/planner.dart';
import 'environment.dart';

part 'bike_preference.g.dart';

/// The kind of bike preselected on the unlock screen when nothing else
/// chose one (Préférences, Vélo présélectionné). None by default: the best
/// rated free bike, whatever its kind.
// keepAlive: a user preference kept across screens.
@Riverpod(keepAlive: true)
class PreferredBike extends _$PreferredBike {
  @override
  BikeChoice build() =>
      BikeChoice.values.asNameMap()[ref
          .watch(preferencesProvider)
          .getString(PrefKeys.preferredBike)] ??
      BikeChoice.any;

  void set(BikeChoice kind) {
    state = kind;
    ref.read(preferencesProvider).setString(PrefKeys.preferredBike, kind.name).ignore();
    log.i('unlock', 'preferred bike', {'kind': kind.name});
  }
}
