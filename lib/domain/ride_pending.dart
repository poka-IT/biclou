/// Writes sent without a known outcome, kept on disk until a targeted read
/// settles them (docs/api.md §4.4): an unlock or a booking whose answer was
/// lost blocks any new send of the same action for the same account, across
/// app restarts, with no time limit.
library;

import 'dart:convert';

import '../core/json.dart';
import '../core/kv_store.dart';
import '../core/log/log.dart';
import '../core/pref_keys.dart';
import '../data/account/models/trip.dart';
import 'unlock.dart';

enum PendingWriteKind {
  unlock,
  booking;

  static PendingWriteKind? fromName(String? v) {
    for (final k in values) {
      if (k.name == v) return k;
    }
    return null;
  }
}

/// One write awaiting its settlement. Holds what the targeted read needs to
/// recognise its effect, and nothing personal beyond the account id the
/// app already stores.
final class PendingWrite {
  const PendingWrite({
    required this.kind,
    required this.contract,
    required this.accountId,
    required this.sentAt,
    required this.stationNumber,
    required this.bikeNumber,
    this.standNumber,
    this.bikeId,
    this.subscriptionId,
    this.failureRef,
    this.released = false,
    this.releasedAt,
  });

  static PendingWrite? fromJson(Json json) {
    final kind = PendingWriteKind.fromName(json.str('kind'));
    final sentAt = json.integer('sentAt');
    final contract = json.str('contract');
    final accountId = json.str('accountId');
    final station = json.integer('stationNumber');
    final bike = json.integer('bikeNumber');
    if (kind == null ||
        sentAt == null ||
        contract == null ||
        accountId == null ||
        station == null ||
        bike == null) {
      return null;
    }
    return PendingWrite(
      kind: kind,
      contract: contract,
      accountId: accountId,
      sentAt: DateTime.fromMicrosecondsSinceEpoch(sentAt, isUtc: true),
      stationNumber: station,
      bikeNumber: bike,
      standNumber: json.integer('standNumber'),
      bikeId: json.str('bikeId'),
      subscriptionId: json.str('subscriptionId'),
      failureRef: json.str('failureRef'),
      released: json.boolean('released') ?? false,
      releasedAt: switch (json.integer('releasedAt')) {
        final int us => DateTime.fromMicrosecondsSinceEpoch(us, isUtc: true),
        null => null,
      },
    );
  }

  final PendingWriteKind kind;
  final String contract;
  final String accountId;

  /// When the request left (device clock, UTC).
  final DateTime sentAt;
  final int stationNumber;
  final int? standNumber;
  final int bikeNumber;

  /// Bike UUID, for a booking.
  final String? bikeId;
  final String? subscriptionId;

  /// Reference of the uncertain failure shown to the user.
  final String? failureRef;

  /// The dock answered `OK`: the unlock is certain, only the trip start
  /// remains to be seen.
  final bool released;

  /// When the dock answered `OK` (device clock, UTC); null for a record
  /// saved before this time was kept, which then waits the longer delay
  /// of an unknown answer (`UnlockAttempt.refuteAt`).
  final DateTime? releasedAt;

  /// Unique per write: one send per microsecond at most.
  String get id => '${kind.name}-${sentAt.microsecondsSinceEpoch}';

  UnlockAttempt get attempt => UnlockAttempt(
    sentAt: sentAt,
    stationNumber: stationNumber,
    standNumber: standNumber,
    bikeNumber: bikeNumber,
    releasedAt: released ? releasedAt : null,
  );

  /// The body of the unlock this record describes.
  UnlockRequest get unlockRequest =>
      UnlockRequest(stationNumber: stationNumber, standNumber: standNumber, bikeNumber: bikeNumber);

  bool belongsTo(String contract, String accountId) =>
      this.contract == contract && this.accountId == accountId;

  PendingWrite copyWith({bool? released, DateTime? releasedAt, String? failureRef}) => PendingWrite(
    kind: kind,
    contract: contract,
    accountId: accountId,
    sentAt: sentAt,
    stationNumber: stationNumber,
    bikeNumber: bikeNumber,
    standNumber: standNumber,
    bikeId: bikeId,
    subscriptionId: subscriptionId,
    failureRef: failureRef ?? this.failureRef,
    released: released ?? this.released,
    releasedAt: releasedAt ?? this.releasedAt,
  );

  Json toJson() => {
    'kind': kind.name,
    'contract': contract,
    'accountId': accountId,
    'sentAt': sentAt.toUtc().microsecondsSinceEpoch,
    'stationNumber': stationNumber,
    'standNumber': ?standNumber,
    'bikeNumber': bikeNumber,
    'bikeId': ?bikeId,
    'subscriptionId': ?subscriptionId,
    'failureRef': ?failureRef,
    if (released) 'released': true,
    'releasedAt': ?releasedAt?.toUtc().microsecondsSinceEpoch,
  };
}

/// The pending writes of every account, as one JSON array in the
/// preference [PrefKeys.pendingWrites].
class PendingWriteStore {
  PendingWriteStore(this._prefs);

  final KeyValueStore _prefs;

  /// Every record. Unreadable entries are dropped and logged: a corrupt
  /// preference must not lock the user out of unlocking forever.
  List<PendingWrite> load() {
    final raw = _prefs.getString(PrefKeys.pendingWrites);
    if (raw == null || raw.isEmpty) return const [];
    Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException catch (e) {
      log.w('ride', 'pending writes unreadable, dropped', error: e);
      return const [];
    }
    final out = <PendingWrite>[];
    for (final item in asJsonList(decoded)) {
      final w = PendingWrite.fromJson(item);
      if (w == null) {
        log.w('ride', 'pending write entry unreadable, dropped');
      } else {
        out.add(w);
      }
    }
    return out;
  }

  List<PendingWrite> forAccount(String contract, String accountId) => [
    for (final w in load())
      if (w.belongsTo(contract, accountId)) w,
  ];

  Future<void> add(PendingWrite write) => _save([...load().where((w) => w.id != write.id), write]);

  /// Replaces the record with the same id, if it is still there.
  Future<void> replace(PendingWrite write) =>
      _save([for (final w in load()) w.id == write.id ? write : w]);

  Future<void> remove(String id) => _save([...load().where((w) => w.id != id)]);

  Future<void> _save(List<PendingWrite> all) => all.isEmpty
      ? _prefs.remove(PrefKeys.pendingWrites)
      : _prefs.setString(PrefKeys.pendingWrites, jsonEncode([for (final w in all) w.toJson()]));
}

/// The record that forbids a new [kind] write for this account, if any.
PendingWrite? blockingWrite(
  Iterable<PendingWrite> pending,
  PendingWriteKind kind, {
  required String contract,
  required String accountId,
}) {
  for (final w in pending) {
    if (w.kind == kind && w.belongsTo(contract, accountId)) return w;
  }
  return null;
}
