# Publication de Biclou : Google Play, App Store, F-Droid

État au 2026-12-14. Identifiant Android et iOS : `legal.p2p.biclou`. Première version envoyée aux stores : 1.0.6, `versionCode` et build 7 (2026-12-14). Depuis cette version, un tag `v<version>` publie tout par la CI (section 9, et la compétence `.claude/skills/publier-version/`).

Chaque règle cite sa source et la date de lecture. Une affirmation sans source est écrite « hypothèse ». Notation : `GP n` désigne la page `https://support.google.com/googleplay/android-developer/answer/n?hl=en` ; toutes les pages citées ont été lues le 2026-12-13.

Textes des fiches : `fastlane/metadata/android/fr-FR/` et `en-US/` (Google Play et F-Droid), `fastlane/metadata/ios/fr-FR/` (App Store). Recette F-Droid : `docs/fdroid/legal.p2p.biclou.yml`, copie de celle proposée à fdroiddata (section 6.4).

## 1. Ordre des opérations

1. Corriger dans l'app les points de la section 2 (suppression de compte, lien vers la politique de confidentialité, dépendances non libres). Fait le 2026-12-13, sauf `geolocator`, corrigé à la construction F-Droid.
2. Mettre en ligne sur `https://biclou-city.fr` : `/confidentialite`, `/mentions-legales`, `/support` avec un moyen de contact, et `/suppression-compte` qui explique la suppression du compte. Pages écrites et en ligne le 2026-12-13. Le site a son propre dépôt depuis le 2026-12-13, privé, cloné à côté de celui-ci (`../biclou-website`) ; sa mise en ligne est décrite dans son README.
3. Créer la clé d'envoi Android (section 3). Fait le 2026-12-13.
4. Google Play : ouvrir le compte, publier la 1.0.6 en test fermé, tenir 12 testeurs pendant 14 jours, demander l'accès à la production (section 4). Compte, fiche, contenu de l'app (informations de connexion, public cible et sécurité des données compris), compte de service et liste de testeurs faits le 2026-12-14 ; la 1.0.7 (versionCode 8) est envoyée en revue sur la piste Alpha le même jour, avec la déclaration du service au premier plan et sa vidéo (section 4.5). Le passage du compte en organisation est lancé (section 4.1).
5. App Store : adhérer au programme, signer, envoyer la version avec le compte de démonstration (section 5). Fiche, captures, confidentialité, classification, prix et signature faits le 2026-12-14 ; compte de démonstration et contact de revue posés le même jour (section 9.4), la 1.0.7 part en revue par la CI.
6. F-Droid : recette écrite et essayée, fiche anglaise ajoutée, demande d'inclusion ouverte le 2026-12-14 sans attendre les six mois de développement public, fdroiddata!62313 (section 6.5).

## 2. À corriger dans l'app avant soumission

Constats de l'audit. Les corrections faites dans l'app le 2026-12-13 sont marquées « Fait ».

| Constat | Magasins | Source de la règle | Correction proposée |
| --- | --- | --- | --- |
| `mobile_scanner` est déclaré dans `pubspec.yaml` mais aucun fichier de `lib/` ne l'importe. Il apporte ML Kit, les services Google Play et la télémétrie Google (`com.google.android.datatransport`) | F-Droid, Google Play | F-Droid Inclusion Policy ; ML Kit : developers.google.com/ml-kit/android-data-disclosure (« Device information… Used for diagnostics and usage analytics ») | Retirer `mobile_scanner`, la permission `CAMERA` du manifeste et `NSCameraUsageDescription`. Coût nul. **Fait** : retiré de `pubspec.yaml` et `pubspec.lock` ; `CAMERA` et `android.hardware.camera` retirés du manifeste ; `NSCameraUsageDescription` retiré d'`Info.plist`. Aucun autre code ne se sert de l'appareil photo |
| `geolocator_android` tire `play-services-location` | F-Droid | F-Droid Inclusion Policy | Correctif à la construction côté F-Droid (section 6.4) |
| Le bouton « Créer un compte » ouvre l'inscription de l'opérateur, et l'app n'offre aucune suppression de compte. La couche `data` sait déjà envoyer `ACCOUNT_UNSUBSCRIBE` (`lib/data/account/models/process.dart`, docs/api.md §6.6) | Google Play, App Store | GP 13327111 ; App Review 5.1.1(v) et FAQ Apple (section 5.5) | Écran « Supprimer mon compte » dans Compte, plus une page web qui décrit la démarche. **Fait dans l'app** : Préférences, Compte, « Supprimer mon compte », pour la ville à l'écran ; confirmation, envoi unique, issue incertaine tranchée par relecture, service client de la ville en recours (docs/api.md §6.6). **Page web faite** : `https://biclou-city.fr/suppression-compte/` (`src/pages/suppression-compte.astro` du dépôt du site), l'adresse à donner à la Play Console |
| Aucun lien vers la politique de confidentialité dans l'app | Google Play | GP 10144311 : « a privacy policy link or text within the app itself » | Lien vers `https://biclou-city.fr/confidentialite` dans Compte, Aide. **Fait** : « Confidentialité » et « Site de Biclou » dans Aide, « Plus d'aide » |
| L'itinéraire à vélo essaie `https://www.google.com/maps/...` avant `geo:` sur Android (`lib/features/ride/ride_widgets.dart`) : un lien https s'ouvre toujours, `geo:` n'est jamais atteint | F-Droid | hypothèse : un relecteur F-Droid peut y voir la promotion d'un service non libre | Mettre `geo:` en premier sur Android. **Fait** pour l'itinéraire à vélo et pour « Y aller » (`lib/features/station/station_panel.dart`) : la page Google Maps ne sert que si aucune app ne répond à `geo:`. iOS inchangé |
| La vue web de connexion suit tout lien (seule la redirection finale est interceptée) | App Store | hypothèse : la question « Unrestricted Web Access » de la classification par âge | Limiter la navigation aux hôtes de l'opérateur et des fournisseurs d'identité. **Fait** : realm `vls-default` d'`iam.cyclocity.fr` et quatre hôtes de fournisseurs relevés le 2026-12-13 (docs/api.md §2.2) ; tout autre lien s'ouvre dans le navigateur |
| Le texte de localisation iOS cite « moins de 200 m » : la distance va de 50 à 400 m selon la ville (docs/api.md §8.1) et l'itinéraire à pied n'y figure pas | App Store | App Review 5.1.1 (hypothèse : texte d'usage précis attendu) | « Biclou utilise votre position pour montrer les stations proches, tracer l'itinéraire à pied jusqu'à la station et vérifier que vous êtes près de la borne avant de libérer un vélo. » **Fait** dans `Info.plist` ; commentaire du manifeste Android corrigé. Aucun texte de l'app ne cite de distance fixe : `unlockBlockTooFar` affiche celle du contrat |

## 3. Clé d'envoi Android

`android/app/build.gradle.kts` signe le build `release` avec la clé décrite dans `android/key.properties` quand ce fichier existe. Sans lui, le build `release` garde la clé de débogage, comme avant. `android/.gitignore` ignore déjà `key.properties`, `*.jks` et `*.keystore`. Vérifié le 2026-12-13 avec `./gradlew :app:signingReport` : configuration `upload` avec le fichier, `debug` sans lui.

Création, une seule fois (garder le fichier hors du dépôt) :

```sh
mkdir -p ~/Documents/biclou-keys
# Mot de passe aléatoire, rangé dans le trousseau macOS
security add-generic-password -a upload -s biclou-upload-key -w "$(openssl rand -base64 24)"
# Clé d'envoi, protégée par ce mot de passe
export BICLOU_UPLOAD_KEY_PASSWORD="$(security find-generic-password -s biclou-upload-key -a upload -w)"
/opt/homebrew/opt/openjdk@21/bin/keytool -genkeypair -v \
  -keystore ~/Documents/biclou-keys/biclou-upload.jks -storetype PKCS12 \
  -alias upload -keyalg RSA -keysize 4096 -validity 10000 \
  -storepass:env BICLOU_UPLOAD_KEY_PASSWORD -keypass:env BICLOU_UPLOAD_KEY_PASSWORD \
  -dname "CN=Biclou"
```

`-storepass:env` lit le mot de passe dans une variable d'environnement (page de manuel de `keytool`, JDK 21). `security add-generic-password -w` placé en fin de commande demande le mot de passe au clavier (page de manuel de `security`).

`android/key.properties`, sans mot de passe :

```properties
storeFile=/Users/<vous>/Documents/biclou-keys/biclou-upload.jks
keyAlias=upload
```

Build pour Google Play :

```sh
BICLOU_UPLOAD_KEY_PASSWORD="$(security find-generic-password -s biclou-upload-key -a upload -w)" \
  fvm flutter build appbundle --release --dart-define-from-file=keys.json
# sortie : build/app/outputs/bundle/release/app-release.aab
```

`BICLOU_UPLOAD_KEY_PASSWORD` sert de mot de passe au fichier et à la clé ; `storePassword` et `keyPassword` dans `key.properties` restent possibles et passent avant la variable.

**Clé créée le 2026-12-13** avec ces commandes, sur ce Mac : `~/Documents/biclou-keys/biclou-upload.jks`, alias `upload`, mot de passe dans le trousseau (service `biclou-upload-key`, compte `upload`), `android/key.properties` écrit. Empreinte SHA-256 du certificat (`CN=Biclou`) :

```
EF:A3:DE:25:B8:E0:83:50:FB:9C:63:73:9C:34:A8:55:45:62:99:47:5A:A5:FA:BA:14:55:0F:54:24:FA:07:08
```

Elle signe aussi les APK publiées dans les releases GitHub, dès la 1.0.2 : une mise à jour installée par-dessus doit porter la même clé, sinon Android la refuse et il faut désinstaller. Sur Google Play, l'app est inscrite le 2026-12-14 à la signature par une clé gérée par Google (choix de l'utilisateur) : l'APK de Google Play et celle de GitHub portent deux signatures différentes et ne se remplacent pas l'une l'autre. La release GitHub le dit à l'usager.

