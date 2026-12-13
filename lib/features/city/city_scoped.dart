import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../state/city.dart';

/// Builds a screen for the chosen city (contract name). The router's
/// redirect guarantees a city; the key rebuilds the screen from scratch
/// when the city changes.
class CityScoped extends ConsumerWidget {
  const CityScoped({super.key, required this.builder});

  final Widget Function(String contract) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final city = ref.watch(cityChoiceProvider);
    if (city == null) return const SizedBox.shrink();
    return KeyedSubtree(key: ValueKey(city), child: builder(city));
  }
}
