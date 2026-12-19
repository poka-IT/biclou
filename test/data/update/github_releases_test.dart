import 'dart:convert';
import 'dart:io';

import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/update/github_releases.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_http.dart';

const _sampleSha = '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

const _sampleBody = '''
Biclou 1.0.12 s'installe par-dessus la 1.0.11.

## Dans cette version

- Stations favorites dans la recherche.
- Mise à jour automatique des APK GitHub.

## Installer

1. Téléchargez `Biclou-1.0.12.apk` ci-dessous.

## Vérifier le fichier

SHA-256 de l'APK :

```
$_sampleSha
```

Certificat de signature (`CN=Biclou`), SHA-256 :

```
EF:A3:DE:25:B8:E0:83:50:FB:9C:63:73:9C:34:A8:55:45:62:99:47:5A:A5:FA:BA:14:55:0F:54:24:FA:07:08
```
''';

Map<String, Object?> _releasePayload({
  String tag = 'v1.0.12',
  bool draft = false,
  bool prerelease = false,
  String? body,
  String? assetUrl,
  String? assetName,
  String? assetDigest,
}) => {
  'tag_name': tag,
  'name': 'Biclou 1.0.12',
  'draft': draft,
  'prerelease': prerelease,
  'html_url': 'https://github.com/poka-IT/biclou/releases/tag/$tag',
  'published_at': '2026-12-18T10:00:00Z',
  'body': body ?? _sampleBody,
  'assets': [
    {
      'name': assetName ?? 'Biclou-1.0.12.apk',
      'size': 73400320,
      'browser_download_url':
          assetUrl ?? 'https://github.com/poka-IT/biclou/releases/download/$tag/Biclou-1.0.12.apk',
      'digest': ?assetDigest,
    },
  ],
};

