import '../core/error/error_codes.dart';
import '../core/error/failure.dart';
import '../l10n/generated/app_localizations.dart';

/// The words shown for a failure.
final class FailureText {
  const FailureText(this.title, this.body);
  final String title;
  final String body;
}

/// Explains [f] to the user. [brand] is the city's service name
/// (`vélôToulouse`), so that a server outage is attributed to it.
FailureText describeFailure(L10n l, AppFailure f, {String brand = 'Le service'}) {
  final update = _update(l, f.code);
  if (update != null) return update;
  final business = _business(l, f.apiError);
  if (business != null) return business;
  return switch (f.kind) {
    FailureKind.offline => FailureText(l.failOfflineTitle, l.failOfflineBody),
    FailureKind.connectionLost => FailureText(
      l.failConnectionLostTitle,
      l.failConnectionLostBody(brand),
    ),
    FailureKind.timeout => FailureText(l.failTimeoutTitle, l.failTimeoutBody(brand)),
    FailureKind.insecureNetwork => FailureText(l.failInsecureTitle, l.failInsecureBody),
    FailureKind.captivePortal => FailureText(l.failPortalTitle, l.failPortalBody),
    // A 500 is an answer: the service received the request and failed on
    // it. Gateways (502, 503, 504) are the outage case.
    FailureKind.serviceDown when f.status == 500 => FailureText(
      l.failServerErrorTitle(brand),
      l.failServerErrorBody,
    ),
    FailureKind.serviceDown => FailureText(l.failServiceDownTitle(brand), l.failServiceDownBody),
    FailureKind.maintenance => FailureText(l.failMaintenanceTitle(brand), l.failMaintenanceBody),
    FailureKind.rateLimited => FailureText(l.failRateLimitedTitle, l.failRateLimitedBody),
    FailureKind.sessionExpired => FailureText(l.failSessionTitle, l.failSessionBody),
    FailureKind.forbidden => FailureText(l.failForbiddenTitle, l.failForbiddenBody),
    FailureKind.notFound => FailureText(l.failNotFoundTitle, l.failNotFoundBody),
    FailureKind.business => FailureText(
      l.failBusinessTitle,
      _reason(f) == null ? l.failBusinessBody : l.failBusinessBodyWithReason(_reason(f)!),
    ),
    FailureKind.uncertain => FailureText(l.failUncertainTitle, l.failUncertainBody),
    FailureKind.badResponse => FailureText(l.failBadResponseTitle, l.failBadResponseBody),
    FailureKind.location => FailureText(l.failLocationTitle, l.failLocationBody),
    FailureKind.cancelled => FailureText(l.failCancelledTitle, l.failCancelledBody),
    FailureKind.unexpected => FailureText(l.failUnexpectedTitle, l.failUnexpectedBody),
  };
}

/// The server's message when it is readable French or English, else the
/// raw code, so that an unknown refusal still says something.
String? _reason(AppFailure f) {
  final m = f.serverMessage?.trim();
  if (m != null && m.isNotEmpty && m.length < 200 && !m.contains('Exception')) return m;
  return f.code;
}

FailureText? _update(L10n l, String? code) => switch (code) {
  'update.checksumMismatch' => FailureText(l.updateErrorChecksumTitle, l.updateErrorChecksumBody),
  'update.signatureMismatch' => FailureText(
    l.updateErrorSignatureTitle,
    l.updateErrorSignatureBody,
  ),
  'update.truncated' => FailureText(l.updateErrorTruncatedTitle, l.updateErrorTruncatedBody),
  _ => null,
};

FailureText? _business(L10n l, ApiError? e) => switch (e) {
  null => null,
  ApiError.maxBikesRented => FailureText(l.errMaxBikesTitle, l.errMaxBikesBody),
  ApiError.rentTimeLimit => FailureText(l.errRentTimeLimitTitle, l.errRentTimeLimitBody),
  ApiError.insufficientRight => FailureText(
    l.errInsufficientRightTitle,
    l.errInsufficientRightBody,
  ),
  ApiError.paymentModeInvalid => FailureText(l.errPaymentModeTitle, l.errPaymentModeBody),
  ApiError.noReleaseBike => FailureText(l.errNoReleaseTitle, l.errNoReleaseBody),
  ApiError.insufficientCredit => FailureText(l.errCreditTitle, l.errCreditBody),
  ApiError.releaseAlreadyRequested => FailureText(
    l.errReleasePendingTitle,
    l.errReleasePendingBody,
  ),
  ApiError.bookedElsewhere => FailureText(l.errBookedElsewhereTitle, l.errBookedElsewhereBody),
  ApiError.bikeAlreadyReserved => FailureText(l.errBikeReservedTitle, l.errBikeReservedBody),
  ApiError.bookingNotAuthorized => FailureText(l.errBookingRefusedTitle, l.errBookingRefusedBody),
  ApiError.badLogon => FailureText(l.errBadLogonTitle, l.errBadLogonBody),
  ApiError.emailAlreadyUsed => FailureText(l.errEmailUsedTitle, l.errEmailUsedBody),
  ApiError.phoneInvalid => FailureText(l.errPhoneInvalidTitle, l.errPhoneInvalidBody),
  ApiError.paymentMethodRejected => FailureText(l.errCardRejectedTitle, l.errCardRejectedBody),
  ApiError.preAuthorization => FailureText(l.errPreAuthTitle, l.errPreAuthBody),
  ApiError.checkoutNotFound => FailureText(l.errCheckoutMissingTitle, l.errCheckoutMissingBody),
  ApiError.paymentGeneral => FailureText(l.errPaymentFailedTitle, l.errPaymentFailedBody),
  ApiError.releaseAborted => FailureText(l.errReleaseAbortedTitle, l.errReleaseAbortedBody),
  ApiError.releaseRefused => FailureText(l.errReleaseRefusedTitle, l.errReleaseRefusedBody),
  ApiError.releaseNoBikeAtStand => FailureText(l.errReleaseNoBikeTitle, l.errReleaseNoBikeBody),
  ApiError.releaseDockTimeout => FailureText(l.errReleaseTimeoutTitle, l.errReleaseTimeoutBody),
  ApiError.identityTooManyAttempts => FailureText(
    l.errTooManyAttemptsTitle,
    l.errTooManyAttemptsBody,
  ),
  ApiError.identityEmailNotVerified => FailureText(
    l.errEmailNotVerifiedTitle,
    l.errEmailNotVerifiedBody,
  ),
  ApiError.accountValidationFailed => FailureText(
    l.errProfileInvalidTitle,
    l.errProfileInvalidBody,
  ),
  ApiError.rewardsInsufficient => FailureText(
    l.errRewardsInsufficientTitle,
    l.errRewardsInsufficientBody,
  ),
  ApiError.rewardsAccountLocked => FailureText(l.errRewardsLockedTitle, l.errRewardsLockedBody),
  ApiError.rewardsNoValidSubscription => FailureText(
    l.errRewardsNoSubscriptionTitle,
    l.errRewardsNoSubscriptionBody,
  ),
  ApiError.sponsorshipNoLongTermSubscription => FailureText(
    l.errSponsorNoSubscriptionTitle,
    l.errSponsorNoSubscriptionBody,
  ),
  ApiError.sponsorshipLongTermSubscriptionFound => FailureText(
    l.errSponsorAlreadySubscribedTitle,
    l.errSponsorAlreadySubscribedBody,
  ),
  ApiError.cardNotFound => FailureText(l.errCardNotFoundTitle, l.errCardNotFoundBody),
  // Codes whose kind already says it all (maintenance, session, empty).
  _ => null,
};
