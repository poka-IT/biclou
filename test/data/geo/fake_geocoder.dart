import 'dart:async';

import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/geo/geocoder.dart';
import 'package:biclou/data/geo/place.dart';
import 'package:dio/dio.dart';
import 'package:latlong2/latlong.dart';

/// A [Geocoder] answering canned places and recording what it was asked.
final class FakeGeocoder implements Geocoder {
  final searches = <({String query, LatLng centre, CancelToken? cancel})>[];

  /// When set, searches wait for it.
  Completer<List<Place>>? pending;
  List<Place> results = const [];

  /// Thrown by [search] when set.
  AppFailure? failure;

  @override
  String get userAgent => 'Biclou/test';

  @override
  Future<List<Place>> search(
    String query, {
    required LatLng centre,
    double radiusKm = 30,
    int limit = 8,
    CancelToken? cancel,
  }) async {
    searches.add((query: query, centre: centre, cancel: cancel));
    if (failure != null) throw failure!;
    return pending?.future ?? results;
  }

  /// Points asked by [reverse].
  final reverses = <LatLng>[];

  /// When set, reverse lookups wait for it.
  Completer<List<Place>>? reversePending;
  List<Place> reverseResults = const [];

  /// Thrown by [reverse] when set.
  AppFailure? reverseFailure;

  @override
  Future<List<Place>> reverse(LatLng point, {int limit = 3, CancelToken? cancel}) async {
    reverses.add(point);
    if (reverseFailure != null) throw reverseFailure!;
    return reversePending?.future ?? reverseResults;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
