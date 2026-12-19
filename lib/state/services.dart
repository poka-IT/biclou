import 'dart:io';

import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/pref_keys.dart';
import '../data/account/contract_content_api.dart';
import '../data/api/api_client.dart';
import '../data/api/client_token_store.dart';
import '../data/auth/identity_store.dart';
import '../data/auth/keycloak_client.dart';
import '../data/auth/sign_in.dart';
import '../data/cache/disk_cache.dart';
import '../data/geo/geocoder.dart';
import '../data/stations/stations_api.dart';
import '../data/update/github_releases.dart';
import 'environment.dart';

part 'services.g.dart';

// The data-layer services, built once from the environment. Each is a
// plain Dart object: tests build them directly, or override these
// providers with fakes.

// keepAlive: service singleton.
@Riverpod(keepAlive: true)
DiskCache diskCache(Ref ref) =>
    DiskCache(Directory('${ref.watch(appEnvironmentProvider).cacheDir.path}/api'));

// keepAlive: service singleton.
@Riverpod(keepAlive: true)
KeycloakClient keycloakClient(Ref ref) => KeycloakClient(
  userAgent: ref.watch(appEnvironmentProvider).userAgent,
  adapter: ref.watch(httpStackProvider).adapter(),
);

// keepAlive: holds the session for the whole process.
@Riverpod(keepAlive: true)
IdentityStore identityStore(Ref ref) => IdentityStore(
  keycloak: ref.watch(keycloakClientProvider),
  secrets: ref.watch(secretStoreProvider),
  // Read lazily: the sign-in service itself depends on this store.
  reauthenticate: (expired) => ref.read(signInServiceProvider).silentSignIn(expired),
);

// keepAlive: service singleton, owns the HTTP connections.
@Riverpod(keepAlive: true)
ApiClient apiClient(Ref ref) {
  final env = ref.watch(appEnvironmentProvider);
  final prefs = ref.watch(preferencesProvider);
  final stack = ref.watch(httpStackProvider);
  return ApiClient(
    userAgent: env.userAgent,
    identity: ref.watch(identityStoreProvider),
    adapter: stack.adapter,
    clientTokens: ClientTokenStore(
      dio: Dio(BaseOptions(headers: {'User-Agent': env.userAgent}))
        ..httpClientAdapter = stack.adapter(),
      load: () async => prefs.getString(PrefKeys.clientToken),
      save: (v) =>
          v == null ? prefs.remove(PrefKeys.clientToken) : prefs.setString(PrefKeys.clientToken, v),
    ),
  );
}

// keepAlive: service singleton.
@Riverpod(keepAlive: true)
StationsApi stationsApi(Ref ref) => StationsApi(ref.watch(apiClientProvider));

// keepAlive: service singleton.
@Riverpod(keepAlive: true)
SignInService signInService(Ref ref) => SignInService(
  keycloak: ref.watch(keycloakClientProvider),
  identity: ref.watch(identityStoreProvider),
  api: ref.watch(apiClientProvider),
  prefs: ref.watch(preferencesProvider),
  secrets: ref.watch(secretStoreProvider),
);

/// Photon, identified as `Biclou/<version>` and nothing more.
// keepAlive: service singleton, owns its HTTP connections.
@Riverpod(keepAlive: true)
Geocoder geocoder(Ref ref) => Geocoder(
  userAgent: 'Biclou/${ref.watch(appEnvironmentProvider).appVersion}',
  adapter: ref.watch(httpStackProvider).adapter(),
);

/// GitHub Releases client for Android APK self-updates.
// keepAlive: service singleton, owns its HTTP connections.
@Riverpod(keepAlive: true)
GitHubReleasesClient githubReleases(Ref ref) => GitHubReleasesClient(
  userAgent: 'Biclou/${ref.watch(appEnvironmentProvider).appVersion}',
  adapter: ref.watch(httpStackProvider).adapter(),
);

/// The package:http client of the map tiles and of the pictures of the
/// news, where flutter_map and an image provider want one.
// keepAlive: one connection pool for the whole process.
@Riverpod(keepAlive: true)
http.Client webClient(Ref ref) => ref.watch(httpStackProvider).client();

/// Contract-level content (events, news, FAQ, offers...).
@riverpod
ContractContentApi contractContentApi(Ref ref, String contract) =>
    ContractContentApi(ref.watch(apiClientProvider), contract: contract);
