import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of L10n
/// returned by `L10n.of(context)`.
///
/// Applications need to include `L10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: L10n.localizationsDelegates,
///   supportedLocales: L10n.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the L10n.supportedLocales
/// property.
abstract class L10n {
  L10n(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static L10n of(BuildContext context) {
    return Localizations.of<L10n>(context, L10n)!;
  }

  static const LocalizationsDelegate<L10n> delegate = _L10nDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[delegate, ...GlobalMaterialLocalizations.delegates];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('fr')];

  /// No description provided for @appName.
  ///
  /// In fr, this message translates to:
  /// **'Biclou'**
  String get appName;

  /// No description provided for @navMap.
  ///
  /// In fr, this message translates to:
  /// **'Carte'**
  String get navMap;

  /// No description provided for @navActivity.
  ///
  /// In fr, this message translates to:
  /// **'Activité'**
  String get navActivity;

  /// No description provided for @navOffers.
  ///
  /// In fr, this message translates to:
  /// **'Offres'**
  String get navOffers;

  /// No description provided for @navAccount.
  ///
  /// In fr, this message translates to:
  /// **'Compte'**
  String get navAccount;

  /// No description provided for @retry.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get close;

  /// No description provided for @ok.
  ///
  /// In fr, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @signIn.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get signIn;

  /// No description provided for @signOut.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter'**
  String get signOut;

  /// No description provided for @refresh.
  ///
  /// In fr, this message translates to:
  /// **'Actualiser'**
  String get refresh;

  /// No description provided for @copy.
  ///
  /// In fr, this message translates to:
  /// **'Copier'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In fr, this message translates to:
  /// **'Copié'**
  String get copied;

  /// No description provided for @share.
  ///
  /// In fr, this message translates to:
  /// **'Partager'**
  String get share;

  /// No description provided for @loading.
  ///
  /// In fr, this message translates to:
  /// **'Chargement…'**
  String get loading;

  /// No description provided for @errorRef.
  ///
  /// In fr, this message translates to:
  /// **'Réf. {ref}'**
  String errorRef(String ref);

  /// No description provided for @failOfflineTitle.
  ///
  /// In fr, this message translates to:
  /// **'Pas de connexion'**
  String get failOfflineTitle;

  /// No description provided for @failOfflineBody.
  ///
  /// In fr, this message translates to:
  /// **'Le téléphone n\'arrive pas à joindre internet. Vérifiez le Wi-Fi ou les données mobiles.'**
  String get failOfflineBody;

  /// No description provided for @failConnectionLostTitle.
  ///
  /// In fr, this message translates to:
  /// **'Connexion interrompue'**
  String get failConnectionLostTitle;

  /// No description provided for @failConnectionLostBody.
  ///
  /// In fr, this message translates to:
  /// **'La connexion avec {brand} s\'est coupée pendant l\'échange. Réessayez.'**
  String failConnectionLostBody(String brand);

  /// No description provided for @failTimeoutTitle.
  ///
  /// In fr, this message translates to:
  /// **'Le service répond trop lentement'**
  String get failTimeoutTitle;

  /// No description provided for @failTimeoutBody.
  ///
  /// In fr, this message translates to:
  /// **'{brand} met trop de temps à répondre. Réessayez dans un instant.'**
  String failTimeoutBody(String brand);

  /// No description provided for @failInsecureTitle.
  ///
  /// In fr, this message translates to:
  /// **'Connexion interceptée'**
  String get failInsecureTitle;

  /// No description provided for @failInsecureBody.
  ///
  /// In fr, this message translates to:
  /// **'La connexion sécurisée au service a échoué. Sur un Wi-Fi public, validez d\'abord le portail du réseau ou passez en données mobiles. Vérifiez aussi l\'heure du téléphone.'**
  String get failInsecureBody;

  /// No description provided for @failPortalTitle.
  ///
  /// In fr, this message translates to:
  /// **'Wi-Fi à valider'**
  String get failPortalTitle;

  /// No description provided for @failPortalBody.
  ///
  /// In fr, this message translates to:
  /// **'Le réseau Wi-Fi demande une connexion avant d\'accéder à internet. Ouvrez le navigateur pour la valider ou passez en données mobiles.'**
  String get failPortalBody;

  /// No description provided for @failServiceDownTitle.
  ///
  /// In fr, this message translates to:
  /// **'{brand} ne répond pas'**
  String failServiceDownTitle(String brand);

  /// No description provided for @failServiceDownBody.
  ///
  /// In fr, this message translates to:
  /// **'Votre connexion fonctionne, les serveurs du service sont en panne ou surchargés. Réessayez dans quelques minutes.'**
  String get failServiceDownBody;

  /// No description provided for @failServerErrorTitle.
  ///
  /// In fr, this message translates to:
  /// **'{brand} a renvoyé une erreur'**
  String failServerErrorTitle(String brand);

  /// No description provided for @failServerErrorBody.
  ///
  /// In fr, this message translates to:
  /// **'La demande lui est parvenue et ses serveurs ont répondu par une erreur interne. Réessayez plus tard.'**
  String get failServerErrorBody;

  /// No description provided for @failMaintenanceTitle.
  ///
  /// In fr, this message translates to:
  /// **'{brand} en maintenance'**
  String failMaintenanceTitle(String brand);

  /// No description provided for @failMaintenanceBody.
  ///
  /// In fr, this message translates to:
  /// **'Le service est en maintenance. La carte reste consultable ; les locations depuis l\'application peuvent être bloquées. Les bornes acceptent toujours les cartes et tickets.'**
  String get failMaintenanceBody;

  /// No description provided for @failRateLimitedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Trop de demandes'**
  String get failRateLimitedTitle;

  /// No description provided for @failRateLimitedBody.
  ///
  /// In fr, this message translates to:
  /// **'Le service limite le nombre de demandes. Patientez une à deux minutes avant de réessayer.'**
  String get failRateLimitedBody;

  /// No description provided for @failSessionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Session expirée'**
  String get failSessionTitle;

  /// No description provided for @failSessionBody.
  ///
  /// In fr, this message translates to:
  /// **'Reconnectez-vous pour continuer.'**
  String get failSessionBody;

  /// No description provided for @failForbiddenTitle.
  ///
  /// In fr, this message translates to:
  /// **'Accès refusé'**
  String get failForbiddenTitle;

  /// No description provided for @failForbiddenBody.
  ///
  /// In fr, this message translates to:
  /// **'Le service a refusé cette demande.'**
  String get failForbiddenBody;

  /// No description provided for @failNotFoundTitle.
  ///
  /// In fr, this message translates to:
  /// **'Introuvable'**
  String get failNotFoundTitle;

  /// No description provided for @failNotFoundBody.
  ///
  /// In fr, this message translates to:
  /// **'Cet élément n\'existe plus sur le service.'**
  String get failNotFoundBody;

  /// No description provided for @failBusinessTitle.
  ///
  /// In fr, this message translates to:
  /// **'Demande refusée'**
  String get failBusinessTitle;

  /// No description provided for @failBusinessBody.
  ///
  /// In fr, this message translates to:
  /// **'Le service a refusé la demande.'**
  String get failBusinessBody;

  /// No description provided for @failBusinessBodyWithReason.
  ///
  /// In fr, this message translates to:
  /// **'Le service a refusé la demande : {reason}'**
  String failBusinessBodyWithReason(String reason);

  /// No description provided for @failUncertainTitle.
  ///
  /// In fr, this message translates to:
  /// **'Réponse non reçue'**
  String get failUncertainTitle;

  /// No description provided for @failUncertainBody.
  ///
  /// In fr, this message translates to:
  /// **'La demande est partie mais la réponse n\'est pas arrivée. Biclou vérifie auprès du service ce qui s\'est passé.'**
  String get failUncertainBody;

  /// No description provided for @failBadResponseTitle.
  ///
  /// In fr, this message translates to:
  /// **'Réponse illisible'**
  String get failBadResponseTitle;

  /// No description provided for @failBadResponseBody.
  ///
  /// In fr, this message translates to:
  /// **'Le service a envoyé une réponse que Biclou ne sait pas lire. L\'incident est noté dans le journal de diagnostic.'**
  String get failBadResponseBody;

  /// No description provided for @failLocationTitle.
  ///
  /// In fr, this message translates to:
  /// **'Position indisponible'**
  String get failLocationTitle;

  /// No description provided for @failLocationBody.
  ///
  /// In fr, this message translates to:
  /// **'Activez la localisation et autorisez Biclou à l\'utiliser.'**
  String get failLocationBody;

  /// No description provided for @failCancelledTitle.
  ///
  /// In fr, this message translates to:
  /// **'Annulé'**
  String get failCancelledTitle;

  /// No description provided for @failCancelledBody.
  ///
  /// In fr, this message translates to:
  /// **'L\'opération a été annulée.'**
  String get failCancelledBody;

  /// No description provided for @failUnexpectedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Erreur inattendue'**
  String get failUnexpectedTitle;

  /// No description provided for @failUnexpectedBody.
  ///
  /// In fr, this message translates to:
  /// **'Un problème est survenu dans Biclou. Il est noté dans le journal de diagnostic.'**
  String get failUnexpectedBody;

  /// No description provided for @errMaxBikesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Location déjà en cours'**
  String get errMaxBikesTitle;

  /// No description provided for @errMaxBikesBody.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez déjà un vélo. Rendez-le avant d\'en prendre un autre.'**
  String get errMaxBikesBody;

  /// No description provided for @errRentTimeLimitTitle.
  ///
  /// In fr, this message translates to:
  /// **'Location bloquée'**
  String get errRentTimeLimitTitle;

  /// No description provided for @errRentTimeLimitBody.
  ///
  /// In fr, this message translates to:
  /// **'Votre compte ne peut pas louer pour le moment : une limite de durée de location est atteinte. Le service client peut vous renseigner.'**
  String get errRentTimeLimitBody;

  /// No description provided for @errInsufficientRightTitle.
  ///
  /// In fr, this message translates to:
  /// **'Abonnement insuffisant'**
  String get errInsufficientRightTitle;

  /// No description provided for @errInsufficientRightBody.
  ///
  /// In fr, this message translates to:
  /// **'Votre abonnement ou ticket ne permet pas cette location. Vérifiez qu\'il est actif et valable pour ce type de vélo.'**
  String get errInsufficientRightBody;

  /// No description provided for @errPaymentModeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Moyen de paiement à mettre à jour'**
  String get errPaymentModeTitle;

  /// No description provided for @errPaymentModeBody.
  ///
  /// In fr, this message translates to:
  /// **'Votre carte bancaire n\'est plus valide. Enregistrez-en une nouvelle pour louer.'**
  String get errPaymentModeBody;

  /// No description provided for @errNoReleaseTitle.
  ///
  /// In fr, this message translates to:
  /// **'Vélo non libéré'**
  String get errNoReleaseTitle;

  /// No description provided for @errNoReleaseBody.
  ///
  /// In fr, this message translates to:
  /// **'La borne n\'a pas libéré ce vélo. Choisissez-en un autre.'**
  String get errNoReleaseBody;

  /// No description provided for @errCreditTitle.
  ///
  /// In fr, this message translates to:
  /// **'Crédit insuffisant'**
  String get errCreditTitle;

  /// No description provided for @errCreditBody.
  ///
  /// In fr, this message translates to:
  /// **'Votre crédit est épuisé ou votre ticket a déjà servi. Achetez un ticket ou rechargez votre compte.'**
  String get errCreditBody;

  /// No description provided for @errReleasePendingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Libération déjà demandée'**
  String get errReleasePendingTitle;

  /// No description provided for @errReleasePendingBody.
  ///
  /// In fr, this message translates to:
  /// **'Une libération est déjà en cours sur votre compte. Attendez une minute avant de réessayer.'**
  String get errReleasePendingBody;

  /// No description provided for @errBookedElsewhereTitle.
  ///
  /// In fr, this message translates to:
  /// **'Réservation en cours'**
  String get errBookedElsewhereTitle;

  /// No description provided for @errBookedElsewhereBody.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez déjà réservé un autre vélo. Prenez celui-là ou attendez la fin de la réservation.'**
  String get errBookedElsewhereBody;

  /// No description provided for @errBikeReservedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Vélo déjà réservé'**
  String get errBikeReservedTitle;

  /// No description provided for @errBikeReservedBody.
  ///
  /// In fr, this message translates to:
  /// **'Quelqu\'un vient de réserver ce vélo. Choisissez-en un autre.'**
  String get errBikeReservedBody;

  /// No description provided for @errBookingRefusedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Réservation impossible'**
  String get errBookingRefusedTitle;

  /// No description provided for @errBookingRefusedBody.
  ///
  /// In fr, this message translates to:
  /// **'Votre compte ne peut pas réserver pour le moment (abonnement ou points insuffisants).'**
  String get errBookingRefusedBody;

  /// No description provided for @errBadLogonTitle.
  ///
  /// In fr, this message translates to:
  /// **'Identifiants incorrects'**
  String get errBadLogonTitle;

  /// No description provided for @errBadLogonBody.
  ///
  /// In fr, this message translates to:
  /// **'L\'adresse e-mail ou le code ne correspond pas.'**
  String get errBadLogonBody;

  /// No description provided for @errEmailUsedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Adresse déjà utilisée'**
  String get errEmailUsedTitle;

  /// No description provided for @errEmailUsedBody.
  ///
  /// In fr, this message translates to:
  /// **'Un compte existe déjà avec cette adresse e-mail.'**
  String get errEmailUsedBody;

  /// No description provided for @errPhoneInvalidTitle.
  ///
  /// In fr, this message translates to:
  /// **'Numéro invalide'**
  String get errPhoneInvalidTitle;

  /// No description provided for @errPhoneInvalidBody.
  ///
  /// In fr, this message translates to:
  /// **'Le numéro de téléphone n\'est pas accepté.'**
  String get errPhoneInvalidBody;

  /// No description provided for @errCardRejectedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Carte refusée'**
  String get errCardRejectedTitle;

  /// No description provided for @errCardRejectedBody.
  ///
  /// In fr, this message translates to:
  /// **'La carte n\'a pas été acceptée. Essayez une autre carte.'**
  String get errCardRejectedBody;

  /// No description provided for @errPreAuthTitle.
  ///
  /// In fr, this message translates to:
  /// **'Pré-autorisation refusée'**
  String get errPreAuthTitle;

  /// No description provided for @errPreAuthBody.
  ///
  /// In fr, this message translates to:
  /// **'La banque a refusé la pré-autorisation de la caution.'**
  String get errPreAuthBody;

  /// No description provided for @errCheckoutMissingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Saisie de carte interrompue'**
  String get errCheckoutMissingTitle;

  /// No description provided for @errCheckoutMissingBody.
  ///
  /// In fr, this message translates to:
  /// **'Aucune carte n\'a été enregistrée. Recommencez la saisie.'**
  String get errCheckoutMissingBody;

  /// No description provided for @errPaymentFailedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Paiement échoué'**
  String get errPaymentFailedTitle;

  /// No description provided for @errPaymentFailedBody.
  ///
  /// In fr, this message translates to:
  /// **'Le paiement n\'a pas abouti. Aucune somme n\'a été prélevée par Biclou.'**
  String get errPaymentFailedBody;

  /// No description provided for @healthOffline.
  ///
  /// In fr, this message translates to:
  /// **'Hors connexion. Disponibilités du {time}.'**
  String healthOffline(String time);

  /// No description provided for @healthServiceDown.
  ///
  /// In fr, this message translates to:
  /// **'{brand} ne répond pas. Disponibilités du {time}.'**
  String healthServiceDown(String brand, String time);

  /// No description provided for @healthStale.
  ///
  /// In fr, this message translates to:
  /// **'Disponibilités du {time}, mise à jour en attente.'**
  String healthStale(String time);

  /// No description provided for @healthMaintenance.
  ///
  /// In fr, this message translates to:
  /// **'{brand} est en maintenance : les locations depuis l\'application peuvent échouer.'**
  String healthMaintenance(String brand);

  /// No description provided for @healthDegraded.
  ///
  /// In fr, this message translates to:
  /// **'Réseau perturbé : {offline, plural, =1{1 station ne communique plus} other{{offline} stations ne communiquent plus}}, {closed, plural, =1{1 est fermée} other{{closed} sont fermées}}.'**
  String healthDegraded(int offline, int closed);

  /// No description provided for @healthDegradedOffline.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{Réseau perturbé : 1 station ne communique plus.} other{Réseau perturbé : {count} stations ne communiquent plus.}}'**
  String healthDegradedOffline(int count);

  /// No description provided for @healthDegradedClosed.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{Réseau perturbé : 1 station est fermée.} other{Réseau perturbé : {count} stations sont fermées.}}'**
  String healthDegradedClosed(int count);

  /// No description provided for @healthNoService.
  ///
  /// In fr, this message translates to:
  /// **'Aucune station en service sur le réseau {brand}.'**
  String healthNoService(String brand);

  /// No description provided for @healthCached.
  ///
  /// In fr, this message translates to:
  /// **'Dernières données connues, actualisation…'**
  String get healthCached;

  /// No description provided for @healthTitle.
  ///
  /// In fr, this message translates to:
  /// **'État du service'**
  String get healthTitle;

  /// No description provided for @healthStationsOk.
  ///
  /// In fr, this message translates to:
  /// **'{count} stations en service'**
  String healthStationsOk(int count);

  /// No description provided for @healthStationsOffline.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune station hors ligne} =1{1 station hors ligne (déverrouillage par l\'application impossible)} other{{count} stations hors ligne (déverrouillage par l\'application impossible)}}'**
  String healthStationsOffline(int count);

  /// No description provided for @healthStationsClosed.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune station fermée} =1{1 station fermée ou en maintenance} other{{count} stations fermées ou en maintenance}}'**
  String healthStationsClosed(int count);

  /// No description provided for @healthLastUpdate.
  ///
  /// In fr, this message translates to:
  /// **'Dernière mise à jour : {time}'**
  String healthLastUpdate(String time);

  /// No description provided for @mapSearchTitle.
  ///
  /// In fr, this message translates to:
  /// **'Où allez-vous ?'**
  String get mapSearchTitle;

  /// No description provided for @mapSearchSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Vélo au départ, place à l\'arrivée'**
  String get mapSearchSubtitle;

  /// No description provided for @newsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Actualités'**
  String get newsTitle;

  /// No description provided for @locateMe.
  ///
  /// In fr, this message translates to:
  /// **'Ma position'**
  String get locateMe;

  /// No description provided for @filterBikes.
  ///
  /// In fr, this message translates to:
  /// **'Vélos'**
  String get filterBikes;

  /// No description provided for @filterElectric.
  ///
  /// In fr, this message translates to:
  /// **'Électriques'**
  String get filterElectric;

  /// No description provided for @filterDocks.
  ///
  /// In fr, this message translates to:
  /// **'Places'**
  String get filterDocks;

  /// No description provided for @filterTerminal.
  ///
  /// In fr, this message translates to:
  /// **'Terminal CB'**
  String get filterTerminal;

  /// No description provided for @nearestStation.
  ///
  /// In fr, this message translates to:
  /// **'Station la plus proche'**
  String get nearestStation;

  /// No description provided for @mapCreditCarto.
  ///
  /// In fr, this message translates to:
  /// **'© OpenStreetMap © CARTO'**
  String get mapCreditCarto;

  /// No description provided for @mapCreditEsri.
  ///
  /// In fr, this message translates to:
  /// **'© Esri, HERE, Garmin, OpenStreetMap'**
  String get mapCreditEsri;

  /// No description provided for @mapCreditSources.
  ///
  /// In fr, this message translates to:
  /// **'Sources de la carte'**
  String get mapCreditSources;

