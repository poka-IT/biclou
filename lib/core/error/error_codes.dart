/// Catalogue of the business error codes the Cyclocity API sends, in the
/// JSON body `code` or the `Bloot-Error-Code` header (see docs/api.md §3.2, §7.6).
///
/// Each value names one situation the UI explains in its own words
/// (`failure_text.dart`). A code missing from this list still reaches the
/// user, with the generic wording and the server message, and is logged so
/// that it can be added here.
enum ApiError {
  // Unlock (trips)
  maxBikesRented('trips.exception.invalid.customer.maxBikesRented'),
  rentTimeLimit('kiwi.exception.customer.rent.time.limit'),
  insufficientRight('kiwi.exception.customer.insuffisant.right'),
  paymentModeInvalid('kiwi.exception.customer.paymentmode.not.valid'),
  noReleaseBike('kiwi.exception.no.release.bike'),
  insufficientCredit('trips.exception.invalid.customer.credit'),
  releaseAlreadyRequested('trips.exception.release.already.requested'),
  bookedElsewhere('trips.exception.bookings.already.reserved'),

  // Booking
  bikeAlreadyReserved('booking.exception.bike.already.reserved'),
  bookingNotAuthorized('bookings.exception.not.authorized'),

  // Session and identity
  expiredRefreshToken('auth.error.token.expiredRefreshToken'),
  badLogon('identities.exception.bad.logon'),
  roleNotAllowed('role.not.allowed'),

  // Contract
  contractMaintenance('contracts.exception.in.maintenance.contract'),

  // Empty results the API reports as 404
  statsNotFound('stats.exception.stats.not.found'),
  rewardsAccountNotFound('rewards.exception.notfound.account'),
  documentNotFound('document.exception.notfound'),
  periodsNotFound('accounts.exception.notfound.searched.periods'),

  // Account
  emailAlreadyUsed('accounts.exception.conflict.account.email.exist'),
  phoneInvalid('accounts.exception.notacceptable.account.phone.invalid'),

  // Payment
  paymentMethodRejected('pay.exception.ingenico.payment-methods.rejected'),
  preAuthorization('pre-authorization.exception'),
  checkoutNotFound('pay.exception.checkout.payment-infos.not.found'),
  paymentGeneral('throwExceptionAction.general.exception'),

  // Unlock answers carried by `transactionState` in a 200 body, not by an
  // error body: AccountApi.unlock reports them under these codes
  // (docs/api.md §6.1, §7.6).
  releaseAborted('transactionState.ABORT'),
  releaseRefused('transactionState.NOK'),
  releaseNoBikeAtStand('transactionState.NOT_CONNECTED'),
  releaseDockTimeout('transactionState.TIME_OUT'),

  // Session and identity, continued (§7.6)
  badRefreshToken('auth.error.token.badRefreshToken'),
  unauthorizedAccess('accounts.exception.unauthorized.access'),
  identityBadToken('identities.exception.bad.token'),
  identityGeneric('identities.exception.generic'),
  identityUserNotFound('identities.exception.notfound.user'),
  identityEmailConflict('identities.exception.conflict.user.email'),
  identityMailNotSent('identities.exception.internal.send.mail'),
  identityTokenInvalid('identities.exception.token.invalid'),
  identityTokenInvalidContract('identities.exception.token.invalid.contract'),
  identityEmailTokenExpired('identities.exception.email.token.expired'),
  identityEmailAlreadyValidated('identities.exception.email.validation.done'),
  identityEmailNotVerified('identities.exception.email.not.verified'),
  identityEmailRedirectFailed('identities.exception.email.validation.errorRedirect.failed'),
  identityPasswordInvalid('identities.exception.password.validation.failed'),
  identityTooManyAttempts('identities.exception.login.too_many_attempts'),

  // Account, continued (§2.3, §7.6)
  accountValidationFailed('accounts.exception.validation.failed'),
  accountPathInvalid('accounts.exception.invalid.path.param'),
  accountNotFound('accounts.exception.notfound.contract.account'),

  // Contract content and cards (§7.6)
  cgauNotFound('cgau.exception.notfound.cgau'),
  cardNotFound('cards.exception.notfound.card'),

  // Rewards (§7.6)
  rewardsInsufficient('rewards.exception.insufficient.rewards'),
  rewardsAccountLocked('rewards.exception.locked.account'),
  rewardsNoValidSubscription('rewards.exception.no.valid.subscription'),

  // Sponsorship, process CREATE_SPONSORSHIP_PROMOCODE (§7.6)
  sponsorshipNoLongTermSubscription('lt.subscription.not.found'),
  sponsorshipLongTermSubscriptionFound('lt.subscription.found');

  const ApiError(this.code);

  final String code;

  static final Map<String, ApiError> _byCode = {for (final e in ApiError.values) e.code: e};

  /// Catalogued codes, longest first, so that an embedded
  /// `identities.exception.token.invalid.contract` is not taken for
  /// `identities.exception.token.invalid`.
  static final List<ApiError> _longestFirst = [...ApiError.values]
    ..sort((a, b) => b.code.length.compareTo(a.code.length));

  /// Exact match first, then a code embedded in a longer string such as
  /// `404:pay.exception.checkout.payment-infos.not.found:Payment Infos...`.
  static ApiError? fromCode(String? code) {
    if (code == null || code.isEmpty) return null;
    final exact = _byCode[code];
    if (exact != null) return exact;
    for (final e in _longestFirst) {
      if (code.contains(e.code)) return e;
    }
    return null;
  }

  /// Empty results reported as errors: the caller treats them as "no data".
  bool get meansEmpty => switch (this) {
    statsNotFound || rewardsAccountNotFound || documentNotFound || periodsNotFound => true,
    _ => false,
  };
}
