import 'dart:async';
import 'dart:io';

import 'package:biclou/features/map/tile_http.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';

void main() {
  final tile = Uri.parse('https://basemaps.cartocdn.com/rastertiles/voyager/16/1/2.png');
  const offline = SocketException("Failed host lookup: 'basemaps.cartocdn.com'");

  /// Answers each call with the next behaviour: a status, a
  /// [SocketException] to throw, or null to never answer. Past the end of
  /// [behaviours], the last one repeats.
  ({Client client, List<int> calls}) server(
    List<Object?> behaviours, {
    void Function(int call)? onCall,
  }) {
    final calls = <int>[];
    final client = MockClient.streaming((request, body) {
      calls.add(calls.length);
      onCall?.call(calls.length);
      final b = behaviours[(calls.length - 1).clamp(0, behaviours.length - 1)];
      if (b == null) return Completer<StreamedResponse>().future;
      if (b is SocketException) throw b;
      return Future.value(StreamedResponse(Stream.value(const [1, 2, 3]), b as int));
    });
    return (client: client, calls: calls);
  }

  Client tiles(Client inner, {int errorRetries = 30}) => tileHttpClient(
    inner: inner,
    timeout: const Duration(milliseconds: 50),
    errorRetries: errorRetries,
    delay: (_) => Duration.zero,
  );

  test('a request on a dead connection gives up and is sent again', () async {
    // After a network drop, a tile request hung for good and the map stayed
    // grey (emulator, 2026-12-13).
    final s = server([null, 200]);
    final r = await tiles(s.client).get(tile);
    expect(r.statusCode, 200);
    expect(s.calls.length, 2);
  });

  test('a tile asked while offline loads once the network is back', () async {
    // Offline, a lookup fails at once: two quick retries were spent before
    // the network came back and the tile stayed grey (emulator, 2026-12-13).
    final s = server([offline, offline, offline, offline, offline, offline, 200]);
    final r = await tiles(s.client).get(tile);
    expect(r.statusCode, 200);
    expect(s.calls.length, 7);
  });

  test('a transport failure ends in an error once the retries are spent', () async {
    final s = server([offline]);
    await expectLater(tiles(s.client, errorRetries: 4).get(tile), throwsA(isA<SocketException>()));
    expect(s.calls.length, 5);
  });

  test('a server that never answers ends in a timeout once the retries are spent', () async {
    final s = server([null]);
    await expectLater(tiles(s.client, errorRetries: 2).get(tile), throwsA(isA<TimeoutException>()));
    expect(s.calls.length, 3);
  });

  test('a gateway error is retried twice, a 404 is not', () async {
    final busy = server([503, 200]);
    expect((await tiles(busy.client).get(tile)).statusCode, 200);
    expect(busy.calls.length, 2);

    final down = server([502]);
    expect((await tiles(down.client).get(tile)).statusCode, 502);
    expect(down.calls.length, 3);

    final missing = server([404]);
    expect((await tiles(missing.client).get(tile)).statusCode, 404);
    expect(missing.calls.length, 1);
  });

  test('a tile that leaves the screen is not asked again', () async {
    // flutter_map cancels the request of a tile it prunes.
    final leave = Completer<void>();
    final s = server([offline], onCall: (_) => leave.isCompleted ? null : leave.complete());
    final request = AbortableRequest('GET', tile, abortTrigger: leave.future);
    await expectLater(tiles(s.client).send(request), throwsA(isA<RequestAbortedException>()));
    expect(s.calls.length, 1);
  });

  test('the wait grows to ten seconds and stays there', () {
    expect([for (var i = 0; i < 7; i++) tileRetryDelay(i).inSeconds], [1, 2, 4, 8, 10, 10, 10]);
    expect(tileRetryDelay(100), const Duration(seconds: 10));
  });
}
