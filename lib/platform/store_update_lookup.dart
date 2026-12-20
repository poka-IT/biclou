import 'package:http/http.dart' as http;
import 'package:upgrader/upgrader.dart';

import '../core/app_updater.dart';
import '../core/error/failure.dart';
import '../core/log/log.dart';

/// Queries Google Play or the App Store via `package:upgrader`'s search APIs,
/// always routing HTTP through the caller's [clientFactory] (`URLSession` on
/// iOS, `dart:io` on Android).
final class UpgraderStoreUpdateLookup implements StoreUpdateLookup {
  const UpgraderStoreUpdateLookup({
    required this.clientFactory,
    this.packageId = defaultPackageId,
    this.country = 'FR',
    this.language = 'fr',
  });

  static const defaultPackageId = 'legal.p2p.biclou';
  static final defaultAppStoreUrl = Uri.parse('https://apps.apple.com/fr/app/id6847208932');
  static final defaultPlayStoreUrl = Uri.parse(
    'https://play.google.com/store/apps/details?id=$defaultPackageId',
  );

  final http.Client Function() clientFactory;
  final String packageId;
  final String country;
  final String language;

  @override
  Future<StoreUpdateInfo?> fetchLatest(UpdateChannel channel) async {
    final recorder = _RecordingClient(clientFactory());
    try {
      return switch (channel) {
        UpdateChannel.appStore => await _fetchAppStore(recorder),
        UpdateChannel.googlePlay => await _fetchGooglePlay(recorder),
        _ => null,
      };
    } finally {
      recorder.close();
    }
  }

  Future<StoreUpdateInfo?> _fetchAppStore(_RecordingClient client) async {
    final api = ITunesSearchAPI()..client = client;
    final response = await api.lookupByBundleId(
      packageId,
      country: country,
      language: language,
      useCacheBuster: true,
    );
    _rethrowIfTransportFailed(client, 'update.store.appStore');
    if (response == null) return null;
    final version = api.version(response)?.trim();
    if (version == null || version.isEmpty) return null;
    final notes = api.releaseNotes(response)?.trim() ?? '';
    final rawUrl = api.trackViewUrl(response);
    final url = (rawUrl == null ? null : Uri.tryParse(rawUrl)) ?? defaultAppStoreUrl;
    return StoreUpdateInfo(version: version, notes: notes, storeUrl: url);
  }

  Future<StoreUpdateInfo?> _fetchGooglePlay(_RecordingClient client) async {
    final api = PlayStoreSearchAPI(client: client);
    final doc = await api.lookupById(
      packageId,
      country: country,
      language: language,
      useCacheBuster: true,
    );
    _rethrowIfTransportFailed(client, 'update.store.googlePlay');
    if (doc == null) return null;
    final version = api.version(doc)?.trim();
    if (version == null || version.isEmpty) return null;
    final rawNotes = api.releaseNotes(doc)?.trim() ?? '';
    final description = api.description(doc)?.trim();
    // PlayStoreSearchAPI falls back to the full app description when no
    // "What's New" section is present; omit it rather than flooding the sheet.
    final notes = (description != null && rawNotes == description) ? '' : rawNotes;
    return StoreUpdateInfo(version: version, notes: notes, storeUrl: defaultPlayStoreUrl);
  }

  void _rethrowIfTransportFailed(_RecordingClient client, String operation) {
    final err = client.lastError;
    if (err != null) {
      final f = AppFailure(FailureKind.offline, operation: operation, cause: err);
      log.failure('update', f, 'store lookup transport failed');
      throw f;
    }
    final status = client.lastStatusCode;
    if (status != null && status >= 500) {
      final f = AppFailure(FailureKind.serviceDown, status: status, operation: operation);
      log.failure('update', f, 'store lookup server error');
      throw f;
    }
  }
}

/// Wraps an [http.Client] to capture transport errors and 5xx responses that
/// `upgrader`'s search APIs otherwise swallow and turn into `null`.
final class _RecordingClient extends http.BaseClient {
  _RecordingClient(this._inner);

  final http.Client _inner;
  Object? lastError;
  int? lastStatusCode;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    try {
      final response = await _inner.send(request);
      lastStatusCode = response.statusCode;
      return response;
    } catch (e) {
      lastError = e;
      rethrow;
    }
  }

  @override
  void close() => _inner.close();
}
