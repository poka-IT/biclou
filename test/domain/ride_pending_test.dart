import 'dart:convert';

import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/domain/ride_pending.dart';
import 'package:biclou/domain/unlock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sent = DateTime.utc(2026, 12, 12, 9, 0, 0, 123);

  PendingWrite unlock({String account = 'acc-1', String contract = 'toulouse', DateTime? at}) =>
      PendingWrite(
        kind: PendingWriteKind.unlock,
        contract: contract,
        accountId: account,
        sentAt: at ?? sent,
        stationNumber: 59,
        standNumber: 6,
        bikeNumber: 20254,
        subscriptionId: 'sub-1',
        failureRef: 'AB12CD',
      );

  PendingWrite booking() => PendingWrite(
    kind: PendingWriteKind.booking,
    contract: 'toulouse',
    accountId: 'acc-1',
    sentAt: sent,
    stationNumber: 59,
    standNumber: 6,
    bikeNumber: 20254,
    bikeId: 'b-uuid',
    subscriptionId: 'sub-1',
  );

  group('PendingWrite', () {
    test('JSON round trip', () {
      final w = unlock().copyWith(released: true);
      final back = PendingWrite.fromJson(
        jsonDecode(jsonEncode(w.toJson())) as Map<String, Object?>,
      );
      expect(back, isNotNull);
      expect(back!.kind, PendingWriteKind.unlock);
      expect(back.sentAt, sent);
      expect(back.stationNumber, 59);
      expect(back.standNumber, 6);
      expect(back.bikeNumber, 20254);
      expect(back.subscriptionId, 'sub-1');
      expect(back.failureRef, 'AB12CD');
      expect(back.released, isTrue);
      expect(back.id, w.id);
    });

    test('the time of the dock answer survives a restart', () {
      final at = sent.add(const Duration(seconds: 3));
      final w = unlock().copyWith(released: true, releasedAt: at);
      final back = PendingWrite.fromJson(
        jsonDecode(jsonEncode(w.toJson())) as Map<String, Object?>,
      )!;
      expect(back.releasedAt, at);
      expect(back.attempt.releasedAt, at);
      expect(back.attempt.refuteAt, at.add(releasedRefuteAfter));
    });

    test('a record saved without the answer time waits 2 min after the send', () {
      final old = PendingWrite.fromJson({...unlock().toJson(), 'released': true})!;
      expect(old.released, isTrue);
      expect(old.releasedAt, isNull);
      expect(old.attempt.refuteAt, sent.add(unlockRefuteAfter));
    });

    test('a corrupt entry reads as null', () {
      expect(PendingWrite.fromJson(const {'kind': 'unlock'}), isNull);
      expect(PendingWrite.fromJson(const {'kind': 'teleport', 'sentAt': 1}), isNull);
    });

    test('the attempt it describes', () {
      final a = unlock().attempt;
      expect(a, isA<UnlockAttempt>());
      expect(a.sentAt, sent);
      expect(a.bikeNumber, 20254);
      expect(a.standNumber, 6);
    });
  });

  group('PendingWriteStore', () {
    test('empty store', () {
      expect(PendingWriteStore(MemoryKeyValueStore()).load(), isEmpty);
    });

    test('add persists under writes.pending, per account', () async {
      final prefs = MemoryKeyValueStore();
      final store = PendingWriteStore(prefs);
      await store.add(unlock());
      await store.add(unlock(account: 'acc-2', at: sent.add(const Duration(seconds: 1))));
      expect(prefs.getString(PrefKeys.pendingWrites), isNotNull);
      // Survives a restart: a new store on the same preferences.
      final again = PendingWriteStore(prefs);
      expect(again.load(), hasLength(2));
      expect(again.forAccount('toulouse', 'acc-1').single.bikeNumber, 20254);
      expect(again.forAccount('lyon', 'acc-1'), isEmpty);
    });

    test('replace and remove by id', () async {
      final store = PendingWriteStore(MemoryKeyValueStore());
      final w = unlock();
      await store.add(w);
      await store.replace(w.copyWith(released: true));
      expect(store.load().single.released, isTrue);
      await store.remove(w.id);
      expect(store.load(), isEmpty);
    });

    test('unreadable preferences are dropped, not fatal', () async {
      final prefs = MemoryKeyValueStore({PrefKeys.pendingWrites: '{not json'});
      expect(PendingWriteStore(prefs).load(), isEmpty);
      final mixed = MemoryKeyValueStore({
        PrefKeys.pendingWrites: jsonEncode([
          unlock().toJson(),
          {'kind': 'unlock'},
        ]),
      });
      expect(PendingWriteStore(mixed).load(), hasLength(1));
    });
  });

  group('blockingWrite', () {
    test('a pending unlock blocks another unlock of the same account only', () {
      final pending = [unlock()];
      expect(
        blockingWrite(pending, PendingWriteKind.unlock, contract: 'toulouse', accountId: 'acc-1'),
        isNotNull,
      );
      expect(
        blockingWrite(pending, PendingWriteKind.unlock, contract: 'toulouse', accountId: 'acc-2'),
        isNull,
      );
      expect(
        blockingWrite(pending, PendingWriteKind.booking, contract: 'toulouse', accountId: 'acc-1'),
        isNull,
      );
    });

    test('a pending booking blocks another booking', () {
      expect(
        blockingWrite(
          [booking()],
          PendingWriteKind.booking,
          contract: 'toulouse',
          accountId: 'acc-1',
        ),
        isNotNull,
      );
    });
  });
}
