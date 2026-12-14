import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:http/http.dart' as http;

/// A picture fetched with the app's HTTP client [client] (URLSession on
/// iOS). [NetworkImage] would open its own dart:io connection, whose TLS is
/// the one embedded in the Flutter engine (docs/api.md §4.5).
///
/// As [NetworkImage]: any status but 200, or an empty body, is an error,
/// and a picture that failed leaves the image cache, so that the next build
/// asks again.
@immutable
final class HttpImage extends ImageProvider<HttpImage> {
  const HttpImage(this.url, this.client);

  final Uri url;
  final http.Client client;

  @override
  Future<HttpImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<HttpImage>(this);

  @override
  ImageStreamCompleter loadImage(HttpImage key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(
        codec: _load(key, decode),
        scale: 1,
        debugLabel: key.url.toString(),
      );

  Future<ui.Codec> _load(HttpImage key, ImageDecoderCallback decode) async {
    try {
      final res = await key.client.get(key.url);
      if (res.statusCode != 200) {
        throw NetworkImageLoadException(statusCode: res.statusCode, uri: key.url);
      }
      final bytes = res.bodyBytes;
      if (bytes.isEmpty) throw StateError('empty picture: ${key.url}');
      return await decode(await ui.ImmutableBuffer.fromUint8List(bytes));
    } catch (_) {
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(key));
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is HttpImage && other.url == url && identical(other.client, client);

  @override
  int get hashCode => Object.hash(url, client);

  @override
  String toString() => 'HttpImage($url)';
}
