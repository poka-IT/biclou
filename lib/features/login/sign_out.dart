import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/log/log.dart';
import '../../state/session.dart';

part 'sign_out.g.dart';

/// The cookies of the login web view: Keycloak's session, kept 30 days
/// (docs/api.md §2.2). Left behind, the next web login would reopen it
/// without asking, on the account of another city or of another person.
class WebLoginCookies {
  const WebLoginCookies();

  /// Forgets them. Nothing to do where no web view exists (tests, desktop);
  /// a failure is logged and does not block what follows.
  Future<void> clear() async {
    if (WebViewPlatform.instance == null) return;
    try {
      await WebViewCookieManager().clearCookies();
      log.i('account', 'web login cookies cleared');
    } catch (e) {
      log.w('account', 'web view cookies not cleared', error: e);
    }
  }
}

@riverpod
WebLoginCookies webLoginCookies(Ref ref) => const WebLoginCookies();

/// Closes the session of the city on screen and forgets the web login, so
/// that the next login asks again. The other cities stay signed in.
Future<void> signOutAndForget(WidgetRef ref) async {
  // Read before the first await: the screen may be gone after it.
  final cookies = ref.read(webLoginCookiesProvider);
  try {
    await ref.read(sessionControllerProvider.notifier).signOut();
  } finally {
    await cookies.clear();
  }
}

/// Closes the session of every city and forgets the web login.
Future<void> signOutEverywhereAndForget(WidgetRef ref) async {
  final cookies = ref.read(webLoginCookiesProvider);
  try {
    await ref.read(citySessionsProvider.notifier).signOutAll();
  } finally {
    await cookies.clear();
  }
}
