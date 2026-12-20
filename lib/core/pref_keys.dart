/// Preference keys of the [KeyValueStore], in one place, so the store can
/// be opened with an allow list and no layer invents its own key.
abstract final class PrefKeys {
  static const clientToken = 'api.clientToken';
  static const city = 'city.choice';
  static const lastCity = 'city.last';
  static const deviceId = 'auth.deviceId';
  static const mapFilter = 'map.filter';
  static const lastPosition = 'map.lastPosition';
  static const onboarded = 'app.onboarded';

  /// `system`, `light` or `dark` (Préférences, Thème).
  static const theme = 'app.theme';
  static const lastEmail = 'auth.lastEmail';
  static const pendingWrites = 'writes.pending';
  static const recentPlaces = 'plan.recent';

  /// `false` lets the screen sleep during a ride; on by default.
  static const rideScreenOn = 'ride.screenOn';

  /// `any`, `electric` or `mechanical`: the kind of bike preselected on the
  /// unlock screen (Préférences, Vélo présélectionné); `any` by default.
  static const preferredBike = 'unlock.preferredBike';

  /// A ticket purchase whose outcome is not settled yet (docs/api.md §4.4).
  static const pendingPurchase = 'pay.pendingPurchase';

  /// Id of the trip whose rating invitation was closed on the map.
  static const ratingDismissed = 'ride.ratingDismissed';

  /// Last time the GitHub APK updater checked for a release (UTC ISO-8601).
  static const updateCheckedAt = 'update.checkedAt';

  /// Version string whose map update banner the user dismissed.
  static const updateDismissedVersion = 'update.dismissedVersion';

  /// ETag of the last GitHub `/releases/latest` answer (for 304 checks).
  static const updateEtag = 'update.etag';

  /// Cached JSON of the last GitHub release seen, paired with [updateEtag].
  static const updateCachedRelease = 'update.cachedRelease';

  /// Cached JSON of the last Play Store / App Store version seen.
  static const updateCachedStoreRelease = 'update.cachedStoreRelease';

  static const all = {
    clientToken,
    city,
    lastCity,
    deviceId,
    mapFilter,
    lastPosition,
    onboarded,
    theme,
    lastEmail,
    pendingWrites,
    recentPlaces,
    pendingPurchase,
    rideScreenOn,
    preferredBike,
    ratingDismissed,
    updateCheckedAt,
    updateDismissedVersion,
    updateEtag,
    updateCachedRelease,
    updateCachedStoreRelease,
  };
}
