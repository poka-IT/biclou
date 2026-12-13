import 'package:biclou/data/stations/station_names.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('prettyStationName', () {
    test('drops the number prefix and title-cases, small words in lower case', () {
      expect(prettyStationName("00001 - POIDS DE L'HUILE"), "Poids de l'Huile");
      expect(prettyStationName('00141 - FONTAINE LESTANG METRO'), 'Fontaine Lestang Metro');
      expect(prettyStationName('9008 - INGRES - BRASSENS'), 'Ingres - Brassens');
    });

    test('keeps accents and hyphenated parts', () {
      expect(prettyStationName('00303 - GUIMÉRA - BADIOU'), 'Guiméra - Badiou');
      expect(prettyStationName('00409 - REVEL - ALIÉ-DARAM'), 'Revel - Alié-Daram');
    });

    test('tolerates extra spaces around the prefix', () {
      expect(prettyStationName('1032 -  BORNE CGB ATELIER 2'), 'Borne Cgb Atelier 2');
    });

    test('a name without prefix is title-cased as it is', () {
      expect(prettyStationName('TEST BEE'), 'Test Bee');
    });

    test('keeps acronyms and roman numerals upper case', () {
      expect(prettyStationName('00034 - GARE SNCF MATABIAU'), 'Gare SNCF Matabiau');
      expect(prettyStationName('00200 - UNIVERSITE UT1 - CAPITOLE'), 'Universite UT1 - Capitole');
      expect(prettyStationName('00055 - LYCEE HENRI IV'), 'Lycee Henri IV');
    });

    test("elided l' and d' are lower case except at the start", () {
      expect(prettyStationName("00012 - PLACE D'ARMES"), "Place d'Armes");
      expect(prettyStationName("00013 - L'ISLE JOURDAIN"), "L'Isle Jourdain");
      expect(prettyStationName('00014 - PLACE D’ARMES'), 'Place d’Armes');
    });

    test('a street type keeps its capital in a station name', () {
      expect(prettyStationName('00020 - RUE DU TAUR'), 'Rue du Taur');
      expect(prettyStationName('00021 - CAPITOLE PLACE'), 'Capitole Place');
    });

    test('ordinals and numbers are lower case', () {
      expect(prettyStationName('00030 - 1ER MAI'), '1er Mai');
    });

    test('a name made of its prefix only falls back on the raw text', () {
      expect(prettyStationName('00042 - '), '00042 -');
      expect(prettyStationName(''), '');
    });

    test('words typed in mixed case by a human are kept', () {
      expect(prettyStationName('00050 - Place du Capitole'), 'Place du Capitole');
    });
  });

  group('prettyAddress', () {
    test('lowers the street type after the number', () {
      expect(prettyAddress("12 RUE DU POIDS DE L'HUILE"), "12 rue du Poids de l'Huile");
      expect(prettyAddress('237 RUE HENRI DESBALS'), '237 rue Henri Desbals');
      expect(prettyAddress('2 PLACE DU CAPITOLE'), '2 place du Capitole');
      expect(prettyAddress('ALLEES JEAN JAURES'), 'Allees Jean Jaures');
    });

    test('joins the lines of a multi-line address', () {
      expect(
        prettyAddress(
          'Rond point, carrefour allée Georges \r\nBrassens/Boulevard Jean Auguste Ingres \r\nColomiers',
        ),
        'Rond point, carrefour allée Georges Brassens/Boulevard Jean Auguste Ingres Colomiers',
      );
    });

    test('title-cases only the upper-case words of a mixed address', () {
      expect(
        prettyAddress('Carrefour rue Simone ALIE-DARAM - Route de Revel \r\n'),
        'Carrefour rue Simone Alie-Daram - Route de Revel',
      );
    });

    test('an empty address stays empty', () {
      expect(prettyAddress(''), '');
      expect(prettyAddress('  \r\n'), '');
    });
  });

  group('isTestStationName', () {
    test('flags the operator test and workshop furniture', () {
      for (final raw in [
        '00500 - BORNE TEST CACHAN',
        '01000 - BORNE TEST TOULOUSE',
        '01003 - TEST NON TACTILE',
        '1031 - BORNE CGB ATELIER',
        'TEST BEE',
        'Workshop 3',
      ]) {
        expect(isTestStationName(raw), isTrue, reason: raw);
      }
    });

    test('leaves ordinary stations alone', () {
      for (final raw in [
        "00001 - POIDS DE L'HUILE",
        '9008 - INGRES - BRASSENS',
        '00141 - FONTAINE LESTANG METRO',
        '00321 - TEMPLE PROTESTANT',
        '00322 - LES ATELIERS',
        '00323 - CONTESTE',
      ]) {
        expect(isTestStationName(raw), isFalse, reason: raw);
      }
    });
  });
}