  /// No description provided for @mapCreditOsm.
  ///
  /// In fr, this message translates to:
  /// **'Données © les contributeurs d\'OpenStreetMap, sous licence ODbL'**
  String get mapCreditOsm;

  /// No description provided for @mapCreditCartoTiles.
  ///
  /// In fr, this message translates to:
  /// **'Fond de carte © CARTO'**
  String get mapCreditCartoTiles;

  /// No description provided for @mapBikesPeek.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun vélo à la borne} =1{1 vélo à la borne} other{{count} vélos à la borne}}'**
  String mapBikesPeek(int count);

  /// No description provided for @mapBikesShow.
  ///
  /// In fr, this message translates to:
  /// **'Voir la liste'**
  String get mapBikesShow;

  /// No description provided for @mapBikesHide.
  ///
  /// In fr, this message translates to:
  /// **'Replier'**
  String get mapBikesHide;

  /// No description provided for @mapDockTitle.
  ///
  /// In fr, this message translates to:
  /// **'Où déposer le vélo'**
  String get mapDockTitle;

  /// No description provided for @mapDockNearest.
  ///
  /// In fr, this message translates to:
  /// **'Station la plus proche'**
  String get mapDockNearest;

  /// No description provided for @mapDockArriving.
  ///
  /// In fr, this message translates to:
  /// **'Vous arrivez'**
  String get mapDockArriving;

  /// No description provided for @mapDockNearestFree.
  ///
  /// In fr, this message translates to:
  /// **'La plus proche avec une place'**
  String get mapDockNearestFree;

  /// No description provided for @mapDockRide.
  ///
  /// In fr, this message translates to:
  /// **'{time} à vélo · {distance}'**
  String mapDockRide(String time, String distance);

  /// No description provided for @mapDockFull.
  ///
  /// In fr, this message translates to:
  /// **'Complète'**
  String get mapDockFull;

  /// No description provided for @mapDockClosed.
  ///
  /// In fr, this message translates to:
  /// **'Ne prend pas de vélo'**
  String get mapDockClosed;

  /// No description provided for @mapDockTight.
  ///
  /// In fr, this message translates to:
  /// **'Peut se remplir avant votre arrivée'**
  String get mapDockTight;

  /// No description provided for @mapDockNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucune place libre dans les stations connues. Elles se mettent à jour toutes les 20 secondes.'**
  String get mapDockNone;

  /// No description provided for @mapDockNoFix.
  ///
  /// In fr, this message translates to:
  /// **'Position inconnue : activez la localisation pour voir la station la plus proche.'**
  String get mapDockNoFix;

  /// No description provided for @mapDockSetDestination.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une destination'**
  String get mapDockSetDestination;

  /// No description provided for @mapDockPlanned.
  ///
  /// In fr, this message translates to:
  /// **'Arrivée prévue · {name}'**
  String mapDockPlanned(String name);

  /// No description provided for @mapDockOpenRide.
  ///
  /// In fr, this message translates to:
  /// **'Voir le trajet'**
  String get mapDockOpenRide;

  /// No description provided for @mapFollow.
  ///
  /// In fr, this message translates to:
  /// **'Suivre ma position'**
  String get mapFollow;

  /// No description provided for @walkChip.
  ///
  /// In fr, this message translates to:
  /// **'{time} · {distance}'**
  String walkChip(String time, String distance);

  /// No description provided for @stationNumber.
  ///
  /// In fr, this message translates to:
  /// **'N° {number}'**
  String stationNumber(int number);

  /// No description provided for @stationNumberAddress.
  ///
  /// In fr, this message translates to:
  /// **'N° {number} · {address}'**
  String stationNumberAddress(int number, String address);

  /// No description provided for @releaseBike.
  ///
  /// In fr, this message translates to:
  /// **'Libérer un vélo'**
  String get releaseBike;

  /// No description provided for @releaseBikeShort.
  ///
  /// In fr, this message translates to:
  /// **'Libérer'**
  String get releaseBikeShort;

  /// No description provided for @goThere.
  ///
  /// In fr, this message translates to:
  /// **'Y aller'**
  String get goThere;

  /// No description provided for @stationClosed.
  ///
  /// In fr, this message translates to:
  /// **'Station fermée'**
  String get stationClosed;

  /// No description provided for @stationMaintenance.
  ///
  /// In fr, this message translates to:
  /// **'Station en maintenance'**
  String get stationMaintenance;

  /// No description provided for @stationOffline.
  ///
  /// In fr, this message translates to:
  /// **'Station hors ligne : chiffres incertains'**
  String get stationOffline;

  /// No description provided for @stationOfflineSince.
  ///
  /// In fr, this message translates to:
  /// **'Hors ligne, dernier signal {ago}'**
  String stationOfflineSince(String ago);

  /// No description provided for @stationNoRent.
  ///
  /// In fr, this message translates to:
  /// **'Location suspendue ici'**
  String get stationNoRent;

  /// No description provided for @stationNoReturn.
  ///
  /// In fr, this message translates to:
  /// **'Retour impossible ici'**
  String get stationNoReturn;

  /// No description provided for @stationBonus.
  ///
  /// In fr, this message translates to:
  /// **'Station bonus : points au retour'**
  String get stationBonus;

  /// No description provided for @stationOverflow.
  ///
  /// In fr, this message translates to:
  /// **'Accepte des vélos en surplus'**
  String get stationOverflow;

  /// No description provided for @stationTerminal.
  ///
  /// In fr, this message translates to:
  /// **'Terminal carte bancaire'**
  String get stationTerminal;

  /// No description provided for @bikesEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun vélo disponible à cette station.'**
  String get bikesEmpty;

  /// No description provided for @bikesStale.
  ///
  /// In fr, this message translates to:
  /// **'Liste non actualisée, nouvel essai en cours.'**
  String get bikesStale;

  /// No description provided for @bikeNoReview.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore d\'avis'**
  String get bikeNoReview;

  /// No description provided for @bikeReviews.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 avis} other{{count} avis}}'**
  String bikeReviews(int count);

  /// No description provided for @bikeReviewsLast.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 avis} other{{count} avis}} · dernier {ago}'**
  String bikeReviewsLast(int count, String ago);

  /// No description provided for @standNumber.
  ///
  /// In fr, this message translates to:
  /// **'Borne {number}'**
  String standNumber(int number);

  /// No description provided for @bikeNumber.
  ///
  /// In fr, this message translates to:
  /// **'Vélo {number}'**
  String bikeNumber(int number);

  /// No description provided for @bikeReserved.
  ///
  /// In fr, this message translates to:
  /// **'Réservé'**
  String get bikeReserved;

  /// No description provided for @bikeRecommended.
  ///
  /// In fr, this message translates to:
  /// **'Conseillé'**
  String get bikeRecommended;

  /// No description provided for @bikeChecked.
  ///
  /// In fr, this message translates to:
  /// **'Révisé'**
  String get bikeChecked;

  /// No description provided for @bikeSwipeRelease.
  ///
  /// In fr, this message translates to:
  /// **'Libérer'**
  String get bikeSwipeRelease;

  /// No description provided for @bikeSwipeBook.
  ///
  /// In fr, this message translates to:
  /// **'Réserver'**
  String get bikeSwipeBook;

  /// No description provided for @bikeActions.
  ///
  /// In fr, this message translates to:
  /// **'Actions du vélo {number}'**
  String bikeActions(int number);

  /// No description provided for @bikeActionRelease.
  ///
  /// In fr, this message translates to:
  /// **'Libérer ce vélo'**
  String get bikeActionRelease;

  /// No description provided for @bikeActionReleaseHint.
  ///
  /// In fr, this message translates to:
  /// **'Ou glissez-le vers la droite'**
  String get bikeActionReleaseHint;

  /// No description provided for @bikeActionBook.
  ///
  /// In fr, this message translates to:
  /// **'Réserver ce vélo'**
  String get bikeActionBook;

  /// No description provided for @bikeActionBookHint.
  ///
  /// In fr, this message translates to:
  /// **'{points} pts · ou glissez-le vers la gauche'**
  String bikeActionBookHint(int points);

  /// No description provided for @batteryLow.
  ///
  /// In fr, this message translates to:
  /// **'Batterie faible'**
  String get batteryLow;

  /// No description provided for @locating.
  ///
  /// In fr, this message translates to:
  /// **'Recherche de votre position…'**
  String get locating;

  /// No description provided for @noNearbyStation.
  ///
  /// In fr, this message translates to:
  /// **'Aucune station utilisable près de vous'**
  String get noNearbyStation;

  /// No description provided for @tapStationHint.
  ///
  /// In fr, this message translates to:
  /// **'Touchez une station sur la carte pour voir ses vélos et ses places.'**
  String get tapStationHint;

  /// No description provided for @noLocationTitle.
  ///
  /// In fr, this message translates to:
  /// **'Position inconnue'**
  String get noLocationTitle;

  /// No description provided for @noLocationBody.
  ///
  /// In fr, this message translates to:
  /// **'Activez la localisation pour voir la station la plus proche. Vous pouvez aussi toucher une station sur la carte.'**
  String get noLocationBody;

  /// No description provided for @enableLocation.
  ///
  /// In fr, this message translates to:
  /// **'Activer la localisation'**
  String get enableLocation;

  /// No description provided for @cityTitle.
  ///
  /// In fr, this message translates to:
  /// **'Votre ville'**
  String get cityTitle;

  /// No description provided for @cityIntro.
  ///
  /// In fr, this message translates to:
  /// **'Biclou fonctionne avec les vélos en libre-service JCDecaux de ces villes.'**
  String get cityIntro;

  /// No description provided for @cityUseLocation.
  ///
  /// In fr, this message translates to:
  /// **'Utiliser ma position'**
  String get cityUseLocation;

  /// No description provided for @cityNoneNearby.
  ///
  /// In fr, this message translates to:
  /// **'Aucun service compatible à moins de 40 km. Choisissez une ville dans la liste.'**
  String get cityNoneNearby;

  /// No description provided for @cityLocateFailed.
  ///
  /// In fr, this message translates to:
  /// **'Position introuvable pour le moment. Choisissez une ville dans la liste.'**
  String get cityLocateFailed;

  /// No description provided for @cityMapOnly.
  ///
  /// In fr, this message translates to:
  /// **'carte seulement'**
  String get cityMapOnly;

  /// No description provided for @citySignedIn.
  ///
  /// In fr, this message translates to:
  /// **'connecté'**
  String get citySignedIn;

  /// No description provided for @errReleaseAbortedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Libération annulée'**
  String get errReleaseAbortedTitle;

  /// No description provided for @errReleaseAbortedBody.
  ///
  /// In fr, this message translates to:
  /// **'La borne a annulé la libération. Le vélo reste attaché et rien n\'est facturé. Vous pouvez réessayer.'**
  String get errReleaseAbortedBody;

  /// No description provided for @errReleaseRefusedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Libération refusée'**
  String get errReleaseRefusedTitle;

  /// No description provided for @errReleaseRefusedBody.
  ///
  /// In fr, this message translates to:
  /// **'La borne n\'a pas libéré ce vélo. Essayez un autre vélo de la station.'**
  String get errReleaseRefusedBody;

  /// No description provided for @errReleaseNoBikeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucun vélo à cette borne'**
  String get errReleaseNoBikeTitle;

  /// No description provided for @errReleaseNoBikeBody.
  ///
  /// In fr, this message translates to:
  /// **'La borne ne détecte pas de vélo. Vérifiez le numéro de borne ou choisissez un autre vélo.'**
  String get errReleaseNoBikeBody;

  /// No description provided for @errReleaseTimeoutTitle.
  ///
  /// In fr, this message translates to:
  /// **'La borne ne répond pas'**
  String get errReleaseTimeoutTitle;

  /// No description provided for @errReleaseTimeoutBody.
  ///
  /// In fr, this message translates to:
  /// **'Nous vérifions si le vélo a été libéré. Ne relancez pas la libération tant que la vérification n\'est pas finie.'**
  String get errReleaseTimeoutBody;

  /// No description provided for @errTooManyAttemptsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Trop de tentatives'**
  String get errTooManyAttemptsTitle;

  /// No description provided for @errTooManyAttemptsBody.
  ///
  /// In fr, this message translates to:
  /// **'Le compte est bloqué un moment après plusieurs codes erronés. Réessayez dans quelques minutes.'**
  String get errTooManyAttemptsBody;

  /// No description provided for @errEmailNotVerifiedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail à confirmer'**
  String get errEmailNotVerifiedTitle;

  /// No description provided for @errEmailNotVerifiedBody.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrez le lien reçu par e-mail pour activer votre compte, puis reconnectez-vous.'**
  String get errEmailNotVerifiedBody;

  /// No description provided for @errProfileInvalidTitle.
  ///
  /// In fr, this message translates to:
  /// **'Profil refusé'**
  String get errProfileInvalidTitle;

  /// No description provided for @errProfileInvalidBody.
  ///
  /// In fr, this message translates to:
  /// **'Le service a refusé une des valeurs. Vérifiez le numéro de téléphone et l\'adresse.'**
  String get errProfileInvalidBody;

  /// No description provided for @errRewardsInsufficientTitle.
  ///
  /// In fr, this message translates to:
  /// **'Points insuffisants'**
  String get errRewardsInsufficientTitle;

  /// No description provided for @errRewardsInsufficientBody.
  ///
  /// In fr, this message translates to:
  /// **'Vous n\'avez pas assez de points pour cette action.'**
  String get errRewardsInsufficientBody;

  /// No description provided for @errRewardsLockedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Points indisponibles'**
  String get errRewardsLockedTitle;

  /// No description provided for @errRewardsLockedBody.
  ///
  /// In fr, this message translates to:
  /// **'Votre compte de points est inactif. Le service client peut le réactiver.'**
  String get errRewardsLockedBody;

  /// No description provided for @errRewardsNoSubscriptionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Abonnement nécessaire'**
  String get errRewardsNoSubscriptionTitle;

  /// No description provided for @errRewardsNoSubscriptionBody.
  ///
  /// In fr, this message translates to:
  /// **'Les points demandent un abonnement en cours.'**
  String get errRewardsNoSubscriptionBody;

  /// No description provided for @errSponsorNoSubscriptionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Parrainage impossible'**
  String get errSponsorNoSubscriptionTitle;

  /// No description provided for @errSponsorNoSubscriptionBody.
  ///
  /// In fr, this message translates to:
  /// **'Le parrainage est réservé aux abonnements annuels.'**
  String get errSponsorNoSubscriptionBody;

  /// No description provided for @errSponsorAlreadySubscribedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Parrainage impossible'**
  String get errSponsorAlreadySubscribedTitle;

  /// No description provided for @errSponsorAlreadySubscribedBody.
  ///
  /// In fr, this message translates to:
  /// **'Cette personne a déjà un abonnement annuel.'**
  String get errSponsorAlreadySubscribedBody;

  /// No description provided for @errCardNotFoundTitle.
  ///
  /// In fr, this message translates to:
  /// **'Carte inconnue'**
  String get errCardNotFoundTitle;

  /// No description provided for @errCardNotFoundBody.
  ///
  /// In fr, this message translates to:
  /// **'Ce numéro de carte n\'est pas reconnu par le service.'**
  String get errCardNotFoundBody;

  /// No description provided for @signInRequiredTitle.
  ///
  /// In fr, this message translates to:
  /// **'Connexion nécessaire'**
  String get signInRequiredTitle;

  /// No description provided for @signInRequiredBody.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous avec votre compte {brand} pour continuer.'**
  String signInRequiredBody(String brand);

  /// No description provided for @planBack.
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get planBack;

  /// No description provided for @planOriginLabel.
  ///
  /// In fr, this message translates to:
  /// **'Départ'**
  String get planOriginLabel;

  /// No description provided for @planDestinationLabel.
  ///
  /// In fr, this message translates to:
  /// **'Arrivée'**
  String get planDestinationLabel;

  /// No description provided for @planMyPosition.
  ///
  /// In fr, this message translates to:
  /// **'Ma position'**
  String get planMyPosition;

  /// No description provided for @planMyPositionNear.
  ///
  /// In fr, this message translates to:
  /// **'Ma position · près de {station}'**
  String planMyPositionNear(String station);

  /// No description provided for @planMapPoint.
  ///
  /// In fr, this message translates to:
  /// **'Point sur la carte'**
  String get planMapPoint;

  /// No description provided for @planMapPointNear.
  ///
  /// In fr, this message translates to:
  /// **'Point sur la carte · près de {station}'**
  String planMapPointNear(String station);

  /// No description provided for @planOriginHint.
  ///
  /// In fr, this message translates to:
  /// **'D\'où partez-vous ?'**
  String get planOriginHint;

  /// No description provided for @planDestinationHint.
  ///
  /// In fr, this message translates to:
  /// **'Adresse, lieu ou station'**
  String get planDestinationHint;

  /// No description provided for @planClear.
  ///
  /// In fr, this message translates to:
  /// **'Effacer'**
  String get planClear;

  /// No description provided for @planSwap.
  ///
  /// In fr, this message translates to:
  /// **'Inverser départ et arrivée'**
  String get planSwap;

  /// No description provided for @planUseMyPosition.
  ///
  /// In fr, this message translates to:
  /// **'Partir de ma position'**
  String get planUseMyPosition;

  /// No description provided for @planBikeChoice.
  ///
  /// In fr, this message translates to:
  /// **'Type de vélo'**
  String get planBikeChoice;

  /// No description provided for @planBikeAny.
  ///
  /// In fr, this message translates to:
  /// **'Tous'**
  String get planBikeAny;

  /// No description provided for @planBikeMechanical.
  ///
  /// In fr, this message translates to:
  /// **'Mécanique'**
  String get planBikeMechanical;

  /// No description provided for @planBikeElectric.
  ///
  /// In fr, this message translates to:
  /// **'Électrique'**
  String get planBikeElectric;

  /// No description provided for @planFavorites.
  ///
  /// In fr, this message translates to:
  /// **'Stations favorites'**
  String get planFavorites;

  /// No description provided for @planRecents.
  ///
  /// In fr, this message translates to:
  /// **'Récents'**
  String get planRecents;

  /// No description provided for @planForget.
  ///
  /// In fr, this message translates to:
  /// **'Retirer des récents'**
  String get planForget;

  /// No description provided for @planStations.
  ///
  /// In fr, this message translates to:
  /// **'Stations'**
  String get planStations;

  /// No description provided for @planPlaces.
  ///
  /// In fr, this message translates to:
  /// **'Adresses et lieux'**
  String get planPlaces;

  /// No description provided for @planPlacesCredit.
  ///
  /// In fr, this message translates to:
  /// **'Adresses © OpenStreetMap, recherche Photon par komoot'**
  String get planPlacesCredit;

  /// No description provided for @planSearching.
  ///
  /// In fr, this message translates to:
  /// **'Recherche…'**
  String get planSearching;

  /// No description provided for @planNoResult.
  ///
  /// In fr, this message translates to:
  /// **'Aucun résultat pour « {query} »'**
  String planNoResult(String query);

  /// No description provided for @planSearchService.
  ///
  /// In fr, this message translates to:
  /// **'La recherche d\'adresses'**
  String get planSearchService;

  /// No description provided for @planEmptyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Où voulez-vous aller ?'**
  String get planEmptyTitle;

  /// No description provided for @planEmptyBody.
  ///
  /// In fr, this message translates to:
  /// **'Cherchez une adresse, un lieu ou une station. Biclou choisit une station de départ avec des vélos et une station d\'arrivée avec des places.'**
  String get planEmptyBody;

  /// No description provided for @planPressMapHint.
  ///
  /// In fr, this message translates to:
  /// **'Ou appuyez longuement sur la carte, à l\'endroit où vous allez.'**
  String get planPressMapHint;

  /// No description provided for @planDetailDistance.
  ///
  /// In fr, this message translates to:
  /// **'{detail} · {distance}'**
  String planDetailDistance(String detail, String distance);