Seule la voie `fastlane android github` compile avec `--dart-define=BICLOU_SELF_UPDATE=true`, ce qui fusionne `android/app/src/selfUpdate/AndroidManifest.xml` (`REQUEST_INSTALL_PACKAGES` et `FileProvider` sur `cache/updates/`) et active la vérification et l'installation directe d'APK sur `api.github.com/repos/poka-IT/biclou/releases/latest` (vérification de l'installeur, du certificat `EF:A3:…:07:08`, du SHA-256 de l'APK téléchargé et de la signature de l'archive). L'App Bundle Google Play, l'APK F-Droid et l'IPA iOS n'incluent ni cette permission ni cet appel GitHub. Pour les installations issues de Google Play (`com.android.vending`) et de l'App Store (iOS), l'app vérifie les mises à jour publiées sur le store correspondant via `package:upgrader` (`PlayStoreSearchAPI` et `ITunesSearchAPI`, en passant par `httpStackProvider` / `URLSession` sur iOS, sans dépendance Google Play Core) et propose d'ouvrir la fiche du store dans la bannière et dans Préférences ; sur F-Droid, toute vérification reste inactive.

Sauvegarder le fichier `.jks` et son mot de passe ailleurs que sur ce Mac. Une clé d'envoi perdue se remplace : « If compromised or lost, Google can reset it for you » (GP 9842756). Une nouvelle app est inscrite d'office à la signature par Google : « Your app will be automatically enrolled in quantum-ready, hybrid signing with Google-generated keys » (GP 9842756).

## 4. Google Play, compte personnel

### 4.1 Compte

État au 2026-12-19 : la conversion en compte d'organisation (« poka ») a été validée par Google. L'obligation du test fermé (12 testeurs pendant 14 jours) est levée et la piste Production est active (177 pays et régions + reste du monde, déclaration « Location permissions » pour `ACCESS_FINE_LOCATION` au premier plan envoyée en revue le 2026-12-19). La variable CI `PLAY_TRACK` passe à `production` le 2026-12-19.

Historique de la démarche lancée le 2026-12-14 :

- La console demande un numéro D-U-N-S ; le SIRET seul ne suffit pas (fenêtre « What you'll need to change your account type »). Elle demande aussi un téléphone et une e-mail publics pour la fiche développeur, et un téléphone et une e-mail de contact pour Google, chacun vérifié par un code.
- La micro-entreprise a déjà un D-U-N-S, trouvé dans la recherche UPIK de Dun & Bradstreet (`dnb.com/de-de/upik.html`) : même nom, même code postal et mêmes numéros de voie que le siège du SIRET au répertoire SIRENE (`recherche-entreprises.api.gouv.fr`). L'adresse connue de Dun & Bradstreet et du SIRENE diffère de celle du profil de paiement personnel.
- Site `https://pokapow.fr` vérifié dans la console (« Website verified »), par la propriété Search Console du même compte Google.
- Profil de paiement d'organisation créé avec ce D-U-N-S ; Google l'a rempli depuis Dun & Bradstreet et préviendra qu'il faut fournir un document officiel qui corresponde à ces informations (« you'll need to submit documents that match the business information shown here »). Type « A company or business », 1 à 10 salariés.
- Contact pour Google, téléphone et e-mail publics saisis le 2026-12-14 : Google les a reconnus vérifiés sans code (déjà vérifiés sur le compte personnel). Le téléphone public est celui du contact, au choix de l'utilisateur ; l'e-mail public reste l'adresse développeur déjà affichée.
- Preuve d'organisation envoyée le 2026-12-14 : l'attestation d'immatriculation au Registre national des entreprises (data.inpi.fr, bouton « Attestation RNE »), à la même adresse que Dun & Bradstreet. L'avis de situation SIRENE porte la mention « Aucune valeur juridique n'est attachée à l'avis de situation ».
- Dernière étape, à l'utilisateur seul : la vérification de la personne, ouverte par une notification sur son téléphone Android (« Tap the notification that Google sent to your device »), ou « Try another way ». Le compte reste personnel jusqu'à la fin de la vérification (page About you, « Verify organisation »). Faite par l'utilisateur le 2026-12-14 ; la console affiche ensuite « Google is verifying your new payments profile », « This may take a few days », avec un e-mail au titulaire à la fin.

- [ ] Frais : « There is a US$25 one-time registration fee » (GP 6112435).
- [ ] Informations demandées : nom du développeur, nom légal, adresse légale, e-mail et téléphone de contact, e-mail du développeur, statut de professionnel. « You must verify your contact email address, contact phone number, and developer email address using a one-time password » (GP 13628312).
- [ ] Pièce d'identité officielle si le profil de paiement Google n'est pas déjà vérifié (GP 10841920).
- [ ] « personal account owners must verify access to an Android device using the Play Console mobile app before publishing apps » (GP 6112435).
- [ ] Affichage public : « Google displays your legal name, your country (based on your legal address), and your developer email address on Google Play » (GP 13628312). Prévoir une adresse e-mail dédiée.
- [ ] Statut de professionnel (trader) à déclarer « by February 1, 2027 » ; un loisir sans revenu est « unlikely to be a trader » (GP 17594752). Déclaré professionnel, le téléphone et l'adresse deviennent publics (GP 17594752).
- Vérification des développeurs Android : « For most Play developers, no new action is required for identity verification » et le nom de paquet est enregistré à la création de l'app dans la Play Console (developer.android.com/developer-verification/guides/google-play-console).

### 4.2 Test fermé obligatoire

- [ ] « Developers with personal accounts created after November 13, 2023, must run a closed test for their app with a minimum of 12 testers who have been opted in continuously for at least 14 days » (GP 14151465).
- [ ] Puis demander l'accès à la production : « When you apply, you answer questions to help clarify your app design, testing process, and production readiness » (GP 14151465).
- Hypothèse : chaque testeur doit avoir un compte vélo dans une des villes pour tester la location ; la carte et le planificateur se testent sans compte.

### 4.3 Build

- [ ] Niveau d'API cible : « Starting August 31, 2026: New apps and app updates must target Android 16 (API level 36) or higher » (GP 11926878). Biclou hérite de `flutter.targetSdkVersion`, qui vaut 36 dans Flutter 3.50.2 (`packages/flutter_tools/gradle/src/main/kotlin/FlutterExtension.kt`) : conforme. `minSdk` vaut 24.
- [ ] Format : « From August 2021, new apps are required to publish with the Android App Bundle on Google Play » (developer.android.com/guide/app-bundle). Commande en section 3.
- [ ] `pubspec.yaml` : `version` relevée à chaque envoi (1.0.5+6 au 2026-12-13).
- [ ] Scan en direct des routes de l'API sur le compte de test, rapport `tool/api_reference/live_scan.json` remplacé, aucune route refusée (`docs/api.md` §4.6). `fvm flutter test` échoue si une route a changé depuis le dernier scan.

### 4.4 Fiche

| Champ | Fichier | Limite (source) | Longueur |
| --- | --- | --- | --- |
| Nom | `title.txt` | 30 (GP 9859152) | 30 |
| Description courte | `short_description.txt` | 80 (GP 9859152) | 74 |
| Description complète | `full_description.txt` | 4 000 (GP 9859152) | 3 147 |
| Notes de version | `changelogs/7.txt` | 500 (GP 9859348) | 207 |
| Icône | `images/icon.png` | PNG 32 bits avec alpha, 512 × 512, 1 024 Ko au plus (GP 9866151) | RGBA, 213 Ko, écrite par `tool/brand/make_icons.py` |
| Bannière | `images/featureGraphic.png` | JPEG ou PNG 24 bits sans alpha, 1 024 × 500 (GP 9866151) | RGB |
| Captures | `images/phoneScreenshots/` | de 2 à 8, rapport 2:1 au plus (GP 9866151) | 8 JPEG 1 080 × 1 920 légendées par `tool/screenshots/frame.py` |

Les captures brutes de l'émulateur font 1 080 × 2 400, un rapport de 2,22 que Google Play refuse. `tool/screenshots/frame.py` pose chaque écran sous une légende, sur le fond sombre de l'app, au format 1 080 × 1 920 ; `capture.sh` l'appelle à la fin. Les légendes et l'ordre sont dans `frame.py`.

`fastlane supply` lit ce dossier (docs.fastlane.tools/actions/supply/). La voie `android release` envoie la fiche entière avec chaque build ; une image inchangée n'est pas renvoyée. supply refuse de toucher à la fiche tant qu'aucune release n'existe sur la piste (« Could not find release for version code », mesuré le 2026-12-14) : la première fiche part avec le premier build.

Nom retenu : « Biclou : vélo en libre-service ». Aucune app ne porte le nom Biclou sur Google Play ni sur l'App Store (recherche du 2026-12-14). « Bicloo », nom proche, était la marque du vélo en libre-service de Nantes, retirée en 2023 ; Nantes est sortie des textes des fiches pour ne pas jouer sur cette proximité.

### 4.5 Contenu de l'application

Saisi le 2026-12-14 dans la Play Console : politique de confidentialité (`https://biclou-city.fr/confidentialite/`), pas de publicité, classification IARC (PEGI 3, ESRB Everyone, IARC 3+), pas d'identifiant publicitaire, ni app gouvernementale, ni fonction financière, ni fonction de santé. Fiche : catégorie Cartes et navigation, contact `support@biclou-city.fr`, site `https://biclou-city.fr`. Sécurité des données importée par le fichier CSV de Google (section 4.6), relue et enregistrée le 2026-12-14. Informations de connexion (section 4.7) et public cible (16-17 ans et 18 ans et plus) enregistrés le 2026-12-14.

Service au premier plan : l'envoi de la release en revue demande la déclaration de `FOREGROUND_SERVICE_SPECIAL_USE` (« You must let us know whether your app uses any Foreground Service permissions »), avec tâche « Other », une description et un lien vers une vidéo qui montre l'usage. Déclarée le 2026-12-14 : vidéo de 38 s sur données fictives (`tool/screenshots/record_fgs.sh`, écran du trajet, notification « Trajet en cours » dans le volet, puis « Bravo, vélo bien raccroché »), servie par le site à `https://biclou-city.fr/play/foreground-service.mp4`. Description en anglais : service lancé par la libération d'un vélo, notification du trajet en cours, suivi de la fin du trajet pendant que l'usager roule sans toucher au téléphone, impossible à différer puisque la location est facturée tant qu'elle reste ouverte, arrêt à la fin du trajet ou quand l'app est balayée.

Envoi en revue le 2026-12-14 : 15 changements (contenu de l'app, fiche, testeurs, release 1.0.7 sur Alpha), « Reviews are typically completed within seven days but may take longer ».

Testeurs de la piste Alpha : liste d'adresses « Biclou testeurs » (une adresse au 2026-12-14), lien de retour `https://biclou-city.fr/support/`. La console propose les listes d'adresses ou les groupes Google, l'un ou l'autre. Le groupe `biclou-testeurs@googlegroups.com` (inscription libre) attend la validation d'un captcha à sa création.

- [ ] Politique de confidentialité : « Even developers with apps that do not collect any user data must complete this form and provide a link to their privacy policy » (GP 10787469), plus un lien dans l'app (GP 10144311).
- [ ] Classification IARC : « All apps must have a content rating from the IARC to be on Google Play » ; sans elle, « Apps without a content rating will be removed from the Play Store » (GP 9898843). Réponses prévues (hypothèse sur le résultat : PEGI 3) : ni violence, ni contenu sexuel, ni jeu d'argent, ni échange entre utilisateurs, ni partage de la position avec d'autres utilisateurs ; achats de services réels (tickets de vélo).
- [ ] Public cible : adultes (hypothèse : évite les règles « Familles »).
- [ ] Publicité : aucune.
- [ ] Suppression de compte : obligatoire dès que l'app « directs the user to an app account creation flow outside of the app » ; il faut « an in-app path to delete their app accounts and associated data; and… a web link resource where users can request app account deletion » (GP 13327111). Aucune page ne traite un compte détenu par un tiers ; le bouton « Créer un compte » expose Biclou à cette règle (section 2). Le chemin dans l'app existe depuis le 2026-12-13 ; reste la page web.

### 4.6 Sécurité des données

Définitions (GP 10787469) : « "Collect" means transmitting data from your app off a user's device » ; « "Sharing" refers to transferring user data collected from your app to a third party ». Ne compte pas comme partage : « Transferring user data to a third party based on a specific user-initiated action, where the user reasonably expects the data to be shared ». Aucune page ne traite une app cliente d'un service où l'usager a son compte ; lecture retenue : les données que le code de Biclou envoie à l'opérateur sont collectées, et transmises à la demande de l'usager, donc non partagées.

Flux mesurés dans le code au 2026-12-13 :

| Donnée (catégorie Google) | Destinataire | Quand | Réponse proposée |
| --- | --- | --- | --- |
| Adresse e-mail | opérateur (Keycloak) | connexion | collectée, obligatoire pour le compte, gestion du compte |
| Nom, téléphone, adresse postale, date de naissance (« Other info ») | opérateur | modification du profil | collectées, facultatives, gestion du compte |
| Identifiants utilisateur (`accountId`) | opérateur | chaque appel de compte | collectés, fonctionnement de l'app |
| Identifiants d'appareil : nombre aléatoire par installation (`lib/data/auth/sign_in.dart`) | opérateur | connexion | collectés, gestion du compte |
| Historique d'achats | opérateur | achat d'un ticket | collecté, fonctionnement de l'app |
| Autre contenu de l'utilisateur : message au service client, avis sur un vélo, signalement | opérateur | envoi par l'usager | collecté, facultatif, fonctionnement de l'app |
| Position précise, arrondie à 4 décimales (environ 11 m) | FOSSGIS (OSRM) | itinéraire à pied depuis la position | collectée, facultative, fonctionnement de l'app, non partagée (action de l'usager) |
| Historique de recherche dans l'app | komoot (Photon) | recherche d'adresse | collecté, facultatif, fonctionnement de l'app |
| Carte bancaire (« User payment info ») | page Worldline de l'opérateur | saisie dans la page de paiement, ouverte dans une WebView de l'app (`lib/features/offers/checkout_screen.dart`) | collectée, facultative, fonctionnement de l'app : Google demande de déclarer « Any user data collected or transferred through a WebView which can be opened from your app » (formulaire Data safety, étape 3) |
| Journal et crash | aucun | restent sur le téléphone ; l'usager peut les exporter lui-même | non collectés |

- Chiffrement en transit : oui, aucun appel `http://` dans `lib/`.
- Suppression : l'app transmet la demande de suppression du compte à l'opérateur (Préférences, Compte, « Supprimer mon compte », section 2).
- `mobile_scanner` est retiré depuis le 2026-12-13 : ML Kit, qui envoyait à Google des informations sur l'appareil et l'app « for diagnostics and usage analytics » (developers.google.com/ml-kit/android-data-disclosure), ne fait plus partie de l'app.

### 4.7 Accès pour les relecteurs

- [ ] App content, Sign-in details : « you must provide all required details to enable access to your app » (GP 9859455). « Your sign-in details must be accessible at all times, reusable, and valid regardless of user location » (GP 15748846). « Provide an active demo account » (GP 10788890, point 3.3).
- [ ] À fournir par vous : un compte vélôToulouse dédié aux relecteurs (adresse e-mail et code à 6 chiffres), sans carte bancaire, et ces instructions : choisir Toulouse, se connecter avec le compte fourni, la location demande d'être devant une borne.
- L'opérateur n'accepte qu'un appareil connecté à la fois par compte (texte `loginOtherDeviceBody` de l'app) : avec votre propre compte, la connexion du relecteur échouerait tant que votre téléphone reste connecté. Le compte dédié doit être déconnecté de tout appareil avant chaque revue.