void main() {
  group('parseGitHubRelease', () {
    test('extracts version, notes, APK URL and body SHA-256', () {
      final r = parseGitHubRelease(_releasePayload())!;
      expect(r.version, '1.0.12');
      expect(r.tagName, 'v1.0.12');
      expect(r.apkName, 'Biclou-1.0.12.apk');
      expect(r.apkSize, 73400320);
      expect(r.apkSha256, _sampleSha);
      expect(
        r.notes,
        '- Stations favorites dans la recherche.\n- Mise à jour automatique des APK GitHub.',
      );
      expect(r.publishedAt, DateTime.utc(2026, 12, 18, 10));
    });

    test('prefers GitHub asset digest over body checksum', () {
      const apiSha = 'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210';
      final r = parseGitHubRelease(_releasePayload(assetDigest: 'sha256:$apiSha'))!;
      expect(r.apkSha256, apiSha);
    });

    test('ignores drafts, pre-releases, untrusted URLs and non-semver tags', () {
      expect(parseGitHubRelease(_releasePayload(draft: true)), isNull);
      expect(parseGitHubRelease(_releasePayload(prerelease: true)), isNull);
      expect(parseGitHubRelease(_releasePayload(tag: 'v1.0.12-rc1')), isNull);
      expect(
        parseGitHubRelease(
          _releasePayload(assetUrl: 'https://evil.example/Biclou-1.0.12.apk'),
        ),
        isNull,
      );
      expect(
        parseGitHubRelease(
          _releasePayload(
            assetUrl: 'https://github.com/other/repo/releases/download/v1.0.12/Biclou-1.0.12.apk',
          ),
        ),
        isNull,
      );
    });

    test('round-trips cleanly through JSON cache', () {
      final original = parseGitHubRelease(_releasePayload())!;
      final decoded = AppRelease.fromJson(original.toJson())!;
      expect(decoded.version, original.version);
      expect(decoded.notes, original.notes);
      expect(decoded.apkUrl, original.apkUrl);
      expect(decoded.apkSha256, original.apkSha256);
      expect(decoded.apkSize, original.apkSize);
    });
  });

  group('GitHubReleasesClient.fetchLatest', () {
    test('sends honest headers and ETag, handles 200 and 304', () async {
      final adapter = FakeAdapter((r) {
        if (r.header('if-none-match') == '"v12"') {
          return const FakeResponse(304, '');
        }
        return FakeResponse(
          200,
          jsonEncode(_releasePayload()),
          headers: {'etag': '"v12"'},
        );
      });
      final client = GitHubReleasesClient(userAgent: 'Biclou/1.0.11', adapter: adapter);

      final first = await client.fetchLatest();
      expect(first, isA<GitHubReleaseFetched>());
      final fetched = first as GitHubReleaseFetched;
      expect(fetched.release?.version, '1.0.12');
      expect(fetched.etag, '"v12"');
      expect(adapter.last.header('user-agent'), 'Biclou/1.0.11');
      expect(adapter.last.header('accept'), 'application/vnd.github+json');

      final second = await client.fetchLatest(etag: '"v12"');
      expect(second, isA<GitHubReleaseNotModified>());
    });

    test('classifies GitHub 403 with zero remaining quota as rateLimited', () async {
      final adapter = FakeAdapter(
        (_) => const FakeResponse(
          403,
          '{"message":"API rate limit exceeded"}',
          headers: {'x-ratelimit-remaining': '0'},
        ),
      );
      final client = GitHubReleasesClient(userAgent: 'Biclou/1.0.11', adapter: adapter);
      await expectLater(
        client.fetchLatest(),
        throwsA(isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.rateLimited)),
      );
    });

    test('detects captive portal HTML on 200', () async {
      final adapter = FakeAdapter((_) => FakeResponse.html('<html><body>Login</body></html>'));
      final client = GitHubReleasesClient(userAgent: 'Biclou/1.0.11', adapter: adapter);
      await expectLater(
        client.fetchLatest(),
        throwsA(isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.captivePortal)),
      );
    });
  });

  group('GitHubReleasesClient.downloadApk', () {
    late Directory tempDir;

    setUp(() => tempDir = Directory.systemTemp.createTempSync('biclou-dl-'));
    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    final apkUrl = Uri.parse(
      'https://github.com/poka-IT/biclou/releases/download/v1.0.12/Biclou-1.0.12.apk',
    );

    test('streams APK, reports progress, verifies SHA-256 and renames atomically', () async {
      final payload = utf8.encode('fake-apk-binary-payload-1234567890');
      final expectedSha = sha256.convert(payload).toString();
      final adapter = FakeAdapter(
        (_) => FakeResponse(
          200,
          '',
          contentType: 'application/octet-stream',
          headers: {'content-length': '${payload.length}'},
          bytes: payload,
        ),
      );
      final client = GitHubReleasesClient(userAgent: 'Biclou/1.0.11', adapter: adapter);
      final dest = File('${tempDir.path}/updates/Biclou-1.0.12.apk');
      final progress = <(int, int)>[];

      final saved = await client.downloadApk(
        apkUrl,
        dest,
        expectedSha256: expectedSha,
        onProgress: (r, t) => progress.add((r, t)),
      );
      expect(saved.path, dest.path);
      expect(saved.readAsBytesSync(), payload);
      expect(File('${dest.path}.part').existsSync(), isFalse);
      expect(progress, isNotEmpty);
      expect(progress.last, (payload.length, payload.length));
      expect(await verifyFileSha256(saved, expectedSha), isTrue);
    });

    test('deletes file and fails on SHA-256 mismatch', () async {
      final payload = utf8.encode('corrupted-apk');
      final adapter = FakeAdapter(
        (_) => FakeResponse(
          200,
          '',
          contentType: 'application/octet-stream',
          headers: {'content-length': '${payload.length}'},
          bytes: payload,
        ),
      );
      final client = GitHubReleasesClient(userAgent: 'Biclou/1.0.11', adapter: adapter);
      final dest = File('${tempDir.path}/updates/Biclou-1.0.12.apk');

      await expectLater(
        client.downloadApk(apkUrl, dest, expectedSha256: _sampleSha),
        throwsA(
          isA<AppFailure>().having((f) => f.code, 'code', 'update.checksumMismatch'),
        ),
      );
      expect(dest.existsSync(), isFalse);
      expect(File('${dest.path}.part').existsSync(), isFalse);
    });

    test('refuses untrusted download URL before touching network', () async {
      final adapter = FakeAdapter((_) => throw StateError('must not call network'));
      final client = GitHubReleasesClient(userAgent: 'Biclou/1.0.11', adapter: adapter);
      final dest = File('${tempDir.path}/Biclou-1.0.12.apk');
      await expectLater(
        client.downloadApk(Uri.parse('https://evil.example/Biclou-1.0.12.apk'), dest),
        throwsA(isA<AppFailure>().having((f) => f.code, 'code', 'update.untrustedUrl')),
      );
      expect(adapter.requests, isEmpty);
    });

    test('cancelling cleans up the partial file', () async {
      final cancel = CancelToken()..cancel();
      final adapter = FakeAdapter((_) => FakeResponse.bytes(utf8.encode('abc')));
      final client = GitHubReleasesClient(userAgent: 'Biclou/1.0.11', adapter: adapter);
      final dest = File('${tempDir.path}/Biclou-1.0.12.apk');
      await expectLater(
        client.downloadApk(apkUrl, dest, cancel: cancel),
        throwsA(isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.cancelled)),
      );
      expect(dest.existsSync(), isFalse);
      expect(File('${dest.path}.part').existsSync(), isFalse);
    });
  });
}