  /// No description provided for @planStationCounts.
  ///
  /// In fr, this message translates to:
  /// **'{mechanical} mécaniques, {electrical} électriques, {docks} places'**
  String planStationCounts(int mechanical, int electrical, int docks);

  /// No description provided for @planRouteTitle.
  ///
  /// In fr, this message translates to:
  /// **'Votre trajet'**
  String get planRouteTitle;

  /// No description provided for @planMapLabel.
  ///
  /// In fr, this message translates to:
  /// **'Carte du trajet : votre position, la station de départ, la station d\'arrivée et la destination'**
  String get planMapLabel;

  /// No description provided for @planFixTheMap.
  ///
  /// In fr, this message translates to:
  /// **'Corriger la carte'**
  String get planFixTheMap;

  /// No description provided for @planMapCredits.
  ///
  /// In fr, this message translates to:
  /// **'{base} · itinéraires OSRM (FOSSGIS)'**
  String planMapCredits(String base);

  /// No description provided for @planArrivalAt.
  ///
  /// In fr, this message translates to:
  /// **'arrivée {time}'**
  String planArrivalAt(String time);

  /// No description provided for @planWalk.
  ///
  /// In fr, this message translates to:
  /// **'{time} à pied · {distance}'**
  String planWalk(String time, String distance);

  /// No description provided for @planWalkFaster.
  ///
  /// In fr, this message translates to:
  /// **'À pied, c\'est aussi rapide : {time}'**
  String planWalkFaster(String time);

  /// No description provided for @planTakeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Prendre un vélo'**
  String get planTakeLabel;

  /// No description provided for @planDropLabel.
  ///
  /// In fr, this message translates to:
  /// **'Déposer le vélo'**
  String get planDropLabel;

  /// No description provided for @planOtherStations.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{Une autre station proche} other{{count} autres stations proches}}'**
  String planOtherStations(int count);

  /// No description provided for @planRidersLabel.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 vélo} other{{count} vélos, pour vous et vos amis}}'**
  String planRidersLabel(int count);

  /// No description provided for @planRidersLess.
  ///
  /// In fr, this message translates to:
  /// **'Un vélo de moins'**
  String get planRidersLess;

  /// No description provided for @planRidersMore.
  ///
  /// In fr, this message translates to:
  /// **'Un vélo de plus, pour un ami'**
  String get planRidersMore;

  /// No description provided for @planTightBikes.
  ///
  /// In fr, this message translates to:
  /// **'Peu de vélos : ils peuvent être pris ou en panne'**
  String get planTightBikes;

  /// No description provided for @planTightDocks.
  ///
  /// In fr, this message translates to:
  /// **'Peu de places : elles peuvent être prises avant vous'**
  String get planTightDocks;

  /// No description provided for @planChooseBike.
  ///
  /// In fr, this message translates to:
  /// **'Choisir mon vélo'**
  String get planChooseBike;

  /// No description provided for @planChooseBikes.
  ///
  /// In fr, this message translates to:
  /// **'Choisir nos {count} vélos'**
  String planChooseBikes(int count);

  /// No description provided for @planBikesCaption.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{vélo} =1{vélo} other{vélos}}'**
  String planBikesCaption(int count);

  /// No description provided for @planElectricCaption.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{électrique} =1{électrique} other{électriques}}'**
  String planElectricCaption(int count);

  /// No description provided for @planMechanicalCaption.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{mécanique} =1{mécanique} other{mécaniques}}'**
  String planMechanicalCaption(int count);

  /// No description provided for @planDocksCaption.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{place} =1{place} other{places}}'**
  String planDocksCaption(int count);

  /// No description provided for @planNoBikesTitle.
  ///
  /// In fr, this message translates to:
  /// **'{kind, select, electric{Aucun vélo électrique près du départ} mechanical{Aucun vélo mécanique près du départ} other{Aucun vélo près du départ}}'**
  String planNoBikesTitle(String kind);

  /// No description provided for @planNoBikesGroupTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucune station proche n\'a {count} vélos'**
  String planNoBikesGroupTitle(int count);

  /// No description provided for @planNoBikesBody.
  ///
  /// In fr, this message translates to:
  /// **'Le trajet se met à jour dès que des vélos arrivent.'**
  String get planNoBikesBody;

  /// No description provided for @planNoBikesOtherKind.
  ///
  /// In fr, this message translates to:
  /// **'Essayer avec un autre vélo'**
  String get planNoBikesOtherKind;

  /// No description provided for @planNoDocksTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucune place libre près de l\'arrivée'**
  String get planNoDocksTitle;

  /// No description provided for @planNoDocksGroupTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucune station proche n\'a {count} places libres'**
  String planNoDocksGroupTitle(int count);

  /// No description provided for @planNoDocksBody.
  ///
  /// In fr, this message translates to:
  /// **'Le trajet se met à jour dès que des places se libèrent.'**
  String get planNoDocksBody;

  /// No description provided for @planGoHint.
  ///
  /// In fr, this message translates to:
  /// **'Garde la station d\'arrivée en mémoire et ouvre l\'écran de location de la station de départ'**
  String get planGoHint;

  /// No description provided for @planDataAge.
  ///
  /// In fr, this message translates to:
  /// **'Disponibilités du {time}'**
  String planDataAge(String time);

  /// No description provided for @planLoadingStations.
  ///
  /// In fr, this message translates to:
  /// **'Chargement des stations…'**
  String get planLoadingStations;

  /// No description provided for @newsActive.
  ///
  /// In fr, this message translates to:
  /// **'Fermetures en cours'**
  String get newsActive;

  /// No description provided for @newsUpcoming.
  ///
  /// In fr, this message translates to:
  /// **'Fermetures annoncées'**
  String get newsUpcoming;

  /// No description provided for @newsFeed.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelles du service'**
  String get newsFeed;

  /// No description provided for @newsNoClosings.
  ///
  /// In fr, this message translates to:
  /// **'Aucune fermeture de station annoncée.'**
  String get newsNoClosings;

  /// No description provided for @newsNoNews.
  ///
  /// In fr, this message translates to:
  /// **'Aucune nouvelle pour le moment.'**
  String get newsNoNews;

  /// No description provided for @newsUrgent.
  ///
  /// In fr, this message translates to:
  /// **'Important'**
  String get newsUrgent;

  /// No description provided for @newsWorks.
  ///
  /// In fr, this message translates to:
  /// **'Travaux'**
  String get newsWorks;

  /// No description provided for @newsDamage.
  ///
  /// In fr, this message translates to:
  /// **'Station dégradée'**
  String get newsDamage;

  /// No description provided for @newsClosing.
  ///
  /// In fr, this message translates to:
  /// **'Fermeture'**
  String get newsClosing;

  /// No description provided for @newsStations.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{Station} other{Stations}} : {names}'**
  String newsStations(int count, String names);

  /// No description provided for @newsDateTime.
  ///
  /// In fr, this message translates to:
  /// **'{day} à {time}'**
  String newsDateTime(String day, String time);

  /// No description provided for @newsPeriod.
  ///
  /// In fr, this message translates to:
  /// **'Du {start} au {end}'**
  String newsPeriod(String start, String end);

  /// No description provided for @newsUntil.
  ///
  /// In fr, this message translates to:
  /// **'Jusqu\'au {end}'**
  String newsUntil(String end);

  /// No description provided for @newsSince.
  ///
  /// In fr, this message translates to:
  /// **'Depuis le {start}, sans date de fin'**
  String newsSince(String start);

  /// No description provided for @newsFrom.
  ///
  /// In fr, this message translates to:
  /// **'À partir du {start}'**
  String newsFrom(String start);

  /// No description provided for @newsOpenEnded.
  ///
  /// In fr, this message translates to:
  /// **'Sans date de fin annoncée'**
  String get newsOpenEnded;

  /// No description provided for @newsReadMore.
  ///
  /// In fr, this message translates to:
  /// **'Lire la suite'**
  String get newsReadMore;

  /// No description provided for @unlockTitle.
  ///
  /// In fr, this message translates to:
  /// **'Libérer un vélo'**
  String get unlockTitle;

  /// No description provided for @unlockStand.
  ///
  /// In fr, this message translates to:
  /// **'Borne'**
  String get unlockStand;

  /// No description provided for @unlockMechanical.
  ///
  /// In fr, this message translates to:
  /// **'Mécanique'**
  String get unlockMechanical;

  /// No description provided for @unlockElectric.
  ///
  /// In fr, this message translates to:
  /// **'Électrique'**
  String get unlockElectric;

  /// No description provided for @unlockBattery.
  ///
  /// In fr, this message translates to:
  /// **'Batterie {percent} %'**
  String unlockBattery(int percent);

  /// No description provided for @unlockStars.
  ///
  /// In fr, this message translates to:
  /// **'{stars} sur 3'**
  String unlockStars(int stars);

  /// No description provided for @unlockChangeBike.
  ///
  /// In fr, this message translates to:
  /// **'Changer de vélo'**
  String get unlockChangeBike;

  /// No description provided for @unlockChooseTitle.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez votre vélo'**
  String get unlockChooseTitle;

  /// No description provided for @unlockPickFirst.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez d\'abord un vélo'**
  String get unlockPickFirst;

  /// No description provided for @unlockOtherKind.
  ///
  /// In fr, this message translates to:
  /// **'{kind, select, electric{Aucun vélo électrique libre ici : celui-ci est mécanique.} mechanical{Aucun vélo mécanique libre ici : celui-ci est électrique.} other{}}'**
  String unlockOtherKind(String kind);

  /// No description provided for @unlockBikeGone.
  ///
  /// In fr, this message translates to:
  /// **'Ce vélo n\'est plus disponible à cette station. Choisissez-en un autre.'**
  String get unlockBikeGone;

  /// No description provided for @unlockNoStation.
  ///
  /// In fr, this message translates to:
  /// **'Station introuvable dans les données du service.'**
  String get unlockNoStation;

  /// No description provided for @unlockSwipe.
  ///
  /// In fr, this message translates to:
  /// **'Glissez pour libérer'**
  String get unlockSwipe;

  /// No description provided for @unlockSending.
  ///
  /// In fr, this message translates to:
  /// **'Demande envoyée à la borne…'**
  String get unlockSending;

  /// No description provided for @unlockWith.
  ///
  /// In fr, this message translates to:
  /// **'Avec {name}'**
  String unlockWith(String name);

  /// No description provided for @unlockValidUntil.
  ///
  /// In fr, this message translates to:
  /// **'Valable jusqu\'au {date}'**
  String unlockValidUntil(String date);

  /// No description provided for @unlockChange.
  ///
  /// In fr, this message translates to:
  /// **'Changer'**
  String get unlockChange;

  /// No description provided for @unlockPickSubscription.
  ///
  /// In fr, this message translates to:
  /// **'Abonnement ou ticket à utiliser'**
  String get unlockPickSubscription;

  /// No description provided for @unlockPlanLongTerm.
  ///
  /// In fr, this message translates to:
  /// **'Abonnement {ref}'**
  String unlockPlanLongTerm(String ref);

  /// No description provided for @unlockPlanTicket.
  ///
  /// In fr, this message translates to:
  /// **'Ticket {ref}'**
  String unlockPlanTicket(String ref);

  /// No description provided for @unlockFriendTitle.
  ///
  /// In fr, this message translates to:
  /// **'Vélo de votre ami'**
  String get unlockFriendTitle;

  /// No description provided for @unlockFriendsAfter.
  ///
  /// In fr, this message translates to:
  /// **'Ensuite : {count, plural, =1{1 autre vélo d\'ami} other{{count} autres vélos d\'amis}}'**
  String unlockFriendsAfter(int count);

  /// No description provided for @unlockNextIn.
  ///
  /// In fr, this message translates to:
  /// **'Vélo suivant possible dans'**
  String get unlockNextIn;

  /// No description provided for @unlockSwipeFriend.
  ///
  /// In fr, this message translates to:
  /// **'Glissez pour libérer le vélo de l\'ami'**
  String get unlockSwipeFriend;

  /// No description provided for @unlockDistanceUnknown.
  ///
  /// In fr, this message translates to:
  /// **'Position inconnue : restez devant la borne jusqu\'au retrait du vélo.'**
  String get unlockDistanceUnknown;

  /// No description provided for @unlockDistanceImprecise.
  ///
  /// In fr, this message translates to:
  /// **'Position imprécise (environ {distance}). Vérifiez que vous êtes devant la borne.'**
  String unlockDistanceImprecise(String distance);

  /// No description provided for @unlockArrival.
  ///
  /// In fr, this message translates to:
  /// **'Arrivée prévue à {station} : {count, plural, =0{aucune place} =1{1 place} other{{count} places}}'**
  String unlockArrival(String station, int count);

  /// No description provided for @unlockBlockNoSubscription.
  ///
  /// In fr, this message translates to:
  /// **'Aucun abonnement ni ticket valable sur ce compte.'**
  String get unlockBlockNoSubscription;

  /// No description provided for @unlockSeeOffers.
  ///
  /// In fr, this message translates to:
  /// **'Voir les offres'**
  String get unlockSeeOffers;

  /// No description provided for @unlockBlockStation.
  ///
  /// In fr, this message translates to:
  /// **'Cette station ne loue pas de vélo en ce moment.'**
  String get unlockBlockStation;

  /// No description provided for @unlockBlockUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Ce vélo n\'est pas disponible.'**
  String get unlockBlockUnavailable;

  /// No description provided for @unlockBlockReserved.
  ///
  /// In fr, this message translates to:
  /// **'Ce vélo est réservé par quelqu\'un d\'autre.'**
  String get unlockBlockReserved;

  /// No description provided for @unlockBlockTooFar.
  ///
  /// In fr, this message translates to:
  /// **'Vous êtes à {distance} de la station. Approchez-vous à moins de {limit} pour libérer un vélo.'**
  String unlockBlockTooFar(String distance, String limit);

  /// No description provided for @unlockBlockPending.
  ///
  /// In fr, this message translates to:
  /// **'Une libération précédente est en cours de vérification. Attendez son résultat.'**
  String get unlockBlockPending;

  /// No description provided for @unlockWarnRide.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez déjà un trajet en cours : le service peut refuser un second vélo.'**
  String get unlockWarnRide;

  /// No description provided for @unlockWarnBooking.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez réservé un autre vélo (station {station}, borne {stand}) : le service peut refuser celui-ci.'**
  String unlockWarnBooking(String station, String stand);

  /// No description provided for @unlockReleasedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Vélo libéré'**
  String get unlockReleasedTitle;

  /// No description provided for @unlockReleasedBody.
  ///
  /// In fr, this message translates to:
  /// **'Appuyez sur le bouton de la borne {stand}. Après le double bip, retirez le vélo dans les 20 secondes.'**
  String unlockReleasedBody(int stand);

  /// No description provided for @unlockReleasedBodyNoStand.
  ///
  /// In fr, this message translates to:
  /// **'Appuyez sur le bouton de la borne. Après le double bip, retirez le vélo dans les 20 secondes.'**
  String get unlockReleasedBodyNoStand;

  /// No description provided for @unlockDockCountdown.
  ///
  /// In fr, this message translates to:
  /// **'Temps pour appuyer sur le bouton'**
  String get unlockDockCountdown;

  /// No description provided for @unlockReleasedLate.
  ///
  /// In fr, this message translates to:
  /// **'Le vélo n\'a pas quitté la borne ? Elle le reverrouille seule et aucun trajet ne démarre. Biclou vérifie encore.'**
  String get unlockReleasedLate;

  /// No description provided for @unlockWaitingTrip.
  ///
  /// In fr, this message translates to:
  /// **'Le trajet démarre dès que le vélo quitte la borne.'**
  String get unlockWaitingTrip;

  /// No description provided for @unlockVerifyingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Vérification auprès du service'**
  String get unlockVerifyingTitle;

  /// No description provided for @unlockVerifyingBody.
  ///
  /// In fr, this message translates to:
  /// **'La réponse de la borne n\'est pas arrivée. Biclou demande au service si le vélo {bike} a été libéré, sans renvoyer la demande.'**
  String unlockVerifyingBody(int bike);

  /// No description provided for @unlockVerifyingDock.
  ///
  /// In fr, this message translates to:
  /// **'Si la borne {stand} a bipé ou si son voyant est vert, appuyez sur son bouton et retirez le vélo : le trajet sera confirmé ici.'**
  String unlockVerifyingDock(int stand);

  /// No description provided for @unlockVerifyingOffline.
  ///
  /// In fr, this message translates to:
  /// **'Le service ne répond pas pour l\'instant. Nouvel essai dans quelques secondes.'**
  String get unlockVerifyingOffline;

  /// No description provided for @unlockVerifyingDeadline.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore de trajet. Le verdict tombe au plus tard deux minutes après la demande.'**
  String get unlockVerifyingDeadline;

  /// No description provided for @unlockConfirmedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Trajet démarré'**
  String get unlockConfirmedTitle;

  /// No description provided for @unlockConfirmedBody.
  ///
  /// In fr, this message translates to:
  /// **'Le trajet avec le vélo {bike} a commencé.'**
  String unlockConfirmedBody(int bike);

  /// No description provided for @unlockSeeRide.
  ///
  /// In fr, this message translates to:
  /// **'Voir le trajet'**
  String get unlockSeeRide;

  /// No description provided for @unlockRefutedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Vélo non libéré'**
  String get unlockRefutedTitle;

  /// No description provided for @unlockRefutedBody.
  ///
  /// In fr, this message translates to:
  /// **'Aucun trajet n\'a démarré avec le vélo {bike}. Rien n\'est facturé. Vous pouvez réessayer.'**
  String unlockRefutedBody(int bike);

  /// No description provided for @unlockRefutedReleasedBody.
  ///
  /// In fr, this message translates to:
  /// **'Le vélo {bike} n\'a pas quitté la borne : elle l\'a reverrouillé et aucun trajet n\'a démarré. Vous pouvez réessayer.'**
  String unlockRefutedReleasedBody(int bike);

  /// No description provided for @unlockReportProblem.
  ///
  /// In fr, this message translates to:
  /// **'Signaler un problème sur ce vélo'**
  String get unlockReportProblem;

  /// No description provided for @groupAddFriend.
  ///
  /// In fr, this message translates to:
  /// **'Un vélo pour un ami aussi'**
  String get groupAddFriend;

  /// No description provided for @groupFriendsLabel.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 vélo d\'ami} other{{count} vélos d\'amis}} après le vôtre'**
  String groupFriendsLabel(int count);

  /// No description provided for @groupFriendsAfter.
  ///
  /// In fr, this message translates to:
  /// **'+ {count, plural, =1{1 vélo d\'ami} other{{count} vélos d\'amis}}'**
  String groupFriendsAfter(int count);

  /// No description provided for @groupLess.
  ///
  /// In fr, this message translates to:
  /// **'Un vélo d\'ami de moins'**
  String get groupLess;

  /// No description provided for @groupMore.
  ///
  /// In fr, this message translates to:
  /// **'Un vélo d\'ami de plus'**
  String get groupMore;

  /// No description provided for @groupTicketReady.
  ///
  /// In fr, this message translates to:
  /// **'Ticket prêt sur votre compte pour ce vélo.'**
  String get groupTicketReady;

  /// No description provided for @groupTicketTitle.
  ///
  /// In fr, this message translates to:
  /// **'Un ticket pour ce vélo'**
  String get groupTicketTitle;

  /// No description provided for @groupTicketBody.
  ///
  /// In fr, this message translates to:
  /// **'Chaque vélo demande son propre ticket. Il arrive sur votre compte et sert tout de suite.'**
  String get groupTicketBody;

  /// No description provided for @groupTicketNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucun ticket ne s\'achète dans l\'app pour cette ville.'**
  String get groupTicketNone;

