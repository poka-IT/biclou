import 'package:go_router/go_router.dart';

import '../../domain/account_login.dart';
import '../city/city_scoped.dart';
import 'login_screen.dart';
import 'web_login_screen.dart';

/// Routes of the login. `/login` is pushed by `SignInRequired`
/// (lib/ui/widgets/sign_in_required.dart) and pops back with `true` once
/// signed in. `/login/web?mode=signIn|register|resetCode&idp=<alias>` opens
/// the Keycloak pages in a web view and pops with `true` once signed in.
final loginRoutes = <RouteBase>[
  GoRoute(
    path: '/login',
    builder: (_, _) => CityScoped(builder: (_) => const LoginScreen()),
    routes: [
      GoRoute(
        path: 'web',
        builder: (_, state) {
          final q = state.uri.queryParameters;
          final mode = WebLoginMode.values.firstWhere(
            (m) => m.name == q['mode'],
            orElse: () => WebLoginMode.signIn,
          );
          final idp = q['idp'];
          return CityScoped(
            builder: (_) =>
                WebLoginScreen(mode: mode, idpHint: idp == null || idp.isEmpty ? null : idp),
          );
        },
      ),
    ],
  ),
];
