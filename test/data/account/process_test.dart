import 'package:biclou/core/error/error_codes.dart';
import 'package:biclou/core/error/failure.dart';
import 'package:biclou/core/json.dart';
import 'package:biclou/data/account/models/process.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_api.dart';

const _browser = BrowserInfo(screenWidth: 1080, screenHeight: 2400, timeZoneOffset: -60);

void main() {
  group('ProcessFormat', () {
    test('mobile prefixes, with spaces around the colon', () {
      expect(ProcessFormat.long(1100801), '<[Format : java.lang.Long]>1100801');
      expect(
        ProcessFormat.date(DateTime.utc(2026, 3, 1)),
        '<[Format : java.util.Date]>1772323200000',
      );
      expect(
        ProcessFormat.uuid('44444444-4444-4444-8444-444444444441'),
        '<[Format : java.util.UUID]>44444444-4444-4444-8444-444444444441',
      );
    });

    test('a date is epoch milliseconds whatever its zone', () {
      final utc = DateTime.utc(2026, 3, 1, 12);
      expect(ProcessFormat.date(utc.toLocal()), ProcessFormat.date(utc));
    });
  });

  group('ProcessParams', () {
    test('drops null values and empty strings, keeps empty lists and false', () {
      final p =
          (ProcessParams()
                ..string('a', null)
                ..string('b', '')
                ..string('c', 'x')
                ..long('d', null)
                ..uuid('e', '')
                ..date('f', null)
                ..boolean('g', false)
                ..number('h', 0)
                ..list('i', const []))
              .build();
      expect(p, {'c': 'x', 'g': false, 'h': 0, 'i': <Object?>[]});
    });

    test('browser values follow the JavaScript conventions', () {
      final p = ProcessParams();
      _browser.addTo(p);
      expect(p.build(), {
        'browserJavaEnabled': true,
        'browserTimeZone': -60,
        'browserColorDepth': 32,
        'browserScreenWidth': 1080,
        'browserScreenHeight': 2400,
      });
      expect(BrowserInfo.jsTimeZoneOffset(DateTime.utc(2026)), 0);
    });
  });

  group('ProcessRequest', () {
    test('short-term subscription', () {
      final r = ProcessRequest.shortTermSubscription(
        offerId: 1100801,
        badgeId: 1100401,
        badgeType: 'EXTERNAL',
        browser: _browser,
        cgauVersion: '6.1',
        nbTickets: 2,
      );
      expect(r.returns, isEmpty);
      expect(r.toJson(), {
        'type': 'SHORT_TERM_SUBSCRIPTION_V2',
        'parameters': {
          'platform': 'MOBILE',
          'badgeType': 'EXTERNAL',
          'badgeId': '<[Format : java.lang.Long]>1100401',
          'offerId': '<[Format : java.lang.Long]>1100801',
          'cgauVersion': '6.1',
          'supplements': <Object?>[],
          'optionIds': <Object?>[],
          'optInPartner': false,
          'optInSystem': false,
          'nbTickets': 2,
          'browserJavaEnabled': true,
          'browserTimeZone': -60,
          'browserColorDepth': 32,
          'browserScreenWidth': 1080,
          'browserScreenHeight': 2400,
        },
      });
    });

    test('a promocode ticket carries the code and no cgau version', () {
      final p = ProcessRequest.shortTermSubscription(
        offerId: 1,
        badgeId: 2,
        badgeType: 'EXTERNAL',
        browser: _browser,
        promocode: 'ABC123',
        startDate: DateTime.utc(2026, 3, 1),
      ).parameters;
      expect(p['promocode'], 'ABC123');
      expect(p.containsKey('cgauVersion'), isFalse);
      expect(p['startDate'], '<[Format : java.util.Date]>1772323200000');
    });

    test('card registration has no platform', () {
      final r = ProcessRequest.registerPaymentMethod(checkoutId: 'chk-1', browser: _browser);
      expect(r.type, ProcessType.registerPaymentMethod);
      expect(r.parameters['amount'], 0);
      expect(r.parameters['orphan'], isTrue);
      expect(r.parameters['checkoutId'], 'chk-1');
      expect(r.parameters.containsKey('platform'), isFalse);
    });

    test('bike defect', () {
      final r = ProcessRequest.createBikeDefect(
        defectTypeId: 'dddddddd-dddd-4ddd-8ddd-dddddddddddd',
        bikeNumber: 20449,
        accountId: '11111111-1111-4111-8111-111111111111',
        contract: 'toulouse',
        blockBike: true,
        comment: '  ',
      );
      expect(r.toJson()['type'], 'CREATE_BIKE_DEFECT');
      expect(r.parameters, {
        'bikeDefectTypeId': '<[Format : java.util.UUID]>dddddddd-dddd-4ddd-8ddd-dddddddddddd',
        'bikeNumber': '<[Format : java.lang.Long]>20449',
        'bikeDefectDomain': 'BIKE',
        'bikeDefectIsClosed': false,
        'bikeDefectUserType': 'CUSTOMER',
        'accountId': '<[Format : java.util.UUID]>11111111-1111-4111-8111-111111111111',
        'bikeDefectDeclaredBlocked': true,
        'platform': 'MOBILE',
        'contract': 'toulouse',
      });
    });

    test('account deletion', () {
      expect(ProcessRequest.accountUnsubscribe().parameters, {'platform': 'MOBILE'});
      expect(ProcessRequest.accountUnsubscribe(fromSelfcare: true).parameters, {
        'platform': 'MOBILE',
        'processOrigin': 'Selfcare',
      });
    });

    test('trip amount dispute asks for incident_type', () {
      final r = ProcessRequest.selfcareTripAmount(
        tripId: 't',
        subscriptionId: 's',
        saleId: 'v',
        arrivalStation: 2001,
      );
      expect(r.returns, ['incident_type']);
      expect(r.parameters, {
        'tripId': '<[Format : java.util.UUID]>t',
        'subscriptionId': '<[Format : java.util.UUID]>s',
        'saleId': '<[Format : java.util.UUID]>v',
        'stationId': '2001',
        'origin': 'WEBFORM_APPLI',
        'platform': 'MOBILE',
      });
    });
  });

  group('ProcessResult', () {
    late Json results;

    setUp(() => results = fixtureJson('process_results.json')! as Json);

    ProcessResult read(String key) => ProcessResult.fromJson(results.obj(key)!);

    test('success', () {
      final r = read('ok');
      expect(r.executionId, '519000000');
      expect(r.type, ProcessType.shortTermSubscription);
      expect(r.succeeded, isTrue);
      expect(r.startTime, DateTime.utc(2026, 3, 1, 10, 13, 29, 755));
      expect(r.failure('buy'), isNull);
    });

    test('a cancelled checkout: code embedded in the message', () {
      final r = read('checkoutCancelled');
      expect(r.succeeded, isFalse);
      expect(r.error!.businessCode, 'pay.exception.checkout.payment-infos.not.found');
      expect(r.error!.embeddedStatus, 404);
      final f = r.failure('card')!;
      expect(f.kind, FailureKind.business);
      expect(f.status, 404);
      expect(f.apiError, ApiError.checkoutNotFound);
      expect(f.operation, 'card');
    });

    test('a refused card: code without message', () {
      final f = read('cardRefused').failure('card')!;
      expect(f.code, 'throwExceptionAction.general.exception');
      expect(f.apiError, ApiError.paymentGeneral);
      expect(f.status, isNull);
    });

    test('an error without any code', () {
      final f = ProcessResult.fromJson({'inError': true}).failure('x')!;
      expect(f.code, 'process.inError');
    });

    test('selfcare verdict in results', () {
      final r = read('selfcare');
      expect(r.succeeded, isTrue);
      expect(r.error, isNull);
      expect(r.result('incident_type'), 'PAID_AND_NO_INCIDENT');
    });

    test('awaiting resume, unknown type kept raw', () {
      final r = read('resume');
      expect(r.executionId, '519000004');
      expect(r.toResume, isTrue);
      expect(r.succeeded, isFalse);
      expect(r.type, ProcessType.unknown);
      expect(r.rawType, 'A_NEW_PROCESS');
    });
  });
}
