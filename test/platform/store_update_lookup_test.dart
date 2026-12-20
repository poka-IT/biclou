import 'dart:convert';
import 'dart:io';

import 'package:biclou/core/app_updater.dart';
import 'package:biclou/core/error/failure.dart';
import 'package:biclou/platform/store_update_lookup.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('UpgraderStoreUpdateLookup', () {
    test('parses App Store iTunes lookup JSON using the injected HTTP client', () async {
      Uri? seenUri;
      final lookup = UpgraderStoreUpdateLookup(
        clientFactory: () => MockClient((req) async {
          seenUri = req.url;
          return http.Response(
            jsonEncode({
              'resultCount': 1,
              'results': [
                {
                  'version': '1.0.13',
                  'releaseNotes': '• Stations favorites dans le planificateur',
                  'trackViewUrl': 'https://apps.apple.com/fr/app/biclou/id6847208932?uo=4',
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

      final info = await lookup.fetchLatest(UpdateChannel.appStore);
      expect(seenUri?.host, 'itunes.apple.com');
      expect(seenUri?.queryParameters['bundleId'], 'legal.p2p.biclou');
      expect(info, isNotNull);
      expect(info!.version, '1.0.13');
      expect(info.notes, '• Stations favorites dans le planificateur');
      expect(info.storeUrl.toString(), 'https://apps.apple.com/fr/app/biclou/id6847208932?uo=4');
    });

    test('parses Google Play HTML version and release notes', () async {
      Uri? seenUri;
      const playHtml = '''
<html><body>
<div itemprop="description">Full description of Biclou</div>
<div itemprop="description">• Favoris dans la recherche<br>• Correctifs</div>
<script>{"@type":"SoftwareApplication","name":"Biclou"}</script>
<script>AF_initDataCallback({key: 'ds:5', data:["Biclou",[[["1.0.13"]]]});</script>
</body></html>
''';
      final lookup = UpgraderStoreUpdateLookup(
        clientFactory: () => MockClient((req) async {
          seenUri = req.url;
          return http.Response(
            playHtml,
            200,
            headers: {'content-type': 'text/html; charset=utf-8'},
          );
        }),
      );

      final info = await lookup.fetchLatest(UpdateChannel.googlePlay);
      expect(seenUri?.host, 'play.google.com');
      expect(seenUri?.queryParameters['id'], 'legal.p2p.biclou');
      expect(info, isNotNull);
      expect(info!.version, '1.0.13');
      expect(info.notes, '• Favoris dans la recherche\n• Correctifs');
      expect(
        info.storeUrl.toString(),
        'https://play.google.com/store/apps/details?id=legal.p2p.biclou',
      );
    });

    test('returns null on 404 (app not yet live on Play Store)', () async {
      final lookup = UpgraderStoreUpdateLookup(
        clientFactory: () => MockClient((_) async => http.Response('Not found', 404)),
      );
      expect(await lookup.fetchLatest(UpdateChannel.googlePlay), isNull);
    });

    test('surfaces network failures as AppFailure(FailureKind.offline)', () async {
      final lookup = UpgraderStoreUpdateLookup(
        clientFactory: () => MockClient((_) async => throw const SocketException('offline')),
      );
      await expectLater(
        lookup.fetchLatest(UpdateChannel.appStore),
        throwsA(isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.offline)),
      );
    });

    test('surfaces 5xx responses as AppFailure(FailureKind.serviceDown)', () async {
      final lookup = UpgraderStoreUpdateLookup(
        clientFactory: () => MockClient((_) async => http.Response('bad gateway', 502)),
      );
      await expectLater(
        lookup.fetchLatest(UpdateChannel.googlePlay),
        throwsA(isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.serviceDown)),
      );
    });
  });
}