  /// No description provided for @groupTicketPoints.
  ///
  /// In fr, this message translates to:
  /// **'Avec {cost} points'**
  String groupTicketPoints(int cost);

  /// No description provided for @groupTicketPointsMissing.
  ///
  /// In fr, this message translates to:
  /// **'Avec {cost} points, c\'est gratuit : il vous en manque {missing}.'**
  String groupTicketPointsMissing(int cost, int missing);

  /// No description provided for @groupTicketBuy.
  ///
  /// In fr, this message translates to:
  /// **'Acheter un ticket · {price}'**
  String groupTicketBuy(String price);

  /// No description provided for @groupPointsConfirmTitle.
  ///
  /// In fr, this message translates to:
  /// **'Utiliser {cost} points ?'**
  String groupPointsConfirmTitle(int cost);

  /// No description provided for @groupPointsConfirmBody.
  ///
  /// In fr, this message translates to:
  /// **'Les points sont débités tout de suite et ne sont pas rendus. Un ticket d\'un trajet arrive sur votre compte pour le vélo de votre ami.'**
  String get groupPointsConfirmBody;

  /// No description provided for @groupPointsConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Utiliser les points'**
  String get groupPointsConfirm;

  /// No description provided for @groupPointsStuck.
  ///
  /// In fr, this message translates to:
  /// **'Le service n\'a pas répondu. Regardez votre solde de points avant de réessayer : s\'il a baissé, contactez le service client.'**
  String get groupPointsStuck;

  /// No description provided for @groupPointsStuckCode.
  ///
  /// In fr, this message translates to:
  /// **'Les points sont débités mais le ticket n\'est pas encore arrivé. Code à donner au service client : {code}'**
  String groupPointsStuckCode(String code);

  /// No description provided for @groupBuyConfirmTitle.
  ///
  /// In fr, this message translates to:
  /// **'Payer {price} ?'**
  String groupBuyConfirmTitle(String price);

  /// No description provided for @groupBuyConfirmBody.
  ///
  /// In fr, this message translates to:
  /// **'Un ticket d\'un trajet, payé avec votre carte enregistrée. Il arrive sur votre compte pour le vélo de votre ami.'**
  String get groupBuyConfirmBody;

  /// No description provided for @groupBuy.
  ///
  /// In fr, this message translates to:
  /// **'Payer'**
  String get groupBuy;

  /// No description provided for @groupPurchaseChecking.
  ///
  /// In fr, this message translates to:
  /// **'Paiement en cours de vérification auprès du service.'**
  String get groupPurchaseChecking;

  /// No description provided for @groupPurchaseRefuted.
  ///
  /// In fr, this message translates to:
  /// **'Le paiement n\'a pas abouti. Rien n\'a été débité.'**
  String get groupPurchaseRefuted;

  /// No description provided for @bookingAction.
  ///
  /// In fr, this message translates to:
  /// **'Réserver · {points} pts'**
  String bookingAction(int points);

  /// No description provided for @bookingShort.
  ///
  /// In fr, this message translates to:
  /// **'Réserver'**
  String get bookingShort;

  /// No description provided for @bookingConfirmTitle.
  ///
  /// In fr, this message translates to:
  /// **'Réserver le vélo {bike} ?'**
  String bookingConfirmTitle(int bike);

  /// No description provided for @bookingConfirmBody.
  ///
  /// In fr, this message translates to:
  /// **'Le vélo de la borne {stand} vous est gardé {minutes} min. {points, plural, =1{1 point est utilisé, perdu} other{{points} points sont utilisés, perdus}} si vous ne prenez pas le vélo. Une réservation ne s\'annule pas.'**
  String bookingConfirmBody(int stand, int minutes, int points);

  /// No description provided for @bookingConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Réserver'**
  String get bookingConfirm;

  /// No description provided for @bookingBannerTitle.
  ///
  /// In fr, this message translates to:
  /// **'Vélo réservé pour vous'**
  String get bookingBannerTitle;

  /// No description provided for @bookingBannerSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'{station} · borne {stand}'**
  String bookingBannerSubtitle(String station, String stand);

  /// No description provided for @bookingDone.
  ///
  /// In fr, this message translates to:
  /// **'Vélo {bike} réservé jusqu\'à {time}.'**
  String bookingDone(int bike, String time);

  /// No description provided for @bookingVerifyingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Réservation en vérification'**
  String get bookingVerifyingTitle;

  /// No description provided for @bookingVerifyingBody.
  ///
  /// In fr, this message translates to:
  /// **'La réponse n\'est pas arrivée. Biclou vérifie si le vélo {bike} est réservé, sans renvoyer la demande.'**
  String bookingVerifyingBody(int bike);

  /// No description provided for @bookingRefuted.
  ///
  /// In fr, this message translates to:
  /// **'La réservation du vélo {bike} n\'a pas été enregistrée. Vous pouvez réessayer.'**
  String bookingRefuted(int bike);

  /// No description provided for @bookingBlockPoints.
  ///
  /// In fr, this message translates to:
  /// **'Il faut {points} points pour réserver, vous en avez {balance}.'**
  String bookingBlockPoints(int points, int balance);

  /// No description provided for @bookingBlockActive.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez déjà une réservation en cours.'**
  String get bookingBlockActive;

  /// No description provided for @bookingBlockSubscription.
  ///
  /// In fr, this message translates to:
  /// **'La réservation demande un abonnement ou un ticket valable.'**
  String get bookingBlockSubscription;

  /// No description provided for @bookingBlockBike.
  ///
  /// In fr, this message translates to:
  /// **'Aucun vélo libre à réserver ici.'**
  String get bookingBlockBike;

  /// No description provided for @bookingBlockPending.
  ///
  /// In fr, this message translates to:
  /// **'Une réservation précédente est en cours de vérification.'**
  String get bookingBlockPending;

  /// No description provided for @rideTitle.
  ///
  /// In fr, this message translates to:
  /// **'Trajet en cours'**
  String get rideTitle;

  /// No description provided for @rideHeadingTo.
  ///
  /// In fr, this message translates to:
  /// **'En route vers {station}'**
  String rideHeadingTo(String station);

  /// No description provided for @rideBikeFrom.
  ///
  /// In fr, this message translates to:
  /// **'Vélo {bike} · parti de {station} à {time}'**
  String rideBikeFrom(int bike, String station, String time);

  /// No description provided for @rideBikeSince.
  ///
  /// In fr, this message translates to:
  /// **'Vélo {bike} · parti à {time}'**
  String rideBikeSince(int bike, String time);

  /// No description provided for @rideWith.
  ///
  /// In fr, this message translates to:
  /// **'Avec {name}'**
  String rideWith(String name);

  /// No description provided for @rideFriendsBikes.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{Et le vélo de votre ami : {bikes}} other{Et les vélos de vos amis : {bikes}}}'**
  String rideFriendsBikes(int count, String bikes);

  /// No description provided for @rideAddFriend.
  ///
  /// In fr, this message translates to:
  /// **'Louer un vélo pour un ami'**
  String get rideAddFriend;

  /// No description provided for @rideArrivalLabel.
  ///
  /// In fr, this message translates to:
  /// **'Arrivée prévue'**
  String get rideArrivalLabel;

  /// No description provided for @rideDocks.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{aucune place libre} =1{1 place libre} other{{count} places libres}}'**
  String rideDocks(int count);

  /// No description provided for @rideWalkToDestination.
  ///
  /// In fr, this message translates to:
  /// **'{walk} à pied jusqu\'à {destination}'**
  String rideWalkToDestination(String walk, String destination);

  /// No description provided for @rideArrivalTightTitle.
  ///
  /// In fr, this message translates to:
  /// **'{station} se remplit'**
  String rideArrivalTightTitle(String station);

  /// No description provided for @rideArrivalFullTitle.
  ///
  /// In fr, this message translates to:
  /// **'{station} est pleine'**
  String rideArrivalFullTitle(String station);

  /// No description provided for @rideArrivalClosedTitle.
  ///
  /// In fr, this message translates to:
  /// **'{station} ne prend plus de vélos'**
  String rideArrivalClosedTitle(String station);

  /// No description provided for @rideArrivalTightBody.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{Plus qu\'une place.} other{Plus que {count} places.}}'**
  String rideArrivalTightBody(int count);

  /// No description provided for @rideArrivalAlternative.
  ///
  /// In fr, this message translates to:
  /// **'{station} en a {docks}, à {walk} à pied de votre destination.'**
  String rideArrivalAlternative(String station, int docks, String walk);

  /// No description provided for @rideArrivalNoAlternative.
  ///
  /// In fr, this message translates to:
  /// **'Aucune autre station avec des places près de votre destination pour l\'instant.'**
  String get rideArrivalNoAlternative;

  /// No description provided for @rideKeep.
  ///
  /// In fr, this message translates to:
  /// **'Garder {station}'**
  String rideKeep(String station);

  /// No description provided for @rideGoTo.
  ///
  /// In fr, this message translates to:
  /// **'Aller à {station}'**
  String rideGoTo(String station);

  /// No description provided for @rideChangeArrival.
  ///
  /// In fr, this message translates to:
  /// **'Changer d\'arrivée'**
  String get rideChangeArrival;

  /// No description provided for @rideChooseArrival.
  ///
  /// In fr, this message translates to:
  /// **'Station d\'arrivée'**
  String get rideChooseArrival;

  /// No description provided for @rideDirections.
  ///
  /// In fr, this message translates to:
  /// **'Itinéraire à vélo'**
  String get rideDirections;

  /// No description provided for @rideNearbyDocks.
  ///
  /// In fr, this message translates to:
  /// **'Places libres près de vous'**
  String get rideNearbyDocks;

  /// No description provided for @rideDockHint.
  ///
  /// In fr, this message translates to:
  /// **'Raccrochez le vélo jusqu\'au voyant vert fixe et au double bip : le trajet s\'arrête tout seul.'**
  String get rideDockHint;

  /// No description provided for @rideNotEndingHint.
  ///
  /// In fr, this message translates to:
  /// **'Sans voyant vert ni double bip, le trajet reste ouvert et le compteur tourne : raccrochez de nouveau ou essayez une autre borne.'**
  String get rideNotEndingHint;

  /// No description provided for @rideNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucun trajet en cours'**
  String get rideNone;

  /// No description provided for @rideNoneBody.
  ///
  /// In fr, this message translates to:
  /// **'Libérez un vélo depuis la fiche d\'une station.'**
  String get rideNoneBody;

  /// No description provided for @rideBackToMap.
  ///
  /// In fr, this message translates to:
  /// **'Retour à la carte'**
  String get rideBackToMap;

  /// No description provided for @rideStale.
  ///
  /// In fr, this message translates to:
  /// **'Trajet non actualisé, nouvel essai en cours.'**
  String get rideStale;

  /// No description provided for @rideEndTitle.
  ///
  /// In fr, this message translates to:
  /// **'Bravo, vélo bien raccroché'**
  String get rideEndTitle;

  /// No description provided for @rideEndWhere.
  ///
  /// In fr, this message translates to:
  /// **'{station} · borne {stand} · {time}'**
  String rideEndWhere(String station, String stand, String time);

  /// No description provided for @rideEndWhereNoStand.
  ///
  /// In fr, this message translates to:
  /// **'{station} · {time}'**
  String rideEndWhereNoStand(String station, String time);

  /// No description provided for @rideEndWaiting.
  ///
  /// In fr, this message translates to:
  /// **'Trajet terminé. Son détail arrive dans l\'historique.'**
  String get rideEndWaiting;

  /// No description provided for @rideEndGivenUp.
  ///
  /// In fr, this message translates to:
  /// **'Le trajet n\'apparaît pas encore dans l\'historique. Vous le retrouverez dans Activité.'**
  String get rideEndGivenUp;

  /// No description provided for @rideEndDuration.
  ///
  /// In fr, this message translates to:
  /// **'durée'**
  String get rideEndDuration;

  /// No description provided for @rideEndCost.
  ///
  /// In fr, this message translates to:
  /// **'coût'**
  String get rideEndCost;

  /// No description provided for @rideEndPoints.
  ///
  /// In fr, this message translates to:
  /// **'points gagnés'**
  String get rideEndPoints;

  /// No description provided for @rideEndReceipt.
  ///
  /// In fr, this message translates to:
  /// **'Le reçu est dans Activité'**
  String get rideEndReceipt;

  /// No description provided for @rideEndDurationEstimated.
  ///
  /// In fr, this message translates to:
  /// **'durée estimée'**
  String get rideEndDurationEstimated;

  /// No description provided for @rideEndRouteEstimated.
  ///
  /// In fr, this message translates to:
  /// **'Itinéraire estimé depuis {station} · {distance}'**
  String rideEndRouteEstimated(String station, String distance);

  /// No description provided for @rideEndRouteFrom.
  ///
  /// In fr, this message translates to:
  /// **'Parti de {station}'**
  String rideEndRouteFrom(String station);

  /// No description provided for @rideEndSameStation.
  ///
  /// In fr, this message translates to:
  /// **'Parti et raccroché à {station}'**
  String rideEndSameStation(String station);

  /// No description provided for @rideEndMapLabel.
  ///
  /// In fr, this message translates to:
  /// **'Carte du trajet, du départ à l\'arrivée'**
  String get rideEndMapLabel;

  /// No description provided for @rideAlertChannelRiding.
  ///
  /// In fr, this message translates to:
  /// **'Trajet en cours'**
  String get rideAlertChannelRiding;

  /// No description provided for @rideAlertChannelDocked.
  ///
  /// In fr, this message translates to:
  /// **'Fin de trajet'**
  String get rideAlertChannelDocked;

  /// No description provided for @rideAlertRidingTitle.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{Trajet en cours} other{Trajet en cours · {count} vélos}}'**
  String rideAlertRidingTitle(int count);

  /// No description provided for @rideAlertRidingFrom.
  ///
  /// In fr, this message translates to:
  /// **'Parti de {station} à {time}'**
  String rideAlertRidingFrom(String station, String time);

  /// No description provided for @rideAlertRidingSince.
  ///
  /// In fr, this message translates to:
  /// **'Parti à {time}'**
  String rideAlertRidingSince(String time);

  /// No description provided for @rideAlertDuration.
  ///
  /// In fr, this message translates to:
  /// **'Trajet de {duration}.'**
  String rideAlertDuration(String duration);

  /// No description provided for @rideAlertDurationAbout.
  ///
  /// In fr, this message translates to:
  /// **'Trajet d\'environ {duration}.'**
  String rideAlertDurationAbout(String duration);

  /// No description provided for @rideAlertPlace.
  ///
  /// In fr, this message translates to:
  /// **'Raccroché à {station}, borne {stand}.'**
  String rideAlertPlace(String station, String stand);

  /// No description provided for @rideAlertPlaceNoStand.
  ///
  /// In fr, this message translates to:
  /// **'Raccroché à {station}.'**
  String rideAlertPlaceNoStand(String station);

  /// No description provided for @rideAlertDone.
  ///
  /// In fr, this message translates to:
  /// **'Trajet terminé.'**
  String get rideAlertDone;

  /// No description provided for @rideAlertStillTitle.
  ///
  /// In fr, this message translates to:
  /// **'Trajet toujours ouvert après {hours} h'**
  String rideAlertStillTitle(int hours);

  /// No description provided for @rideAlertStillBody.
  ///
  /// In fr, this message translates to:
  /// **'Si le vélo est raccroché, raccrochez-le de nouveau jusqu\'au voyant vert. Ouvrez Biclou pour suivre le trajet.'**
  String get rideAlertStillBody;

  /// No description provided for @rideAlertReleasedNoStand.
  ///
  /// In fr, this message translates to:
  /// **'Retirez le vélo {bike}'**
  String rideAlertReleasedNoStand(int bike);

  /// No description provided for @ratingQuestion.
  ///
  /// In fr, this message translates to:
  /// **'Comment était le vélo {bike} ?'**
  String ratingQuestion(int bike);

  /// No description provided for @ratingPoints.
  ///
  /// In fr, this message translates to:
  /// **'+{points} pts'**
  String ratingPoints(int points);

  /// No description provided for @ratingRecommend.
  ///
  /// In fr, this message translates to:
  /// **'Je le recommande'**
  String get ratingRecommend;

  /// No description provided for @ratingDiscourage.
  ///
  /// In fr, this message translates to:
  /// **'Je le déconseille'**
  String get ratingDiscourage;

  /// No description provided for @ratingWhatGroup.
  ///
  /// In fr, this message translates to:
  /// **'Quel est le problème ?'**
  String get ratingWhatGroup;

  /// No description provided for @ratingWhatType.
  ///
  /// In fr, this message translates to:
  /// **'Précisez'**
  String get ratingWhatType;

  /// No description provided for @ratingComment.
  ///
  /// In fr, this message translates to:
  /// **'Commentaire'**
  String get ratingComment;

  /// No description provided for @ratingCommentRequired.
  ///
  /// In fr, this message translates to:
  /// **'Commentaire obligatoire pour ce motif'**
  String get ratingCommentRequired;

  /// No description provided for @ratingBlockBike.
  ///
  /// In fr, this message translates to:
  /// **'Vélo dangereux : demander son retrait'**
  String get ratingBlockBike;

  /// No description provided for @ratingBlockBikeHint.
  ///
  /// In fr, this message translates to:
  /// **'Le vélo peut être retiré du service jusqu\'à son contrôle. Seulement si on ne peut pas rouler en sécurité.'**
  String get ratingBlockBikeHint;

  /// No description provided for @ratingSend.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer l\'avis'**
  String get ratingSend;

  /// No description provided for @ratingSendPoints.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer l\'avis · +{points} pts'**
  String ratingSendPoints(int points);

  /// No description provided for @ratingLater.
  ///
  /// In fr, this message translates to:
  /// **'Plus tard'**
  String get ratingLater;

  /// No description provided for @ratingThanks.
  ///
  /// In fr, this message translates to:
  /// **'Merci, votre avis est enregistré.'**
  String get ratingThanks;

  /// No description provided for @ratingDefectThanks.
  ///
  /// In fr, this message translates to:
  /// **'Merci, le problème est signalé à la maintenance.'**
  String get ratingDefectThanks;

  /// No description provided for @ratingDefectUncertain.
  ///
  /// In fr, this message translates to:
  /// **'Le signalement est parti sans réponse du service. Il est peut-être déjà enregistré : Biclou ne le renvoie pas.'**
  String get ratingDefectUncertain;

  /// No description provided for @ratingUncertain.
  ///
  /// In fr, this message translates to:
  /// **'La réponse n\'est pas arrivée. Biclou vérifie si votre avis est enregistré.'**
  String get ratingUncertain;

  /// No description provided for @ratingReportTitle.
  ///
  /// In fr, this message translates to:
  /// **'Signaler un problème'**
  String get ratingReportTitle;

  /// No description provided for @ratingReportSend.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer le signalement'**
  String get ratingReportSend;

  /// No description provided for @rideBannerReleased.
  ///
  /// In fr, this message translates to:
  /// **'Vélo libéré'**
  String get rideBannerReleased;

  /// No description provided for @rideBannerReleasedBody.
  ///
  /// In fr, this message translates to:
  /// **'Retirez le vélo {bike} de la borne {stand}'**
  String rideBannerReleasedBody(int bike, String stand);

  /// No description provided for @rideBannerVerifying.
  ///
  /// In fr, this message translates to:
  /// **'Libération en vérification'**
  String get rideBannerVerifying;

  /// No description provided for @rideBannerVerifyingBody.
  ///
  /// In fr, this message translates to:
  /// **'Vélo {bike} · station {station}'**
  String rideBannerVerifyingBody(int bike, String station);

