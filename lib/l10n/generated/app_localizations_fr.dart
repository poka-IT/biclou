// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class L10nFr extends L10n {
  L10nFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'Biclou';

  @override
  String get navMap => 'Carte';

  @override
  String get navActivity => 'Activité';

  @override
  String get navOffers => 'Offres';

  @override
  String get navAccount => 'Compte';

  @override
  String get retry => 'Réessayer';

  @override
  String get cancel => 'Annuler';

  @override
  String get close => 'Fermer';

  @override
  String get ok => 'OK';

  @override
  String get signIn => 'Se connecter';

  @override
  String get signOut => 'Se déconnecter';

  @override
  String get refresh => 'Actualiser';

  @override
  String get copy => 'Copier';

  @override
  String get copied => 'Copié';

  @override
  String get share => 'Partager';

  @override
  String get loading => 'Chargement…';

  @override
  String errorRef(String ref) {
    return 'Réf. $ref';
  }

  @override
  String get failOfflineTitle => 'Pas de connexion';

  @override
  String get failOfflineBody =>
      'Le téléphone n\'arrive pas à joindre internet. Vérifiez le Wi-Fi ou les données mobiles.';

  @override
  String get failConnectionLostTitle => 'Connexion interrompue';

  @override
  String failConnectionLostBody(String brand) {
    return 'La connexion avec $brand s\'est coupée pendant l\'échange. Réessayez.';
  }

  @override
  String get failTimeoutTitle => 'Le service répond trop lentement';

  @override
  String failTimeoutBody(String brand) {
    return '$brand met trop de temps à répondre. Réessayez dans un instant.';
  }

  @override
  String get failInsecureTitle => 'Connexion interceptée';

  @override
  String get failInsecureBody =>
      'La connexion sécurisée au service a échoué. Sur un Wi-Fi public, validez d\'abord le portail du réseau ou passez en données mobiles. Vérifiez aussi l\'heure du téléphone.';

  @override
  String get failPortalTitle => 'Wi-Fi à valider';

  @override
  String get failPortalBody =>
      'Le réseau Wi-Fi demande une connexion avant d\'accéder à internet. Ouvrez le navigateur pour la valider ou passez en données mobiles.';

  @override
  String failServiceDownTitle(String brand) {
    return '$brand ne répond pas';
  }

  @override
  String get failServiceDownBody =>
      'Votre connexion fonctionne, les serveurs du service sont en panne ou surchargés. Réessayez dans quelques minutes.';

  @override
  String failServerErrorTitle(String brand) {
    return '$brand a renvoyé une erreur';
  }

  @override
  String get failServerErrorBody =>
      'La demande lui est parvenue et ses serveurs ont répondu par une erreur interne. Réessayez plus tard.';

  @override
  String failMaintenanceTitle(String brand) {
    return '$brand en maintenance';
  }

  @override
  String get failMaintenanceBody =>
      'Le service est en maintenance. La carte reste consultable ; les locations depuis l\'application peuvent être bloquées. Les bornes acceptent toujours les cartes et tickets.';

  @override
  String get failRateLimitedTitle => 'Trop de demandes';

  @override
  String get failRateLimitedBody =>
      'Le service limite le nombre de demandes. Patientez une à deux minutes avant de réessayer.';

  @override
  String get failSessionTitle => 'Session expirée';

  @override
  String get failSessionBody => 'Reconnectez-vous pour continuer.';

  @override
  String get failForbiddenTitle => 'Accès refusé';

  @override
  String get failForbiddenBody => 'Le service a refusé cette demande.';

  @override
  String get failNotFoundTitle => 'Introuvable';

  @override
  String get failNotFoundBody => 'Cet élément n\'existe plus sur le service.';

  @override
  String get failBusinessTitle => 'Demande refusée';

  @override
  String get failBusinessBody => 'Le service a refusé la demande.';

  @override
  String failBusinessBodyWithReason(String reason) {
    return 'Le service a refusé la demande : $reason';
  }

  @override
  String get failUncertainTitle => 'Réponse non reçue';

  @override
  String get failUncertainBody =>
      'La demande est partie mais la réponse n\'est pas arrivée. Biclou vérifie auprès du service ce qui s\'est passé.';

  @override
  String get failBadResponseTitle => 'Réponse illisible';

  @override
  String get failBadResponseBody =>
      'Le service a envoyé une réponse que Biclou ne sait pas lire. L\'incident est noté dans le journal de diagnostic.';

  @override
  String get failLocationTitle => 'Position indisponible';

  @override
  String get failLocationBody => 'Activez la localisation et autorisez Biclou à l\'utiliser.';

  @override
  String get failCancelledTitle => 'Annulé';

  @override
  String get failCancelledBody => 'L\'opération a été annulée.';

  @override
  String get failUnexpectedTitle => 'Erreur inattendue';

  @override
  String get failUnexpectedBody =>
      'Un problème est survenu dans Biclou. Il est noté dans le journal de diagnostic.';

  @override
  String get errMaxBikesTitle => 'Location déjà en cours';

  @override
  String get errMaxBikesBody => 'Vous avez déjà un vélo. Rendez-le avant d\'en prendre un autre.';

  @override
  String get errRentTimeLimitTitle => 'Location bloquée';

  @override
  String get errRentTimeLimitBody =>
      'Votre compte ne peut pas louer pour le moment : une limite de durée de location est atteinte. Le service client peut vous renseigner.';

  @override
  String get errInsufficientRightTitle => 'Abonnement insuffisant';

  @override
  String get errInsufficientRightBody =>
      'Votre abonnement ou ticket ne permet pas cette location. Vérifiez qu\'il est actif et valable pour ce type de vélo.';

  @override
  String get errPaymentModeTitle => 'Moyen de paiement à mettre à jour';

  @override
  String get errPaymentModeBody =>
      'Votre carte bancaire n\'est plus valide. Enregistrez-en une nouvelle pour louer.';

  @override
  String get errNoReleaseTitle => 'Vélo non libéré';

  @override
  String get errNoReleaseBody => 'La borne n\'a pas libéré ce vélo. Choisissez-en un autre.';

  @override
  String get errCreditTitle => 'Crédit insuffisant';

  @override
  String get errCreditBody =>
      'Votre crédit est épuisé ou votre ticket a déjà servi. Achetez un ticket ou rechargez votre compte.';

  @override
  String get errReleasePendingTitle => 'Libération déjà demandée';

  @override
  String get errReleasePendingBody =>
      'Une libération est déjà en cours sur votre compte. Attendez une minute avant de réessayer.';

  @override
  String get errBookedElsewhereTitle => 'Réservation en cours';

  @override
  String get errBookedElsewhereBody =>
      'Vous avez déjà réservé un autre vélo. Prenez celui-là ou attendez la fin de la réservation.';

  @override
  String get errBikeReservedTitle => 'Vélo déjà réservé';

  @override
  String get errBikeReservedBody => 'Quelqu\'un vient de réserver ce vélo. Choisissez-en un autre.';

  @override
  String get errBookingRefusedTitle => 'Réservation impossible';

  @override
  String get errBookingRefusedBody =>
      'Votre compte ne peut pas réserver pour le moment (abonnement ou points insuffisants).';

  @override
  String get errBadLogonTitle => 'Identifiants incorrects';

  @override
  String get errBadLogonBody => 'L\'adresse e-mail ou le code ne correspond pas.';

  @override
  String get errEmailUsedTitle => 'Adresse déjà utilisée';

  @override
  String get errEmailUsedBody => 'Un compte existe déjà avec cette adresse e-mail.';

  @override
  String get errPhoneInvalidTitle => 'Numéro invalide';

  @override
  String get errPhoneInvalidBody => 'Le numéro de téléphone n\'est pas accepté.';

  @override
  String get errCardRejectedTitle => 'Carte refusée';

  @override
  String get errCardRejectedBody => 'La carte n\'a pas été acceptée. Essayez une autre carte.';

  @override
  String get errPreAuthTitle => 'Pré-autorisation refusée';

  @override
  String get errPreAuthBody => 'La banque a refusé la pré-autorisation de la caution.';

  @override
  String get errCheckoutMissingTitle => 'Saisie de carte interrompue';

  @override
  String get errCheckoutMissingBody => 'Aucune carte n\'a été enregistrée. Recommencez la saisie.';

  @override
  String get errPaymentFailedTitle => 'Paiement échoué';

  @override
  String get errPaymentFailedBody =>
      'Le paiement n\'a pas abouti. Aucune somme n\'a été prélevée par Biclou.';

  @override
  String healthOffline(String time) {
    return 'Hors connexion. Disponibilités du $time.';
  }

  @override
  String healthServiceDown(String brand, String time) {
    return '$brand ne répond pas. Disponibilités du $time.';
  }

  @override
  String healthStale(String time) {
    return 'Disponibilités du $time, mise à jour en attente.';
  }

  @override
  String healthMaintenance(String brand) {
    return '$brand est en maintenance : les locations depuis l\'application peuvent échouer.';
  }

  @override
  String healthDegraded(int offline, int closed) {
    String _temp0 = intl.Intl.pluralLogic(
      offline,
      locale: localeName,
      other: '$offline stations ne communiquent plus',
      one: '1 station ne communique plus',
    );
    String _temp1 = intl.Intl.pluralLogic(
      closed,
      locale: localeName,
      other: '$closed sont fermées',
      one: '1 est fermée',
    );
    return 'Réseau perturbé : $_temp0, $_temp1.';
  }

  @override
  String healthDegradedOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Réseau perturbé : $count stations ne communiquent plus.',
      one: 'Réseau perturbé : 1 station ne communique plus.',
    );
    return '$_temp0';
  }

  @override
  String healthDegradedClosed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Réseau perturbé : $count stations sont fermées.',
      one: 'Réseau perturbé : 1 station est fermée.',
    );
    return '$_temp0';
  }

  @override
  String healthNoService(String brand) {
    return 'Aucune station en service sur le réseau $brand.';
  }

  @override
  String get healthCached => 'Dernières données connues, actualisation…';

  @override
  String get healthTitle => 'État du service';

  @override
  String healthStationsOk(int count) {
    return '$count stations en service';
  }

  @override
  String healthStationsOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stations hors ligne (déverrouillage par l\'application impossible)',
      one: '1 station hors ligne (déverrouillage par l\'application impossible)',
      zero: 'Aucune station hors ligne',
    );
    return '$_temp0';
  }

  @override
  String healthStationsClosed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stations fermées ou en maintenance',
      one: '1 station fermée ou en maintenance',
      zero: 'Aucune station fermée',
    );
    return '$_temp0';
  }

  @override
  String healthLastUpdate(String time) {
    return 'Dernière mise à jour : $time';
  }

  @override
  String get mapSearchTitle => 'Où allez-vous ?';

  @override
  String get mapSearchSubtitle => 'Vélo au départ, place à l\'arrivée';

  @override
  String get newsTitle => 'Actualités';

  @override
  String get locateMe => 'Ma position';

  @override
  String get filterBikes => 'Vélos';

  @override
  String get filterElectric => 'Électriques';

  @override
  String get filterDocks => 'Places';

  @override
  String get filterTerminal => 'Terminal CB';

  @override
  String get nearestStation => 'Station la plus proche';

  @override
  String get mapCreditCarto => '© OpenStreetMap © CARTO';

  @override
  String get mapCreditEsri => '© Esri, HERE, Garmin, OpenStreetMap';

  @override
  String get mapCreditSources => 'Sources de la carte';

  @override
  String get mapCreditOsm => 'Données © les contributeurs d\'OpenStreetMap, sous licence ODbL';

  @override
  String get mapCreditCartoTiles => 'Fond de carte © CARTO';

  @override
  String mapBikesPeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vélos à la borne',
      one: '1 vélo à la borne',
      zero: 'Aucun vélo à la borne',
    );
    return '$_temp0';
  }

  @override
  String get mapBikesShow => 'Voir la liste';

  @override
  String get mapBikesHide => 'Replier';

  @override
  String get mapDockTitle => 'Où déposer le vélo';

  @override
  String get mapDockNearest => 'Station la plus proche';

  @override
  String get mapDockArriving => 'Vous arrivez';

  @override
  String get mapDockNearestFree => 'La plus proche avec une place';

  @override
  String mapDockRide(String time, String distance) {
    return '$time à vélo · $distance';
  }

  @override
  String get mapDockFull => 'Complète';

  @override
  String get mapDockClosed => 'Ne prend pas de vélo';

  @override
  String get mapDockTight => 'Peut se remplir avant votre arrivée';

  @override
  String get mapDockNone =>
      'Aucune place libre dans les stations connues. Elles se mettent à jour toutes les 20 secondes.';

  @override
  String get mapDockNoFix =>
      'Position inconnue : activez la localisation pour voir la station la plus proche.';

  @override
  String get mapDockSetDestination => 'Choisir une destination';

  @override
  String mapDockPlanned(String name) {
    return 'Arrivée prévue · $name';
  }

  @override
  String get mapDockOpenRide => 'Voir le trajet';

  @override
  String get mapFollow => 'Suivre ma position';

  @override
  String walkChip(String time, String distance) {
    return '$time · $distance';
  }

  @override
  String stationNumber(int number) {
    return 'N° $number';
  }

  @override
  String stationNumberAddress(int number, String address) {
    return 'N° $number · $address';
  }

  @override
  String get releaseBike => 'Libérer un vélo';

  @override
  String get releaseBikeShort => 'Libérer';

  @override
  String get goThere => 'Y aller';

  @override
  String get stationClosed => 'Station fermée';

  @override
  String get stationMaintenance => 'Station en maintenance';

  @override
  String get stationOffline => 'Station hors ligne : chiffres incertains';

  @override
  String stationOfflineSince(String ago) {
    return 'Hors ligne, dernier signal $ago';
  }

  @override
  String get stationNoRent => 'Location suspendue ici';

  @override
  String get stationNoReturn => 'Retour impossible ici';

  @override
  String get stationBonus => 'Station bonus : points au retour';

  @override
  String get stationOverflow => 'Accepte des vélos en surplus';

  @override
  String get stationTerminal => 'Terminal carte bancaire';

  @override
  String get bikesEmpty => 'Aucun vélo disponible à cette station.';

  @override
  String get bikesStale => 'Liste non actualisée, nouvel essai en cours.';

  @override
  String get bikeNoReview => 'Pas encore d\'avis';

  @override
  String bikeReviews(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count avis',
      one: '1 avis',
    );
    return '$_temp0';
  }

  @override
  String bikeReviewsLast(int count, String ago) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count avis',
      one: '1 avis',
    );
    return '$_temp0 · dernier $ago';
  }

  @override
  String standNumber(int number) {
    return 'Borne $number';
  }

  @override
  String bikeNumber(int number) {
    return 'Vélo $number';
  }

  @override
  String get bikeReserved => 'Réservé';

  @override
  String get bikeRecommended => 'Conseillé';

  @override
  String get bikeChecked => 'Révisé';

  @override
  String get bikeSwipeRelease => 'Libérer';

  @override
  String get bikeSwipeBook => 'Réserver';

  @override
  String bikeActions(int number) {
    return 'Actions du vélo $number';
  }

  @override
  String get bikeActionRelease => 'Libérer ce vélo';

  @override
  String get bikeActionReleaseHint => 'Ou glissez-le vers la droite';

  @override
  String get bikeActionBook => 'Réserver ce vélo';

  @override
  String bikeActionBookHint(int points) {
    return '$points pts · ou glissez-le vers la gauche';
  }

  @override
  String get batteryLow => 'Batterie faible';

  @override
  String get locating => 'Recherche de votre position…';

  @override
  String get noNearbyStation => 'Aucune station utilisable près de vous';

  @override
  String get tapStationHint =>
      'Touchez une station sur la carte pour voir ses vélos et ses places.';

  @override
  String get noLocationTitle => 'Position inconnue';

  @override
  String get noLocationBody =>
      'Activez la localisation pour voir la station la plus proche. Vous pouvez aussi toucher une station sur la carte.';

  @override
  String get enableLocation => 'Activer la localisation';

  @override
  String get cityTitle => 'Votre ville';

  @override
  String get cityIntro =>
      'Biclou fonctionne avec les vélos en libre-service JCDecaux de ces villes.';

  @override
  String get cityUseLocation => 'Utiliser ma position';

  @override
  String get cityNoneNearby =>
      'Aucun service compatible à moins de 40 km. Choisissez une ville dans la liste.';

  @override
  String get cityLocateFailed =>
      'Position introuvable pour le moment. Choisissez une ville dans la liste.';

  @override
  String get cityMapOnly => 'carte seulement';

  @override
  String get citySignedIn => 'connecté';

  @override
  String get errReleaseAbortedTitle => 'Libération annulée';

  @override
  String get errReleaseAbortedBody =>
      'La borne a annulé la libération. Le vélo reste attaché et rien n\'est facturé. Vous pouvez réessayer.';

  @override
  String get errReleaseRefusedTitle => 'Libération refusée';

  @override
  String get errReleaseRefusedBody =>
      'La borne n\'a pas libéré ce vélo. Essayez un autre vélo de la station.';

  @override
  String get errReleaseNoBikeTitle => 'Aucun vélo à cette borne';

  @override
  String get errReleaseNoBikeBody =>
      'La borne ne détecte pas de vélo. Vérifiez le numéro de borne ou choisissez un autre vélo.';

  @override
  String get errReleaseTimeoutTitle => 'La borne ne répond pas';

  @override
  String get errReleaseTimeoutBody =>
      'Nous vérifions si le vélo a été libéré. Ne relancez pas la libération tant que la vérification n\'est pas finie.';

  @override
  String get errTooManyAttemptsTitle => 'Trop de tentatives';

  @override
  String get errTooManyAttemptsBody =>
      'Le compte est bloqué un moment après plusieurs codes erronés. Réessayez dans quelques minutes.';

  @override
  String get errEmailNotVerifiedTitle => 'Adresse e-mail à confirmer';

  @override
  String get errEmailNotVerifiedBody =>
      'Ouvrez le lien reçu par e-mail pour activer votre compte, puis reconnectez-vous.';

  @override
  String get errProfileInvalidTitle => 'Profil refusé';

  @override
  String get errProfileInvalidBody =>
      'Le service a refusé une des valeurs. Vérifiez le numéro de téléphone et l\'adresse.';

  @override
  String get errRewardsInsufficientTitle => 'Points insuffisants';

  @override
  String get errRewardsInsufficientBody => 'Vous n\'avez pas assez de points pour cette action.';

  @override
  String get errRewardsLockedTitle => 'Points indisponibles';

  @override
  String get errRewardsLockedBody =>
      'Votre compte de points est inactif. Le service client peut le réactiver.';

  @override
  String get errRewardsNoSubscriptionTitle => 'Abonnement nécessaire';

  @override
  String get errRewardsNoSubscriptionBody => 'Les points demandent un abonnement en cours.';

  @override
  String get errSponsorNoSubscriptionTitle => 'Parrainage impossible';

  @override
  String get errSponsorNoSubscriptionBody => 'Le parrainage est réservé aux abonnements annuels.';

  @override
  String get errSponsorAlreadySubscribedTitle => 'Parrainage impossible';

  @override
  String get errSponsorAlreadySubscribedBody => 'Cette personne a déjà un abonnement annuel.';

  @override
  String get errCardNotFoundTitle => 'Carte inconnue';

  @override
  String get errCardNotFoundBody => 'Ce numéro de carte n\'est pas reconnu par le service.';

  @override
  String get signInRequiredTitle => 'Connexion nécessaire';

  @override
  String signInRequiredBody(String brand) {
    return 'Connectez-vous avec votre compte $brand pour continuer.';
  }

  @override
  String get planBack => 'Retour';

  @override
  String get planOriginLabel => 'Départ';

  @override
  String get planDestinationLabel => 'Arrivée';

  @override
  String get planMyPosition => 'Ma position';

  @override
  String planMyPositionNear(String station) {
    return 'Ma position · près de $station';
  }

  @override
  String get planMapPoint => 'Point sur la carte';

  @override
  String planMapPointNear(String station) {
    return 'Point sur la carte · près de $station';
  }

  @override
  String get planOriginHint => 'D\'où partez-vous ?';

  @override
  String get planDestinationHint => 'Adresse, lieu ou station';

  @override
  String get planClear => 'Effacer';

  @override
  String get planSwap => 'Inverser départ et arrivée';

  @override
  String get planUseMyPosition => 'Partir de ma position';

  @override
  String get planBikeChoice => 'Type de vélo';

  @override
  String get planBikeAny => 'Tous';

  @override
  String get planBikeMechanical => 'Mécanique';

  @override
  String get planBikeElectric => 'Électrique';

  @override
  String get planFavorites => 'Stations favorites';

  @override
  String get planRecents => 'Récents';

  @override
  String get planForget => 'Retirer des récents';

  @override
  String get planStations => 'Stations';

  @override
  String get planPlaces => 'Adresses et lieux';

  @override
  String get planPlacesCredit => 'Adresses © OpenStreetMap, recherche Photon par komoot';

  @override
  String get planSearching => 'Recherche…';

  @override
  String planNoResult(String query) {
    return 'Aucun résultat pour « $query »';
  }

  @override
  String get planSearchService => 'La recherche d\'adresses';

  @override
  String get planEmptyTitle => 'Où voulez-vous aller ?';

  @override
  String get planEmptyBody =>
      'Cherchez une adresse, un lieu ou une station. Biclou choisit une station de départ avec des vélos et une station d\'arrivée avec des places.';

  @override
  String get planPressMapHint => 'Ou appuyez longuement sur la carte, à l\'endroit où vous allez.';

  @override
  String planDetailDistance(String detail, String distance) {
    return '$detail · $distance';
  }

  @override
  String planStationCounts(int mechanical, int electrical, int docks) {
    return '$mechanical mécaniques, $electrical électriques, $docks places';
  }

  @override
  String get planRouteTitle => 'Votre trajet';

  @override
  String get planMapLabel =>
      'Carte du trajet : votre position, la station de départ, la station d\'arrivée et la destination';

  @override
  String get planFixTheMap => 'Corriger la carte';

  @override
  String planMapCredits(String base) {
    return '$base · itinéraires OSRM (FOSSGIS)';
  }

  @override
  String planArrivalAt(String time) {
    return 'arrivée $time';
  }

  @override
  String planWalk(String time, String distance) {
    return '$time à pied · $distance';
  }

  @override
  String planWalkFaster(String time) {
    return 'À pied, c\'est aussi rapide : $time';
  }

  @override
  String get planTakeLabel => 'Prendre un vélo';

  @override
  String get planDropLabel => 'Déposer le vélo';

  @override
  String planOtherStations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count autres stations proches',
      one: 'Une autre station proche',
    );
    return '$_temp0';
  }

  @override
  String planRidersLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vélos, pour vous et vos amis',
      one: '1 vélo',
    );
    return '$_temp0';
  }

  @override
  String get planRidersLess => 'Un vélo de moins';

  @override
  String get planRidersMore => 'Un vélo de plus, pour un ami';

  @override
  String get planTightBikes => 'Peu de vélos : ils peuvent être pris ou en panne';

  @override
  String get planTightDocks => 'Peu de places : elles peuvent être prises avant vous';

  @override
  String get planChooseBike => 'Choisir mon vélo';

  @override
  String planChooseBikes(int count) {
    return 'Choisir nos $count vélos';
  }

  @override
  String planBikesCaption(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vélos',
      one: 'vélo',
      zero: 'vélo',
    );
    return '$_temp0';
  }

  @override
  String planElectricCaption(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'électriques',
      one: 'électrique',
      zero: 'électrique',
    );
    return '$_temp0';
  }

  @override
  String planMechanicalCaption(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'mécaniques',
      one: 'mécanique',
      zero: 'mécanique',
    );
    return '$_temp0';
  }

  @override
  String planDocksCaption(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'places',
      one: 'place',
      zero: 'place',
    );
    return '$_temp0';
  }

  @override
  String planNoBikesTitle(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'electric': 'Aucun vélo électrique près du départ',
      'mechanical': 'Aucun vélo mécanique près du départ',
      'other': 'Aucun vélo près du départ',
    });
    return '$_temp0';
  }

  @override
  String planNoBikesGroupTitle(int count) {
    return 'Aucune station proche n\'a $count vélos';
  }

  @override
  String get planNoBikesBody => 'Le trajet se met à jour dès que des vélos arrivent.';

  @override
  String get planNoBikesOtherKind => 'Essayer avec un autre vélo';

  @override
  String get planNoDocksTitle => 'Aucune place libre près de l\'arrivée';

  @override
  String planNoDocksGroupTitle(int count) {
    return 'Aucune station proche n\'a $count places libres';
  }

  @override
  String get planNoDocksBody => 'Le trajet se met à jour dès que des places se libèrent.';

  @override
  String get planGoHint =>
      'Garde la station d\'arrivée en mémoire et ouvre l\'écran de location de la station de départ';

  @override
  String planDataAge(String time) {
    return 'Disponibilités du $time';
  }

  @override
  String get planLoadingStations => 'Chargement des stations…';

  @override
  String get newsActive => 'Fermetures en cours';

  @override
  String get newsUpcoming => 'Fermetures annoncées';

  @override
  String get newsFeed => 'Nouvelles du service';

  @override
  String get newsNoClosings => 'Aucune fermeture de station annoncée.';

  @override
  String get newsNoNews => 'Aucune nouvelle pour le moment.';

  @override
  String get newsUrgent => 'Important';

  @override
  String get newsWorks => 'Travaux';

  @override
  String get newsDamage => 'Station dégradée';

  @override
  String get newsClosing => 'Fermeture';

  @override
  String newsStations(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Stations',
      one: 'Station',
    );
    return '$_temp0 : $names';
  }

  @override
  String newsDateTime(String day, String time) {
    return '$day à $time';
  }

  @override
  String newsPeriod(String start, String end) {
    return 'Du $start au $end';
  }

  @override
  String newsUntil(String end) {
    return 'Jusqu\'au $end';
  }

  @override
  String newsSince(String start) {
    return 'Depuis le $start, sans date de fin';
  }

  @override
  String newsFrom(String start) {
    return 'À partir du $start';
  }

  @override
  String get newsOpenEnded => 'Sans date de fin annoncée';

  @override
  String get newsReadMore => 'Lire la suite';

  @override
  String get unlockTitle => 'Libérer un vélo';

  @override
  String get unlockStand => 'Borne';

  @override
  String get unlockMechanical => 'Mécanique';

  @override
  String get unlockElectric => 'Électrique';

  @override
  String unlockBattery(int percent) {
    return 'Batterie $percent %';
  }

  @override
  String unlockStars(int stars) {
    return '$stars sur 3';
  }

  @override
  String get unlockChangeBike => 'Changer de vélo';

  @override
  String get unlockChooseTitle => 'Choisissez votre vélo';

  @override
  String get unlockPickFirst => 'Choisissez d\'abord un vélo';

  @override
  String unlockOtherKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'electric': 'Aucun vélo électrique libre ici : celui-ci est mécanique.',
      'mechanical': 'Aucun vélo mécanique libre ici : celui-ci est électrique.',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get unlockBikeGone =>
      'Ce vélo n\'est plus disponible à cette station. Choisissez-en un autre.';

  @override
  String get unlockNoStation => 'Station introuvable dans les données du service.';

  @override
  String get unlockSwipe => 'Glissez pour libérer';

  @override
  String get unlockSending => 'Demande envoyée à la borne…';

  @override
  String unlockWith(String name) {
    return 'Avec $name';
  }

  @override
  String unlockValidUntil(String date) {
    return 'Valable jusqu\'au $date';
  }

  @override
  String get unlockChange => 'Changer';

  @override
  String get unlockPickSubscription => 'Abonnement ou ticket à utiliser';

  @override
  String unlockPlanLongTerm(String ref) {
    return 'Abonnement $ref';
  }

  @override
  String unlockPlanTicket(String ref) {
    return 'Ticket $ref';
  }

  @override
  String get unlockFriendTitle => 'Vélo de votre ami';

  @override
  String unlockFriendsAfter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count autres vélos d\'amis',
      one: '1 autre vélo d\'ami',
    );
    return 'Ensuite : $_temp0';
  }

  @override
  String get unlockNextIn => 'Vélo suivant possible dans';

  @override
  String get unlockSwipeFriend => 'Glissez pour libérer le vélo de l\'ami';

  @override
  String get unlockDistanceUnknown =>
      'Position inconnue : restez devant la borne jusqu\'au retrait du vélo.';

  @override
  String unlockDistanceImprecise(String distance) {
    return 'Position imprécise (environ $distance). Vérifiez que vous êtes devant la borne.';
  }

  @override
  String unlockArrival(String station, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places',
      one: '1 place',
      zero: 'aucune place',
    );
    return 'Arrivée prévue à $station : $_temp0';
  }

  @override
  String get unlockBlockNoSubscription => 'Aucun abonnement ni ticket valable sur ce compte.';

  @override
  String get unlockSeeOffers => 'Voir les offres';

  @override
  String get unlockBlockStation => 'Cette station ne loue pas de vélo en ce moment.';

  @override
  String get unlockBlockUnavailable => 'Ce vélo n\'est pas disponible.';

  @override
  String get unlockBlockReserved => 'Ce vélo est réservé par quelqu\'un d\'autre.';

  @override
  String unlockBlockTooFar(String distance, String limit) {
    return 'Vous êtes à $distance de la station. Approchez-vous à moins de $limit pour libérer un vélo.';
  }

  @override
  String get unlockBlockPending =>
      'Une libération précédente est en cours de vérification. Attendez son résultat.';

  @override
  String get unlockWarnRide =>
      'Vous avez déjà un trajet en cours : le service peut refuser un second vélo.';

  @override
  String unlockWarnBooking(String station, String stand) {
    return 'Vous avez réservé un autre vélo (station $station, borne $stand) : le service peut refuser celui-ci.';
  }

  @override
  String get unlockReleasedTitle => 'Vélo libéré';

  @override
  String unlockReleasedBody(int stand) {
    return 'Appuyez sur le bouton de la borne $stand. Après le double bip, retirez le vélo dans les 20 secondes.';
  }

  @override
  String get unlockReleasedBodyNoStand =>
      'Appuyez sur le bouton de la borne. Après le double bip, retirez le vélo dans les 20 secondes.';

  @override
  String get unlockDockCountdown => 'Temps pour appuyer sur le bouton';

  @override
  String get unlockReleasedLate =>
      'Le vélo n\'a pas quitté la borne ? Elle le reverrouille seule et aucun trajet ne démarre. Biclou vérifie encore.';

  @override
  String get unlockWaitingTrip => 'Le trajet démarre dès que le vélo quitte la borne.';

  @override
  String get unlockVerifyingTitle => 'Vérification auprès du service';

  @override
  String unlockVerifyingBody(int bike) {
    return 'La réponse de la borne n\'est pas arrivée. Biclou demande au service si le vélo $bike a été libéré, sans renvoyer la demande.';
  }

  @override
  String unlockVerifyingDock(int stand) {
    return 'Si la borne $stand a bipé ou si son voyant est vert, appuyez sur son bouton et retirez le vélo : le trajet sera confirmé ici.';
  }

  @override
  String get unlockVerifyingOffline =>
      'Le service ne répond pas pour l\'instant. Nouvel essai dans quelques secondes.';

  @override
  String get unlockVerifyingDeadline =>
      'Pas encore de trajet. Le verdict tombe au plus tard deux minutes après la demande.';

  @override
  String get unlockConfirmedTitle => 'Trajet démarré';

  @override
  String unlockConfirmedBody(int bike) {
    return 'Le trajet avec le vélo $bike a commencé.';
  }

  @override
  String get unlockSeeRide => 'Voir le trajet';

  @override
  String get unlockRefutedTitle => 'Vélo non libéré';

  @override
  String unlockRefutedBody(int bike) {
    return 'Aucun trajet n\'a démarré avec le vélo $bike. Rien n\'est facturé. Vous pouvez réessayer.';
  }

  @override
  String unlockRefutedReleasedBody(int bike) {
    return 'Le vélo $bike n\'a pas quitté la borne : elle l\'a reverrouillé et aucun trajet n\'a démarré. Vous pouvez réessayer.';
  }

  @override
  String get unlockReportProblem => 'Signaler un problème sur ce vélo';

  @override
  String get groupAddFriend => 'Un vélo pour un ami aussi';

  @override
  String groupFriendsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vélos d\'amis',
      one: '1 vélo d\'ami',
    );
    return '$_temp0 après le vôtre';
  }

  @override
  String groupFriendsAfter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vélos d\'amis',
      one: '1 vélo d\'ami',
    );
    return '+ $_temp0';
  }

  @override
  String get groupLess => 'Un vélo d\'ami de moins';

  @override
  String get groupMore => 'Un vélo d\'ami de plus';

  @override
  String get groupTicketReady => 'Ticket prêt sur votre compte pour ce vélo.';

  @override
  String get groupTicketTitle => 'Un ticket pour ce vélo';

  @override
  String get groupTicketBody =>
      'Chaque vélo demande son propre ticket. Il arrive sur votre compte et sert tout de suite.';

  @override
  String get groupTicketNone => 'Aucun ticket ne s\'achète dans l\'app pour cette ville.';

  @override
  String groupTicketPoints(int cost) {
    return 'Avec $cost points';
  }

  @override
  String groupTicketPointsMissing(int cost, int missing) {
    return 'Avec $cost points, c\'est gratuit : il vous en manque $missing.';
  }

  @override
  String groupTicketBuy(String price) {
    return 'Acheter un ticket · $price';
  }

  @override
  String groupPointsConfirmTitle(int cost) {
    return 'Utiliser $cost points ?';
  }

  @override
  String get groupPointsConfirmBody =>
      'Les points sont débités tout de suite et ne sont pas rendus. Un ticket d\'un trajet arrive sur votre compte pour le vélo de votre ami.';

  @override
  String get groupPointsConfirm => 'Utiliser les points';

  @override
  String get groupPointsStuck =>
      'Le service n\'a pas répondu. Regardez votre solde de points avant de réessayer : s\'il a baissé, contactez le service client.';

  @override
  String groupPointsStuckCode(String code) {
    return 'Les points sont débités mais le ticket n\'est pas encore arrivé. Code à donner au service client : $code';
  }

  @override
  String groupBuyConfirmTitle(String price) {
    return 'Payer $price ?';
  }

  @override
  String get groupBuyConfirmBody =>
      'Un ticket d\'un trajet, payé avec votre carte enregistrée. Il arrive sur votre compte pour le vélo de votre ami.';

  @override
  String get groupBuy => 'Payer';

  @override
  String get groupPurchaseChecking => 'Paiement en cours de vérification auprès du service.';

  @override
  String get groupPurchaseRefuted => 'Le paiement n\'a pas abouti. Rien n\'a été débité.';

  @override
  String bookingAction(int points) {
    return 'Réserver · $points pts';
  }

  @override
  String get bookingShort => 'Réserver';

  @override
  String bookingConfirmTitle(int bike) {
    return 'Réserver le vélo $bike ?';
  }

  @override
  String bookingConfirmBody(int stand, int minutes, int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points points sont utilisés, perdus',
      one: '1 point est utilisé, perdu',
    );
    return 'Le vélo de la borne $stand vous est gardé $minutes min. $_temp0 si vous ne prenez pas le vélo. Une réservation ne s\'annule pas.';
  }

  @override
  String get bookingConfirm => 'Réserver';

  @override
  String get bookingBannerTitle => 'Vélo réservé pour vous';

  @override
  String bookingBannerSubtitle(String station, String stand) {
    return '$station · borne $stand';
  }

  @override
  String bookingDone(int bike, String time) {
    return 'Vélo $bike réservé jusqu\'à $time.';
  }

  @override
  String get bookingVerifyingTitle => 'Réservation en vérification';

  @override
  String bookingVerifyingBody(int bike) {
    return 'La réponse n\'est pas arrivée. Biclou vérifie si le vélo $bike est réservé, sans renvoyer la demande.';
  }

  @override
  String bookingRefuted(int bike) {
    return 'La réservation du vélo $bike n\'a pas été enregistrée. Vous pouvez réessayer.';
  }

  @override
  String bookingBlockPoints(int points, int balance) {
    return 'Il faut $points points pour réserver, vous en avez $balance.';
  }

  @override
  String get bookingBlockActive => 'Vous avez déjà une réservation en cours.';

  @override
  String get bookingBlockSubscription =>
      'La réservation demande un abonnement ou un ticket valable.';

  @override
  String get bookingBlockBike => 'Aucun vélo libre à réserver ici.';

  @override
  String get bookingBlockPending => 'Une réservation précédente est en cours de vérification.';

  @override
  String get rideTitle => 'Trajet en cours';

  @override
  String rideHeadingTo(String station) {
    return 'En route vers $station';
  }

  @override
  String rideBikeFrom(int bike, String station, String time) {
    return 'Vélo $bike · parti de $station à $time';
  }

  @override
  String rideBikeSince(int bike, String time) {
    return 'Vélo $bike · parti à $time';
  }

  @override
  String rideWith(String name) {
    return 'Avec $name';
  }

  @override
  String rideFriendsBikes(int count, String bikes) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Et les vélos de vos amis : $bikes',
      one: 'Et le vélo de votre ami : $bikes',
    );
    return '$_temp0';
  }

  @override
  String get rideAddFriend => 'Louer un vélo pour un ami';

  @override
  String get rideArrivalLabel => 'Arrivée prévue';

  @override
  String rideDocks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places libres',
      one: '1 place libre',
      zero: 'aucune place libre',
    );
    return '$_temp0';
  }

  @override
  String rideWalkToDestination(String walk, String destination) {
    return '$walk à pied jusqu\'à $destination';
  }

  @override
  String rideArrivalTightTitle(String station) {
    return '$station se remplit';
  }

  @override
  String rideArrivalFullTitle(String station) {
    return '$station est pleine';
  }

  @override
  String rideArrivalClosedTitle(String station) {
    return '$station ne prend plus de vélos';
  }

  @override
  String rideArrivalTightBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Plus que $count places.',
      one: 'Plus qu\'une place.',
    );
    return '$_temp0';
  }

  @override
  String rideArrivalAlternative(String station, int docks, String walk) {
    return '$station en a $docks, à $walk à pied de votre destination.';
  }

  @override
  String get rideArrivalNoAlternative =>
      'Aucune autre station avec des places près de votre destination pour l\'instant.';

  @override
  String rideKeep(String station) {
    return 'Garder $station';
  }

  @override
  String rideGoTo(String station) {
    return 'Aller à $station';
  }

  @override
  String get rideChangeArrival => 'Changer d\'arrivée';

  @override
  String get rideChooseArrival => 'Station d\'arrivée';

  @override
  String get rideDirections => 'Itinéraire à vélo';

  @override
  String get rideNearbyDocks => 'Places libres près de vous';

  @override
  String get rideDockHint =>
      'Raccrochez le vélo jusqu\'au voyant vert fixe et au double bip : le trajet s\'arrête tout seul.';

  @override
  String get rideNotEndingHint =>
      'Sans voyant vert ni double bip, le trajet reste ouvert et le compteur tourne : raccrochez de nouveau ou essayez une autre borne.';

  @override
  String get rideNone => 'Aucun trajet en cours';

  @override
  String get rideNoneBody => 'Libérez un vélo depuis la fiche d\'une station.';

  @override
  String get rideBackToMap => 'Retour à la carte';

  @override
  String get rideStale => 'Trajet non actualisé, nouvel essai en cours.';

  @override
  String get rideEndTitle => 'Bravo, vélo bien raccroché';

  @override
  String rideEndWhere(String station, String stand, String time) {
    return '$station · borne $stand · $time';
  }

  @override
  String rideEndWhereNoStand(String station, String time) {
    return '$station · $time';
  }

  @override
  String get rideEndWaiting => 'Trajet terminé. Son détail arrive dans l\'historique.';

  @override
  String get rideEndGivenUp =>
      'Le trajet n\'apparaît pas encore dans l\'historique. Vous le retrouverez dans Activité.';

  @override
  String get rideEndDuration => 'durée';

  @override
  String get rideEndCost => 'coût';

  @override
  String get rideEndPoints => 'points gagnés';

  @override
  String get rideEndReceipt => 'Le reçu est dans Activité';

  @override
  String get rideEndDurationEstimated => 'durée estimée';

  @override
  String rideEndRouteEstimated(String station, String distance) {
    return 'Itinéraire estimé depuis $station · $distance';
  }

  @override
  String rideEndRouteFrom(String station) {
    return 'Parti de $station';
  }

  @override
  String rideEndSameStation(String station) {
    return 'Parti et raccroché à $station';
  }

  @override
  String get rideEndMapLabel => 'Carte du trajet, du départ à l\'arrivée';

  @override
  String get rideAlertChannelRiding => 'Trajet en cours';

  @override
  String get rideAlertChannelDocked => 'Fin de trajet';

  @override
  String rideAlertRidingTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Trajet en cours · $count vélos',
      one: 'Trajet en cours',
    );
    return '$_temp0';
  }

  @override
  String rideAlertRidingFrom(String station, String time) {
    return 'Parti de $station à $time';
  }

  @override
  String rideAlertRidingSince(String time) {
    return 'Parti à $time';
  }

  @override
  String rideAlertDuration(String duration) {
    return 'Trajet de $duration.';
  }

  @override
  String rideAlertDurationAbout(String duration) {
    return 'Trajet d\'environ $duration.';
  }

  @override
  String rideAlertPlace(String station, String stand) {
    return 'Raccroché à $station, borne $stand.';
  }

  @override
  String rideAlertPlaceNoStand(String station) {
    return 'Raccroché à $station.';
  }

  @override
  String get rideAlertDone => 'Trajet terminé.';

  @override
  String rideAlertStillTitle(int hours) {
    return 'Trajet toujours ouvert après $hours h';
  }

  @override
  String get rideAlertStillBody =>
      'Si le vélo est raccroché, raccrochez-le de nouveau jusqu\'au voyant vert. Ouvrez Biclou pour suivre le trajet.';

  @override
  String rideAlertReleasedNoStand(int bike) {
    return 'Retirez le vélo $bike';
  }

  @override
  String ratingQuestion(int bike) {
    return 'Comment était le vélo $bike ?';
  }

  @override
  String ratingPoints(int points) {
    return '+$points pts';
  }

  @override
  String get ratingRecommend => 'Je le recommande';

  @override
  String get ratingDiscourage => 'Je le déconseille';

  @override
  String get ratingWhatGroup => 'Quel est le problème ?';

  @override
  String get ratingWhatType => 'Précisez';

  @override
  String get ratingComment => 'Commentaire';

  @override
  String get ratingCommentRequired => 'Commentaire obligatoire pour ce motif';

  @override
  String get ratingBlockBike => 'Vélo dangereux : demander son retrait';

  @override
  String get ratingBlockBikeHint =>
      'Le vélo peut être retiré du service jusqu\'à son contrôle. Seulement si on ne peut pas rouler en sécurité.';

  @override
  String get ratingSend => 'Envoyer l\'avis';

  @override
  String ratingSendPoints(int points) {
    return 'Envoyer l\'avis · +$points pts';
  }

  @override
  String get ratingLater => 'Plus tard';

  @override
  String get ratingThanks => 'Merci, votre avis est enregistré.';

  @override
  String get ratingDefectThanks => 'Merci, le problème est signalé à la maintenance.';

  @override
  String get ratingDefectUncertain =>
      'Le signalement est parti sans réponse du service. Il est peut-être déjà enregistré : Biclou ne le renvoie pas.';

  @override
  String get ratingUncertain =>
      'La réponse n\'est pas arrivée. Biclou vérifie si votre avis est enregistré.';

  @override
  String get ratingReportTitle => 'Signaler un problème';

  @override
  String get ratingReportSend => 'Envoyer le signalement';

  @override
  String get rideBannerReleased => 'Vélo libéré';

  @override
  String rideBannerReleasedBody(int bike, String stand) {
    return 'Retirez le vélo $bike de la borne $stand';
  }

  @override
  String get rideBannerVerifying => 'Libération en vérification';

  @override
  String rideBannerVerifyingBody(int bike, String station) {
    return 'Vélo $bike · station $station';
  }

  @override
  String get rideBannerRiding => 'Trajet en cours';

  @override
  String rideBannerRidingBody(int bike) {
    return 'Vélo $bike';
  }

  @override
  String rideBannerRate(int bike) {
    return 'Notez le vélo $bike';
  }

  @override
  String rideBannerRateBody(String time) {
    return 'Trajet terminé à $time';
  }

  @override
  String get rideBannerRateDismiss => 'Ne pas noter ce vélo';

  @override
  String rideBannerElsewhereRiding(String city) {
    return 'Trajet en cours à $city';
  }

  @override
  String rideBannerElsewhereBooked(String city) {
    return 'Vélo réservé à $city';
  }

  @override
  String rideBannerElsewhereVerifying(String city) {
    return 'Vérification en cours à $city';
  }

  @override
  String get rideBannerElsewhereBody => 'Afficher cette ville';

  @override
  String get loginTitle => 'Connexion';

  @override
  String loginIntro(String brand) {
    return 'Connectez-vous avec votre compte $brand.';
  }

  @override
  String get loginEmail => 'Adresse e-mail';

  @override
  String get loginCode => 'Code secret (6 chiffres)';

  @override
  String get loginShowCode => 'Afficher le code';

  @override
  String get loginHideCode => 'Masquer le code';

  @override
  String get loginEmailEmpty => 'Saisissez votre adresse e-mail.';

  @override
  String get loginEmailInvalid => 'Cette adresse e-mail n\'est pas valide.';

  @override
  String get loginCodeEmpty => 'Saisissez votre code secret.';

  @override
  String get loginCodeInvalid => 'Le code secret compte 6 chiffres.';

  @override
  String get loginForgotCode => 'Code secret oublié ?';

  @override
  String get loginCreateAccount => 'Créer un compte';

  @override
  String loginWithProvider(String provider) {
    return 'Continuer avec $provider';
  }

  @override
  String get loginOtherMethods => 'Autres moyens de connexion';

  @override
  String loginPrivacy(String brand) {
    return 'Biclou transmet votre adresse et votre code au service d\'identification de $brand. Le code reste chiffré dans le coffre du téléphone, pour vous reconnecter sans vous le redemander ; la déconnexion l\'efface.';
  }

  @override
  String get loginEndedExpired => 'Votre session a pris fin. Reconnectez-vous pour continuer.';

  @override
  String get loginEndedCodeChanged =>
      'Le code enregistré n\'est plus accepté : il a sans doute été changé. Saisissez le nouveau code.';

  @override
  String loginMaintenance(String brand) {
    return '$brand est en maintenance : la connexion peut échouer.';
  }

  @override
  String get loginBadCredentialsTitle => 'Adresse ou code incorrect';

  @override
  String get loginBadCredentialsBody =>
      'Vérifiez l\'adresse e-mail et le code secret à 6 chiffres. Après plusieurs erreurs, le compte est bloqué quelques minutes.';

  @override
  String get loginOtherDeviceTitle => 'Compte ouvert sur un autre appareil';

  @override
  String loginOtherDeviceBody(String brand) {
    return '$brand n\'accepte qu\'un appareil connecté à la fois pour un même compte. Le vôtre est encore connecté ailleurs, par exemple dans l\'application officielle.';
  }

  @override
  String get loginOtherDeviceHow => 'Pour libérer le compte, au choix :';

  @override
  String get loginOtherDeviceStep1 =>
      'se déconnecter dans l\'application officielle, sur l\'autre appareil ;';

  @override
  String get loginOtherDeviceStep2 =>
      'déconnecter tous les appareils depuis l\'espace de compte en ligne ;';

  @override
  String get loginOtherDeviceStep3 => 'réinitialiser le code secret ;';

  @override
  String get loginOtherDeviceStep4 => 'appeler le service client.';

  @override
  String get loginOtherDeviceRetry => 'Puis réessayez ici.';

  @override
  String get loginDevicesAction => 'Déconnecter tous les appareils';

  @override
  String get loginCallSupport => 'Appeler le service client';

  @override
  String get loginNeedsBrowserTitle => 'Une étape se fait sur la page de connexion';

  @override
  String get loginNeedsBrowserBody =>
      'Le service demande une étape de plus (conditions à accepter, adresse à confirmer, connexion par un partenaire). Elle se fait sur sa page de connexion sécurisée.';

  @override
  String get loginNeedsBrowserAction => 'Ouvrir la page de connexion';

  @override
  String get loginLockedTitle => 'Compte bloqué';

  @override
  String get loginLockedBody =>
      'Trop d\'essais, ou compte désactivé. Attendez quelques minutes, réinitialisez votre code secret ou contactez le service client.';

  @override
  String loginServerMessage(String message) {
    return 'Message du service : $message';
  }

  @override
  String loginMapOnlyTitle(String city) {
    return 'Pas de compte à $city';
  }

  @override
  String loginMapOnlyBody(String brand) {
    return '$brand ne propose pas de compte dans les applications. Biclou y affiche la carte et les disponibilités.';
  }

  @override
  String get loginChangeCity => 'Changer de ville';

  @override
  String get loginWebTitle => 'Connexion sécurisée';

  @override
  String get loginWebRegisterTitle => 'Créer un compte';

  @override
  String get loginWebResetHint =>
      'Touchez « Code secret oublié ? » sous le formulaire, puis suivez le lien reçu par e-mail. Revenez ensuite vous connecter.';

  @override
  String get loginWebLoadFailed =>
      'La page de connexion ne s\'est pas chargée. Vérifiez la connexion et réessayez.';

  @override
  String get loginWebFinishing => 'Connexion en cours…';

  @override
  String get loginWebUnavailable =>
      'La page de connexion ne peut pas s\'afficher sur cet appareil.';

  @override
  String get loginWebRefused => 'La connexion n\'a pas abouti.';

  @override
  String get accountTitle => 'Compte';

  @override
  String accountMemberSince(String date) {
    return 'Membre depuis $date';
  }

  @override
  String accountPointsUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'points',
      one: 'point',
      zero: 'point',
    );
    return '$_temp0';
  }

  @override
  String accountPointsToFriend(int count) {
    return 'Encore $count pour offrir un trajet';
  }

  @override
  String accountPointsToBooking(int count) {
    return 'Encore $count pour réserver un vélo';
  }

  @override
  String get accountPointsEnough => 'Assez pour offrir un trajet';

  @override
  String accountPlanUntil(String date) {
    return 'Valable jusqu\'au $date';
  }

  @override
  String get accountPlanActive => 'Actif';

  @override
  String get accountPlanLocked => 'Bloqué';

  @override
  String get accountPlanUnnamed => 'Abonnement en cours';

  @override
  String get accountPlanNone => 'Aucun abonnement en cours';

  @override
  String get accountPlanNoneAction => 'Voir les offres';

  @override
  String get accountInviteBannerTitle => 'Offrir un trajet à un ami';

  @override
  String accountInviteBannerBody(int cost) {
    return 'Avec $cost points';
  }

  @override
  String get accountSectionOtherCities => 'Autres villes connectées';

  @override
  String get accountSectionActivity => 'Activité et paiement';

  @override
  String get accountTrips => 'Trajets et factures';

  @override
  String get accountStats => 'Statistiques';

  @override
  String get accountPayment => 'Moyen de paiement';

  @override
  String get accountPaymentNone => 'À ajouter';

  @override
  String get accountPaymentOk => 'Enregistré';

  @override
  String get accountSectionSettings => 'Réglages et aide';

  @override
  String get accountBookmarks => 'Stations favorites';

  @override
  String get accountProfile => 'Informations personnelles';

  @override
  String get accountPreferences => 'Préférences';

  @override
  String get accountHelp => 'Aide et contact';

  @override
  String get accountProfileTitle => 'Informations personnelles';

  @override
  String get accountProfileName => 'Nom';

  @override
  String get accountProfileEmail => 'E-mail';

  @override
  String get accountProfilePhone => 'Téléphone';

  @override
  String get accountProfileBirthDate => 'Date de naissance';

  @override
  String get accountProfileAddress => 'Adresse postale';

  @override
  String get accountProfileToComplete => 'À compléter';

  @override
  String get accountProfileEmpty => 'Non renseigné';

  @override
  String get accountProfileEmailNote =>
      'L\'adresse e-mail sert d\'identifiant. Pour la changer, contactez le service client.';

  @override
  String get accountProfileIncomplete =>
      'Profil incomplet : le service le demande complet avant un premier achat.';

  @override
  String get accountProfileEdit => 'Modifier';

  @override
  String get accountEditTitle => 'Modifier le profil';

  @override
  String get accountEditFirstName => 'Prénom';

  @override
  String get accountEditLastName => 'Nom';

  @override
  String get accountEditSex => 'Civilité';

  @override
  String get accountEditSexF => 'Madame';

  @override
  String get accountEditSexM => 'Monsieur';

  @override
  String get accountEditBirthDate => 'Date de naissance';

  @override
  String get accountEditBirthDatePick => 'Choisir une date';

  @override
  String get accountEditPhone => 'Téléphone';

  @override
  String get accountEditPhoneHint => '+33 6 12 34 56 78';

  @override
  String get accountEditStreet => 'Numéro et rue';

  @override
  String get accountEditComplement => 'Complément d\'adresse';

  @override
  String get accountEditZip => 'Code postal';

  @override
  String get accountEditCity => 'Ville';

  @override
  String get accountEditSave => 'Enregistrer';

  @override
  String get accountEditSaved => 'Profil enregistré';

  @override
  String get accountEditNoChange => 'Aucune modification à enregistrer';

  @override
  String get accountEditRequired => 'Ce champ ne peut pas être vidé.';

  @override
  String get accountEditPhoneInvalid =>
      'Numéro au format international attendu, par exemple +33 6 12 34 56 78.';

  @override
  String get accountEditDateInvalid => 'Date invalide.';

  @override
  String get accountEditDiscardTitle => 'Abandonner les modifications ?';

  @override
  String get accountEditDiscard => 'Abandonner';

  @override
  String get accountRewardsTitle => 'Points et parrainage';

  @override
  String get accountRewardsHelp => 'Questions sur les points';

  @override
  String get accountRewardsBalance => 'Votre solde';

  @override
  String accountRewardsBookingReached(int cost) {
    return 'Réservation ($cost) débloquée';
  }

  @override
  String accountRewardsBookingAt(int cost) {
    return 'Réservation à $cost';
  }

  @override
  String accountRewardsFriendReached(int cost) {
    return 'Trajet offert ($cost) débloqué';
  }

  @override
  String accountRewardsFriendAt(int cost) {
    return 'Trajet offert à $cost';
  }

  @override
  String accountRewardsTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count points gagnés depuis le début',
      one: '1 point gagné depuis le début',
      zero: 'Aucun point gagné pour l\'instant',
    );
    return '$_temp0';
  }

  @override
  String get accountRewardsEarn => 'Gagner des points';

  @override
  String get accountRewardsSpend => 'Utiliser mes points';

  @override
  String get accountRuleStartFull => 'Louer dans une station pleine';

  @override
  String get accountRuleStartFullHint => 'Prendre un vélo là où il ne reste plus de place';

  @override
  String get accountRuleEndEmpty => 'Rendre dans une station vide';

  @override
  String get accountRuleEndEmptyHint => 'Déposer le vélo là où il n\'y en a plus';

  @override
  String get accountRuleRateBike => 'Noter son vélo';

  @override
  String get accountRuleRateBikeHint => 'Après chaque location';

  @override
  String get accountRuleTripBonus => 'Bonus de trajet';

  @override
  String get accountRuleOther => 'Autre règle du programme';

  @override
  String accountPointsGain(int count) {
    return '+$count';
  }

  @override
  String accountPointsLoss(int count) {
    return '-$count';
  }

  @override
  String accountPointsCost(int count) {
    return '$count pts';
  }

  @override
  String get accountAutoSpend => 'Payer le temps en plus';

  @override
  String accountAutoSpendHint(int cents) {
    return 'Au-delà du temps gratuit · 1 pt = $cents ct';
  }

  @override
  String get accountAutoSpendOn => 'Les points paieront le temps en plus';

  @override
  String get accountAutoSpendOff => 'Les points ne paieront plus le temps en plus';

  @override
  String accountBookingCost(int minutes) {
    return 'Réserver un vélo $minutes min';
  }

  @override
  String get accountBookingCostHint => 'Depuis la fiche d\'une station';

  @override
  String get accountFriendCost => 'Offrir un trajet';

  @override
  String get accountFriendCostHint => 'Un ticket pour le vélo d\'un ami qui vous accompagne';

  @override
  String get accountInviteTitle => 'Inviter un ami';

  @override
  String accountInviteBody(int cost) {
    return 'Échangez $cost points contre un ticket d\'un trajet, valable 24 h, sur votre compte. Il libère un second vélo pour la personne qui vous accompagne.';
  }

  @override
  String accountInviteAction(int cost) {
    return 'Avec $cost pts';
  }

  @override
  String accountInviteMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count points',
      one: '1 point',
    );
    return 'Il vous manque $_temp0.';
  }

  @override
  String accountInviteConfirmTitle(int cost) {
    return 'Utiliser $cost points ?';
  }

  @override
  String get accountInviteConfirmBody =>
      'Les points sont débités tout de suite et ne sont pas rendus. Le ticket arrive sur votre compte, valable 24 h.';

  @override
  String get accountInviteConfirm => 'Obtenir le ticket';

  @override
  String get accountInviteDone =>
      'Ticket ajouté à votre compte. Libérez le vélo de votre ami à la station.';

  @override
  String get accountInviteUncertain =>
      'Regardez l\'historique ci-dessous : un débit de points indique que l\'échange a eu lieu. Si aucun ticket n\'est arrivé sur votre compte, le service client peut le rétablir.';

  @override
  String get accountHistory => 'Historique';

  @override
  String get accountHistoryEmpty => 'Aucun mouvement de points pour l\'instant.';

  @override
  String get accountHistoryMore => 'Afficher plus';

  @override
  String get accountMoveReduction => 'Temps en plus payé avec les points';

  @override
  String get accountMovePromocode => 'Code inviter un ami';

  @override
  String get accountMoveBooking => 'Réservation d\'un vélo';

  @override
  String get accountMoveOther => 'Mouvement de points';

  @override
  String get accountBookmarksTitle => 'Stations favorites';

  @override
  String get accountBookmarksEmptyTitle => 'Aucune station favorite';

  @override
  String get accountBookmarksEmptyBody =>
      'Touchez le cœur sur la fiche d\'une station pour la retrouver ici.';

  @override
  String accountBookmarkStation(int number) {
    return 'Station $number';
  }

  @override
  String get accountBookmarkAdd => 'Ajouter aux favoris';

  @override
  String get accountBookmarkRemove => 'Retirer des favoris';

  @override
  String accountBookmarkRemoveNamed(String name) {
    return 'Retirer $name des favoris';
  }

  @override
  String accountBookmarkRemoved(String name) {
    return '$name retirée des favoris';
  }

  @override
  String get settingsTitle => 'Préférences';

  @override
  String get settingsSectionApp => 'Application';

  @override
  String get settingsSectionAccount => 'Compte';

  @override
  String get settingsCity => 'Ville';

  @override
  String get settingsRideScreenOn => 'Écran allumé pendant un trajet';

  @override
  String get settingsRideScreenOnHint =>
      'La carte des places libres reste à l\'écran jusqu\'à la borne';

  @override
  String get settingsBike => 'Vélo présélectionné';

  @override
  String get settingsBikeHint => 'Pour libérer un vélo';

  @override
  String get settingsBikeAny => 'Indifférent';

  @override
  String get settingsBikeAnyHint => 'Le mieux noté de la station';

  @override
  String get settingsBikeFallback =>
      'S\'il n\'en reste aucun de ce type, Biclou prend le mieux noté de l\'autre.';

  @override
  String get settingsTheme => 'Thème';

  @override
  String get settingsThemeSystem => 'Système';

  @override
  String get settingsThemeSystemHint => 'Clair ou sombre comme le téléphone';

  @override
  String get settingsThemeLight => 'Clair';

  @override
  String get settingsThemeDark => 'Sombre';

  @override
  String get settingsDevices => 'Appareils connectés au compte';

  @override
  String get settingsDevicesHint => 'Un seul appareil à la fois : déconnectez ici les autres';

  @override
  String get settingsSignOutTitle => 'Se déconnecter ?';

  @override
  String settingsSignOutBody(String brand) {
    return 'Biclou ferme la session sur cet appareil. Votre compte $brand reste actif.';
  }

  @override
  String get settingsSignedOut => 'Vous êtes déconnecté.';

  @override
  String get settingsSignOutAll => 'Se déconnecter de toutes les villes';

  @override
  String get settingsSignOutAllBody =>
      'Biclou ferme la session de chaque ville sur cet appareil. Vos comptes restent actifs.';

  @override
  String get settingsSignedOutAll => 'Vous êtes déconnecté de toutes les villes.';

  @override
  String get settingsDeleteAccount => 'Supprimer mon compte';

  @override
  String settingsDeleteWhich(String brand) {
    return 'Compte $brand';
  }

  @override
  String settingsDeleteOperator(String brand) {
    return 'La demande part chez $brand, qui gère votre compte et le supprime.';
  }

  @override
  String get settingsDeleteLoses =>
      'Vos abonnements, tickets et points disparaissent avec le compte.';

  @override
  String get settingsDeleteFinal =>
      'La suppression est définitive. Pour louer de nouveau un vélo, il faudra créer un autre compte.';

  @override
  String settingsDeleteSignOut(String brand) {
    return 'Biclou vous déconnecte ensuite de $brand.';
  }

  @override
  String settingsDeleteAction(String brand) {
    return 'Supprimer mon compte $brand';
  }

  @override
  String get settingsDeleteSending => 'Suppression en cours…';

  @override
  String settingsDeleteConfirmTitle(String brand) {
    return 'Supprimer le compte $brand ?';
  }

  @override
  String get settingsDeleteConfirmBody =>
      'Cette action est définitive. Vos abonnements, tickets et points sont perdus.';

  @override
  String get settingsDeleteConfirm => 'Supprimer';

  @override
  String get settingsDeleteDoneTitle => 'Compte supprimé';

  @override
  String settingsDeleteDoneBody(String brand) {
    return '$brand a accepté la demande. Vous êtes déconnecté de $brand.';
  }

  @override
  String get settingsDeleteNotAppliedTitle => 'Compte non supprimé';

  @override
  String settingsDeleteNotAppliedBody(String brand) {
    return 'La réponse de $brand s\'est perdue et votre compte existe toujours. Vous pouvez renvoyer la demande.';
  }

  @override
  String get settingsDeleteUnknownTitle => 'Suppression non confirmée';

  @override
  String settingsDeleteUnknownBody(String brand) {
    return 'La réponse de $brand n\'est pas arrivée : le compte est peut-être déjà supprimé. Vérifiez avant toute nouvelle demande.';
  }

  @override
  String get settingsDeleteCheck => 'Vérifier';

  @override
  String settingsDeleteElsewhere(String brand) {
    return 'Vous pouvez aussi demander la suppression au service client de $brand.';
  }

  @override
  String settingsDeleteSite(String brand) {
    return 'Site de $brand';
  }

  @override
  String settingsVersion(String version, String build) {
    return 'Version $version ($build)';
  }

  @override
  String get helpTitle => 'Aide';

  @override
  String get helpSearch => 'Rechercher dans l\'aide';

  @override
  String helpSearchNone(String query) {
    return 'Aucune réponse ne correspond à « $query ».';
  }

  @override
  String get helpContactEmail => 'E-mail';

  @override
  String get helpContactPhone => 'Téléphone';

  @override
  String get helpContactWrite => 'Écrire';

  @override
  String get helpTopicsTitle => 'J\'ai besoin d\'aide avec';

  @override
  String get helpTopicRide => 'Un trajet';

  @override
  String get helpTopicSubscriptions => 'Abonnements';

  @override
  String get helpTopicPayment => 'Paiements';

  @override
  String get helpTopicService => 'Le service';

  @override
  String get helpTopicRewards => 'Les points';

  @override
  String get helpTopicParking => 'Parkings';

  @override
  String get helpFaqEmpty => 'Aucune question pour ce thème.';

  @override
  String get helpMore => 'Plus d\'aide';

  @override
  String get helpTerms => 'Conditions générales d\'utilisation';

  @override
  String get helpDiagnostics => 'Diagnostic';

  @override
  String get helpDiagnosticsHint => 'Journal de l\'application, à joindre à un signalement';

  @override
  String get helpPrivacy => 'Confidentialité';

  @override
  String get helpBiclouSite => 'Site de Biclou';

  @override
  String get helpOpenFailed => 'Aucune application ne peut ouvrir ce lien.';

  @override
  String get helpContactTitle => 'Écrire au service client';

  @override
  String helpContactIntro(String brand) {
    return 'Votre message part au service client de $brand, rattaché à votre compte.';
  }

  @override
  String get helpContactType => 'Sujet';

  @override
  String get helpComplaintTrip => 'Un trajet';

  @override
  String get helpComplaintSubscription => 'Un abonnement';

  @override
  String get helpComplaintPayment => 'Un paiement';

  @override
  String get helpComplaintParking => 'Un parking';

  @override
  String get helpContactMessage => 'Votre message';

  @override
  String get helpContactMessageHint => 'Décrivez la situation : date, station, numéro du vélo…';

  @override
  String get helpContactSend => 'Envoyer';

  @override
  String get helpContactSentTitle => 'Message envoyé';

  @override
  String helpContactSentBody(String brand) {
    return 'Le service client de $brand a reçu votre message.';
  }

  @override
  String get helpContactEmpty => 'Écrivez votre message.';

  @override
  String helpContactShort(int min) {
    return 'Message trop court ($min caractères au moins).';
  }

  @override
  String helpContactLong(int max) {
    return 'Message trop long ($max caractères au plus).';
  }

  @override
  String get helpContactUncertain =>
      'L\'envoi n\'est pas confirmé : le message a pu partir. Avant d\'écrire de nouveau, attendez une réponse ou appelez le service client.';

  @override
  String get helpTermsTitle => 'Conditions générales';

  @override
  String helpTermsBody(String brand) {
    return 'Conditions générales d\'accès et d\'utilisation du service $brand.';
  }

  @override
  String helpTermsVersion(String version) {
    return 'Version $version';
  }

  @override
  String helpTermsSince(String date) {
    return 'En vigueur depuis le $date';
  }

  @override
  String get helpTermsOpen => 'Ouvrir le document (PDF)';

  @override
  String get diagTitle => 'Diagnostic';

  @override
  String get diagIntro =>
      'Ces informations aident à comprendre un problème. Le journal ne contient ni code, ni jeton, et les adresses e-mail y sont masquées.';

  @override
  String get diagSectionApp => 'Application';

  @override
  String get diagVersion => 'Version';

  @override
  String get diagDevice => 'Appareil';

  @override
  String get diagCity => 'Ville';

  @override
  String get diagCityNone => 'Aucune';

  @override
  String get diagSession => 'Session';

  @override
  String diagSignedIn(String contract) {
    return 'Connecté ($contract)';
  }

  @override
  String get diagSignedOut => 'Non connecté';

  @override
  String get diagSessionReading => 'Lecture en cours';

  @override
  String get diagLogSession => 'Identifiant du journal';

  @override
  String get diagCrashTitle => 'Arrêt brutal à la dernière utilisation';

  @override
  String diagCrashWhen(String time, String tag) {
    return '$time · $tag';
  }

  @override
  String get diagLogTitle => 'Journal';

  @override
  String diagLogCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lignes, les plus récentes en haut',
      one: '1 ligne, la plus récente en haut',
      zero: 'Aucune ligne',
    );
    return '$_temp0';
  }

  @override
  String get diagSearch => 'Référence d\'erreur ou texte';

  @override
  String get diagSearchNone => 'Aucune ligne ne correspond.';

  @override
  String get diagShare => 'Partager le journal';

  @override
  String get diagShareSubject => 'Journal de diagnostic Biclou';

  @override
  String get diagShareFailed => 'Le journal n\'a pas pu être préparé.';

  @override
  String get activityTitle => 'Activité';

  @override
  String get activityStatsTooltip => 'Statistiques';

  @override
  String get activityTabTrips => 'Trajets';

  @override
  String get activityTabInvoices => 'Factures';

  @override
  String get activityDueTitle => 'À régler sur la prochaine facture';

  @override
  String activityDueTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trajets payants',
      one: '1 trajet payant',
    );
    return '$_temp0';
  }

  @override
  String activityDueCard(String last4) {
    return 'prélevé sur la CB •••• $last4';
  }

  @override
  String get activityChipPaid => 'Payé';

  @override
  String get activityChipToPay => 'À régler';

  @override
  String get activityChipInReview => 'En vérification';

  @override
  String get activityChipIncluded => 'Inclus';

  @override
  String get activityEmptyTitle => 'Aucun trajet';

  @override
  String get activityEmptyBody => 'Vos trajets apparaîtront ici après votre première location.';

  @override
  String get activityFromCache => 'Dernier historique enregistré sur ce téléphone.';

  @override
  String get activityUndated => 'Sans date';

  @override
  String activityStationNumber(int number) {
    return 'Station n° $number';
  }

  @override
  String get activityBikeElectric => 'électrique';

  @override
  String get activityBikeMechanical => 'mécanique';

  @override
  String get activityBikeUnknown => 'vélo';

  @override
  String activityTripTimes(String start, String end) {
    return '$start → $end';
  }

  @override
  String activityTripRoute(String from, String to) {
    return '$from → $to';
  }

  @override
  String activityTripTitle(String duration, String bike) {
    return '$duration · $bike';
  }

  @override
  String get activityHistoryEnd =>
      'Début de l\'historique. L\'opérateur garde environ 13 mois de trajets.';

  @override
  String get activityLoadMore => 'Charger les trajets précédents';

  @override
  String get activityTripDetailTitle => 'Trajet';

  @override
  String get activityStationHidden => 'Station non communiquée';

  @override
  String get activityTripFrom => 'Départ';

  @override
  String get activityTripTo => 'Arrivée';

  @override
  String get activityTripStripped =>
      'L\'opérateur retire les stations et le vélo des trajets au bout d\'une douzaine de jours.';

  @override
  String get activityTripDuration => 'Durée';

  @override
  String activityBikeNumber(String type, int number) {
    return 'Vélo $type n° $number';
  }

  @override
  String get activityTripBike => 'Vélo';

  @override
  String get activityTripStraightLine => 'À vol d\'oiseau entre les deux stations';

  @override
  String get activityTripCostUnknown => 'Montant non communiqué';

  @override
  String get activityTripCost => 'Coût';

  @override
  String activityTripCostPrice(String price) {
    return 'Prix du trajet : $price';
  }

  @override
  String activityTripCostDiscount(String price, String discount) {
    return 'Prix du trajet : $price, remise : $discount';
  }

  @override
  String activityTripPoints(int earned, int spent) {
    return '$earned gagnés, $spent dépensés';
  }

  @override
  String get activityTripPointsLabel => 'Points fidélité';

  @override
  String get activityTripLitigious => 'Trajet en litige';

  @override
  String get activityTripReversed => 'Trajet annulé';

  @override
  String get activityTripError => 'Trajet en erreur';

  @override
  String get activityInvoicesEmpty => 'Aucune facture';

  @override
  String get activityInvoicesEmptyBody => 'Les paiements et les reçus du compte apparaîtront ici.';

  @override
  String get activityChargesTitle => 'Paiements';

  @override
  String get activityBillDownload => 'Télécharger la facture';

  @override
  String activityBillFile(String date) {
    return 'facture-$date.pdf';
  }

  @override
  String get activityReceiptsTitle => 'Reçus d\'abonnement';

  @override
  String get activityReceiptRow => 'Reçu de période';

  @override
  String get activityReceiptDownload => 'Télécharger le reçu';

  @override
  String activityReceiptFile(String date) {
    return 'recu-$date.pdf';
  }

  @override
  String get activityInvoicePurchase => 'Achat';

  @override
  String get activityInvoiceRenewal => 'Renouvellement';

  @override
  String get activityInvoiceTrips => 'Trajets';

  @override
  String get activityInvoiceOther => 'Opération';

  @override
  String activityInvoiceOffer(String kind, String offer) {
    return '$kind · $offer';
  }

  @override
  String get statsTitle => 'Statistiques';

  @override
  String get statsWeek => 'Semaine';

  @override
  String get statsMonth => 'Mois';

  @override
  String get statsYear => 'Année';

  @override
  String get statsPrevious => 'Période précédente';

  @override
  String get statsNext => 'Période suivante';

  @override
  String statsWeekOf(String date) {
    return 'Semaine du $date';
  }

  @override
  String statsTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trajets',
      one: '1 trajet',
      zero: 'Aucun trajet',
    );
    return '$_temp0';
  }

  @override
  String statsMechanical(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mécaniques',
      one: '1 mécanique',
      zero: '0 mécanique',
    );
    return '$_temp0';
  }

  @override
  String statsElectric(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count électriques',
      one: '1 électrique',
      zero: '0 électrique',
    );
    return '$_temp0';
  }

  @override
  String get statsAverage => 'Temps moyen';

  @override
  String get statsTotalTime => 'Temps cumulé';

  @override
  String get statsDistance => 'Distance à vol d\'oiseau';

  @override
  String statsDistanceCount(int counted, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      counted,
      locale: localeName,
      other: '$counted trajets sur $total avec leurs stations',
      one: '1 trajet sur $total avec ses stations',
      zero: 'Aucun trajet sur $total avec ses stations',
    );
    return '$_temp0';
  }

  @override
  String get statsPoints => 'Points fidélité';

  @override
  String statsPointsValue(int points) {
    return '$points pts';
  }

  @override
  String get statsEmpty => 'Aucun trajet sur cette période.';

  @override
  String get statsSourceNote =>
      'Trajets, temps et points : chiffres de l\'opérateur. Distance : ligne droite entre les stations de départ et d\'arrivée encore connues, calculée par Biclou. L\'opérateur ne fournit ni distance parcourue, ni CO2, ni calories.';

  @override
  String get offersTitle => 'Offres';

  @override
  String get offersYourPlan => 'Votre formule';

  @override
  String get offersPlanActive => 'Active';

  @override
  String get offersPlanUpcoming => 'À venir';

  @override
  String get offersPlanBlocked => 'Bloquée';

  @override
  String get offersPlanEnded => 'Terminée';

  @override
  String get offersPlanUnknown => 'Formule';

  @override
  String offersDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'encore $count jours',
      one: 'encore 1 jour',
      zero: 'dernier jour',
    );
    return '$_temp0';
  }

  @override
  String offersContractRef(String ref) {
    return 'Contrat $ref';
  }

  @override
  String get offersStatusBadgeWaiting => 'Carte en attente d\'association';

  @override
  String get offersStatusBadgeTemporary => 'Carte associée provisoirement';

  @override
  String get offersStatusNotValidYet => 'Pas encore valide';

  @override
  String get offersStatusIncompleteFile => 'Dossier incomplet : un justificatif est attendu';

  @override
  String get offersStatusAddressEmpty => 'Adresse postale manquante';

  @override
  String get offersStatusBadgeOrder => 'Carte en cours de commande';

  @override
  String get offersStatusExpired => 'Expirée';

  @override
  String get offersStatusClosed => 'Clôturée';

  @override
  String get offersStatusOther => 'Formule bloquée par l\'opérateur';

  @override
  String get offersNoPlan => 'Aucune formule en cours';

  @override
  String get offersNoPlanBody => 'Les offres en vente sont listées ci-dessous.';

  @override
  String get offersPaymentTitle => 'Moyen de paiement';

  @override
  String get offersCardLabel => 'CB';

  @override
  String offersCardMasked(String last4) {
    return '•••• $last4';
  }

  @override
  String offersCardExpires(String date) {
    return 'Expire le $date';
  }

  @override
  String get offersCardNone => 'Aucune carte enregistrée';

  @override
  String get offersCardInvalid => 'Carte non valide';

  @override
  String get offersCardOther => 'Moyen de paiement enregistré';

  @override
  String get offersCardChange => 'Modifier';

  @override
  String get offersCardAdd => 'Ajouter une carte';

  @override
  String offersPreAuth(String amount) {
    return 'Pré-autorisation demandée sur la carte : $amount.';
  }

  @override
  String offersBalanceCredit(String amount) {
    return 'Crédit sur le compte : $amount';
  }

  @override
  String get offersSignInTitle => 'Connectez-vous pour acheter';

  @override
  String offersSignInToBuy(String brand) {
    return 'La connexion à votre compte $brand permet d\'acheter et de suivre vos formules.';
  }

  @override
  String get offersChange => 'Changer de formule';

  @override
  String get offersOnSale => 'Offres en vente';

  @override
  String get offersOther => 'Autres offres';

  @override
  String get offersYourOffer => 'Votre formule';

  @override
  String get offersDetails => 'Détails';

  @override
  String get offersEmpty => 'Aucune offre';

  @override
  String offersEmptyBody(String brand) {
    return '$brand ne propose aucune offre dans l\'application pour le moment.';
  }

  @override
  String get offersHistory => 'Historique';

  @override
  String offersPeriod(String start, String end) {
    return 'du $start au $end';
  }

  @override
  String offersPricePerMonth(String price) {
    return '$price / mois';
  }

  @override
  String offersPricePerTicket(String price) {
    return '$price le ticket';
  }

  @override
  String get offersNotFound => 'Offre introuvable';

  @override
  String get offersConditions => 'Conditions';

  @override
  String offersDurationDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Durée : $count jours',
      one: 'Durée : 1 jour',
    );
    return '$_temp0';
  }

  @override
  String offersDurationMonths(int count) {
    return 'Durée : $count mois';
  }

  @override
  String offersTicketsMax(int count) {
    return 'Jusqu\'à $count tickets par achat';
  }

  @override
  String offersAgeRange(int min, int max) {
    return 'De $min à $max ans';
  }

  @override
  String offersAgeMin(int min) {
    return 'À partir de $min ans';
  }

  @override
  String offersAgeMax(int max) {
    return 'Jusqu\'à $max ans';
  }

  @override
  String get offersRenewalAuto => 'Renouvellement automatique';

  @override
  String get offersProofs => 'Justificatifs demandés';

  @override
  String offersOnSaleUntil(String date) {
    return 'En vente jusqu\'au $date';
  }

  @override
  String get offersNotInApp => 'Achat sur le site de l\'opérateur';

  @override
  String offersNotInAppBody(String brand) {
    return 'Cette formule demande une adresse, des justificatifs ou l\'envoi d\'une carte. Elle s\'achète sur le site de $brand.';
  }

  @override
  String offersOpenSite(String brand) {
    return 'Ouvrir le site de $brand';
  }

  @override
  String get offersIneligibleTitle => 'Offre fermée à votre compte';

  @override
  String get offersIneligibleAlready => 'Vous avez déjà une formule valide de ce type.';

  @override
  String get offersIneligibleAge => 'Votre âge ne correspond pas aux conditions de l\'offre.';

  @override
  String get offersIneligibleBattery =>
      'Votre compte ne remplit pas les conditions de cette offre.';

  @override
  String get offersIneligibleOther =>
      'Le serveur indique que cette offre n\'est pas ouverte à votre compte.';

  @override
  String get offersUnavailable => 'Offre non proposée à votre compte';

  @override
  String offersUnavailableBody(String brand) {
    return '$brand ne la propose pas à votre compte dans l\'application.';
  }

  @override
  String get payQuote => 'Calculer le prix';

  @override
  String get payTotal => 'Total';

  @override
  String payReduction(String amount) {
    return 'Dont remise : $amount';
  }

  @override
  String payEndDate(String when) {
    return 'Fin de validité : $when';
  }

  @override
  String get payTickets => 'Nombre de tickets';

  @override
  String get payTicketsLess => 'Un ticket de moins';

  @override
  String get payTicketsMore => 'Un ticket de plus';

  @override
  String payWithCard(String last4) {
    return 'Paiement par la CB •••• $last4';
  }

  @override
  String get payNeedsCard => 'Carte bancaire nécessaire';

  @override
  String get payNeedsCardBody =>
      'La carte s\'enregistre sur la page sécurisée de Worldline, le prestataire de paiement de l\'opérateur.';

  @override
  String get payTerms => 'J\'accepte les conditions générales d\'accès et d\'utilisation';

  @override
  String get payReadTerms => 'Lire';

  @override
  String get payTermsFile => 'conditions-generales.pdf';

  @override
  String payConfirm(String amount) {
    return 'Payer $amount';
  }

  @override
  String get payConfirmNoPrice => 'Payer';

  @override
  String get paySending => 'Paiement en cours';

  @override
  String get paySendingBody => 'La demande est partie une fois. Elle ne sera pas renvoyée.';

  @override
  String get paySucceededTitle => 'Achat confirmé';

  @override
  String get paySucceededBody => 'La nouvelle formule apparaît dans l\'onglet Offres.';

  @override
  String get payBack => 'Voir mes formules';

  @override
  String get payVerifyingTitle => 'Vérification de l\'achat';

  @override
  String get payVerifyingBody =>
      'La réponse du serveur n\'est pas arrivée. Biclou relit vos paiements et vos formules pour savoir si l\'achat a eu lieu. La demande ne sera pas renvoyée.';

  @override
  String get payUnsettledTitle => 'Achat pas encore confirmé';

  @override
  String get payUnsettledBody =>
      'Vos paiements et vos formules ne montrent pas encore cet achat. Une nouvelle lecture a lieu deux minutes après l\'envoi. Aucun autre achat n\'est possible avant son résultat.';

  @override
  String get payCheckAgain => 'Vérifier maintenant';

  @override
  String get payRefutedTitle => 'Achat non effectué';

  @override
  String get payRefutedBody =>
      'Vos paiements et vos formules ne montrent aucun achat. Vous pouvez réessayer.';

  @override
  String get payPendingOther =>
      'Un achat précédent attend encore sa vérification. Aucun autre achat n\'est possible avant son résultat.';

  @override
  String get payCardTitle => 'Carte bancaire';

  @override
  String get payCardSecure =>
      'Page sécurisée de Worldline. Biclou n\'enregistre pas les numéros saisis.';

  @override
  String get payCardClose => 'Fermer la page de paiement';

  @override
  String get payCardRegistered => 'Carte enregistrée.';

  @override
  String get payCardCancelled => 'Saisie annulée, aucune carte enregistrée.';

  @override
  String get payCardUncertain =>
      'La réponse n\'est pas arrivée et la carte du compte n\'a pas encore changé. Tirez l\'écran vers le bas dans quelques instants pour la relire.';

  @override
  String get payCardNoSite =>
      'Le site de l\'opérateur est inconnu : la carte ne peut pas être enregistrée ici.';

  @override
  String updateBannerTitle(String version) {
    return 'Mise à jour disponible · $version';
  }

  @override
  String get updateBannerBody => 'Touchez pour voir les nouveautés et installer';

  @override
  String get updateBannerDismiss => 'Ignorer cette mise à jour';

  @override
  String get updateSheetTitle => 'Nouvelle version disponible';

  @override
  String updateSheetVersions(String current, String latest) {
    return '$current → $latest';
  }

  @override
  String updateSheetVersionsSize(String current, String latest, String size) {
    return '$current → $latest · $size';
  }

  @override
  String get updateChangelogTitle => 'Dans cette version';

  @override
  String get updateDownloadInstall => 'Télécharger et installer';

  @override
  String get updateInstallNow => 'Installer maintenant';

  @override
  String get updateDownloading => 'Téléchargement…';

  @override
  String updateDownloadingProgress(String received, String total) {
    return 'Téléchargement… $received / $total';
  }

  @override
  String get updateVerifying => 'Vérification du fichier…';

  @override
  String get updatePermissionNeeded =>
      'Autorisez Biclou à installer des applications dans les réglages Android, puis revenez ici.';

  @override
  String get updateOpenPermissionSettings => 'Autoriser l\'installation';

  @override
  String get updateLater => 'Plus tard';

  @override
  String get updateOpenGitHub => 'Ouvrir sur GitHub';

  @override
  String updateOpenStore(String store) {
    return 'Mettre à jour sur $store';
  }

  @override
  String get updateStoreGooglePlay => 'Google Play';

  @override
  String get updateStoreAppStore => 'l\'App Store';

  @override
  String get updateReadyHint =>
      'Si la fenêtre d\'installation s\'est fermée, touchez le bouton pour la rouvrir.';

  @override
  String get updateSettingsTitle => 'Mise à jour';

  @override
  String get updateSettingsCheck => 'Vérifier sur GitHub';

  @override
  String updateSettingsCheckStore(String store) {
    return 'Vérifier sur $store';
  }

  @override
  String get updateSettingsChecking => 'Vérification…';

  @override
  String updateSettingsUpToDate(String version) {
    return 'À jour ($version)';
  }

  @override
  String updateSettingsAvailable(String version) {
    return 'Version $version disponible';
  }

  @override
  String updateUpToDateSnack(String version) {
    return 'Biclou $version est déjà à jour.';
  }

  @override
  String get updateErrorChecksumTitle => 'Fichier corrompu';

  @override
  String get updateErrorChecksumBody =>
      'L\'empreinte du fichier téléchargé ne correspond pas à la version publiée. Réessayez ou téléchargez l\'APK sur GitHub.';

  @override
  String get updateErrorSignatureTitle => 'Signature incompatible';

  @override
  String get updateErrorSignatureBody =>
      'La signature de cet APK ne correspond pas à l\'application installée. Téléchargez la mise à jour depuis votre source habituelle.';

  @override
  String get updateErrorTruncatedTitle => 'Téléchargement incomplet';

  @override
  String get updateErrorTruncatedBody =>
      'Le téléchargement s\'est interrompu avant la fin. Réessayez avec une connexion stable.';
}
