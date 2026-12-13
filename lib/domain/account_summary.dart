import '../data/account/models/subscription.dart';

/// Letters of the avatar: first letters of the first and last names, else
/// of the e-mail, upper case.
String initials(String? firstName, String? lastName, String? email) {
  String first(String? s) {
    final t = s?.trim() ?? '';
    return t.isEmpty ? '' : String.fromCharCode(t.runes.first).toUpperCase();
  }

  final letters = '${first(firstName)}${first(_lastNameCore(lastName))}';
  return letters.isNotEmpty ? letters : first(email);
}

/// `d'Arc` -> `Arc`: the particle does not give the initial.
String? _lastNameCore(String? s) {
  final t = s?.trim();
  if (t == null) return null;
  final apostrophe = t.indexOf(RegExp("['’]"));
  return apostrophe >= 0 && apostrophe < 3 && apostrophe + 1 < t.length
      ? t.substring(apostrophe + 1)
      : t;
}

const _dot = '•';

/// `etienne@example.com` -> `e••••••@example.com`: what the settings screen
/// shows, for a screen seen over the shoulder.
String maskEmail(String email) {
  final at = email.indexOf('@');
  if (at < 0) {
    if (email.length <= 2) return _dot * email.length;
    return '${email[0]}${_dot * (email.length - 2)}${email[email.length - 1]}';
  }
  final local = email.substring(0, at);
  final shown = local.length <= 1 ? _dot * local.length : '${local[0]}${_dot * (local.length - 1)}';
  return '$shown${email.substring(at)}';
}

/// `+33612343417` -> `+336 •••• 3417`.
String maskPhone(String phone) {
  final p = phone.replaceAll(RegExp(r'\s'), '');
  if (p.length < 9) return _dot * p.length;
  return '${p.substring(0, 4)} ${_dot * 4} ${p.substring(p.length - 4)}';
}

/// The subscription the account home shows.
final class CurrentSubscription {
  const CurrentSubscription({required this.subscription, required this.period});

  final Subscription subscription;
  final SubscriptionPeriod period;

  int? get offerId => period.offerId;
  DateTime? get validUntil => period.validityEnd;

  /// Not locked and without a locking status ([Subscription.isUsable]).
  bool get usable => subscription.isUsable;
}

/// The subscription in force at [now]: among those with a period covering
/// [now], a usable one first, then the one whose period ends last (an
/// open-ended period counts as the latest).
CurrentSubscription? currentSubscription(List<Subscription> subscriptions, DateTime now) {
  CurrentSubscription? best;
  for (final s in subscriptions) {
    final p = s.periodAt(now);
    if (p == null) continue;
    final candidate = CurrentSubscription(subscription: s, period: p);
    if (best == null || _better(candidate, best)) best = candidate;
  }
  return best;
}

bool _better(CurrentSubscription a, CurrentSubscription b) {
  if (a.usable != b.usable) return a.usable;
  final ea = a.validUntil;
  final eb = b.validUntil;
  if (ea == null) return eb != null;
  if (eb == null) return false;
  return ea.isAfter(eb);
}
