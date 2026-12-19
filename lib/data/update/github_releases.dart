import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

import '../../core/error/failure.dart';
import '../../core/json.dart';
import '../../core/log/log.dart';
import '../api/failure_classifier.dart';

/// A published GitHub release of Biclou that carries an Android APK.
final class AppRelease {
  const AppRelease({
    required this.version,
    required this.tagName,
    required this.notes,
    required this.htmlUrl,
    required this.apkUrl,
    required this.apkName,
    required this.apkSize,
    this.apkSha256,
    this.publishedAt,
  });

  /// Semantic version without leading `v`, e.g. `1.0.12`.
  final String version;
  final String tagName;

  /// User-facing release notes extracted from the GitHub release body.
  final String notes;
  final Uri htmlUrl;
  final Uri apkUrl;
  final String apkName;

  /// APK size in bytes (0 if unknown).
  final int apkSize;

  /// Expected lowercase 64-hex SHA-256 of the APK, when published.
  final String? apkSha256;
  final DateTime? publishedAt;

  Map<String, Object?> toJson() => {
    'version': version,
    'tagName': tagName,
    'notes': notes,
    'htmlUrl': htmlUrl.toString(),
    'apkUrl': apkUrl.toString(),
    'apkName': apkName,
    'apkSize': apkSize,
    if (apkSha256 != null) 'apkSha256': apkSha256,
    if (publishedAt != null) 'publishedAt': publishedAt!.toUtc().toIso8601String(),
  };

  static AppRelease? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final json = raw.cast<String, Object?>();
    final version = json.str('version');
    final tagName = json.str('tagName');
    final notes = json.str('notes') ?? '';
    final htmlRaw = json.str('htmlUrl');
    final apkRaw = json.str('apkUrl');
    final apkName = json.str('apkName');
    final apkSize = json.integer('apkSize') ?? 0;
    if (version == null ||
        tagName == null ||
        htmlRaw == null ||
        apkRaw == null ||
        apkName == null) {
      return null;
    }
    final htmlUrl = Uri.tryParse(htmlRaw);
    final apkUrl = Uri.tryParse(apkRaw);
    if (htmlUrl == null || apkUrl == null) return null;
    final sha = json.str('apkSha256');
    final published = json.str('publishedAt');
    return AppRelease(
      version: version,
      tagName: tagName,
      notes: notes,
      htmlUrl: htmlUrl,
      apkUrl: apkUrl,
      apkName: apkName,
      apkSize: apkSize,
      apkSha256: sha != null && _hex64.hasMatch(sha) ? sha.toLowerCase() : null,
      publishedAt: published == null ? null : DateTime.tryParse(published),
    );
  }
}

/// Outcome of querying GitHub for the latest release.
sealed class GitHubReleaseFetch {
  const GitHubReleaseFetch();
}

/// GitHub answered with the latest release (or null if none is usable).
final class GitHubReleaseFetched extends GitHubReleaseFetch {
  const GitHubReleaseFetched(this.release, {this.etag});
  final AppRelease? release;
  final String? etag;
}

/// GitHub answered `304 Not Modified` for the cached ETag.
final class GitHubReleaseNotModified extends GitHubReleaseFetch {
  const GitHubReleaseNotModified();
}

/// Fetches the latest GitHub release and downloads its APK with streaming
/// SHA-256 verification.
///
/// Privacy: sends only `User-Agent: Biclou/<version>`, no account, device or
/// location data. Only used by Android GitHub APK builds.
///
/// Not `final`: tests substitute fakes with `implements`.
class GitHubReleasesClient {
  GitHubReleasesClient({
    required this.userAgent,
    Dio? dio,
    HttpClientAdapter? adapter,
    this.baseUrl = defaultBaseUrl,
    this.repo = defaultRepo,
  }) : _dio = dio ?? Dio(BaseOptions(connectTimeout: timeout, receiveTimeout: timeout)) {
    if (dio == null && adapter != null) _dio.httpClientAdapter = adapter;
  }

  static const defaultBaseUrl = 'https://api.github.com';
  static const defaultRepo = 'poka-IT/biclou';
  static const timeout = Duration(seconds: 12);
  static const downloadReceiveTimeout = Duration(minutes: 2);

  /// `Biclou/1.0.12`: app name and version only.
  final String userAgent;
  final String baseUrl;
  final String repo;
  final Dio _dio;