### 4.8 Règles à risque pour un client non officiel

- Usurpation : « Don't imply that your app is related to or authorized by someone that it isn't », exemple cité : « copying the logo of a business entity to falsely suggest it is an official app » (GP 9888374).
- Propriété intellectuelle : « If your app uses another party's trademarks in a way that is likely to cause confusion, your app may be suspended » (GP 9888072).
- Abus d'appareil et de réseau : violation citée, « Apps that access or use a service or API in a manner that violates its terms of service » (GP 9888379).

Mesures déjà prises dans les textes : nom et icône propres à Biclou, aucun logo d'opérateur, aucune marque dans le nom ni dans la description courte, mention « indépendante et non officielle » en première phrase. Mesures à prendre :

- [ ] Lire les CGAU de vélôToulouse et des autres villes à la recherche d'une clause sur les applications tierces (hypothèse : non vérifié).
- [ ] Demander à JCDecaux (et à Tisséo pour Toulouse) une autorisation écrite d'utiliser l'API. Elle sert aussi pour Apple (5.2.2).
- `ApiClient` respecte les limites de débit relevées (docs/api.md §4.1).

## 5. App Store, compte individuel

### 5.1 Compte

État au 2026-12-14 : adhésion active (compte individuel), statut DSA « non-trader », accès à l'API App Store Connect ouvert, clé d'équipe « Biclou CI fastlane » au rôle Gestionnaire d'apps (section 9). L'identifiant de bundle `legal.p2p.biclou` est enregistré par l'API, et la fiche « Biclou : vélo en libre-service » (français, UGS `biclou`) est créée dans App Store Connect.