  /// No description provided for @rideBannerRiding.
  ///
  /// In fr, this message translates to:
  /// **'Trajet en cours'**
  String get rideBannerRiding;

  /// No description provided for @rideBannerRidingBody.
  ///
  /// In fr, this message translates to:
  /// **'Vélo {bike}'**
  String rideBannerRidingBody(int bike);

  /// No description provided for @rideBannerRate.
  ///
  /// In fr, this message translates to:
  /// **'Notez le vélo {bike}'**
  String rideBannerRate(int bike);

  /// No description provided for @rideBannerRateBody.
  ///
  /// In fr, this message translates to:
  /// **'Trajet terminé à {time}'**
  String rideBannerRateBody(String time);

  /// No description provided for @rideBannerRateDismiss.
  ///
  /// In fr, this message translates to:
  /// **'Ne pas noter ce vélo'**
  String get rideBannerRateDismiss;

  /// No description provided for @rideBannerElsewhereRiding.
  ///
  /// In fr, this message translates to:
  /// **'Trajet en cours à {city}'**
  String rideBannerElsewhereRiding(String city);

  /// No description provided for @rideBannerElsewhereBooked.
  ///
  /// In fr, this message translates to:
  /// **'Vélo réservé à {city}'**
  String rideBannerElsewhereBooked(String city);

  /// No description provided for @rideBannerElsewhereVerifying.
  ///
  /// In fr, this message translates to:
  /// **'Vérification en cours à {city}'**
  String rideBannerElsewhereVerifying(String city);

  /// No description provided for @rideBannerElsewhereBody.
  ///
  /// In fr, this message translates to:
  /// **'Afficher cette ville'**
  String get rideBannerElsewhereBody;

  /// No description provided for @loginTitle.
  ///
  /// In fr, this message translates to:
  /// **'Connexion'**
  String get loginTitle;

  /// No description provided for @loginIntro.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous avec votre compte {brand}.'**
  String loginIntro(String brand);

  /// No description provided for @loginEmail.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail'**
  String get loginEmail;

  /// No description provided for @loginCode.
  ///
  /// In fr, this message translates to:
  /// **'Code secret (6 chiffres)'**
  String get loginCode;

  /// No description provided for @loginShowCode.
  ///
  /// In fr, this message translates to:
  /// **'Afficher le code'**
  String get loginShowCode;

  /// No description provided for @loginHideCode.
  ///
  /// In fr, this message translates to:
  /// **'Masquer le code'**
  String get loginHideCode;

  /// No description provided for @loginEmailEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez votre adresse e-mail.'**
  String get loginEmailEmpty;

  /// No description provided for @loginEmailInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Cette adresse e-mail n\'est pas valide.'**
  String get loginEmailInvalid;

  /// No description provided for @loginCodeEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez votre code secret.'**
  String get loginCodeEmpty;

  /// No description provided for @loginCodeInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Le code secret compte 6 chiffres.'**
  String get loginCodeInvalid;

  /// No description provided for @loginForgotCode.
  ///
  /// In fr, this message translates to:
  /// **'Code secret oublié ?'**
  String get loginForgotCode;

  /// No description provided for @loginCreateAccount.
  ///
  /// In fr, this message translates to:
  /// **'Créer un compte'**
  String get loginCreateAccount;

  /// No description provided for @loginWithProvider.
  ///
  /// In fr, this message translates to:
  /// **'Continuer avec {provider}'**
  String loginWithProvider(String provider);

  /// No description provided for @loginOtherMethods.
  ///
  /// In fr, this message translates to:
  /// **'Autres moyens de connexion'**
  String get loginOtherMethods;

  /// No description provided for @loginPrivacy.
  ///
  /// In fr, this message translates to:
  /// **'Biclou transmet votre adresse et votre code au service d\'identification de {brand}. Le code reste chiffré dans le coffre du téléphone, pour vous reconnecter sans vous le redemander ; la déconnexion l\'efface.'**
  String loginPrivacy(String brand);

  /// No description provided for @loginEndedExpired.
  ///
  /// In fr, this message translates to:
  /// **'Votre session a pris fin. Reconnectez-vous pour continuer.'**
  String get loginEndedExpired;

  /// No description provided for @loginEndedCodeChanged.
  ///
  /// In fr, this message translates to:
  /// **'Le code enregistré n\'est plus accepté : il a sans doute été changé. Saisissez le nouveau code.'**
  String get loginEndedCodeChanged;

  /// No description provided for @loginMaintenance.
  ///
  /// In fr, this message translates to:
  /// **'{brand} est en maintenance : la connexion peut échouer.'**
  String loginMaintenance(String brand);

  /// No description provided for @loginBadCredentialsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Adresse ou code incorrect'**
  String get loginBadCredentialsTitle;

  /// No description provided for @loginBadCredentialsBody.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez l\'adresse e-mail et le code secret à 6 chiffres. Après plusieurs erreurs, le compte est bloqué quelques minutes.'**
  String get loginBadCredentialsBody;

  /// No description provided for @loginOtherDeviceTitle.
  ///
  /// In fr, this message translates to:
  /// **'Compte ouvert sur un autre appareil'**
  String get loginOtherDeviceTitle;

  /// No description provided for @loginOtherDeviceBody.
  ///
  /// In fr, this message translates to:
  /// **'{brand} n\'accepte qu\'un appareil connecté à la fois pour un même compte. Le vôtre est encore connecté ailleurs, par exemple dans l\'application officielle.'**
  String loginOtherDeviceBody(String brand);

  /// No description provided for @loginOtherDeviceHow.
  ///
  /// In fr, this message translates to:
  /// **'Pour libérer le compte, au choix :'**
  String get loginOtherDeviceHow;

  /// No description provided for @loginOtherDeviceStep1.
  ///
  /// In fr, this message translates to:
  /// **'se déconnecter dans l\'application officielle, sur l\'autre appareil ;'**
  String get loginOtherDeviceStep1;

  /// No description provided for @loginOtherDeviceStep2.
  ///
  /// In fr, this message translates to:
  /// **'déconnecter tous les appareils depuis l\'espace de compte en ligne ;'**
  String get loginOtherDeviceStep2;

  /// No description provided for @loginOtherDeviceStep3.
  ///
  /// In fr, this message translates to:
  /// **'réinitialiser le code secret ;'**
  String get loginOtherDeviceStep3;

  /// No description provided for @loginOtherDeviceStep4.
  ///
  /// In fr, this message translates to:
  /// **'appeler le service client.'**
  String get loginOtherDeviceStep4;

  /// No description provided for @loginOtherDeviceRetry.
  ///
  /// In fr, this message translates to:
  /// **'Puis réessayez ici.'**
  String get loginOtherDeviceRetry;

  /// No description provided for @loginDevicesAction.
  ///
  /// In fr, this message translates to:
  /// **'Déconnecter tous les appareils'**
  String get loginDevicesAction;

  /// No description provided for @loginCallSupport.
  ///
  /// In fr, this message translates to:
  /// **'Appeler le service client'**
  String get loginCallSupport;

  /// No description provided for @loginNeedsBrowserTitle.
  ///
  /// In fr, this message translates to:
  /// **'Une étape se fait sur la page de connexion'**
  String get loginNeedsBrowserTitle;

  /// No description provided for @loginNeedsBrowserBody.
  ///
  /// In fr, this message translates to:
  /// **'Le service demande une étape de plus (conditions à accepter, adresse à confirmer, connexion par un partenaire). Elle se fait sur sa page de connexion sécurisée.'**
  String get loginNeedsBrowserBody;

  /// No description provided for @loginNeedsBrowserAction.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir la page de connexion'**
  String get loginNeedsBrowserAction;

  /// No description provided for @loginLockedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Compte bloqué'**
  String get loginLockedTitle;

  /// No description provided for @loginLockedBody.
  ///
  /// In fr, this message translates to:
  /// **'Trop d\'essais, ou compte désactivé. Attendez quelques minutes, réinitialisez votre code secret ou contactez le service client.'**
  String get loginLockedBody;

  /// No description provided for @loginServerMessage.
  ///
  /// In fr, this message translates to:
  /// **'Message du service : {message}'**
  String loginServerMessage(String message);

  /// No description provided for @loginMapOnlyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Pas de compte à {city}'**
  String loginMapOnlyTitle(String city);

  /// No description provided for @loginMapOnlyBody.
  ///
  /// In fr, this message translates to:
  /// **'{brand} ne propose pas de compte dans les applications. Biclou y affiche la carte et les disponibilités.'**
  String loginMapOnlyBody(String brand);

  /// No description provided for @loginChangeCity.
  ///
  /// In fr, this message translates to:
  /// **'Changer de ville'**
  String get loginChangeCity;

  /// No description provided for @loginWebTitle.
  ///
  /// In fr, this message translates to:
  /// **'Connexion sécurisée'**
  String get loginWebTitle;

  /// No description provided for @loginWebRegisterTitle.
  ///
  /// In fr, this message translates to:
  /// **'Créer un compte'**
  String get loginWebRegisterTitle;

  /// No description provided for @loginWebResetHint.
  ///
  /// In fr, this message translates to:
  /// **'Touchez « Code secret oublié ? » sous le formulaire, puis suivez le lien reçu par e-mail. Revenez ensuite vous connecter.'**
  String get loginWebResetHint;

  /// No description provided for @loginWebLoadFailed.
  ///
  /// In fr, this message translates to:
  /// **'La page de connexion ne s\'est pas chargée. Vérifiez la connexion et réessayez.'**
  String get loginWebLoadFailed;

  /// No description provided for @loginWebFinishing.
  ///
  /// In fr, this message translates to:
  /// **'Connexion en cours…'**
  String get loginWebFinishing;

  /// No description provided for @loginWebUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'La page de connexion ne peut pas s\'afficher sur cet appareil.'**
  String get loginWebUnavailable;

  /// No description provided for @loginWebRefused.
  ///
  /// In fr, this message translates to:
  /// **'La connexion n\'a pas abouti.'**
  String get loginWebRefused;

  /// No description provided for @accountTitle.
  ///
  /// In fr, this message translates to:
  /// **'Compte'**
  String get accountTitle;

  /// No description provided for @accountMemberSince.
  ///
  /// In fr, this message translates to:
  /// **'Membre depuis {date}'**
  String accountMemberSince(String date);

  /// No description provided for @accountPointsUnit.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{point} =1{point} other{points}}'**
  String accountPointsUnit(int count);

  /// No description provided for @accountPointsToFriend.
  ///
  /// In fr, this message translates to:
  /// **'Encore {count} pour offrir un trajet'**
  String accountPointsToFriend(int count);

  /// No description provided for @accountPointsToBooking.
  ///
  /// In fr, this message translates to:
  /// **'Encore {count} pour réserver un vélo'**
  String accountPointsToBooking(int count);

  /// No description provided for @accountPointsEnough.
  ///
  /// In fr, this message translates to:
  /// **'Assez pour offrir un trajet'**
  String get accountPointsEnough;

  /// No description provided for @accountPlanUntil.
  ///
  /// In fr, this message translates to:
  /// **'Valable jusqu\'au {date}'**
  String accountPlanUntil(String date);

  /// No description provided for @accountPlanActive.
  ///
  /// In fr, this message translates to:
  /// **'Actif'**
  String get accountPlanActive;

  /// No description provided for @accountPlanLocked.
  ///
  /// In fr, this message translates to:
  /// **'Bloqué'**
  String get accountPlanLocked;

  /// No description provided for @accountPlanUnnamed.
  ///
  /// In fr, this message translates to:
  /// **'Abonnement en cours'**
  String get accountPlanUnnamed;

  /// No description provided for @accountPlanNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucun abonnement en cours'**
  String get accountPlanNone;

  /// No description provided for @accountPlanNoneAction.
  ///
  /// In fr, this message translates to:
  /// **'Voir les offres'**
  String get accountPlanNoneAction;

  /// No description provided for @accountInviteBannerTitle.
  ///
  /// In fr, this message translates to:
  /// **'Offrir un trajet à un ami'**
  String get accountInviteBannerTitle;

  /// No description provided for @accountInviteBannerBody.
  ///
  /// In fr, this message translates to:
  /// **'Avec {cost} points'**
  String accountInviteBannerBody(int cost);

  /// No description provided for @accountSectionOtherCities.
  ///
  /// In fr, this message translates to:
  /// **'Autres villes connectées'**
  String get accountSectionOtherCities;

  /// No description provided for @accountSectionActivity.
  ///
  /// In fr, this message translates to:
  /// **'Activité et paiement'**
  String get accountSectionActivity;

  /// No description provided for @accountTrips.
  ///
  /// In fr, this message translates to:
  /// **'Trajets et factures'**
  String get accountTrips;

  /// No description provided for @accountStats.
  ///
  /// In fr, this message translates to:
  /// **'Statistiques'**
  String get accountStats;

  /// No description provided for @accountPayment.
  ///
  /// In fr, this message translates to:
  /// **'Moyen de paiement'**
  String get accountPayment;

  /// No description provided for @accountPaymentNone.
  ///
  /// In fr, this message translates to:
  /// **'À ajouter'**
  String get accountPaymentNone;

  /// No description provided for @accountPaymentOk.
  ///
  /// In fr, this message translates to:
  /// **'Enregistré'**
  String get accountPaymentOk;

  /// No description provided for @accountSectionSettings.
  ///
  /// In fr, this message translates to:
  /// **'Réglages et aide'**
  String get accountSectionSettings;

  /// No description provided for @accountBookmarks.
  ///
  /// In fr, this message translates to:
  /// **'Stations favorites'**
  String get accountBookmarks;

  /// No description provided for @accountProfile.
  ///
  /// In fr, this message translates to:
  /// **'Informations personnelles'**
  String get accountProfile;

  /// No description provided for @accountPreferences.
  ///
  /// In fr, this message translates to:
  /// **'Préférences'**
  String get accountPreferences;

  /// No description provided for @accountHelp.
  ///
  /// In fr, this message translates to:
  /// **'Aide et contact'**
  String get accountHelp;

  /// No description provided for @accountProfileTitle.
  ///
  /// In fr, this message translates to:
  /// **'Informations personnelles'**
  String get accountProfileTitle;

  /// No description provided for @accountProfileName.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get accountProfileName;

  /// No description provided for @accountProfileEmail.
  ///
  /// In fr, this message translates to:
  /// **'E-mail'**
  String get accountProfileEmail;

  /// No description provided for @accountProfilePhone.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get accountProfilePhone;

  /// No description provided for @accountProfileBirthDate.
  ///
  /// In fr, this message translates to:
  /// **'Date de naissance'**
  String get accountProfileBirthDate;

  /// No description provided for @accountProfileAddress.
  ///
  /// In fr, this message translates to:
  /// **'Adresse postale'**
  String get accountProfileAddress;

  /// No description provided for @accountProfileToComplete.
  ///
  /// In fr, this message translates to:
  /// **'À compléter'**
  String get accountProfileToComplete;

  /// No description provided for @accountProfileEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Non renseigné'**
  String get accountProfileEmpty;

  /// No description provided for @accountProfileEmailNote.
  ///
  /// In fr, this message translates to:
  /// **'L\'adresse e-mail sert d\'identifiant. Pour la changer, contactez le service client.'**
  String get accountProfileEmailNote;

  /// No description provided for @accountProfileIncomplete.
  ///
  /// In fr, this message translates to:
  /// **'Profil incomplet : le service le demande complet avant un premier achat.'**
  String get accountProfileIncomplete;

  /// No description provided for @accountProfileEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get accountProfileEdit;

  /// No description provided for @accountEditTitle.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le profil'**
  String get accountEditTitle;

  /// No description provided for @accountEditFirstName.
  ///
  /// In fr, this message translates to:
  /// **'Prénom'**
  String get accountEditFirstName;

  /// No description provided for @accountEditLastName.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get accountEditLastName;

  /// No description provided for @accountEditSex.
  ///
  /// In fr, this message translates to:
  /// **'Civilité'**
  String get accountEditSex;

  /// No description provided for @accountEditSexF.
  ///
  /// In fr, this message translates to:
  /// **'Madame'**
  String get accountEditSexF;

  /// No description provided for @accountEditSexM.
  ///
  /// In fr, this message translates to:
  /// **'Monsieur'**
  String get accountEditSexM;

  /// No description provided for @accountEditBirthDate.
  ///
  /// In fr, this message translates to:
  /// **'Date de naissance'**
  String get accountEditBirthDate;

  /// No description provided for @accountEditBirthDatePick.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une date'**
  String get accountEditBirthDatePick;

  /// No description provided for @accountEditPhone.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get accountEditPhone;

  /// No description provided for @accountEditPhoneHint.
  ///
  /// In fr, this message translates to:
  /// **'+33 6 12 34 56 78'**
  String get accountEditPhoneHint;

  /// No description provided for @accountEditStreet.
  ///
  /// In fr, this message translates to:
  /// **'Numéro et rue'**
  String get accountEditStreet;

  /// No description provided for @accountEditComplement.
  ///
  /// In fr, this message translates to:
  /// **'Complément d\'adresse'**
  String get accountEditComplement;

  /// No description provided for @accountEditZip.
  ///
  /// In fr, this message translates to:
  /// **'Code postal'**
  String get accountEditZip;

  /// No description provided for @accountEditCity.
  ///
  /// In fr, this message translates to:
  /// **'Ville'**
  String get accountEditCity;

  /// No description provided for @accountEditSave.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get accountEditSave;

  /// No description provided for @accountEditSaved.
  ///
  /// In fr, this message translates to:
  /// **'Profil enregistré'**
  String get accountEditSaved;

  /// No description provided for @accountEditNoChange.
  ///
  /// In fr, this message translates to:
  /// **'Aucune modification à enregistrer'**
  String get accountEditNoChange;

  /// No description provided for @accountEditRequired.
  ///
  /// In fr, this message translates to:
  /// **'Ce champ ne peut pas être vidé.'**
  String get accountEditRequired;

  /// No description provided for @accountEditPhoneInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Numéro au format international attendu, par exemple +33 6 12 34 56 78.'**
  String get accountEditPhoneInvalid;

  /// No description provided for @accountEditDateInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Date invalide.'**
  String get accountEditDateInvalid;

  /// No description provided for @accountEditDiscardTitle.
  ///
  /// In fr, this message translates to:
  /// **'Abandonner les modifications ?'**
  String get accountEditDiscardTitle;

  /// No description provided for @accountEditDiscard.
  ///
  /// In fr, this message translates to:
  /// **'Abandonner'**
  String get accountEditDiscard;

  /// No description provided for @accountRewardsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Points et parrainage'**
  String get accountRewardsTitle;

  /// No description provided for @accountRewardsHelp.
  ///
  /// In fr, this message translates to:
  /// **'Questions sur les points'**
  String get accountRewardsHelp;

  /// No description provided for @accountRewardsBalance.
  ///
  /// In fr, this message translates to:
  /// **'Votre solde'**
  String get accountRewardsBalance;

  /// No description provided for @accountRewardsBookingReached.
  ///
  /// In fr, this message translates to:
  /// **'Réservation ({cost}) débloquée'**
  String accountRewardsBookingReached(int cost);

  /// No description provided for @accountRewardsBookingAt.
  ///
  /// In fr, this message translates to:
  /// **'Réservation à {cost}'**
  String accountRewardsBookingAt(int cost);

  /// No description provided for @accountRewardsFriendReached.
  ///
  /// In fr, this message translates to:
  /// **'Trajet offert ({cost}) débloqué'**
  String accountRewardsFriendReached(int cost);

  /// No description provided for @accountRewardsFriendAt.
  ///
  /// In fr, this message translates to:
  /// **'Trajet offert à {cost}'**
  String accountRewardsFriendAt(int cost);

