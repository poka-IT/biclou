import 'package:biclou/core/json.dart';
import 'package:biclou/data/account/models/cgau.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/content.dart';
import 'package:biclou/data/account/models/defect.dart';
import 'package:biclou/data/account/models/document.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart';

import 'fake_api.dart';

void main() {
  group('ContractEvent', () {
    late ApiPage<ContractEvent> page;

    setUp(() => page = ApiPage.fromJson(fixtureJson('events.json'), ContractEvent.fromJson, 'e'));

    test('reads a Spring page and skips the item without id', () {
      expect(page.items.map((e) => e.id), ['1101', '1102']);
      expect(page.isLast, isTrue, reason: 'computed from totalPages');
      expect(page.totalElements, 3);
    });

    test('a closing for works, with one content object', () {
      final e = page.items[0];
      expect(e.type, EventType.closing);
      expect(e.nature, EventNature.works);
      expect(e.highPriority, isTrue);
      expect(e.concernsStation(2002), isTrue);
      expect(e.concernsStation(45), isTrue);
      expect(e.concernsStation(46), isFalse);
      expect(e.contentFor('fr')!.title, 'Travaux de voirie');
      expect(e.contentFor('de')!.title, 'Travaux de voirie');
      expect(e.isActiveAt(DateTime.utc(2026, 3, 10)), isTrue);
      expect(e.isActiveAt(DateTime.utc(2026, 3, 16)), isFalse);
    });

    test('an open-ended event, a list of contents, a non-numeric code', () {
      final e = page.items[1];
      expect(e.nature, EventNature.unknown);
      expect(e.endDate, isNull);
      expect(e.isActiveAt(DateTime.utc(2030)), isTrue);
      expect(e.stations.single.number, isNull);
      expect(e.contentFor('fr')!.title, 'Fermée');
      expect(e.contentFor('it')!.title, 'Closed');
    });
  });

  group('news', () {
    test('parses the RSS fields the website reads', () {
      final items = NewsItem.parseRss(fixture('news.xml'));
      expect(items.map((n) => n.id), ['news-1', 'https://example.org/actus/maintenance', 'news-4']);
      final first = items[0];
      expect(first.title, 'Nouvelles stations');
      expect(first.description, '<p>Trois nouvelles stations <strong>ouvrent</strong>.</p>');
      expect(first.link, 'https://example.org/actus/nouvelles-stations');
      expect(first.publishedAt, DateTime.utc(2026, 3, 10, 8, 30));
      expect(first.imageUrl, 'https://example.org/img/stations.jpg');
      expect(first.imageType, 'image/jpeg');
      expect(items[1].publishedAt, DateTime.utc(2026, 2, 4, 22));
      expect(items[1].imageUrl, 'https://example.org/img/maintenance.png');
      expect(items[2].link, isNull);
      expect(items[2].publishedAt, DateTime.utc(2026, 2, 1, 8));
    });

    test('an empty body is an empty feed; malformed XML throws', () {
      expect(NewsItem.parseRss('  \n'), isEmpty);
      expect(() => NewsItem.parseRss('<rss><channel><item>'), throwsA(isA<XmlException>()));
    });

    test('dates', () {
      expect(parseRssDate('10 Mar 2026 09:30 -0230'), DateTime.utc(2026, 3, 10, 12));
      expect(parseRssDate('Tue, 10 Mar 26 09:30:00 CEST'), DateTime.utc(2026, 3, 10, 7, 30));
      expect(parseRssDate('2026-03-10T09:30:00Z'), DateTime.utc(2026, 3, 10, 9, 30));
      expect(parseRssDate('10 Foo 2026 09:30:00 GMT'), isNull);
      expect(parseRssDate(''), isNull);
      expect(parseRssDate(null), isNull);
    });
  });

  test('faqs: entry per language, item without id skipped', () {
    final faqs = parseList(fixtureJson('faqs.json'), Faq.fromJson, 'faq');
    expect(faqs, hasLength(2));
    expect(faqs[0].rank, 1);
    expect(faqs[0].entryFor('fr')!.question, 'Comment emprunter un vélo ?');
    expect(faqs[1].entryFor('fr')!.question, 'Combien de temps dure la période gratuite ?');
    expect(faqs[1].entryFor('es')!.language, 'en');
    expect(FaqTopic.subscriptions.api, 'ABO');
  });

  group('defect type groups', () {
    late List<DefectTypeGroup> groups;

    setUp(() {
      groups = parseList(fixtureJson('defect_type_groups.json'), DefectTypeGroup.fromJson, 'g');
    });

    test('reads the Toulouse capture', () {
      expect(groups, hasLength(9));
      final brake = groups.firstWhere((g) => g.name == 'Frein');
      expect(brake.order, 2);
      expect(brake.isElectrical, isFalse);
      final other = brake.types.first;
      expect(other.label, 'Autre');
      expect(other.isCommentMandatory, isTrue);
      expect(other.rating, 60);
    });

    test('hides electrical groups for a mechanical bike, in label order', () {
      final mech = DefectTypeGroup.forBike(groups.reversed.toList(), electric: false);
      expect(mech.map((g) => g.order), [2, 3, 4, 5, 6, 7, 8, 9]);
      final elec = DefectTypeGroup.forBike(groups.reversed.toList(), electric: true);
      expect(elec.first.name, 'Assistance électrique');
      expect(elec, hasLength(9));
    });

    test('groups without a number keep the server order, after the numbered ones', () {
      final list = [
        const DefectTypeGroup(id: 'a', label: 'Zeta'),
        const DefectTypeGroup(id: 'b', label: '1) Un'),
        const DefectTypeGroup(id: 'c', label: 'Alpha'),
      ];
      expect(DefectTypeGroup.forBike(list, electric: false).map((g) => g.id), ['b', 'a', 'c']);
      expect(list[1].name, 'Un');
      expect(list[0].order, isNull);
    });
  });

  group('cgau', () {
    test('versions of the Toulouse capture', () {
      final list = parseList(fixtureJson('cgau_list.json'), Cgau.fromJson, 'cgau');
      expect(list, hasLength(7));
      final valid = list.where((c) => c.isValid).single;
      expect(valid.version, '6.1');
      expect(valid.type, CgauType.vls);
      expect(valid.amendmentLevel, AmendmentLevel.minor);
      expect(valid.validityStart, DateTime.utc(2026, 7, 7));
      expect(list.last.amendmentLevel, AmendmentLevel.unknown);
    });

    test('the terms file is a base64 PDF', () {
      final doc = EncodedDocument.fromJson(fixtureJson('cgau_file.json')! as Json);
      expect(doc.locale, 'fr');
      expect(doc.mimeType, 'application/pdf');
      expect(doc.isPdf, isTrue);
      expect(String.fromCharCodes(doc.bytes().take(8)), '%PDF-1.4');
    });

    test('a document without content is rejected; bad base64 is not a PDF', () {
      expect(() => EncodedDocument.fromJson({'id': 'x'}), throwsFormatException);
      expect(EncodedDocument.fromJson({'content': 'QUJD'}).isPdf, isFalse);
      expect(const EncodedDocument(content: '%%%').isPdf, isFalse);
    });
  });
}