- [x] « The Apple Developer Program is 99 USD per membership year. Prices may vary by region and are listed in local currency during the enrollment process » (developer.apple.com/programs/enroll/). Prix en euros : non vérifié.
- [ ] « you'll need an Apple Account with two-factor authentication turned on and be the legal age of majority in your region. Make sure to use your legal name in the first and last name fields of your Apple Account » (même page).
- [ ] Nom du vendeur : « Your personal legal name is needed so that you can enter into contracts with Apple. Your name will be displayed as the seller name of your apps on the App Store » (même page).
- [ ] Statut de professionnel (DSA) : « if you're a hobbyist and you developed your app with no intention of commercializing it, you may not be considered a trader ». Déclaré professionnel, adresse, téléphone et e-mail sont publiés sur la fiche dans l'Union européenne ; déclaré non professionnel, la fiche indique que le droit de la consommation ne s'applique pas (developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements).

### 5.2 Xcode et build

- [x] Identifiant du bundle : `legal.p2p.biclou` (`ios/Runner.xcodeproj/project.pbxproj`, cible Runner), enregistré le 2026-12-14 par l'API.
- [x] iPhone seul : `TARGETED_DEVICE_FAMILY = 1` depuis le 2026-12-14, ce qui dispense des captures iPad.
- [x] Signature : `DEVELOPMENT_TEAM` reste absent du projet, et l'identifiant de l'équipe hors du dépôt public. La voie `ios release` (ou `ios signed_ipa`) écrit pour la durée du build `ios/Flutter/Signing.xcconfig`, ignoré par git et inclus par `Release.xcconfig` : signature manuelle, certificat Apple Distribution, profil « Biclou App Store », équipe lue dans le profil. Le certificat est importé dans un trousseau temporaire, supprimé après le build. Vérifié le 2026-12-14 : IPA signée de 27,8 Mo.
- [x] Build : `bundle exec fastlane ios release` (section 9), qui appelle `flutter build ipa` avec des options d'export générées. Sur ce Mac, l'export par Xcode échouait (« Copy failed », « rsync error: syntax or usage error ») parce que le `rsync` 3 de Homebrew passait devant celui du système ; la voie place `/usr/bin/rsync` en tête du PATH pour le build.
- [x] Manifeste de confidentialité : « Starting May 1, 2024, apps that don't describe their use of required reason API in their privacy manifest file aren't accepted by App Store Connect » (developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api) ; Flutter figure dans la liste des SDK concernés (developer.apple.com/support/third-party-SDK-requirements/). Relevé dans l'archive signée du 2026-12-14 : `Flutter.framework` et dix greffons livrent un `PrivacyInfo.xcprivacy`.
- [x] Chiffrement : `ITSAppUsesNonExemptEncryption` vaut `false` dans `Info.plist` depuis le 2026-12-14. Sans elle, App Store Connect pose la question à chaque envoi. Apple : « Set the value to NO if your app… only uses forms of encryption that are exempt » et « Typically, the use of encryption that's built into the operating system, for example, when your app makes HTTPS connections using URLSession, is exempt from export documentation upload requirements » (developer.apple.com/documentation/security/complying-with-encryption-export-regulations). Depuis le 2026-12-14, sur iOS, toutes les requêtes HTTPS de Biclou passent par URLSession (`lib/platform/url_session.dart`, docs/api.md §4.5) : API, Keycloak, géocodage, itinéraires, tuiles de carte et images des actualités ; les pages de connexion et de paiement passent par WKWebView. Android garde Dio sur `dart:io`, dont la pile TLS est embarquée dans le moteur Flutter. Sur iOS, l'app n'utilise donc que le chiffrement du système, le cas que cite Apple, et `ITSAppUsesNonExemptEncryption` peut valoir `false`. Le moteur Flutter embarque toujours BoringSSL (324 chemins `third_party/boringssl` dans le `Flutter.framework` d'une construction pour simulateur, 2026-12-14) ; aucune requête de Biclou ne passe par lui sur iOS. Pour la France : « The import and export of encryption apps distributed in France are also controlled by the French Government » (developer.apple.com/help/app-store-connect/manage-app-information/overview-of-export-compliance).