  /// No description provided for @accountRewardsTotal.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun point gagné pour l\'instant} =1{1 point gagné depuis le début} other{{count} points gagnés depuis le début}}'**
  String accountRewardsTotal(int count);

  /// No description provided for @accountRewardsEarn.
  ///
  /// In fr, this message translates to:
  /// **'Gagner des points'**
  String get accountRewardsEarn;

  /// No description provided for @accountRewardsSpend.
  ///
  /// In fr, this message translates to:
  /// **'Utiliser mes points'**
  String get accountRewardsSpend;

  /// No description provided for @accountRuleStartFull.
  ///
  /// In fr, this message translates to:
  /// **'Louer dans une station pleine'**
  String get accountRuleStartFull;

  /// No description provided for @accountRuleStartFullHint.
  ///
  /// In fr, this message translates to:
  /// **'Prendre un vélo là où il ne reste plus de place'**
  String get accountRuleStartFullHint;

  /// No description provided for @accountRuleEndEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Rendre dans une station vide'**
  String get accountRuleEndEmpty;

  /// No description provided for @accountRuleEndEmptyHint.
  ///
  /// In fr, this message translates to:
  /// **'Déposer le vélo là où il n\'y en a plus'**
  String get accountRuleEndEmptyHint;

  /// No description provided for @accountRuleRateBike.
  ///
  /// In fr, this message translates to:
  /// **'Noter son vélo'**
  String get accountRuleRateBike;

  /// No description provided for @accountRuleRateBikeHint.
  ///
  /// In fr, this message translates to:
  /// **'Après chaque location'**
  String get accountRuleRateBikeHint;

  /// No description provided for @accountRuleTripBonus.
  ///
  /// In fr, this message translates to:
  /// **'Bonus de trajet'**
  String get accountRuleTripBonus;

  /// No description provided for @accountRuleOther.
  ///
  /// In fr, this message translates to:
  /// **'Autre règle du programme'**
  String get accountRuleOther;

  /// No description provided for @accountPointsGain.
  ///
  /// In fr, this message translates to:
  /// **'+{count}'**
  String accountPointsGain(int count);

  /// No description provided for @accountPointsLoss.
  ///
  /// In fr, this message translates to:
  /// **'-{count}'**
  String accountPointsLoss(int count);

  /// No description provided for @accountPointsCost.
  ///
  /// In fr, this message translates to:
  /// **'{count} pts'**
  String accountPointsCost(int count);

  /// No description provided for @accountAutoSpend.
  ///
  /// In fr, this message translates to:
  /// **'Payer le temps en plus'**
  String get accountAutoSpend;

  /// No description provided for @accountAutoSpendHint.
  ///
  /// In fr, this message translates to:
  /// **'Au-delà du temps gratuit · 1 pt = {cents} ct'**
  String accountAutoSpendHint(int cents);

  /// No description provided for @accountAutoSpendOn.
  ///
  /// In fr, this message translates to:
  /// **'Les points paieront le temps en plus'**
  String get accountAutoSpendOn;

  /// No description provided for @accountAutoSpendOff.
  ///
  /// In fr, this message translates to:
  /// **'Les points ne paieront plus le temps en plus'**
  String get accountAutoSpendOff;

  /// No description provided for @accountBookingCost.
  ///
  /// In fr, this message translates to:
  /// **'Réserver un vélo {minutes} min'**
  String accountBookingCost(int minutes);

  /// No description provided for @accountBookingCostHint.
  ///
  /// In fr, this message translates to:
  /// **'Depuis la fiche d\'une station'**
  String get accountBookingCostHint;

  /// No description provided for @accountFriendCost.
  ///
  /// In fr, this message translates to:
  /// **'Offrir un trajet'**
  String get accountFriendCost;

  /// No description provided for @accountFriendCostHint.
  ///
  /// In fr, this message translates to:
  /// **'Un ticket pour le vélo d\'un ami qui vous accompagne'**
  String get accountFriendCostHint;

  /// No description provided for @accountInviteTitle.
  ///
  /// In fr, this message translates to:
  /// **'Inviter un ami'**
  String get accountInviteTitle;

  /// No description provided for @accountInviteBody.
  ///
  /// In fr, this message translates to:
  /// **'Échangez {cost} points contre un ticket d\'un trajet, valable 24 h, sur votre compte. Il libère un second vélo pour la personne qui vous accompagne.'**
  String accountInviteBody(int cost);

  /// No description provided for @accountInviteAction.
  ///
  /// In fr, this message translates to:
  /// **'Avec {cost} pts'**
  String accountInviteAction(int cost);

  /// No description provided for @accountInviteMissing.
  ///
  /// In fr, this message translates to:
  /// **'Il vous manque {count, plural, =1{1 point} other{{count} points}}.'**
  String accountInviteMissing(int count);

  /// No description provided for @accountInviteConfirmTitle.
  ///
  /// In fr, this message translates to:
  /// **'Utiliser {cost} points ?'**
  String accountInviteConfirmTitle(int cost);

  /// No description provided for @accountInviteConfirmBody.
  ///
  /// In fr, this message translates to:
  /// **'Les points sont débités tout de suite et ne sont pas rendus. Le ticket arrive sur votre compte, valable 24 h.'**
  String get accountInviteConfirmBody;

  /// No description provided for @accountInviteConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Obtenir le ticket'**
  String get accountInviteConfirm;

  /// No description provided for @accountInviteDone.
  ///
  /// In fr, this message translates to:
  /// **'Ticket ajouté à votre compte. Libérez le vélo de votre ami à la station.'**
  String get accountInviteDone;

  /// No description provided for @accountInviteUncertain.
  ///
  /// In fr, this message translates to:
  /// **'Regardez l\'historique ci-dessous : un débit de points indique que l\'échange a eu lieu. Si aucun ticket n\'est arrivé sur votre compte, le service client peut le rétablir.'**
  String get accountInviteUncertain;

  /// No description provided for @accountHistory.
  ///
  /// In fr, this message translates to:
  /// **'Historique'**
  String get accountHistory;

  /// No description provided for @accountHistoryEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun mouvement de points pour l\'instant.'**
  String get accountHistoryEmpty;

  /// No description provided for @accountHistoryMore.
  ///
  /// In fr, this message translates to:
  /// **'Afficher plus'**
  String get accountHistoryMore;

  /// No description provided for @accountMoveReduction.
  ///
  /// In fr, this message translates to:
  /// **'Temps en plus payé avec les points'**
  String get accountMoveReduction;

  /// No description provided for @accountMovePromocode.
  ///
  /// In fr, this message translates to:
  /// **'Code inviter un ami'**
  String get accountMovePromocode;

  /// No description provided for @accountMoveBooking.
  ///
  /// In fr, this message translates to:
  /// **'Réservation d\'un vélo'**
  String get accountMoveBooking;

  /// No description provided for @accountMoveOther.
  ///
  /// In fr, this message translates to:
  /// **'Mouvement de points'**
  String get accountMoveOther;

  /// No description provided for @accountBookmarksTitle.
  ///
  /// In fr, this message translates to:
  /// **'Stations favorites'**
  String get accountBookmarksTitle;

  /// No description provided for @accountBookmarksEmptyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucune station favorite'**
  String get accountBookmarksEmptyTitle;

  /// No description provided for @accountBookmarksEmptyBody.
  ///
  /// In fr, this message translates to:
  /// **'Touchez le cœur sur la fiche d\'une station pour la retrouver ici.'**
  String get accountBookmarksEmptyBody;

  /// No description provided for @accountBookmarkStation.
  ///
  /// In fr, this message translates to:
  /// **'Station {number}'**
  String accountBookmarkStation(int number);

  /// No description provided for @accountBookmarkAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter aux favoris'**
  String get accountBookmarkAdd;

  /// No description provided for @accountBookmarkRemove.
  ///
  /// In fr, this message translates to:
  /// **'Retirer des favoris'**
  String get accountBookmarkRemove;

  /// No description provided for @accountBookmarkRemoveNamed.
  ///
  /// In fr, this message translates to:
  /// **'Retirer {name} des favoris'**
  String accountBookmarkRemoveNamed(String name);

  /// No description provided for @accountBookmarkRemoved.
  ///
  /// In fr, this message translates to:
  /// **'{name} retirée des favoris'**
  String accountBookmarkRemoved(String name);

  /// No description provided for @settingsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Préférences'**
  String get settingsTitle;

  /// No description provided for @settingsSectionApp.
  ///
  /// In fr, this message translates to:
  /// **'Application'**
  String get settingsSectionApp;

  /// No description provided for @settingsSectionAccount.
  ///
  /// In fr, this message translates to:
  /// **'Compte'**
  String get settingsSectionAccount;

  /// No description provided for @settingsCity.
  ///
  /// In fr, this message translates to:
  /// **'Ville'**
  String get settingsCity;

  /// No description provided for @settingsRideScreenOn.
  ///
  /// In fr, this message translates to:
  /// **'Écran allumé pendant un trajet'**
  String get settingsRideScreenOn;

  /// No description provided for @settingsRideScreenOnHint.
  ///
  /// In fr, this message translates to:
  /// **'La carte des places libres reste à l\'écran jusqu\'à la borne'**
  String get settingsRideScreenOnHint;

  /// No description provided for @settingsBike.
  ///
  /// In fr, this message translates to:
  /// **'Vélo présélectionné'**
  String get settingsBike;

  /// No description provided for @settingsBikeHint.
  ///
  /// In fr, this message translates to:
  /// **'Pour libérer un vélo'**
  String get settingsBikeHint;

  /// No description provided for @settingsBikeAny.
  ///
  /// In fr, this message translates to:
  /// **'Indifférent'**
  String get settingsBikeAny;

  /// No description provided for @settingsBikeAnyHint.
  ///
  /// In fr, this message translates to:
  /// **'Le mieux noté de la station'**
  String get settingsBikeAnyHint;

  /// No description provided for @settingsBikeFallback.
  ///
  /// In fr, this message translates to:
  /// **'S\'il n\'en reste aucun de ce type, Biclou prend le mieux noté de l\'autre.'**
  String get settingsBikeFallback;

  /// No description provided for @settingsTheme.
  ///
  /// In fr, this message translates to:
  /// **'Thème'**
  String get settingsTheme;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In fr, this message translates to:
  /// **'Système'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeSystemHint.
  ///
  /// In fr, this message translates to:
  /// **'Clair ou sombre comme le téléphone'**
  String get settingsThemeSystemHint;

  /// No description provided for @settingsThemeLight.
  ///
  /// In fr, this message translates to:
  /// **'Clair'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In fr, this message translates to:
  /// **'Sombre'**
  String get settingsThemeDark;

  /// No description provided for @settingsDevices.
  ///
  /// In fr, this message translates to:
  /// **'Appareils connectés au compte'**
  String get settingsDevices;

  /// No description provided for @settingsDevicesHint.
  ///
  /// In fr, this message translates to:
  /// **'Un seul appareil à la fois : déconnectez ici les autres'**
  String get settingsDevicesHint;

  /// No description provided for @settingsSignOutTitle.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter ?'**
  String get settingsSignOutTitle;

  /// No description provided for @settingsSignOutBody.
  ///
  /// In fr, this message translates to:
  /// **'Biclou ferme la session sur cet appareil. Votre compte {brand} reste actif.'**
  String settingsSignOutBody(String brand);

  /// No description provided for @settingsSignedOut.
  ///
  /// In fr, this message translates to:
  /// **'Vous êtes déconnecté.'**
  String get settingsSignedOut;

  /// No description provided for @settingsSignOutAll.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter de toutes les villes'**
  String get settingsSignOutAll;

  /// No description provided for @settingsSignOutAllBody.
  ///
  /// In fr, this message translates to:
  /// **'Biclou ferme la session de chaque ville sur cet appareil. Vos comptes restent actifs.'**
  String get settingsSignOutAllBody;

  /// No description provided for @settingsSignedOutAll.
  ///
  /// In fr, this message translates to:
  /// **'Vous êtes déconnecté de toutes les villes.'**
  String get settingsSignedOutAll;

  /// No description provided for @settingsDeleteAccount.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer mon compte'**
  String get settingsDeleteAccount;

  /// No description provided for @settingsDeleteWhich.
  ///
  /// In fr, this message translates to:
  /// **'Compte {brand}'**
  String settingsDeleteWhich(String brand);

  /// No description provided for @settingsDeleteOperator.
  ///
  /// In fr, this message translates to:
  /// **'La demande part chez {brand}, qui gère votre compte et le supprime.'**
  String settingsDeleteOperator(String brand);

  /// No description provided for @settingsDeleteLoses.
  ///
  /// In fr, this message translates to:
  /// **'Vos abonnements, tickets et points disparaissent avec le compte.'**
  String get settingsDeleteLoses;

  /// No description provided for @settingsDeleteFinal.
  ///
  /// In fr, this message translates to:
  /// **'La suppression est définitive. Pour louer de nouveau un vélo, il faudra créer un autre compte.'**
  String get settingsDeleteFinal;

  /// No description provided for @settingsDeleteSignOut.
  ///
  /// In fr, this message translates to:
  /// **'Biclou vous déconnecte ensuite de {brand}.'**
  String settingsDeleteSignOut(String brand);

  /// No description provided for @settingsDeleteAction.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer mon compte {brand}'**
  String settingsDeleteAction(String brand);

  /// No description provided for @settingsDeleteSending.
  ///
  /// In fr, this message translates to:
  /// **'Suppression en cours…'**
  String get settingsDeleteSending;

  /// No description provided for @settingsDeleteConfirmTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le compte {brand} ?'**
  String settingsDeleteConfirmTitle(String brand);

  /// No description provided for @settingsDeleteConfirmBody.
  ///
  /// In fr, this message translates to:
  /// **'Cette action est définitive. Vos abonnements, tickets et points sont perdus.'**
  String get settingsDeleteConfirmBody;

  /// No description provided for @settingsDeleteConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get settingsDeleteConfirm;

  /// No description provided for @settingsDeleteDoneTitle.
  ///
  /// In fr, this message translates to:
  /// **'Compte supprimé'**
  String get settingsDeleteDoneTitle;

  /// No description provided for @settingsDeleteDoneBody.
  ///
  /// In fr, this message translates to:
  /// **'{brand} a accepté la demande. Vous êtes déconnecté de {brand}.'**
  String settingsDeleteDoneBody(String brand);

  /// No description provided for @settingsDeleteNotAppliedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Compte non supprimé'**
  String get settingsDeleteNotAppliedTitle;

  /// No description provided for @settingsDeleteNotAppliedBody.
  ///
  /// In fr, this message translates to:
  /// **'La réponse de {brand} s\'est perdue et votre compte existe toujours. Vous pouvez renvoyer la demande.'**
  String settingsDeleteNotAppliedBody(String brand);

  /// No description provided for @settingsDeleteUnknownTitle.
  ///
  /// In fr, this message translates to:
  /// **'Suppression non confirmée'**
  String get settingsDeleteUnknownTitle;

  /// No description provided for @settingsDeleteUnknownBody.
  ///
  /// In fr, this message translates to:
  /// **'La réponse de {brand} n\'est pas arrivée : le compte est peut-être déjà supprimé. Vérifiez avant toute nouvelle demande.'**
  String settingsDeleteUnknownBody(String brand);

  /// No description provided for @settingsDeleteCheck.
  ///
  /// In fr, this message translates to:
  /// **'Vérifier'**
  String get settingsDeleteCheck;

  /// No description provided for @settingsDeleteElsewhere.
  ///
  /// In fr, this message translates to:
  /// **'Vous pouvez aussi demander la suppression au service client de {brand}.'**
  String settingsDeleteElsewhere(String brand);

  /// No description provided for @settingsDeleteSite.
  ///
  /// In fr, this message translates to:
  /// **'Site de {brand}'**
  String settingsDeleteSite(String brand);

  /// No description provided for @settingsVersion.
  ///
  /// In fr, this message translates to:
  /// **'Version {version} ({build})'**
  String settingsVersion(String version, String build);

  /// No description provided for @helpTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aide'**
  String get helpTitle;

  /// No description provided for @helpSearch.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher dans l\'aide'**
  String get helpSearch;

  /// No description provided for @helpSearchNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucune réponse ne correspond à « {query} ».'**
  String helpSearchNone(String query);

  /// No description provided for @helpContactEmail.
  ///
  /// In fr, this message translates to:
  /// **'E-mail'**
  String get helpContactEmail;

  /// No description provided for @helpContactPhone.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get helpContactPhone;

  /// No description provided for @helpContactWrite.
  ///
  /// In fr, this message translates to:
  /// **'Écrire'**
  String get helpContactWrite;

  /// No description provided for @helpTopicsTitle.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai besoin d\'aide avec'**
  String get helpTopicsTitle;

  /// No description provided for @helpTopicRide.
  ///
  /// In fr, this message translates to:
  /// **'Un trajet'**
  String get helpTopicRide;

  /// No description provided for @helpTopicSubscriptions.
  ///
  /// In fr, this message translates to:
  /// **'Abonnements'**
  String get helpTopicSubscriptions;

  /// No description provided for @helpTopicPayment.
  ///
  /// In fr, this message translates to:
  /// **'Paiements'**
  String get helpTopicPayment;

  /// No description provided for @helpTopicService.
  ///
  /// In fr, this message translates to:
  /// **'Le service'**
  String get helpTopicService;

  /// No description provided for @helpTopicRewards.
  ///
  /// In fr, this message translates to:
  /// **'Les points'**
  String get helpTopicRewards;

  /// No description provided for @helpTopicParking.
  ///
  /// In fr, this message translates to:
  /// **'Parkings'**
  String get helpTopicParking;

  /// No description provided for @helpFaqEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune question pour ce thème.'**
  String get helpFaqEmpty;

  /// No description provided for @helpMore.
  ///
  /// In fr, this message translates to:
  /// **'Plus d\'aide'**
  String get helpMore;

  /// No description provided for @helpTerms.
  ///
  /// In fr, this message translates to:
  /// **'Conditions générales d\'utilisation'**
  String get helpTerms;

  /// No description provided for @helpDiagnostics.
  ///
  /// In fr, this message translates to:
  /// **'Diagnostic'**
  String get helpDiagnostics;

  /// No description provided for @helpDiagnosticsHint.
  ///
  /// In fr, this message translates to:
  /// **'Journal de l\'application, à joindre à un signalement'**
  String get helpDiagnosticsHint;

  /// No description provided for @helpPrivacy.
  ///
  /// In fr, this message translates to:
  /// **'Confidentialité'**
  String get helpPrivacy;

  /// No description provided for @helpBiclouSite.
  ///
  /// In fr, this message translates to:
  /// **'Site de Biclou'**
  String get helpBiclouSite;

  /// No description provided for @helpOpenFailed.
  ///
  /// In fr, this message translates to:
  /// **'Aucune application ne peut ouvrir ce lien.'**
  String get helpOpenFailed;

  /// No description provided for @helpContactTitle.
  ///
  /// In fr, this message translates to:
  /// **'Écrire au service client'**
  String get helpContactTitle;

  /// No description provided for @helpContactIntro.
  ///
  /// In fr, this message translates to:
  /// **'Votre message part au service client de {brand}, rattaché à votre compte.'**
  String helpContactIntro(String brand);

  /// No description provided for @helpContactType.
  ///
  /// In fr, this message translates to:
  /// **'Sujet'**
  String get helpContactType;

  /// No description provided for @helpComplaintTrip.
  ///
  /// In fr, this message translates to:
  /// **'Un trajet'**
  String get helpComplaintTrip;

  /// No description provided for @helpComplaintSubscription.
  ///
  /// In fr, this message translates to:
  /// **'Un abonnement'**
  String get helpComplaintSubscription;

  /// No description provided for @helpComplaintPayment.
  ///
  /// In fr, this message translates to:
  /// **'Un paiement'**
  String get helpComplaintPayment;

