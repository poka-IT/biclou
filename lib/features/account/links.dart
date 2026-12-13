import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/log/log.dart';
import '../../data/api/api_config.dart';
import '../../l10n/generated/app_localizations.dart';

/// The Keycloak account console page that signs every device out
/// ("Déconnecter tous les appareils", docs/api.md §2.2).
final deviceActivityUrl = Uri.parse('${ApiConfig.realm}/account/#/security/device-activity');

/// Biclou's site, and its privacy policy (docs/publication.md §2).
final biclouSiteUrl = Uri.parse('https://biclou-city.fr');
final privacyPolicyUrl = Uri.parse('https://biclou-city.fr/confidentialite');

/// `tel:` link of a phone number as the contract writes it.
Uri phoneUri(String phone) => Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^\d+]'), ''));

/// `mailto:` link.
Uri mailUri(String address) => Uri(scheme: 'mailto', path: address.trim());

/// Opens [uri] outside the app (browser, dialer, mail). Tells the user when
/// no app can open it.
Future<void> openExternal(BuildContext context, Uri uri) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final text = L10n.of(context).helpOpenFailed;
  var ok = false;
  try {
    ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (e) {
    log.w('account', 'external link failed', data: {'scheme': uri.scheme}, error: e);
  }
  if (!ok) messenger?.showSnackBar(SnackBar(content: Text(text)));
}
