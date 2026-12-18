import 'package:biclou/core/format.dart';
import 'package:biclou/core/ride_alerts.dart';
import 'package:biclou/l10n/generated/app_localizations.dart';
import 'package:biclou/ui/ride_alert_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late RideAlertWording wording;
  final start = DateTime(2026, 12, 13, 9, 5);

  setUpAll(() async {
    await initializeDateFormatting('fr');
    wording = L10nRideAlertWording(lookupL10n(const Locale('fr')));
  });

  group('ride in progress', () {
    test('the bike and its departure station', () {
      final text = wording.text(
        RidingAlert(tripId: 't', startedAt: start, bikeNumber: 101, startStation: 'Capitole'),
      );
      expect(text.title, 'Trajet en cours');
      expect(text.body, 'Vélo 101 · parti de Capitole à ${Fmt.time(start)}');
    });

    test('a group, and what is not known', () {
      expect(wording.text(RidingAlert(tripId: 't', startedAt: start, bikes: 2, bikeNumber: 7)), (
        title: 'Trajet en cours · 2 vélos',
        body: 'Vélo 7 · parti à ${Fmt.time(start)}',
      ));
      expect(
        wording.text(RidingAlert(tripId: 't', startedAt: start, startStation: 'Capitole')).body,
        'Parti de Capitole à ${Fmt.time(start)}',
      );
      expect(
        wording.text(RidingAlert(tripId: 't', startedAt: start)).body,
        'Parti à ${Fmt.time(start)}',
      );
    });
  });

  group('docked', () {
    test('congratulates, then the duration and where', () {
      final text = wording.text(
        const DockedAlert(tripId: 't', minutes: 12, station: 'Capitole', stand: 4),
      );
      expect(text.title, 'Bravo, vélo bien raccroché');
      expect(text.body, 'Trajet de 12 min. Raccroché à Capitole, borne 04.');
    });

    test('estimated until the history answers', () {
      expect(
        wording.text(const DockedAlert(tripId: 't', minutes: 8, estimated: true)).body,
        "Trajet d'environ 8 min.",
      );
    });

    test('long rides in hours, missing parts left out', () {
      expect(
        wording.text(const DockedAlert(tripId: 't', minutes: 65, station: 'Capitole')).body,
        'Trajet de 1 h 05. Raccroché à Capitole.',
      );
      expect(
        wording.text(const DockedAlert(tripId: 't', station: 'Capitole')).body,
        'Raccroché à Capitole.',
      );
      expect(wording.text(const DockedAlert(tripId: 't')).body, 'Trajet terminé.');
    });
  });

  test('still open at the follow-up limit', () {
    final text = wording.text(const StillRidingAlert(tripId: 't', after: Duration(hours: 3)));
    expect(text.title, 'Trajet toujours ouvert après 3 h');
    expect(text.body, contains('raccrochez-le de nouveau'));
  });

  group('unlocking', () {
    test('released bike with stand, without stand, and verifying', () {
      expect(
        wording.text(
          const UnlockingAlert(
            tripId: 'u',
            stationNumber: 59,
            bikeNumber: 20254,
            standNumber: 6,
            released: true,
          ),
        ),
        (title: 'Vélo libéré', body: 'Retirez le vélo 20254 de la borne 06'),
      );
      expect(
        wording.text(
          const UnlockingAlert(tripId: 'u', stationNumber: 59, bikeNumber: 20254, released: true),
        ),
        (title: 'Vélo libéré', body: 'Retirez le vélo 20254'),
      );
      expect(
        wording.text(
          const UnlockingAlert(tripId: 'u', stationNumber: 59, bikeNumber: 20254, released: false),
        ),
        (title: 'Libération en vérification', body: 'Vélo 20254'),
      );
    });
  });

  test('channel names', () {
    expect(wording.channelName(RideAlertKind.unlocking), 'Trajet en cours');
    expect(wording.channelName(RideAlertKind.riding), 'Trajet en cours');
    expect(wording.channelName(RideAlertKind.docked), 'Fin de trajet');
  });

  test('no em dash nor en dash in any text', () {
    final dashes = String.fromCharCodes(const [0x2013, 0x2014]).split('');
    final texts = [
      wording.text(
        const UnlockingAlert(tripId: 'u', stationNumber: 59, bikeNumber: 1, standNumber: 6),
      ),
      wording.text(const UnlockingAlert(tripId: 'u', stationNumber: 59, bikeNumber: 1, released: false)),
      wording.text(RidingAlert(tripId: 't', startedAt: start, bikeNumber: 1, startStation: 'A')),
      wording.text(const DockedAlert(tripId: 't', minutes: 3, station: 'A', stand: 1)),
      wording.text(const StillRidingAlert(tripId: 't', after: Duration(hours: 3))),
    ];
    for (final t in texts) {
      for (final d in dashes) {
        expect('${t.title} ${t.body}', isNot(contains(d)));
      }
    }
  });
}
