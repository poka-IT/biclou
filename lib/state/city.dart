import 'package:collection/collection.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/log/log.dart';
import '../core/pref_keys.dart';
import '../data/contract/contract.dart';
import '../data/stations/stations_api.dart';
import 'environment.dart';
import 'services.dart';

part 'city.g.dart';

/// Contracts from the disk cache, read once per run.
// keepAlive: read once, tiny.
@Riverpod(keepAlive: true)
Future<List<Contract>?> cachedContracts(Ref ref) async {
  final cached = await ref.watch(diskCacheProvider).read('contracts');
  final raw = cached?.value;
  return raw is List ? parseContracts(raw) : null;
}

/// Contracts from the network, fetched once per run and cached on disk.
// keepAlive: the list changes a few times a year; one fetch per run.
@Riverpod(keepAlive: true)
Future<List<Contract>> networkContracts(Ref ref) async {
  final raw = await ref.watch(stationsApiProvider).contractsRaw();
  await ref.read(diskCacheProvider).write('contracts', raw);
  return parseContracts(raw);
}

/// Every public contract, from the network when it answered, else from the
/// cache. Null while neither is available yet.
@riverpod
List<Contract>? contracts(Ref ref) {
  final list =
      ref.watch(networkContractsProvider).value ?? ref.watch(cachedContractsProvider).value;
  return list?.where((c) => c.isPublic).sortedBy((c) => c.displayName.toLowerCase());
}

/// The city the user chose (or last used). Null before the first choice.
// keepAlive: app-wide preference.
@Riverpod(keepAlive: true)
class CityChoice extends _$CityChoice {
  @override
  String? build() => ref.watch(preferencesProvider).getString(PrefKeys.city);

  Future<void> choose(String contract) async {
    await ref.read(preferencesProvider).setString(PrefKeys.city, contract);
    log.i('city', 'city chosen', {'contract': contract});
    state = contract;
  }
}

/// The contract whose details are known, for the chosen city.
@riverpod
Contract? currentContract(Ref ref) {
  final name = ref.watch(cityChoiceProvider);
  if (name == null) return null;
  return ref.watch(contractsProvider)?.firstWhereOrNull((c) => c.name == name);
}
