import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/city.dart';
import '../login/sign_out.dart';

/// Shows [contract]: its map, and its account when the user signed in
/// there, at once. No city is signed out: each keeps its own session
/// (`citySessionsProvider`). The cookies of the login web view go, so that
/// a web login started in the previous city does not carry over.
Future<void> switchCity(WidgetRef ref, String contract) async {
  if (ref.read(cityChoiceProvider) == contract) return;
  // Read before the first await: the screen may be gone after it.
  final cookies = ref.read(webLoginCookiesProvider);
  final choice = ref.read(cityChoiceProvider.notifier);
  await cookies.clear();
  await choice.choose(contract);
}