### 5.3 Fiche (`fastlane deliver`)

`deliver` lit par défaut `fastlane/metadata/<langue>/`, où le dossier `android/` de `supply` passerait pour une langue. `fastlane/Deliverfile` et les voies fixent donc `fastlane/metadata/ios` et `fastlane/screenshots/ios`. Format des fichiers : docs.fastlane.tools/actions/deliver/. Fiche et captures envoyées le 2026-12-14 par `bundle exec fastlane ios metadata`.

| Champ | Fichier | Limite (source) | Longueur |
| --- | --- | --- | --- |
| Nom | `name.txt` | 30 (developer.apple.com/help/app-store-connect/reference/app-information/app-information) | 30 |
| Sous-titre | `subtitle.txt` | 30 (même page) | 27 |
| Texte promotionnel | `promotional_text.txt` | 170 (developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information) | 141 |
| Description | `description.txt` | 4 000 (même page) | 3 147, identique à Google Play |
| Copyright, catégories | `copyright.txt`, `primary_category.txt`, `secondary_category.txt` (hors dossier de langue) | | « 2026 Biclou », Navigation, Voyages |
| Mots-clés | `keywords.txt` | 100 octets (même page) | 97 octets |
| URL d'assistance, marketing, confidentialité | `support_url.txt`, `marketing_url.txt`, `privacy_url.txt` | | |

- Mots-clés : « Names of other apps or companies aren't allowed » (page platform-version-information) : seulement des noms de villes et des mots courants. Le nom de l'app est déjà indexé.
- URL d'assistance : « This URL must lead to actual contact information (legal address, email address, telephone number), as may be required by local law » (même page). La page `/support` doit donner au moins une adresse de contact.
- Notes de version : « This property isn't available for the first version of the app » (même page). La voie `ios release` n'envoie donc pas de notes tant qu'aucune version n'est en vente ; ensuite elle reprend `fastlane/metadata/android/fr-FR/changelogs/<build>.txt`.
- Copyright, obligatoire (même page) : « 2026 Biclou », pour garder le nom de l'utilisateur hors du dépôt public.
- Captures obligatoires : iPhone à Dynamic Island taille moyenne (1206 × 2622 ou 1179 × 2556), sans transparence (developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications). L'app est iPhone seul (section 5.2). `tool/screenshots/capture_ios.sh` capture sur le simulateur « iPhone 18 Pro » (1206 × 2622), puis `tool/screenshots/frame.py ios` écrit les 8 images légendées en 1206 × 2622 et 1320 × 2868 dans `fastlane/screenshots/ios/fr-FR/`.
- Prix et disponibilité, saisis le 2026-12-14 : gratuite, 174 pays ou régions. La Chine continentale est retirée : elle exige un numéro de dépôt ICP et deux évaluations de conformité, et aucune ville de Biclou n'y est. Distribution sur Mac et Apple Vision Pro désactivée.
- Classification par âge, saisie le 2026-12-14 : toutes les réponses à « non » ou « aucun », classification calculée 4+. La vue web de connexion est limitée aux pages de l'opérateur et de ses fournisseurs d'identité (section 2).
- Droits sur le contenu, saisis le 2026-12-14 : l'app affiche du contenu de tiers et en a les droits (données ouvertes de JCDecaux, OpenStreetMap sous ODbL, tuiles CARTO par sa clé, compte de l'usager). Hypothèse juridique, liée au risque 5.2.2 de la section 5.5.

### 5.4 Confidentialité de l'app (App Privacy)

Définition : collecter, c'est « transmitting data off the device in a way that allows you and/or your third-party partners to access it for a period longer than what is necessary to service the transmitted request in real time » ; les partenaires sont « analytics tools, advertising networks, third-party SDKs, or other external vendors whose code you've added to your app ». Pour un paiement saisi hors de l'app : « it is not collected and does not need to be disclosed » (developer.apple.com/app-store/app-privacy-details/).

