import 'package:clock/clock.dart';
import 'package:intl/intl.dart';

/// French formatting of distances, durations, times and money.
abstract final class Fmt {
  static final _time = DateFormat.Hm('fr');
  static final _day = DateFormat('EEEE d MMMM', 'fr');
  static final _dayShort = DateFormat('d MMM', 'fr');
  static final _dayYear = DateFormat('d MMMM y', 'fr');
  static final _decimal = NumberFormat.decimalPattern('fr');
  static final _wholeCents = RegExp(r',00(?!\d)');

  static String distance(double metres) {
    final tens = (metres / 10).round() * 10;
    if (tens < 1000) return '$tens m';
    final km = metres / 1000;
    return '${km < 9.95 ? km.toStringAsFixed(1).replaceAll('.', ',') : km.round()} km';
  }

  /// `2 min`, `1 h 05`.
  static String duration(Duration d) {
    final minutes = (d.inSeconds / 60).ceil();
    if (minutes < 60) return '${minutes < 1 ? 1 : minutes} min';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '$h h' : '$h h ${m.toString().padLeft(2, '0')}';
  }

  /// Countdown `14:32`.
  static String countdown(Duration d) {
    final s = d.isNegative ? 0 : d.inSeconds;
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final sec = s % 60;
    final mm = m.toString().padLeft(2, '0');
    final ss = sec.toString().padLeft(2, '0');
    return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
  }

  static String time(DateTime t) => _time.format(t.toLocal());

  /// `aujourd'hui`, `hier`, `lundi 3 mars`, with the year when not current.
  static String day(DateTime t) {
    final local = t.toLocal();
    final now = clock.now();
    // Calendar days in UTC: local midnights are 23 or 25 h apart across a
    // daylight-saving change.
    final today = DateTime.utc(now.year, now.month, now.day);
    final that = DateTime.utc(local.year, local.month, local.day);
    final diff = today.difference(that).inDays;
    if (diff == 0) return "aujourd'hui";
    if (diff == 1) return 'hier';
    if (local.year != now.year) return _dayYear.format(local);
    return _day.format(local);
  }

  static String dayShort(DateTime t) => _dayShort.format(t.toLocal());

  /// `il y a 3 min`, `il y a 2 h`, or a date.
  static String ago(DateTime t) {
    final d = clock.now().difference(t.toLocal());
    if (d.inSeconds < 45) return "à l'instant";
    if (d.inMinutes < 60) return 'il y a ${d.inMinutes < 1 ? 1 : d.inMinutes} min';
    if (d.inHours < 24) return 'il y a ${d.inHours} h';
    if (d.inDays < 7) return 'il y a ${d.inDays} j';
    return 'le ${dayShort(t)}';
  }

  /// Time if today, else day and time.
  static String when(DateTime t) {
    final local = t.toLocal();
    final now = clock.now();
    final sameDay = local.year == now.year && local.month == now.month && local.day == now.day;
    return sameDay ? time(local) : '${dayShort(local)} ${time(local)}';
  }

  /// Amount sent by the API in hundredths of [currency], yen included
  /// (docs/api.md §3.4). Whole amounts drop their decimals: `1 €`, `2,10 €`.
  static String money(int cents, {String currency = 'EUR'}) {
    final f = NumberFormat.simpleCurrency(locale: 'fr', name: currency);
    return f.format(cents / 100).replaceAll(_wholeCents, '');
  }

  static String number(num n) => _decimal.format(n);

  /// `540 Ko`, `71,2 Mo`.
  static String fileSize(int bytes) {
    if (bytes < 1024 * 1024) {
      final kb = (bytes / 1024).round();
      return '${kb < 1 ? 1 : kb} Ko';
    }
    final mb = bytes / (1024 * 1024);
    final formatted = mb < 10 ? mb.toStringAsFixed(1).replaceAll('.', ',') : '${mb.round()}';
    return '$formatted Mo';
  }
}
