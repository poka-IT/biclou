/// Rules of the iOS transport, where URLSession carries every HTTPS request
/// so that the app uses the operating system's encryption only
/// (lib/platform/url_session.dart, docs/api.md §4.5). Pure functions, tested
/// in test/data/http/url_loading_test.dart; the failures are classified in
/// `failure_classifier.dart`.
library;

/// A failure of the operating system's URL loading system (URLSession on
/// iOS): the domain and code of its `NSError`.
final class UrlLoadingError implements Exception {
  const UrlLoadingError(this.domain, this.code, [this.description]);

  /// `NSURLErrorDomain`: the codes of `NSURLError.h` (-999, -1001...).
  static const urlDomain = 'NSURLErrorDomain';

  /// `kCFErrorDomainCFNetwork`: the same codes, raised by CFNetwork.
  static const cfNetworkDomain = 'kCFErrorDomainCFNetwork';

  /// `NSPOSIXErrorDomain`: a socket's `errno`.
  static const posixDomain = 'NSPOSIXErrorDomain';

  /// `NSURLErrorTimedOut`.
  static const timedOut = -1001;

  final String domain;
  final int code;

  /// The system's text (`localizedDescription`), which names no URL.
  final String? description;

  @override
  String toString() =>
      'UrlLoadingError($domain $code${description == null ? '' : ': $description'})';
}

/// The idle timeout URLSession applies to a request: the longest of its
/// timeouts, the send timeout counting only when a body is sent, as Dio
/// does over dart:io. Null when none is set (URLSession's default, 60 s).
///
/// URLSession has one timer for every phase, reset by every byte that
/// arrives: it covers the connection, the wait for the answer and the gaps
/// in its body (measured on a black hole address, a slow answer and a
/// trickled body, each `-1001` after the timer, macOS 27.2, 2026-12-14).
/// The connection is therefore allowed the longest timeout of the
/// request, not its connect timeout.
Duration? urlSessionIdleTimeout({
  Duration? connect,
  Duration? send,
  Duration? receive,
  bool hasBody = false,
}) {
  Duration? longest;
  for (final t in [connect, if (hasBody) send, receive]) {
    if (t != null && t > Duration.zero && (longest == null || t > longest)) longest = t;
  }
  return longest;
}

/// How long the answer's header may take: the phases as dart:io runs
/// them, connect, then send (with a body), then receive. Null when no
/// timeout is set. A bound on top of [urlSessionIdleTimeout], which a
/// trickle of bytes keeps resetting.
Duration? answerDeadline({
  Duration? connect,
  Duration? send,
  Duration? receive,
  bool hasBody = false,
}) {
  Duration? total;
  for (final t in [connect, if (hasBody) send, receive]) {
    if (t != null && t > Duration.zero) total = (total ?? Duration.zero) + t;
  }
  return total;
}

/// Whether URLSession may follow a redirect of [method]. dart:io follows
/// them for GET and HEAD only (a POST on a 303 aside, which this transport
/// returns as is); URLSession would follow them for every method.
bool followsRedirects(String method, {required bool requested}) {
  if (!requested) return false;
  final m = method.toUpperCase();
  return m == 'GET' || m == 'HEAD';
}

/// A comma that starts another cookie: followed by `name=`. The comma of
/// an `Expires` date is followed by a day number and a space.
final _nextCookie = RegExp(r',\s*(?=[^;,=\s]+=)');

/// The values of response header [name] as URLSession reports it.
/// Foundation joins repeated fields with ", " (measured on three
/// `Set-Cookie` lines, 2026-12-14); a `Set-Cookie` line is split back,
/// since the Keycloak login keeps its cookies by hand. Any other header
/// stays one value.
List<String> headerValues(String name, String value) {
  if (name.toLowerCase() != 'set-cookie') return [value];
  return [
    for (final part in value.split(_nextCookie))
      if (part.trim().isNotEmpty) part.trim(),
  ];
}