  /// Queries `GET /repos/<repo>/releases/latest`, using [etag] when given so
  /// unchanged checks receive `304 Not Modified` without spending GitHub's
  /// anonymous rate limit.
  Future<GitHubReleaseFetch> fetchLatest({String? etag, CancelToken? cancel}) async {
    final sw = Stopwatch()..start();
    final Response<String> res;
    try {
      res = await _dio.get<String>(
        '$baseUrl/repos/$repo/releases/latest',
        cancelToken: cancel,
        options: Options(
          headers: {
            'User-Agent': userAgent,
            'Accept': 'application/vnd.github+json',
            'X-GitHub-Api-Version': '2022-11-28',
            if (etag != null && etag.isNotEmpty) 'If-None-Match': etag,
          },
          responseType: ResponseType.plain,
          validateStatus: (_) => true,
        ),
      );
    } on DioException catch (e, st) {
      final t = classifyTransport(e);
      final f = AppFailure(
        t.kind,
        code: t.code,
        operation: 'update.check',
        cause: e.error ?? e.type,
        stack: st,
      );
      if (f.kind != FailureKind.cancelled) {
        log.failure('update', f, 'github check failed after ${sw.elapsedMilliseconds}ms');
      }
      throw f;
    }

    final status = res.statusCode ?? 0;
    if (status == 304) {
      log.i('update', 'github check not modified', {'ms': sw.elapsedMilliseconds});
      return const GitHubReleaseNotModified();
    }
    if (status == 404) {
      log.i('update', 'no github release yet', {'ms': sw.elapsedMilliseconds});
      return const GitHubReleaseFetched(null);
    }

    final body = res.data ?? '';
    final html = looksLikeHtml(
      contentType: res.headers.value(Headers.contentTypeHeader),
      body: body,
    );
    final ok = status >= 200 && status < 300;
    if (!ok || html) {
      final f = AppFailure(
        ok || (status >= 300 && status < 400)
            ? FailureKind.captivePortal
            : _githubStatusKind(status, res.headers, html: html),
        code: html ? 'html.$status' : null,
        status: status,
        operation: 'update.check',
      );
      log.failure('update', f, 'github check answered $status after ${sw.elapsedMilliseconds}ms');
      throw f;
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException catch (e, st) {
      final f = AppFailure(
        FailureKind.badResponse,
        status: status,
        operation: 'update.check',
        cause: e,
        stack: st,
      );
      log.failure('update', f, 'github check answer is not JSON');
      throw f;
    }

    final release = parseGitHubRelease(decoded, repo: repo);
    final nextEtag = res.headers.value('etag');
    log.i('update', 'github check ok', {
      'ms': sw.elapsedMilliseconds,
      'latest': release?.version,
      'hasSha': release?.apkSha256 != null,
    });
    return GitHubReleaseFetched(release, etag: nextEtag);
  }

  /// Streams [url] into [destination] via a `.part` temporary file, verifying
  /// [expectedSha256] (when non-null) before renaming atomically.
  Future<File> downloadApk(
    Uri url,
    File destination, {
    String? expectedSha256,
    void Function(int received, int total)? onProgress,
    CancelToken? cancel,
  }) async {
    if (!isTrustedDownloadUrl(url, repo: repo)) {
      throw AppFailure(
        FailureKind.badResponse,
        code: 'update.untrustedUrl',
        operation: 'update.download',
      );
    }

    final sw = Stopwatch()..start();
    final part = File('${destination.path}.part');
    await destination.parent.create(recursive: true);
    if (part.existsSync()) {
      try {
        part.deleteSync();
      } catch (_) {}
    }

    final Response<ResponseBody> res;
    try {
      res = await _dio.get<ResponseBody>(
        url.toString(),
        cancelToken: cancel,
        options: Options(
          headers: {'User-Agent': userAgent, 'Accept': 'application/octet-stream'},
          responseType: ResponseType.stream,
          receiveTimeout: downloadReceiveTimeout,
          validateStatus: (_) => true,
        ),
      );
    } on DioException catch (e, st) {
      final t = classifyTransport(e);
      final f = AppFailure(
        t.kind,
        code: t.code,
        operation: 'update.download',
        cause: e.error ?? e.type,
        stack: st,
      );
      if (f.kind != FailureKind.cancelled) {
        log.failure('update', f, 'apk download failed after ${sw.elapsedMilliseconds}ms');
      }
      throw f;
    }

    final status = res.statusCode ?? 0;
    final body = res.data;
    if (status < 200 || status >= 300 || body == null) {
      await _drainQuietly(body);
      final f = AppFailure(
        kindForStatus(status, html: false),
        status: status,
        operation: 'update.download',
      );
      log.failure('update', f, 'apk download answered $status');
      throw f;
    }
    // Never accept an HTTP downgrade on redirect.
    if (res.realUri.scheme != 'https') {
      await _drainQuietly(body);
      throw AppFailure(
        FailureKind.insecureNetwork,
        code: 'update.insecureRedirect',
        operation: 'update.download',
      );
    }

    final total = int.tryParse(res.headers.value(Headers.contentLengthHeader) ?? '') ?? -1;
    var received = 0;
    Digest? digest;
    final hashSink = sha256.startChunkedConversion(
      ChunkedConversionSink<Digest>.withCallback((chunks) => digest = chunks.single),
    );
    final fileSink = part.openWrite();

    try {
      await for (final chunk in body.stream) {
        if (cancel?.isCancelled ?? false) {
          throw AppFailure(FailureKind.cancelled, operation: 'update.download');
        }
        fileSink.add(chunk);
        hashSink.add(chunk);
        received += chunk.length;
        onProgress?.call(received, total);
      }
      await fileSink.flush();
      await fileSink.close();
      hashSink.close();
    } on DioException catch (e, st) {
      await _closeAndDelete(fileSink, part);
      final t = classifyTransport(e);
      final f = AppFailure(
        t.kind,
        code: t.code,
        operation: 'update.download',
        cause: e.error ?? e.type,
        stack: st,
      );
      if (f.kind != FailureKind.cancelled) {
        log.failure('update', f, 'apk stream interrupted');
      }
      throw f;
    } on AppFailure {
      await _closeAndDelete(fileSink, part);
      rethrow;
    } catch (e, st) {
      await _closeAndDelete(fileSink, part);
      final f = AppFailure(
        FailureKind.unexpected,
        operation: 'update.download',
        cause: e,
        stack: st,
      );
      log.failure('update', f, 'apk write failed');
      throw f;
    }

    if (received <= 0 || (total > 0 && received != total)) {
      _deleteQuietly(part);
      throw AppFailure(
        FailureKind.connectionLost,
        code: 'update.truncated',
        operation: 'update.download',
      );
    }

    final actualSha = digest?.toString().toLowerCase();
    if (expectedSha256 != null && actualSha != expectedSha256.toLowerCase()) {
      _deleteQuietly(part);
      final f = AppFailure(
        FailureKind.badResponse,
        code: 'update.checksumMismatch',
        operation: 'update.download',
      );
      log.failure('update', f, 'apk sha256 mismatch');
      throw f;
    }

    if (destination.existsSync()) _deleteQuietly(destination);
    final renamed = await part.rename(destination.path);
    log.i('update', 'apk downloaded', {
      'bytes': received,
      'ms': sw.elapsedMilliseconds,
      'verified': expectedSha256 != null,
    });
    return renamed;
  }
}

FailureKind _githubStatusKind(int status, Headers headers, {required bool html}) {
  // GitHub reports unauthenticated rate limiting as 403 with X-RateLimit-Remaining: 0.
  if (status == 403 && headers.value('x-ratelimit-remaining') == '0') {
    return FailureKind.rateLimited;
  }
  return kindForStatus(status, html: html);
}

Future<void> _drainQuietly(ResponseBody? body) async {
  try {
    await body?.stream.drain<void>();
  } catch (_) {}
}

Future<void> _closeAndDelete(IOSink sink, File file) async {
  try {
    await sink.close();
  } catch (_) {}
  _deleteQuietly(file);
}

void _deleteQuietly(File file) {
  try {
    if (file.existsSync()) file.deleteSync();
  } catch (_) {}
}

final _hex64 = RegExp(r'^[0-9a-fA-F]{64}$');
final _sha256InBody = RegExp(
  r"SHA-256 de l'APK\s*:?\s*(?:```[a-zA-Z]*\s*)?([0-9a-fA-F]{64})\b",
  caseSensitive: false,
);
final _sectionDansCetteVersion = RegExp(
  r'^##\s+Dans cette version\s*$',
  caseSensitive: false,
  multiLine: true,
);
final _anyH2 = RegExp(r'^##\s+', multiLine: true);

/// Parses a GitHub `/releases/latest` JSON payload into an [AppRelease], or
/// null when the release is a draft, pre-release, lacks a valid version tag,
/// or carries no trusted APK asset.
AppRelease? parseGitHubRelease(Object? raw, {String repo = GitHubReleasesClient.defaultRepo}) {
  if (raw is! Map) return null;
  final json = raw.cast<String, Object?>();
  if (json.boolean('draft') == true || json.boolean('prerelease') == true) return null;

  final tagName = json.str('tag_name')?.trim();
  if (tagName == null || tagName.isEmpty) return null;
  final version = tagName.startsWith('v') || tagName.startsWith('V')
      ? tagName.substring(1)
      : tagName;
  if (!RegExp(r'^\d+\.\d+\.\d+$').hasMatch(version)) return null;

  final htmlRaw = json.str('html_url')?.trim();
  final htmlUrl = htmlRaw == null ? null : Uri.tryParse(htmlRaw);
  if (htmlUrl == null || htmlUrl.scheme != 'https' || htmlUrl.host != 'github.com') return null;

  final assets = json.objs('assets');
  if (assets.isEmpty) return null;
  final expectedName = 'Biclou-$version.apk';

  Json? picked;
  for (final a in assets) {
    final name = a.str('name')?.trim() ?? '';
    if (!name.toLowerCase().endsWith('.apk')) continue;
    final url = Uri.tryParse(a.str('browser_download_url')?.trim() ?? '');
    if (url == null || !isTrustedDownloadUrl(url, repo: repo)) continue;
    picked = a;
    if (name == expectedName) break;
  }
  if (picked == null) return null;

  final apkName = picked.str('name')!.trim();
  final apkUrl = Uri.parse(picked.str('browser_download_url')!.trim());
  final apkSize = picked.integer('size') ?? 0;
  final body = json.str('body') ?? '';

  // Prefer GitHub API's asset digest (`sha256:<hex>`), falling back to the
  // checksum block written by fastlane/Fastfile in the release body.
  final assetDigest = _parseDigest(picked.str('digest'));
  final sha = assetDigest ?? extractApkSha256FromBody(body);

  final publishedRaw = json.str('published_at');
  return AppRelease(
    version: version,
    tagName: tagName,
    notes: extractReleaseNotes(body),
    htmlUrl: htmlUrl,
    apkUrl: apkUrl,
    apkName: apkName,
    apkSize: apkSize,
    apkSha256: sha,
    publishedAt: publishedRaw == null ? null : DateTime.tryParse(publishedRaw),
  );
}

String? _parseDigest(String? raw) {
  if (raw == null) return null;
  final trimmed = raw.trim();
  if (!trimmed.toLowerCase().startsWith('sha256:')) return null;
  final hex = trimmed.substring('sha256:'.length).trim();
  return _hex64.hasMatch(hex) ? hex.toLowerCase() : null;
}

/// Extracts the `## Dans cette version` section from a release body, without
/// its heading. Falls back to the text before the first `## ` section when
/// that heading is absent.
String extractReleaseNotes(String body) {
  final normalized = body.replaceAll('\r\n', '\n');
  final match = _sectionDansCetteVersion.firstMatch(normalized);
  if (match != null) {
    final after = normalized.substring(match.end);
    final next = _anyH2.firstMatch(after);
    final slice = next == null ? after : after.substring(0, next.start);
    return slice.trim();
  }
  final firstHeading = _anyH2.firstMatch(normalized);
  final fallback = firstHeading == null ? normalized : normalized.substring(0, firstHeading.start);
  return fallback.trim();
}

/// Extracts the 64-hex APK SHA-256 written by `fastlane android github` in the
/// release body, ignoring the colon-separated certificate fingerprint.
String? extractApkSha256FromBody(String body) {
  final m = _sha256InBody.firstMatch(body);
  return m?.group(1)?.toLowerCase();
}

/// True only for HTTPS release asset URLs belonging to [repo] on github.com.
bool isTrustedDownloadUrl(Uri uri, {String repo = GitHubReleasesClient.defaultRepo}) {
  if (uri.scheme != 'https' || uri.host != 'github.com') return false;
  if (!uri.path.startsWith('/$repo/releases/download/')) return false;
  return uri.path.toLowerCase().endsWith('.apk');
}

/// Computes the SHA-256 of [file] on disk and checks whether it matches
/// [expectedSha256].
Future<bool> verifyFileSha256(File file, String expectedSha256) async {
  if (!file.existsSync()) return false;
  try {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString().toLowerCase() == expectedSha256.toLowerCase();
  } catch (_) {
    return false;
  }
}
