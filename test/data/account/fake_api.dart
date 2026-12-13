import '../../support/fake_http.dart';

export '../../support/fake_http.dart';

/// Raw text of `test/fixtures/account/<name>`.
String fixture(String name) => readFixture('account/$name');

/// Decoded JSON of `test/fixtures/account/<name>`.
Object? fixtureJson(String name) => readFixtureJson('account/$name');
