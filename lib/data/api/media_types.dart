/// Versioned media types of the Cyclocity API (docs/api.md §3.1).
///
/// The API negotiates the payload version through `Accept` (reads) and
/// `Content-Type` (writes). An older version silently drops fields (for
/// instance `isReserved` on bikes before v4), so every call names the version
/// it was written against.
abstract final class MediaType {
  static const station = 'application/vnd.station.v4+json';
  static const bikes = 'application/vnd.bikes.v4+json';
  static const trip = 'application/vnd.trip.v6+json';
  static const subscription = 'application/vnd.subscription.v6+json';
  static const account = 'application/vnd.account.v4+json';
  static const offer = 'application/vnd.offer.v2+json';
  static const rewards = 'application/vnd.rewards.v5+json';
  static const payment = 'application/vnd.payment.v3+json';
  static const balance = 'application/vnd.balance.v1+json';
  static const transaction = 'application/vnd.transaction.v1+json';
  static const sale = 'application/vnd.sale.v1+json';
  static const stats = 'application/vnd.stats.v1+json';
  static const processes = 'application/vnd.processes.v2+json';
  static const pay = 'application/vnd.pay.v1+json';
  static const defectTypeGroup = 'application/vnd.defect-type-group.v1+json';
  static const cgau = 'application/vnd.cgau.v2+json';
  static const message = 'application/vnd.message.v2+json';
  static const document = 'application/vnd.document.v3+json';
  static const json = 'application/json';

  /// `Accept` the Android app declares on the news feed (docs/api.md §3.1, §5.2).
  static const rss = 'application/rss+xml';

  /// `Accept` the Android app declares on `POST .../mail` (docs/api.md §5.12).
  static const multipart = 'multipart/form-data';
  static const any = '*/*';
}