  /// No description provided for @helpComplaintParking.
  ///
  /// In fr, this message translates to:
  /// **'Un parking'**
  String get helpComplaintParking;

  /// No description provided for @helpContactMessage.
  ///
  /// In fr, this message translates to:
  /// **'Votre message'**
  String get helpContactMessage;

  /// No description provided for @helpContactMessageHint.
  ///
  /// In fr, this message translates to:
  /// **'Décrivez la situation : date, station, numéro du vélo…'**
  String get helpContactMessageHint;

  /// No description provided for @helpContactSend.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer'**
  String get helpContactSend;

  /// No description provided for @helpContactSentTitle.
  ///
  /// In fr, this message translates to:
  /// **'Message envoyé'**
  String get helpContactSentTitle;

  /// No description provided for @helpContactSentBody.
  ///
  /// In fr, this message translates to:
  /// **'Le service client de {brand} a reçu votre message.'**
  String helpContactSentBody(String brand);

  /// No description provided for @helpContactEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Écrivez votre message.'**
  String get helpContactEmpty;

  /// No description provided for @helpContactShort.
  ///
  /// In fr, this message translates to:
  /// **'Message trop court ({min} caractères au moins).'**
  String helpContactShort(int min);

  /// No description provided for @helpContactLong.
  ///
  /// In fr, this message translates to:
  /// **'Message trop long ({max} caractères au plus).'**
  String helpContactLong(int max);

  /// No description provided for @helpContactUncertain.
  ///
  /// In fr, this message translates to:
  /// **'L\'envoi n\'est pas confirmé : le message a pu partir. Avant d\'écrire de nouveau, attendez une réponse ou appelez le service client.'**
  String get helpContactUncertain;

  /// No description provided for @helpTermsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Conditions générales'**
  String get helpTermsTitle;

  /// No description provided for @helpTermsBody.
  ///
  /// In fr, this message translates to:
  /// **'Conditions générales d\'accès et d\'utilisation du service {brand}.'**
  String helpTermsBody(String brand);

  /// No description provided for @helpTermsVersion.
  ///
  /// In fr, this message translates to:
  /// **'Version {version}'**
  String helpTermsVersion(String version);

  /// No description provided for @helpTermsSince.
  ///
  /// In fr, this message translates to:
  /// **'En vigueur depuis le {date}'**
  String helpTermsSince(String date);

  /// No description provided for @helpTermsOpen.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir le document (PDF)'**
  String get helpTermsOpen;

  /// No description provided for @diagTitle.
  ///
  /// In fr, this message translates to:
  /// **'Diagnostic'**
  String get diagTitle;

  /// No description provided for @diagIntro.
  ///
  /// In fr, this message translates to:
  /// **'Ces informations aident à comprendre un problème. Le journal ne contient ni code, ni jeton, et les adresses e-mail y sont masquées.'**
  String get diagIntro;

  /// No description provided for @diagSectionApp.
  ///
  /// In fr, this message translates to:
  /// **'Application'**
  String get diagSectionApp;

  /// No description provided for @diagVersion.
  ///
  /// In fr, this message translates to:
  /// **'Version'**
  String get diagVersion;

  /// No description provided for @diagDevice.
  ///
  /// In fr, this message translates to:
  /// **'Appareil'**
  String get diagDevice;

  /// No description provided for @diagCity.
  ///
  /// In fr, this message translates to:
  /// **'Ville'**
  String get diagCity;

  /// No description provided for @diagCityNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucune'**
  String get diagCityNone;

  /// No description provided for @diagSession.
  ///
  /// In fr, this message translates to:
  /// **'Session'**
  String get diagSession;

  /// No description provided for @diagSignedIn.
  ///
  /// In fr, this message translates to:
  /// **'Connecté ({contract})'**
  String diagSignedIn(String contract);

  /// No description provided for @diagSignedOut.
  ///
  /// In fr, this message translates to:
  /// **'Non connecté'**
  String get diagSignedOut;

  /// No description provided for @diagSessionReading.
  ///
  /// In fr, this message translates to:
  /// **'Lecture en cours'**
  String get diagSessionReading;

  /// No description provided for @diagLogSession.
  ///
  /// In fr, this message translates to:
  /// **'Identifiant du journal'**
  String get diagLogSession;

  /// No description provided for @diagCrashTitle.
  ///
  /// In fr, this message translates to:
  /// **'Arrêt brutal à la dernière utilisation'**
  String get diagCrashTitle;

  /// No description provided for @diagCrashWhen.
  ///
  /// In fr, this message translates to:
  /// **'{time} · {tag}'**
  String diagCrashWhen(String time, String tag);

  /// No description provided for @diagLogTitle.
  ///
  /// In fr, this message translates to:
  /// **'Journal'**
  String get diagLogTitle;

  /// No description provided for @diagLogCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune ligne} =1{1 ligne, la plus récente en haut} other{{count} lignes, les plus récentes en haut}}'**
  String diagLogCount(int count);

  /// No description provided for @diagSearch.
  ///
  /// In fr, this message translates to:
  /// **'Référence d\'erreur ou texte'**
  String get diagSearch;

  /// No description provided for @diagSearchNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucune ligne ne correspond.'**
  String get diagSearchNone;

  /// No description provided for @diagShare.
  ///
  /// In fr, this message translates to:
  /// **'Partager le journal'**
  String get diagShare;

  /// No description provided for @diagShareSubject.
  ///
  /// In fr, this message translates to:
  /// **'Journal de diagnostic Biclou'**
  String get diagShareSubject;

  /// No description provided for @diagShareFailed.
  ///
  /// In fr, this message translates to:
  /// **'Le journal n\'a pas pu être préparé.'**
  String get diagShareFailed;

  /// No description provided for @activityTitle.
  ///
  /// In fr, this message translates to:
  /// **'Activité'**
  String get activityTitle;

  /// No description provided for @activityStatsTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Statistiques'**
  String get activityStatsTooltip;

  /// No description provided for @activityTabTrips.
  ///
  /// In fr, this message translates to:
  /// **'Trajets'**
  String get activityTabTrips;

  /// No description provided for @activityTabInvoices.
  ///
  /// In fr, this message translates to:
  /// **'Factures'**
  String get activityTabInvoices;

  /// No description provided for @activityDueTitle.
  ///
  /// In fr, this message translates to:
  /// **'À régler sur la prochaine facture'**
  String get activityDueTitle;

  /// No description provided for @activityDueTrips.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 trajet payant} other{{count} trajets payants}}'**
  String activityDueTrips(int count);

  /// No description provided for @activityDueCard.
  ///
  /// In fr, this message translates to:
  /// **'prélevé sur la CB •••• {last4}'**
  String activityDueCard(String last4);

  /// No description provided for @activityChipPaid.
  ///
  /// In fr, this message translates to:
  /// **'Payé'**
  String get activityChipPaid;

  /// No description provided for @activityChipToPay.
  ///
  /// In fr, this message translates to:
  /// **'À régler'**
  String get activityChipToPay;

  /// No description provided for @activityChipInReview.
  ///
  /// In fr, this message translates to:
  /// **'En vérification'**
  String get activityChipInReview;

  /// No description provided for @activityChipIncluded.
  ///
  /// In fr, this message translates to:
  /// **'Inclus'**
  String get activityChipIncluded;

  /// No description provided for @activityEmptyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucun trajet'**
  String get activityEmptyTitle;

  /// No description provided for @activityEmptyBody.
  ///
  /// In fr, this message translates to:
  /// **'Vos trajets apparaîtront ici après votre première location.'**
  String get activityEmptyBody;

  /// No description provided for @activityFromCache.
  ///
  /// In fr, this message translates to:
  /// **'Dernier historique enregistré sur ce téléphone.'**
  String get activityFromCache;

  /// No description provided for @activityUndated.
  ///
  /// In fr, this message translates to:
  /// **'Sans date'**
  String get activityUndated;

  /// No description provided for @activityStationNumber.
  ///
  /// In fr, this message translates to:
  /// **'Station n° {number}'**
  String activityStationNumber(int number);

  /// No description provided for @activityBikeElectric.
  ///
  /// In fr, this message translates to:
  /// **'électrique'**
  String get activityBikeElectric;

  /// No description provided for @activityBikeMechanical.
  ///
  /// In fr, this message translates to:
  /// **'mécanique'**
  String get activityBikeMechanical;

  /// No description provided for @activityBikeUnknown.
  ///
  /// In fr, this message translates to:
  /// **'vélo'**
  String get activityBikeUnknown;

  /// No description provided for @activityTripTimes.
  ///
  /// In fr, this message translates to:
  /// **'{start} → {end}'**
  String activityTripTimes(String start, String end);

  /// No description provided for @activityTripRoute.
  ///
  /// In fr, this message translates to:
  /// **'{from} → {to}'**
  String activityTripRoute(String from, String to);

  /// No description provided for @activityTripTitle.
  ///
  /// In fr, this message translates to:
  /// **'{duration} · {bike}'**
  String activityTripTitle(String duration, String bike);

  /// No description provided for @activityHistoryEnd.
  ///
  /// In fr, this message translates to:
  /// **'Début de l\'historique. L\'opérateur garde environ 13 mois de trajets.'**
  String get activityHistoryEnd;

  /// No description provided for @activityLoadMore.
  ///
  /// In fr, this message translates to:
  /// **'Charger les trajets précédents'**
  String get activityLoadMore;

  /// No description provided for @activityTripDetailTitle.
  ///
  /// In fr, this message translates to:
  /// **'Trajet'**
  String get activityTripDetailTitle;

  /// No description provided for @activityStationHidden.
  ///
  /// In fr, this message translates to:
  /// **'Station non communiquée'**
  String get activityStationHidden;

  /// No description provided for @activityTripFrom.
  ///
  /// In fr, this message translates to:
  /// **'Départ'**
  String get activityTripFrom;

  /// No description provided for @activityTripTo.
  ///
  /// In fr, this message translates to:
  /// **'Arrivée'**
  String get activityTripTo;

  /// No description provided for @activityTripStripped.
  ///
  /// In fr, this message translates to:
  /// **'L\'opérateur retire les stations et le vélo des trajets au bout d\'une douzaine de jours.'**
  String get activityTripStripped;

  /// No description provided for @activityTripDuration.
  ///
  /// In fr, this message translates to:
  /// **'Durée'**
  String get activityTripDuration;

  /// No description provided for @activityBikeNumber.
  ///
  /// In fr, this message translates to:
  /// **'Vélo {type} n° {number}'**
  String activityBikeNumber(String type, int number);

  /// No description provided for @activityTripBike.
  ///
  /// In fr, this message translates to:
  /// **'Vélo'**
  String get activityTripBike;

  /// No description provided for @activityTripStraightLine.
  ///
  /// In fr, this message translates to:
  /// **'À vol d\'oiseau entre les deux stations'**
  String get activityTripStraightLine;

  /// No description provided for @activityTripCostUnknown.
  ///
  /// In fr, this message translates to:
  /// **'Montant non communiqué'**
  String get activityTripCostUnknown;

  /// No description provided for @activityTripCost.
  ///
  /// In fr, this message translates to:
  /// **'Coût'**
  String get activityTripCost;

  /// No description provided for @activityTripCostPrice.
  ///
  /// In fr, this message translates to:
  /// **'Prix du trajet : {price}'**
  String activityTripCostPrice(String price);

  /// No description provided for @activityTripCostDiscount.
  ///
  /// In fr, this message translates to:
  /// **'Prix du trajet : {price}, remise : {discount}'**
  String activityTripCostDiscount(String price, String discount);

  /// No description provided for @activityTripPoints.
  ///
  /// In fr, this message translates to:
  /// **'{earned} gagnés, {spent} dépensés'**
  String activityTripPoints(int earned, int spent);

  /// No description provided for @activityTripPointsLabel.
  ///
  /// In fr, this message translates to:
  /// **'Points fidélité'**
  String get activityTripPointsLabel;

  /// No description provided for @activityTripLitigious.
  ///
  /// In fr, this message translates to:
  /// **'Trajet en litige'**
  String get activityTripLitigious;

  /// No description provided for @activityTripReversed.
  ///
  /// In fr, this message translates to:
  /// **'Trajet annulé'**
  String get activityTripReversed;

  /// No description provided for @activityTripError.
  ///
  /// In fr, this message translates to:
  /// **'Trajet en erreur'**
  String get activityTripError;

  /// No description provided for @activityInvoicesEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune facture'**
  String get activityInvoicesEmpty;

  /// No description provided for @activityInvoicesEmptyBody.
  ///
  /// In fr, this message translates to:
  /// **'Les paiements et les reçus du compte apparaîtront ici.'**
  String get activityInvoicesEmptyBody;

  /// No description provided for @activityChargesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Paiements'**
  String get activityChargesTitle;

  /// No description provided for @activityBillDownload.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger la facture'**
  String get activityBillDownload;

  /// No description provided for @activityBillFile.
  ///
  /// In fr, this message translates to:
  /// **'facture-{date}.pdf'**
  String activityBillFile(String date);

  /// No description provided for @activityReceiptsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Reçus d\'abonnement'**
  String get activityReceiptsTitle;

  /// No description provided for @activityReceiptRow.
  ///
  /// In fr, this message translates to:
  /// **'Reçu de période'**
  String get activityReceiptRow;

  /// No description provided for @activityReceiptDownload.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger le reçu'**
  String get activityReceiptDownload;

  /// No description provided for @activityReceiptFile.
  ///
  /// In fr, this message translates to:
  /// **'recu-{date}.pdf'**
  String activityReceiptFile(String date);

  /// No description provided for @activityInvoicePurchase.
  ///
  /// In fr, this message translates to:
  /// **'Achat'**
  String get activityInvoicePurchase;

  /// No description provided for @activityInvoiceRenewal.
  ///
  /// In fr, this message translates to:
  /// **'Renouvellement'**
  String get activityInvoiceRenewal;

  /// No description provided for @activityInvoiceTrips.
  ///
  /// In fr, this message translates to:
  /// **'Trajets'**
  String get activityInvoiceTrips;

  /// No description provided for @activityInvoiceOther.
  ///
  /// In fr, this message translates to:
  /// **'Opération'**
  String get activityInvoiceOther;

  /// No description provided for @activityInvoiceOffer.
  ///
  /// In fr, this message translates to:
  /// **'{kind} · {offer}'**
  String activityInvoiceOffer(String kind, String offer);

  /// No description provided for @statsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Statistiques'**
  String get statsTitle;

  /// No description provided for @statsWeek.
  ///
  /// In fr, this message translates to:
  /// **'Semaine'**
  String get statsWeek;

  /// No description provided for @statsMonth.
  ///
  /// In fr, this message translates to:
  /// **'Mois'**
  String get statsMonth;

  /// No description provided for @statsYear.
  ///
  /// In fr, this message translates to:
  /// **'Année'**
  String get statsYear;

  /// No description provided for @statsPrevious.
  ///
  /// In fr, this message translates to:
  /// **'Période précédente'**
  String get statsPrevious;

  /// No description provided for @statsNext.
  ///
  /// In fr, this message translates to:
  /// **'Période suivante'**
  String get statsNext;

  /// No description provided for @statsWeekOf.
  ///
  /// In fr, this message translates to:
  /// **'Semaine du {date}'**
  String statsWeekOf(String date);

  /// No description provided for @statsTrips.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun trajet} =1{1 trajet} other{{count} trajets}}'**
  String statsTrips(int count);

  /// No description provided for @statsMechanical.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{0 mécanique} =1{1 mécanique} other{{count} mécaniques}}'**
  String statsMechanical(int count);

  /// No description provided for @statsElectric.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{0 électrique} =1{1 électrique} other{{count} électriques}}'**
  String statsElectric(int count);

  /// No description provided for @statsAverage.
  ///
  /// In fr, this message translates to:
  /// **'Temps moyen'**
  String get statsAverage;

  /// No description provided for @statsTotalTime.
  ///
  /// In fr, this message translates to:
  /// **'Temps cumulé'**
  String get statsTotalTime;

  /// No description provided for @statsDistance.
  ///
  /// In fr, this message translates to:
  /// **'Distance à vol d\'oiseau'**
  String get statsDistance;

  /// No description provided for @statsDistanceCount.
  ///
  /// In fr, this message translates to:
  /// **'{counted, plural, =0{Aucun trajet sur {total} avec ses stations} =1{1 trajet sur {total} avec ses stations} other{{counted} trajets sur {total} avec leurs stations}}'**
  String statsDistanceCount(int counted, int total);

  /// No description provided for @statsPoints.
  ///
  /// In fr, this message translates to:
  /// **'Points fidélité'**
  String get statsPoints;

  /// No description provided for @statsPointsValue.
  ///
  /// In fr, this message translates to:
  /// **'{points} pts'**
  String statsPointsValue(int points);

  /// No description provided for @statsEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun trajet sur cette période.'**
  String get statsEmpty;

  /// No description provided for @statsSourceNote.
  ///
  /// In fr, this message translates to:
  /// **'Trajets, temps et points : chiffres de l\'opérateur. Distance : ligne droite entre les stations de départ et d\'arrivée encore connues, calculée par Biclou. L\'opérateur ne fournit ni distance parcourue, ni CO2, ni calories.'**
  String get statsSourceNote;

  /// No description provided for @offersTitle.
  ///
  /// In fr, this message translates to:
  /// **'Offres'**
  String get offersTitle;

  /// No description provided for @offersYourPlan.
  ///
  /// In fr, this message translates to:
  /// **'Votre formule'**
  String get offersYourPlan;

  /// No description provided for @offersPlanActive.
  ///
  /// In fr, this message translates to:
  /// **'Active'**
  String get offersPlanActive;

  /// No description provided for @offersPlanUpcoming.
  ///
  /// In fr, this message translates to:
  /// **'À venir'**
  String get offersPlanUpcoming;

  /// No description provided for @offersPlanBlocked.
  ///
  /// In fr, this message translates to:
  /// **'Bloquée'**
  String get offersPlanBlocked;

  /// No description provided for @offersPlanEnded.
  ///
  /// In fr, this message translates to:
  /// **'Terminée'**
  String get offersPlanEnded;

  /// No description provided for @offersPlanUnknown.
  ///
  /// In fr, this message translates to:
  /// **'Formule'**
  String get offersPlanUnknown;

  /// No description provided for @offersDaysLeft.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{dernier jour} =1{encore 1 jour} other{encore {count} jours}}'**
  String offersDaysLeft(int count);

  /// No description provided for @offersContractRef.
  ///
  /// In fr, this message translates to:
  /// **'Contrat {ref}'**
  String offersContractRef(String ref);

  /// No description provided for @offersStatusBadgeWaiting.
  ///
  /// In fr, this message translates to:
  /// **'Carte en attente d\'association'**
  String get offersStatusBadgeWaiting;

  /// No description provided for @offersStatusBadgeTemporary.
  ///
  /// In fr, this message translates to:
  /// **'Carte associée provisoirement'**
  String get offersStatusBadgeTemporary;

  /// No description provided for @offersStatusNotValidYet.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore valide'**
  String get offersStatusNotValidYet;

  /// No description provided for @offersStatusIncompleteFile.
  ///
  /// In fr, this message translates to:
  /// **'Dossier incomplet : un justificatif est attendu'**
  String get offersStatusIncompleteFile;

  /// No description provided for @offersStatusAddressEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Adresse postale manquante'**
  String get offersStatusAddressEmpty;

  /// No description provided for @offersStatusBadgeOrder.
  ///
  /// In fr, this message translates to:
  /// **'Carte en cours de commande'**
  String get offersStatusBadgeOrder;

  /// No description provided for @offersStatusExpired.
  ///
  /// In fr, this message translates to:
  /// **'Expirée'**
  String get offersStatusExpired;

