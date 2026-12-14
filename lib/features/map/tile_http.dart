import 'dart:async';
import 'dart:io';

import 'package:http/http.dart';
import 'package:http/retry.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../state/services.dart';

part 'tile_http.g.dart';

/// One client for every tile layer of the app, on the app's HTTP stack
/// (URLSession on iOS): a request gives up and is sent again instead of
/// hanging on a dead connection ([tileHttpClient]).
// keepAlive: one client, hence one connection pool, for every map.
@Riverpod(keepAlive: true)
Client tileClient(Ref ref) => tileHttpClient(inner: ref.watch(webClientProvider));

/// The HTTP client of the map tiles.
///
/// flutter_map's default, `RetryClient(Client())`, waits for an answer
/// without limit and retries a 503 only. After a network drop, a tile asked
/// on a dead connection hung for good, and a tile asked while offline failed
/// at once and stayed grey while on screen: flutter_map asks again for a
/// failed tile only once it has left the screen (emulator, 2026-12-13).
///
/// Here a request gives up after [timeout]. A timeout or a transport failure
/// is sent again up to [errorRetries] times, after [delay] ([tileRetryDelay]
/// by default): about four and a half minutes, so a tile on screen loads
/// within ten seconds of the network coming back. Offline, an attempt fails
/// on the device and sends nothing. A gateway error (502, 503, 504) is sent
/// again twice. flutter_map cancels the request of a tile that leaves the
/// screen, which ends its retries.
Client tileHttpClient({
  Client? inner,
  Duration timeout = const Duration(seconds: 10),
  int errorRetries = 30,
  Duration Function(int retryCount) delay = tileRetryDelay,
}) {
  final gateway = RetryClient(
    _TimeoutClient(inner ?? Client(), timeout),
    retries: 2,
    when: (response) => const {502, 503, 504}.contains(response.statusCode),
    delay: delay,
  );
  return RetryClient(
    gateway,
    retries: errorRetries,
    when: (_) => false,
    whenError: (error, _) =>
        error is TimeoutException || error is SocketException || error is ClientException,
    delay: delay,
  );
}

/// Wait before retry number [retryCount] (from 0): 1, 2, 4, 8, then 10 s.
Duration tileRetryDelay(int retryCount) => Duration(seconds: retryCount < 4 ? 1 << retryCount : 10);

/// Fails a request whose answer has not started after [timeout].
final class _TimeoutClient extends BaseClient {
  _TimeoutClient(this._inner, this.timeout);

  final Client _inner;
  final Duration timeout;

  @override
  Future<StreamedResponse> send(BaseRequest request) => _inner.send(request).timeout(timeout);

  @override
  void close() => _inner.close();
}