Lecture retenue (Apple ne traite pas le cas d'un client de service tiers) : les données envoyées à l'opérateur ne sont accessibles ni à l'éditeur de Biclou ni à un partenaire au sens d'Apple, donc non collectées. Réponses publiées le 2026-12-14 :

- Position précise : fonctionnement de l'app, non liée à l'identité, sans pistage (itinéraires OSRM).
- Historique de recherche : fonctionnement de l'app, non lié à l'identité, sans pistage (Photon).

Variante plus large, non retenue : déclarer aussi coordonnées, identifiants, achats et contenu de l'utilisateur, liés à l'identité, fonctionnement de l'app. Google Play a une définition plus large de la collecte ; la section 4.6 y déclare ces données.

### 5.5 Règles de l'App Review à risque

Source : developer.apple.com/app-store/review/guidelines/.

- 5.2.1 : « Don't use protected third-party material such as trademarks… without permission, and don't include misleading, false, or copycat representations, names, or metadata in your app bundle or developer name. »
- 5.2.2 : « If your app uses, accesses, monetizes access to, or displays content from a third-party service, ensure that you are specifically permitted to do so under the service's terms of use. Authorization must be provided upon request. » C'est le risque principal : sans autorisation écrite de JCDecaux, un refus sur ce motif reste possible.
- 4.1(b) : « Submitting apps which impersonate other apps or services is considered a violation of the Developer Code of Conduct ». 4.1(c) : « You cannot use another developer's icon, brand, or product name in your app's icon or name, without approval from the developer. »
- 2.3.7 : « don't try to pack any of your metadata with trademarked terms, popular app names… »
- 2.1(a) : « include demo account info (and turn on your back-end service!) if your app includes a login. If you are unable to provide a demo account due to legal or security obligations, you may include a built-in demo mode in lieu of a demo account with prior approval by Apple. »
- 5.1.1(v) : « If your app supports account creation, you must also offer account deletion within the app. » FAQ : pour un lien externe vers la création de compte, la suppression dans l'app reste due ; « If people need to visit a website to finish deleting their account, include a link directly to the page on your website where they can complete the process » (developer.apple.com/support/offering-account-deletion-in-your-app/).
- 4.8 : pas d'autre service de connexion à ajouter quand « Your app is a client for a specific third-party service and users are required to sign in to their mail, social media, or other third-party account directly to access their content ».
- 3.1.3(e) : « If your app enables people to purchase physical goods or services that will be consumed outside of the app, you must use purchase methods other than in-app purchase ». Les tickets de vélo en relèvent.

### 5.6 Notes de revue et compte de démonstration

- Notes : `fastlane/metadata/ios/review_information/notes.txt`, en anglais pour l'équipe de revue.
- Compte de démonstration : le même compte vélôToulouse dédié qu'en 4.7. `demo_user.txt` et `demo_password.txt` se posent dans `fastlane/metadata/ios/review_information/`, ignoré par git sauf `notes.txt` ; ou se saisissent dans App Store Connect. Vos nom, téléphone et e-mail de contact pour la revue se saisissent de la même façon.

## 6. F-Droid

### 6.1 Conditions

- « All applications in the repository must be Free, Libre and Open Source Software (FLOSS) » (f-droid.org/docs/Inclusion_Policy/).
- « The implementation of proprietary tracking or advertising libraries and analytics tools such as Google Play Services and Firebase and Crashlytics and proprietary ad/tracking SDKs are strictly forbidden in all applications. Upstream developers must implement either a FLOSS alternative or a build flavour that does not require these dependencies » (même page).
- « The Android SDK, Flutter SDK and Hermes have permission to use official prebuilt binaries until Debian provides alternative solutions » (même page).
- « The application should have been actively developed for at least 6 months in public, unless: » l'app a des usagers prouvés, son auteur maintient déjà une app sur F-Droid, ou elle sert un événement (même page, relue avec curl le 2026-12-14 ; le relevé du 2026-12-13 disait « 3 months »). Le modèle de demande de fusion de fdroiddata le redit : « We require the app the be actively maintained for at least 6 month in public ». Le dépôt GitHub public date du 2026-12-12 (API GitHub) : six mois le 2027-06-12. Aucune exception ne s'applique au 2026-12-14 : 21 téléchargements d'APK sur les releases GitHub, et la recherche « duniter » de search.f-droid.org ne renvoie que Ğ1nkgo, d'un autre auteur. La demande est ouverte quand même, sur décision de l'utilisateur (2026-12-14) : la CI de fdroiddata compile la recette, et les relecteurs peuvent la garder en attente jusqu'en juin 2027.
- Licence : `GPL-3.0-or-later`. `fdroid lint` refuse l'identifiant nu `GPL-3.0` (Build Metadata Reference) ; `CONTRIBUTING.md` de `origin/main` dit « la GNU GPL version 3 ou ultérieure », d'où `-or-later`.

### 6.2 Anti-fonctionnalités

Source : f-droid.org/docs/Anti-Features/ et `config/antiFeatures.yml` de fdroiddata.

- `NonFreeNet` (« promotes or depends entirely on a proprietary network service ») : s'applique, API et connexion Cyclocity, tuiles Esri. La construction F-Droid n'a pas la clé CARTO (un secret, absent d'une recette publique) : sa carte prend Esri.
- `TetheredNet` (« depends entirely on a service which is impossible (or not easy) to replace », non appliqué s'il existe « a simple configuration option that allows pointing the app to a running instance of an alternative, publicly available, self-hostable server solution ») : s'applique, le service Cyclocity ne s'auto-héberge pas, et les adresses de Photon et d'OSRM sont des constantes sans réglage.
- `Tracking` : hypothèse, ne s'applique pas. L'app n'embarque aucun outil de mesure ; les tuiles de carte se chargent à l'affichage de la carte, et 5 des 94 raisons `Tracking` de fdroiddata seulement citent des cartes ou des tuiles (relevé du 2026-12-13).
- `NonFreeAssets`, `NonFreeDep`, `NoSourceSince` : ne s'appliquent pas (polices sous OFL).

### 6.3 Dépendances Android (audit du 2026-12-13)

Arbre résolu par `./gradlew :app:dependencies --configuration releaseRuntimeClasspath`. Le scanner de F-Droid classe `com.google.android.gms` et `com.google.mlkit` comme non libres (fdroid.gitlab.io/fdroid-suss/suss.json).

| Greffon | Bibliothèque non libre | Solutions et coût |
| --- | --- | --- |
| `mobile_scanner` 7.5.1 | `com.google.mlkit:barcode-scanning:17.3.0`, qui tire `play-services-mlkit-barcode-scanning`, `play-services-base`, `play-services-basement`, `play-services-tasks`, `firebase-components` et la télémétrie `com.google.android.datatransport`. La variante « unbundled » tire aussi `play-services-mlkit-barcode-scanning` | Retiré le 2026-12-13 : aucun code ne l'utilisait. Si un lecteur de QR code revient un jour : un greffon fondé sur ZXing pour les deux plateformes (hypothèse : à choisir et vérifier) |
| `geolocator_android` 5.3.0 | `com.google.android.gms:play-services-location:21.2.0` | a) Correctif à la construction F-Droid (36 recettes de fdroiddata le font, voir 6.4) : rien à changer dans l'app ; à revérifier à chaque mise à jour de `geolocator_android`. b) Fork libre via `dependency_overrides` pour F-Droid seul (exemple `fr.onyx.lyon1`) : demande un `pubspec.lock` propre à F-Droid. c) Remplacer `geolocator` sur Android par un petit greffon maison sur `LocationManager`, derrière `LocationSource` (`lib/platform/geolocation.dart`, sept appels) : quelques centaines de lignes, et une première position plus lente sans le fournisseur « fused » (hypothèse) |
| autres greffons | aucun paquet `com.google.android.gms`, `com.google.mlkit` ni `com.google.firebase` dans leur arbre | |

Recommandation : retirer `mobile_scanner` dans l'app (fait le 2026-12-13), et appliquer la solution a) pour `geolocator`. Le correctif a été rejoué le 2026-12-13 sur une copie des sources de `geolocator_android` 5.3.0 : plus aucune référence à `com.google.android.gms`. Les paquets de notification en cours d'ajout passent au même contrôle (hypothèse : `firebase_messaging` serait refusé).

### 6.4 Recette fdroiddata

Recette : `docs/fdroid/legal.p2p.biclou.yml`, copie exacte de celle proposée à fdroiddata (passée par `fdroid rewritemeta`, puis `fdroid lint` sans avertissement, fdroidserver 2.4.6, 2026-12-14). Calquée sur la recette Flutter de `io.github.jbinder.sprawlrun` (lue le 2026-12-13) et sur le correctif de `geolocator_android` de `app.alextran.immich` (lue le 2026-12-14) :

- Flutter : srclib `flutter@stable`, puis `git checkout` de la version lue dans `.fvmrc` (3.50.2) ; 34 recettes procèdent ainsi, aucune n'appelle `fvm`.
- `pub get --enforce-lockfile` : `pubspec.lock` doit être à jour dans le commit étiqueté.
- `geolocator_android` : la recette retire `play-services-location` de son `build.gradle`, supprime `FusedLocationClient.java`, fait rendre `LocationManagerClient` à `GeolocationManager.createLocationClient`, puis échoue si une référence à `com.google.android.gms` reste dans le greffon. Une mise à jour de `geolocator_android` qui déplace ce code fait donc échouer la construction F-Droid, sans passer en silence.
- Signature : la recette retire la ligne `signingConfig = ` de `android/app/build.gradle.kts`, F-Droid attend un APK non signé.
- Premier build : `versionName` 1.0.7, `versionCode` 8, commit `ad7b20c` (fiche `en-US` ajoutée ; code de l'app identique à `v1.0.7`, `git diff --stat v1.0.7..ad7b20c` vide sur `lib`, `android`, `pubspec.*`). F-Droid lit les textes dans le commit construit : le tag `v1.0.7` n'a pas la fiche anglaise, et un tag `v1.0.8` aurait ouvert une version iOS pendant la revue de la 1.0.7.
- Un seul APK universel. `fdroidserver` (`update.py`) prend les notes de version dans `changelogs/<versionCode>.txt` d'un build de la recette ou dans `default.txt` : l'APK universel garde le `versionCode` de Google Play et son `8.txt`. Variante par ABI mesurée le 2026-12-14 : l'APK arm64 de Flutter 3.50.2 porte `versionCode` 2008 et pèse 26,3 Mo, contre 70,9 Mo pour l'APK universel ; elle demanderait des notes `1008.txt`, `2008.txt`, `4008.txt`.
- `AutoUpdateMode: Version`, `UpdateCheckMode: Tags ^v[\d.]+$` : une étiquette par version publiée (« Each official release commit… should have a tag », f-droid.org/docs/Submitting_to_F-Droid_Quick_Start_Guide/). `commit` prend le hash complet.
- Catégorie : `Public Transport` seule. Le modèle de demande de fusion demande d'éviter les catégories larges.
- `AuthorName: poka`. Le modèle l'exige et accepte un pseudonyme.
- Textes : F-Droid lit `fastlane/metadata/android/<langue>/` « from the latest release » (f-droid.org/docs/All_About_Descriptions_Graphics_and_Screenshots/). Le modèle de demande de fusion exige `en-US` : fiche anglaise ajoutée le 2026-12-14, publiée aussi sur Google Play (`fastlane android metadata`, même jour). Description courte : 80 caractères au plus, sans point final.

Essai de la recette le 2026-12-14 sur une copie du commit `ad7b20c` : `pub get` sur ce Mac, étapes de correctif de la recette extraites par le lecteur de métadonnées de fdroidserver et jouées dans Debian (`debian:trixie-slim`, `bash -e -u -o pipefail`), puis `flutter build apk --release`. Résultat : APK non signé (`apksigner` : « Missing META-INF/MANIFEST.MF »), aucune chaîne `com/google/android/gms` dans les `classes*.dex` ni dans le manifeste, contre 2 et 2 dans `Biclou-1.0.7.apk` de la release GitHub. Le scanner de fdroidserver ne relève rien dans les sources de Biclou ; ses alertes portent sur `.pub-cache`, que la recette supprime (`scandelete`).

### 6.5 Demande d'inclusion

Personne en dehors de l'équipe F-Droid n'écrit dans fdroiddata : l'app entre par une demande de fusion, relue par ses empaqueteurs. Une fois fusionnée, le robot `checkupdates` lit les tags du dépôt chaque jour et ajoute lui-même chaque nouvelle version (f-droid.org/docs/Submitting_to_F-Droid_Quick_Start_Guide/) : un tag `v<version>` poussé par la compétence `publier-version` suffit.

1. [x] Fiche `en-US`, `pubspec.lock` à jour, commit `ad7b20c` poussé sur GitHub (2026-12-14).
2. [x] `fdroid rewritemeta` et `fdroid lint` sans avertissement ; étapes de la recette essayées (section 6.4). `fdroid build` demande la machine de construction Linux de F-Droid : la CI de la demande de fusion la remplace.
3. [x] Fork public de gitlab.com/fdroid/fdroiddata sous le compte gitlab.com de l'utilisateur, branche `legal.p2p.biclou` non protégée, `metadata/legal.p2p.biclou.yml` identique à la copie de ce dépôt (2026-12-14).
4. [x] Demande de fusion « New app: Biclou » ouverte le 2026-12-14 avec le modèle de fdroiddata : https://gitlab.com/fdroid/fdroiddata/-/merge_requests/62313 (modifications autorisées aux mainteneurs). Elle déclare les six mois non atteints, le correctif de `geolocator_android`, la signature par la clé de F-Droid et l'APK universel.
5. [x] Pipelines de la branche et de la demande (3199109549 et 3199111734) verts le 2026-12-14, tous jobs compris : `fdroid build` écrit « Successfully built legal.p2p.biclou:8 from ad7b20c… » (APK de 70,9 Mo, NDK 28.2.13676358 installé par la machine de construction), `checkupdates` parcourt les tags `v1.0.3` à `v1.0.7`, `fdroid lint` passe. Les seules alertes du scanner portent sur des polices de `.pub-cache`, supprimé par `scandelete`.
6. [ ] Répondre aux relecteurs. Une modification de la recette se fait dans ce dépôt (`docs/fdroid/`) puis sur la branche du fork, les deux identiques.
- Signature : F-Droid signe avec sa clé, et ce choix ne se change plus ensuite (« if you don't enable reproducible build then the apk will be signed with our key so you can't enable it later », modèle de demande de fusion). Signer avec notre clé exige un build reproductible (`Binaries`, `AllowedAPKSigningKeys`, f-droid.org/docs/Reproducible_Builds/) ; l'APK de la release GitHub embarque la clé CARTO et la localisation de Google, F-Droid ne peut pas le reproduire. Android refuse une mise à jour signée par une autre clé : passer d'une installation F-Droid à l'APK GitHub ou à Google Play demande de désinstaller.
- Vérification des développeurs Android : « While you don't have to register your app in order to continue distributing them on open-source repositories, doing so will let your users continue with the same install experience they have today » ; l'empreinte SHA-256 de la clé de F-Droid s'ajoute à l'enregistrement (developer.android.com/developer-verification/guides/open-source-app-registration). Calendrier : extension mondiale « for all apps on certified Android devices in 2027 » (developer.android.com/developer-verification).

## 7. Clé CARTO

- Les builds de magasin lisent `keys.json` par `--dart-define-from-file` (docs/api.md §11.2).
- F-Droid : « F-Droid does not sign up for any API keys. Even if provided by a third party, we include them in both binary and source code releases » (f-droid.org/docs/Inclusion_Policy/). Le build F-Droid n'aura pas la clé : fond Esri, zoom natif 16, image « Map data not yet available » au zoom 17 à Toulouse, conditions d'usage d'Esri non établies (docs/api.md §11.2).
- Une clé compilée dans un APK public se lit. Mesuré le 2026-12-13 : un APK `release` construit avec `--dart-define=CARTO_KEY=<marqueur>` contient le marqueur en clair, `unzip -p app-release.apk lib/arm64-v8a/libapp.so | strings | grep <marqueur>` le trouve. Limiter la clé à l'app Android avec les en-têtes `X-Android-Package` et `X-Android-Cert` que CARTO accepte (FAQ CARTO, docs/api.md §11.2) ; Biclou ne les envoie pas encore. Surveiller la consommation : 5 M de requêtes par mois en usage non commercial (docs/api.md §11.2).

## 8. Licence et App Store

- SPDX : `GPL-3.0-or-later`, cohérent avec `LICENSE` et `CONTRIBUTING.md` de `origin/main` (commit 55f9c8c).
- La FSF a jugé la distribution de code GPL par l'App Store contraire à la licence, à propos de GNU Go sous GPLv2 : « Apple imposes numerous legal restrictions on use and distribution of GNU Go through the iTunes Store Terms of Service, which is forbidden by section 6 of GPLv2 » (fsf.org/news/2010-05-app-store-compliance, 2010). Hypothèse juridique : seul titulaire des droits, vous pouvez publier votre propre code sur l'App Store ; une contribution extérieure fusionnée sous GPL crée le risque. Avant d'en accepter, ajouter à `CONTRIBUTING.md` une permission additionnelle pour l'App Store (section 7 de la GPLv3) ou un accord de contribution.

## 9. Publication automatique

Mise en place le 2026-12-14. La marche à suivre pour une version est la compétence `.claude/skills/publier-version/SKILL.md`.

### 9.1 Chaîne

Un tag `v<version>` poussé lance `.github/workflows/release.yml` :

1. `check` (Ubuntu) : le tag nomme la version de `pubspec.yaml`, puis `flutter analyze` et `flutter test`.
2. `android` (Ubuntu, JDK 21) : `fastlane android github` (release GitHub avec l'APK signée et les notes de `fastlane/release_notes/<version>.md`), puis `fastlane android release` (App Bundle sur Google Play avec les notes de `changelogs/<versionCode>.txt` et la fiche).
3. `ios` (image `xcode-27`, SDK iOS 27 pour éviter l'avertissement `ITMS-90725` d'Apple avant l'échéance d'avril 2027, avec job de repli automatique `ios-fallback` sur `macos-26` si le parc `xcode-27` ne fournit pas de runner) : `fastlane ios release` (IPA signée sur App Store Connect, fiche, soumission à la revue). Une version précédente encore en revue en est retirée d'abord (`withdraw_from_review`), et la nouvelle prend sa place : deliver renomme la version en cours d'édition (`ensure_version!`, fastlane 2.243.0, `deliver/lib/deliver/runner.rb:78`) avant que son `reject_if_possible` la retire de la revue (ligne 82). Relevé le 2026-12-16 : la 1.0.8 en `WAITING_FOR_REVIEW` était la version en cours d'édition au moment de pousser la 1.0.9. Le jeton App Store Connect est rafraîchi après la construction de l'IPA, et la soumission reprend jusqu'à 3 fois sur erreur transitoire Apple sans renvoyer un build déjà arrivé. Côté Android, `fastlane android release` vérifie d'abord la piste cible et promeut automatiquement un `versionCode` déjà envoyé sur une autre piste (ex. `alpha` vers `production`) sans reconstruire l'App Bundle.

Flutter suit `.fvmrc`, Ruby `.ruby-version` (4.0.6), fastlane `Gemfile.lock` (plateformes `arm64-darwin` et `x86_64-linux` comprises). Les actions sont épinglées par empreinte de commit, le jeton du dépôt n'a que les droits de chaque job (`permissions: {}` en tête), et `actions/checkout` ne garde pas le jeton (`persist-credentials: false`). Chaque voie saute ce qui est déjà publié (release GitHub existante, `versionCode` déjà sur une piste de Google Play, build déjà sur App Store Connect) : un run se relance sans doublon.

Protection : les secrets vivent dans l'environnement GitHub `stores`, que seuls les tags `v*` peuvent atteindre ; le ruleset « Release tags » réserve la création, le déplacement et la suppression des tags `v*` aux administrateurs du dépôt.

### 9.2 Secrets de l'environnement `stores`

Aucune valeur n'est écrite dans le dépôt. Les voies lancées sur ce Mac lisent les mêmes secrets dans `~/.config/biclou/` (dossier en 0700, fichiers en 0600) et dans le trousseau.

| Secret | Contenu | Sur ce Mac |
| --- | --- | --- |
| `CARTO_KEY` | clé des tuiles CARTO (section 7) | `keys.json` |
| `BICLOU_UPLOAD_KEYSTORE_BASE64` | clé d'envoi Android, fichier `.jks` en base64 (section 3) | `~/Documents/biclou-keys/biclou-upload.jks`, chemin dans `android/key.properties` |
| `BICLOU_UPLOAD_KEY_PASSWORD` | son mot de passe | trousseau, service `biclou-upload-key`, compte `upload` |
| `SUPPLY_JSON_KEY_DATA` | clé JSON du compte de service Google Play | `~/.config/biclou/play-service-account.json` |
| `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8` | clé d'équipe App Store Connect « Biclou CI fastlane », rôle Gestionnaire d'apps | `~/.config/biclou/asc_api_key.json` et le `.p8` |
| `IOS_P12_BASE64` | certificat Apple Distribution et sa clé privée, `.p12` en base64 | `~/.config/biclou/ios-signing/distribution.p12` |
| `IOS_P12_PASSWORD` | mot de passe du `.p12` | trousseau, service `biclou-ios-p12`, compte `biclou` |

Pour remplacer un secret : `gh secret set <NOM> --env stores --repo poka-IT/biclou < <fichier>` (ou depuis une commande qui l'écrit sur la sortie standard), jamais avec la valeur sur la ligne de commande.

### 9.3 Comptes techniques

- Google Cloud : projet `biclou-play`, API Google Play Android Developer activée, compte de service `biclou-fastlane`, sans rôle Google Cloud. Il est invité dans la Play Console (Utilisateurs et autorisations) sur l'app Biclou seule, avec : voir les informations de l'app, modifier les brouillons, publier en production et sur les pistes de test, gérer les pistes de test et les testeurs, gérer la présence sur le store. Vérifié le 2026-12-14 par `validate_play_store_json_key` et `google_play_track_version_codes`.
- App Store Connect : clé d'équipe au rôle Gestionnaire d'apps. Ce rôle suffit pour l'identifiant de bundle, les certificats et les profils (mesuré le 2026-12-14 : création de l'identifiant, du certificat et du profil par l'API) ; la clé n'a pas le rôle Admin.
- Certificat Apple Distribution créé le 2026-12-14 par `bundle exec fastlane ios certificates`, expire le 2027-12-14. Profil « Biclou App Store » (IOS_APP_STORE). Renouvellement avant l'échéance : `bundle exec fastlane ios certificates renew:true`, qui remet aussi à jour `IOS_P12_BASE64` et `IOS_P12_PASSWORD`.

### 9.4 Variables de l'environnement `stores`

| Variable | Valeur au 2026-12-14 | Rôle |
| --- | --- | --- |
| `PLAY_TRACK` | `production` depuis le 2026-12-19 (avant : `alpha`) | piste Google Play ; `production` depuis la validation du compte d'organisation et l'activation des 177 pays sur la piste Production |
| `PLAY_RELEASE_STATUS` | `completed` depuis la première publication (2026-12-14) | `completed` publie la release sur la piste. `draft` la laisse en brouillon, seul statut que l'API accepte pour une app jamais publiée (mesuré le 2026-12-14 ; hypothèse, d'après les retours d'usage de fastlane supply : « Only releases with status draft may be created on draft app ») |
| `IOS_SUBMIT` | absente depuis la 1.0.7 | `false` garde la version dans App Store Connect sans l'envoyer en revue (cas de la 1.0.6, faute de compte de démonstration) ; absente, chaque version part en revue |

Secrets facultatifs du job `ios`, posés le 2026-12-14 (contact repris des coordonnées de contact du compte Google Play, au choix de l'utilisateur) : `REVIEW_FIRST_NAME`, `REVIEW_LAST_NAME`, `REVIEW_PHONE`, `REVIEW_EMAIL` (contact de l'équipe de revue d'Apple), `REVIEW_DEMO_USER`, `REVIEW_DEMO_PASSWORD` (compte de démonstration). Sur ce Mac, les mêmes valeurs se posent dans `fastlane/metadata/ios/review_information/` (`first_name.txt`, `last_name.txt`, `phone_number.txt`, `email_address.txt`, `demo_user.txt`, `demo_password.txt`), ignoré par git sauf `notes.txt`. App Store Connect refuse toute modification des informations de revue tant que le contact est incomplet (« You must provide a value for the attribute 'contactFirstName' », 2026-12-14) : sans contact, les voies iOS envoient le build sans toucher aux textes de la fiche.

### 9.5 Premier passage, 2026-12-14

Version 1.0.6 (build 7) :

- `check` : 4 min. `android` : 8 min, dont 5 pour l'APK. `ios` : 4 à 7 min, dont 2 min 30 à 4 min pour l'IPA.
- Release GitHub `v1.0.6` publiée par la CI avec `Biclou-1.0.6.apk`, signée par la clé d'envoi (certificat EF:A3:…:07:08 relu par `apksigner`), empreinte conforme aux notes.
- Google Play : build 7 en brouillon sur la piste `alpha`, fiche, icône, bannière, 8 captures et notes envoyées par la CI.
- App Store : IPA signée par la CI ; l'envoi s'est arrêté sur le contact de revue manquant (ci-dessus). Le build 7 est parti de ce Mac par la même voie, `bundle exec fastlane ios release submit:false`.
- Incidents extérieurs du même jour : Maven Central a répondu `429 Too Many Requests` au build Android (le workflow garde depuis le cache Gradle) ; un job iOS est resté 15 minutes sans machine du parc `xcode-27`, puis annulé par GitHub. Les deux se relancent tels quels.