  /// No description provided for @offersStatusClosed.
  ///
  /// In fr, this message translates to:
  /// **'Clôturée'**
  String get offersStatusClosed;

  /// No description provided for @offersStatusOther.
  ///
  /// In fr, this message translates to:
  /// **'Formule bloquée par l\'opérateur'**
  String get offersStatusOther;

  /// No description provided for @offersNoPlan.
  ///
  /// In fr, this message translates to:
  /// **'Aucune formule en cours'**
  String get offersNoPlan;

  /// No description provided for @offersNoPlanBody.
  ///
  /// In fr, this message translates to:
  /// **'Les offres en vente sont listées ci-dessous.'**
  String get offersNoPlanBody;

  /// No description provided for @offersPaymentTitle.
  ///
  /// In fr, this message translates to:
  /// **'Moyen de paiement'**
  String get offersPaymentTitle;

  /// No description provided for @offersCardLabel.
  ///
  /// In fr, this message translates to:
  /// **'CB'**
  String get offersCardLabel;

  /// No description provided for @offersCardMasked.
  ///
  /// In fr, this message translates to:
  /// **'•••• {last4}'**
  String offersCardMasked(String last4);

  /// No description provided for @offersCardExpires.
  ///
  /// In fr, this message translates to:
  /// **'Expire le {date}'**
  String offersCardExpires(String date);

  /// No description provided for @offersCardNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucune carte enregistrée'**
  String get offersCardNone;

  /// No description provided for @offersCardInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Carte non valide'**
  String get offersCardInvalid;

  /// No description provided for @offersCardOther.
  ///
  /// In fr, this message translates to:
  /// **'Moyen de paiement enregistré'**
  String get offersCardOther;

  /// No description provided for @offersCardChange.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get offersCardChange;

  /// No description provided for @offersCardAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une carte'**
  String get offersCardAdd;

  /// No description provided for @offersPreAuth.
  ///
  /// In fr, this message translates to:
  /// **'Pré-autorisation demandée sur la carte : {amount}.'**
  String offersPreAuth(String amount);

  /// No description provided for @offersBalanceCredit.
  ///
  /// In fr, this message translates to:
  /// **'Crédit sur le compte : {amount}'**
  String offersBalanceCredit(String amount);

  /// No description provided for @offersSignInTitle.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous pour acheter'**
  String get offersSignInTitle;

  /// No description provided for @offersSignInToBuy.
  ///
  /// In fr, this message translates to:
  /// **'La connexion à votre compte {brand} permet d\'acheter et de suivre vos formules.'**
  String offersSignInToBuy(String brand);

  /// No description provided for @offersChange.
  ///
  /// In fr, this message translates to:
  /// **'Changer de formule'**
  String get offersChange;

  /// No description provided for @offersOnSale.
  ///
  /// In fr, this message translates to:
  /// **'Offres en vente'**
  String get offersOnSale;

  /// No description provided for @offersOther.
  ///
  /// In fr, this message translates to:
  /// **'Autres offres'**
  String get offersOther;

  /// No description provided for @offersYourOffer.
  ///
  /// In fr, this message translates to:
  /// **'Votre formule'**
  String get offersYourOffer;

  /// No description provided for @offersDetails.
  ///
  /// In fr, this message translates to:
  /// **'Détails'**
  String get offersDetails;

  /// No description provided for @offersEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune offre'**
  String get offersEmpty;

  /// No description provided for @offersEmptyBody.
  ///
  /// In fr, this message translates to:
  /// **'{brand} ne propose aucune offre dans l\'application pour le moment.'**
  String offersEmptyBody(String brand);

  /// No description provided for @offersHistory.
  ///
  /// In fr, this message translates to:
  /// **'Historique'**
  String get offersHistory;

  /// No description provided for @offersPeriod.
  ///
  /// In fr, this message translates to:
  /// **'du {start} au {end}'**
  String offersPeriod(String start, String end);

  /// No description provided for @offersPricePerMonth.
  ///
  /// In fr, this message translates to:
  /// **'{price} / mois'**
  String offersPricePerMonth(String price);

  /// No description provided for @offersPricePerTicket.
  ///
  /// In fr, this message translates to:
  /// **'{price} le ticket'**
  String offersPricePerTicket(String price);

  /// No description provided for @offersNotFound.
  ///
  /// In fr, this message translates to:
  /// **'Offre introuvable'**
  String get offersNotFound;

  /// No description provided for @offersConditions.
  ///
  /// In fr, this message translates to:
  /// **'Conditions'**
  String get offersConditions;

  /// No description provided for @offersDurationDays.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{Durée : 1 jour} other{Durée : {count} jours}}'**
  String offersDurationDays(int count);

  /// No description provided for @offersDurationMonths.
  ///
  /// In fr, this message translates to:
  /// **'Durée : {count} mois'**
  String offersDurationMonths(int count);

  /// No description provided for @offersTicketsMax.
  ///
  /// In fr, this message translates to:
  /// **'Jusqu\'à {count} tickets par achat'**
  String offersTicketsMax(int count);

  /// No description provided for @offersAgeRange.
  ///
  /// In fr, this message translates to:
  /// **'De {min} à {max} ans'**
  String offersAgeRange(int min, int max);

  /// No description provided for @offersAgeMin.
  ///
  /// In fr, this message translates to:
  /// **'À partir de {min} ans'**
  String offersAgeMin(int min);

  /// No description provided for @offersAgeMax.
  ///
  /// In fr, this message translates to:
  /// **'Jusqu\'à {max} ans'**
  String offersAgeMax(int max);

  /// No description provided for @offersRenewalAuto.
  ///
  /// In fr, this message translates to:
  /// **'Renouvellement automatique'**
  String get offersRenewalAuto;

  /// No description provided for @offersProofs.
  ///
  /// In fr, this message translates to:
  /// **'Justificatifs demandés'**
  String get offersProofs;

  /// No description provided for @offersOnSaleUntil.
  ///
  /// In fr, this message translates to:
  /// **'En vente jusqu\'au {date}'**
  String offersOnSaleUntil(String date);

  /// No description provided for @offersNotInApp.
  ///
  /// In fr, this message translates to:
  /// **'Achat sur le site de l\'opérateur'**
  String get offersNotInApp;

  /// No description provided for @offersNotInAppBody.
  ///
  /// In fr, this message translates to:
  /// **'Cette formule demande une adresse, des justificatifs ou l\'envoi d\'une carte. Elle s\'achète sur le site de {brand}.'**
  String offersNotInAppBody(String brand);

  /// No description provided for @offersOpenSite.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir le site de {brand}'**
  String offersOpenSite(String brand);

  /// No description provided for @offersIneligibleTitle.
  ///
  /// In fr, this message translates to:
  /// **'Offre fermée à votre compte'**
  String get offersIneligibleTitle;

  /// No description provided for @offersIneligibleAlready.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez déjà une formule valide de ce type.'**
  String get offersIneligibleAlready;

  /// No description provided for @offersIneligibleAge.
  ///
  /// In fr, this message translates to:
  /// **'Votre âge ne correspond pas aux conditions de l\'offre.'**
  String get offersIneligibleAge;

  /// No description provided for @offersIneligibleBattery.
  ///
  /// In fr, this message translates to:
  /// **'Votre compte ne remplit pas les conditions de cette offre.'**
  String get offersIneligibleBattery;

  /// No description provided for @offersIneligibleOther.
  ///
  /// In fr, this message translates to:
  /// **'Le serveur indique que cette offre n\'est pas ouverte à votre compte.'**
  String get offersIneligibleOther;

  /// No description provided for @offersUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Offre non proposée à votre compte'**
  String get offersUnavailable;

  /// No description provided for @offersUnavailableBody.
  ///
  /// In fr, this message translates to:
  /// **'{brand} ne la propose pas à votre compte dans l\'application.'**
  String offersUnavailableBody(String brand);

  /// No description provided for @payQuote.
  ///
  /// In fr, this message translates to:
  /// **'Calculer le prix'**
  String get payQuote;

  /// No description provided for @payTotal.
  ///
  /// In fr, this message translates to:
  /// **'Total'**
  String get payTotal;

  /// No description provided for @payReduction.
  ///
  /// In fr, this message translates to:
  /// **'Dont remise : {amount}'**
  String payReduction(String amount);

  /// No description provided for @payEndDate.
  ///
  /// In fr, this message translates to:
  /// **'Fin de validité : {when}'**
  String payEndDate(String when);

  /// No description provided for @payTickets.
  ///
  /// In fr, this message translates to:
  /// **'Nombre de tickets'**
  String get payTickets;

  /// No description provided for @payTicketsLess.
  ///
  /// In fr, this message translates to:
  /// **'Un ticket de moins'**
  String get payTicketsLess;

  /// No description provided for @payTicketsMore.
  ///
  /// In fr, this message translates to:
  /// **'Un ticket de plus'**
  String get payTicketsMore;

  /// No description provided for @payWithCard.
  ///
  /// In fr, this message translates to:
  /// **'Paiement par la CB •••• {last4}'**
  String payWithCard(String last4);

  /// No description provided for @payNeedsCard.
  ///
  /// In fr, this message translates to:
  /// **'Carte bancaire nécessaire'**
  String get payNeedsCard;

  /// No description provided for @payNeedsCardBody.
  ///
  /// In fr, this message translates to:
  /// **'La carte s\'enregistre sur la page sécurisée de Worldline, le prestataire de paiement de l\'opérateur.'**
  String get payNeedsCardBody;

  /// No description provided for @payTerms.
  ///
  /// In fr, this message translates to:
  /// **'J\'accepte les conditions générales d\'accès et d\'utilisation'**
  String get payTerms;

  /// No description provided for @payReadTerms.
  ///
  /// In fr, this message translates to:
  /// **'Lire'**
  String get payReadTerms;

  /// No description provided for @payTermsFile.
  ///
  /// In fr, this message translates to:
  /// **'conditions-generales.pdf'**
  String get payTermsFile;

  /// No description provided for @payConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Payer {amount}'**
  String payConfirm(String amount);

  /// No description provided for @payConfirmNoPrice.
  ///
  /// In fr, this message translates to:
  /// **'Payer'**
  String get payConfirmNoPrice;

  /// No description provided for @paySending.
  ///
  /// In fr, this message translates to:
  /// **'Paiement en cours'**
  String get paySending;

  /// No description provided for @paySendingBody.
  ///
  /// In fr, this message translates to:
  /// **'La demande est partie une fois. Elle ne sera pas renvoyée.'**
  String get paySendingBody;

  /// No description provided for @paySucceededTitle.
  ///
  /// In fr, this message translates to:
  /// **'Achat confirmé'**
  String get paySucceededTitle;

  /// No description provided for @paySucceededBody.
  ///
  /// In fr, this message translates to:
  /// **'La nouvelle formule apparaît dans l\'onglet Offres.'**
  String get paySucceededBody;

  /// No description provided for @payBack.
  ///
  /// In fr, this message translates to:
  /// **'Voir mes formules'**
  String get payBack;

  /// No description provided for @payVerifyingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Vérification de l\'achat'**
  String get payVerifyingTitle;

  /// No description provided for @payVerifyingBody.
  ///
  /// In fr, this message translates to:
  /// **'La réponse du serveur n\'est pas arrivée. Biclou relit vos paiements et vos formules pour savoir si l\'achat a eu lieu. La demande ne sera pas renvoyée.'**
  String get payVerifyingBody;

  /// No description provided for @payUnsettledTitle.
  ///
  /// In fr, this message translates to:
  /// **'Achat pas encore confirmé'**
  String get payUnsettledTitle;

  /// No description provided for @payUnsettledBody.
  ///
  /// In fr, this message translates to:
  /// **'Vos paiements et vos formules ne montrent pas encore cet achat. Une nouvelle lecture a lieu deux minutes après l\'envoi. Aucun autre achat n\'est possible avant son résultat.'**
  String get payUnsettledBody;

  /// No description provided for @payCheckAgain.
  ///
  /// In fr, this message translates to:
  /// **'Vérifier maintenant'**
  String get payCheckAgain;

  /// No description provided for @payRefutedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Achat non effectué'**
  String get payRefutedTitle;

  /// No description provided for @payRefutedBody.
  ///
  /// In fr, this message translates to:
  /// **'Vos paiements et vos formules ne montrent aucun achat. Vous pouvez réessayer.'**
  String get payRefutedBody;

  /// No description provided for @payPendingOther.
  ///
  /// In fr, this message translates to:
  /// **'Un achat précédent attend encore sa vérification. Aucun autre achat n\'est possible avant son résultat.'**
  String get payPendingOther;

  /// No description provided for @payCardTitle.
  ///
  /// In fr, this message translates to:
  /// **'Carte bancaire'**
  String get payCardTitle;

  /// No description provided for @payCardSecure.
  ///
  /// In fr, this message translates to:
  /// **'Page sécurisée de Worldline. Biclou n\'enregistre pas les numéros saisis.'**
  String get payCardSecure;

  /// No description provided for @payCardClose.
  ///
  /// In fr, this message translates to:
  /// **'Fermer la page de paiement'**
  String get payCardClose;

  /// No description provided for @payCardRegistered.
  ///
  /// In fr, this message translates to:
  /// **'Carte enregistrée.'**
  String get payCardRegistered;

  /// No description provided for @payCardCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Saisie annulée, aucune carte enregistrée.'**
  String get payCardCancelled;

  /// No description provided for @payCardUncertain.
  ///
  /// In fr, this message translates to:
  /// **'La réponse n\'est pas arrivée et la carte du compte n\'a pas encore changé. Tirez l\'écran vers le bas dans quelques instants pour la relire.'**
  String get payCardUncertain;

  /// No description provided for @payCardNoSite.
  ///
  /// In fr, this message translates to:
  /// **'Le site de l\'opérateur est inconnu : la carte ne peut pas être enregistrée ici.'**
  String get payCardNoSite;

  /// No description provided for @updateBannerTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mise à jour disponible · {version}'**
  String updateBannerTitle(String version);

  /// No description provided for @updateBannerBody.
  ///
  /// In fr, this message translates to:
  /// **'Touchez pour voir les nouveautés et installer'**
  String get updateBannerBody;

  /// No description provided for @updateBannerDismiss.
  ///
  /// In fr, this message translates to:
  /// **'Ignorer cette mise à jour'**
  String get updateBannerDismiss;

  /// No description provided for @updateSheetTitle.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle version disponible'**
  String get updateSheetTitle;

  /// No description provided for @updateSheetVersions.
  ///
  /// In fr, this message translates to:
  /// **'{current} → {latest}'**
  String updateSheetVersions(String current, String latest);

  /// No description provided for @updateSheetVersionsSize.
  ///
  /// In fr, this message translates to:
  /// **'{current} → {latest} · {size}'**
  String updateSheetVersionsSize(String current, String latest, String size);

  /// No description provided for @updateChangelogTitle.
  ///
  /// In fr, this message translates to:
  /// **'Dans cette version'**
  String get updateChangelogTitle;

  /// No description provided for @updateDownloadInstall.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger et installer'**
  String get updateDownloadInstall;

  /// No description provided for @updateInstallNow.
  ///
  /// In fr, this message translates to:
  /// **'Installer maintenant'**
  String get updateInstallNow;

  /// No description provided for @updateDownloading.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargement…'**
  String get updateDownloading;

  /// No description provided for @updateDownloadingProgress.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargement… {received} / {total}'**
  String updateDownloadingProgress(String received, String total);

  /// No description provided for @updateVerifying.
  ///
  /// In fr, this message translates to:
  /// **'Vérification du fichier…'**
  String get updateVerifying;

  /// No description provided for @updatePermissionNeeded.
  ///
  /// In fr, this message translates to:
  /// **'Autorisez Biclou à installer des applications dans les réglages Android, puis revenez ici.'**
  String get updatePermissionNeeded;

  /// No description provided for @updateOpenPermissionSettings.
  ///
  /// In fr, this message translates to:
  /// **'Autoriser l\'installation'**
  String get updateOpenPermissionSettings;

  /// No description provided for @updateLater.
  ///
  /// In fr, this message translates to:
  /// **'Plus tard'**
  String get updateLater;

  /// No description provided for @updateOpenGitHub.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir sur GitHub'**
  String get updateOpenGitHub;

  /// No description provided for @updateOpenStore.
  ///
  /// In fr, this message translates to:
  /// **'Mettre à jour sur {store}'**
  String updateOpenStore(String store);

  /// No description provided for @updateStoreGooglePlay.
  ///
  /// In fr, this message translates to:
  /// **'Google Play'**
  String get updateStoreGooglePlay;

  /// No description provided for @updateStoreAppStore.
  ///
  /// In fr, this message translates to:
  /// **'l\'App Store'**
  String get updateStoreAppStore;

  /// No description provided for @updateReadyHint.
  ///
  /// In fr, this message translates to:
  /// **'Si la fenêtre d\'installation s\'est fermée, touchez le bouton pour la rouvrir.'**
  String get updateReadyHint;

  /// No description provided for @updateSettingsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mise à jour'**
  String get updateSettingsTitle;

  /// No description provided for @updateSettingsCheck.
  ///
  /// In fr, this message translates to:
  /// **'Vérifier sur GitHub'**
  String get updateSettingsCheck;

  /// No description provided for @updateSettingsCheckStore.
  ///
  /// In fr, this message translates to:
  /// **'Vérifier sur {store}'**
  String updateSettingsCheckStore(String store);

  /// No description provided for @updateSettingsChecking.
  ///
  /// In fr, this message translates to:
  /// **'Vérification…'**
  String get updateSettingsChecking;

  /// No description provided for @updateSettingsUpToDate.
  ///
  /// In fr, this message translates to:
  /// **'À jour ({version})'**
  String updateSettingsUpToDate(String version);

  /// No description provided for @updateSettingsAvailable.
  ///
  /// In fr, this message translates to:
  /// **'Version {version} disponible'**
  String updateSettingsAvailable(String version);

  /// No description provided for @updateUpToDateSnack.
  ///
  /// In fr, this message translates to:
  /// **'Biclou {version} est déjà à jour.'**
  String updateUpToDateSnack(String version);

  /// No description provided for @updateErrorChecksumTitle.
  ///
  /// In fr, this message translates to:
  /// **'Fichier corrompu'**
  String get updateErrorChecksumTitle;

  /// No description provided for @updateErrorChecksumBody.
  ///
  /// In fr, this message translates to:
  /// **'L\'empreinte du fichier téléchargé ne correspond pas à la version publiée. Réessayez ou téléchargez l\'APK sur GitHub.'**
  String get updateErrorChecksumBody;

  /// No description provided for @updateErrorSignatureTitle.
  ///
  /// In fr, this message translates to:
  /// **'Signature incompatible'**
  String get updateErrorSignatureTitle;

  /// No description provided for @updateErrorSignatureBody.
  ///
  /// In fr, this message translates to:
  /// **'La signature de cet APK ne correspond pas à l\'application installée. Téléchargez la mise à jour depuis votre source habituelle.'**
  String get updateErrorSignatureBody;

  /// No description provided for @updateErrorTruncatedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargement incomplet'**
  String get updateErrorTruncatedTitle;

  /// No description provided for @updateErrorTruncatedBody.
  ///
  /// In fr, this message translates to:
  /// **'Le téléchargement s\'est interrompu avant la fin. Réessayez avec une connexion stable.'**
  String get updateErrorTruncatedBody;
}

class _L10nDelegate extends LocalizationsDelegate<L10n> {
  const _L10nDelegate();

  @override
  Future<L10n> load(Locale locale) {
    return SynchronousFuture<L10n>(lookupL10n(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_L10nDelegate old) => false;
}

L10n lookupL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'fr':
      return L10nFr();
  }

  throw FlutterError(
    'L10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
