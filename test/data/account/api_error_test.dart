import 'package:biclou/core/error/error_codes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ApiError', () {
    test('every code is unique and found by exact lookup', () {
      final codes = ApiError.values.map((e) => e.code).toList();
      expect(codes.toSet(), hasLength(codes.length));
      for (final e in ApiError.values) {
        expect(ApiError.fromCode(e.code), e, reason: e.code);
      }
    });

    test('keeps the original values first, in their original order', () {
      expect(ApiError.values.take(24).map((e) => e.name), [
        'maxBikesRented',
        'rentTimeLimit',
        'insufficientRight',
        'paymentModeInvalid',
        'noReleaseBike',
        'insufficientCredit',
        'releaseAlreadyRequested',
        'bookedElsewhere',
        'bikeAlreadyReserved',
        'bookingNotAuthorized',
        'expiredRefreshToken',
        'badLogon',
        'roleNotAllowed',
        'contractMaintenance',
        'statsNotFound',
        'rewardsAccountNotFound',
        'documentNotFound',
        'periodsNotFound',
        'emailAlreadyUsed',
        'phoneInvalid',
        'paymentMethodRejected',
        'preAuthorization',
        'checkoutNotFound',
        'paymentGeneral',
      ]);
    });

    test('finds a code embedded in a process error message', () {
      expect(
        ApiError.fromCode(
          '404:pay.exception.checkout.payment-infos.not.found:Payment Infos cannot be found',
        ),
        ApiError.checkoutNotFound,
      );
    });

    test('prefers the longest catalogued code when one contains another', () {
      expect(
        ApiError.fromCode('401:identities.exception.token.invalid.contract:wrong city'),
        ApiError.identityTokenInvalidContract,
      );
      expect(
        ApiError.fromCode('401:identities.exception.token.invalid:expired'),
        ApiError.identityTokenInvalid,
      );
      expect(
        ApiError.fromCode('lt.subscription.not.found'),
        ApiError.sponsorshipNoLongTermSubscription,
      );
      expect(
        ApiError.fromCode('lt.subscription.found'),
        ApiError.sponsorshipLongTermSubscriptionFound,
      );
    });

    test('knows the codes the doc lists beyond the original set', () {
      const expected = {
        'auth.error.token.badRefreshToken': ApiError.badRefreshToken,
        'accounts.exception.unauthorized.access': ApiError.unauthorizedAccess,
        'accounts.exception.validation.failed': ApiError.accountValidationFailed,
        'accounts.exception.invalid.path.param': ApiError.accountPathInvalid,
        'accounts.exception.notfound.contract.account': ApiError.accountNotFound,
        'cgau.exception.notfound.cgau': ApiError.cgauNotFound,
        'cards.exception.notfound.card': ApiError.cardNotFound,
        'rewards.exception.insufficient.rewards': ApiError.rewardsInsufficient,
        'rewards.exception.locked.account': ApiError.rewardsAccountLocked,
        'rewards.exception.no.valid.subscription': ApiError.rewardsNoValidSubscription,
        'identities.exception.login.too_many_attempts': ApiError.identityTooManyAttempts,
        'transactionState.TIME_OUT': ApiError.releaseDockTimeout,
        'transactionState.NOT_CONNECTED': ApiError.releaseNoBikeAtStand,
      };
      for (final e in expected.entries) {
        expect(ApiError.fromCode(e.key), e.value, reason: e.key);
      }
    });

    test('answers null for nothing or an unknown code', () {
      expect(ApiError.fromCode(null), isNull);
      expect(ApiError.fromCode(''), isNull);
      expect(ApiError.fromCode('some.exception.never.seen'), isNull);
    });

    test('meansEmpty covers exactly the empty-result 404s', () {
      expect(ApiError.values.where((e) => e.meansEmpty).toSet(), {
        ApiError.statsNotFound,
        ApiError.rewardsAccountNotFound,
        ApiError.documentNotFound,
        ApiError.periodsNotFound,
      });
    });
  });
}
