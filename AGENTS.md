# Biclou

Client Flutter des vélos en libre-service JCDecaux Cyclocity : vélôToulouse et 19 autres villes (21 contrats, dont `jcdecauxbike`, contrat de démonstration caché). Il remplace l'app officielle et reprend toutes ses fonctions (carte, réservation, déverrouillage, trajets, offres, compte), plus un planificateur de trajet qui garantit une place à l'arrivée.

Référence de l'API : `docs/api.md`. Journaux et crashs : `docs/diagnostics.md`.

## Commandes

Le dépôt fixe Flutter avec `.fvmrc` : toujours `fvm flutter ...` et `fvm dart ...`.

| But | Commande |
| --- | --- |
| Dépendances | `fvm flutter pub get` |
| Providers Riverpod (`*.g.dart`) | `fvm dart run build_runner build --delete-conflicting-outputs` |
| Textes (`lib/l10n/app_fr.arb`) | `fvm flutter gen-l10n` |
| Analyse | `fvm flutter analyze` (doit rester à zéro) |
| Tests | `fvm flutter test` |
| Sondes de l'API | `fvm dart run tool/probe/<script>.dart` : affichent des statuts et des noms de champs, jamais un jeton |
| Scan en direct des routes | `fvm flutter run -d emulator-5554 --dart-define-from-file=keys.json --dart-define=BICLOU_LIVE_SCAN=true`, puis `adb exec-out run-as legal.p2p.biclou cat files/live_scan.json > tool/api_reference/live_scan.json` (`docs/api.md` §4.6) |
| Requêtes des clients officiels | `python3 -I tool/api_reference/extract_web.py --fetch https://velotoulouse.tisseo.fr/` et `extract_android.py --fetch <commit>` vers `tool/api_reference/` |
| Description du serveur (WADL) | `fvm dart run tool/api_reference/crawl_server.dart --readme <README de cyclocity-api-doc> > tool/api_reference/server_wadl.json`, puis `python3 -I tool/api_reference/render_server.py doc > docs/api_server.md` et `... openapi > tool/api_reference/server_openapi.json` ; `render_server.py --check` dit si les deux rendus sont à jour (`docs/api.md` §4.7) |
| Fond de carte CARTO | `fvm flutter run --dart-define-from-file=keys.json` (même option pour `build`) ; `keys.json` à la racine, ignoré par git : `{"CARTO_KEY": "…"}`. Sans lui, les cartes prennent Esri (`docs/api.md` §11.2) |
| Captures du site et des stores | `tool/screenshots/capture.sh` avec l'émulateur lancé : `integration_test/screenshots_test.dart` sur données fictives, puis `../biclou-website/src/assets/screens/` (dépôt du site, autre chemin par `BICLOU_WEBSITE`) et les captures légendées de Google Play (`tool/screenshots/frame.py android`). iOS : `tool/screenshots/capture_ios.sh` (simulateur « iPhone 18 Pro »), puis `fastlane/screenshots/ios/fr-FR/` (`frame.py ios`) |
| Vidéo du service au premier plan (déclaration Google Play) | `tool/screenshots/record_fgs.sh` avec l'émulateur lancé : `integration_test/foreground_service_video_test.dart` sur données fictives, vers `/tmp/biclou-fgs/foreground-service.mp4`, publiée sur `https://biclou-city.fr/play/foreground-service.mp4` (`public/play/` du site) |
| Publier une version | compétence `.claude/skills/publier-version/` : `pubspec.yaml`, notes en français, tag `v<version>` poussé ; `.github/workflows/release.yml` publie sur GitHub, Google Play et l'App Store par `fastlane/Fastfile` (`docs/publication.md` §9) |
| Voies fastlane à la main | `bundle exec fastlane <android\|ios> <voie>` (Ruby de `.ruby-version`, gems dans `vendor/bundle`) ; `bundle exec fastlane lanes` les liste |
| Icônes et écran de lancement | `python3 tool/brand/make_icons.py` puis `tool/brand/compress.sh` |
| Polices | `tool/brand/make_fonts.sh` |

## Architecture

Huit couches dans `lib/`. `test/architecture_test.dart` vérifie les imports à chaque `flutter test`.

| Couche | Contenu | Peut importer |
| --- | --- | --- |
| `core` | Dart pur : JSON, `AppFailure`, journal, format, géo, interfaces `KeyValueStore` et `LocationSource`, `PrefKeys` | `core` |
| `data` | Dart pur : `ApiClient` et classement des échecs, Keycloak, modèles de l'API, `SignInService`, cache disque | `core`, `data` |
| `domain` | Dart pur : règles métier (fusion des sources de stations, santé du réseau, stations proches, planificateur) | `core`, `data`, `domain` |
| `platform` | Adaptateurs des plugins (préférences, trousseau, géolocalisation) derrière les interfaces de `core` et `data` | `core`, `data`, `platform` |
| `state` | Providers Riverpod qui branchent `data` et `domain` | `core`, `data`, `domain`, `state` |
| `ui` | Design system : thème, widgets, textes d'erreur | `core`, `data`, `domain`, `ui`, `l10n` |
| `features` | Écrans et leur état local | tout sauf `platform` et `app` |
| `app` | Racine de composition : `bootstrap`, routeur, shell, `main` | tout |

Règles :

- `core`, `data` et `domain` n'importent ni Flutter ni plugin. Paquets permis : `dio`, `clock`, `collection`, `latlong2`, `crypto`, `html`, `xml`, `intl`, `meta`, `path`.
- Une règle métier est une fonction pure de `domain` (ou une méthode de service de `data`), testée seule. Un provider la branche, un widget l'affiche. Aucun calcul métier dans un widget ni dans un `build` de provider au-delà de l'appel.
- `state` ne connaît pas les plugins. Les coutures de `lib/state/environment.dart` (`appEnvironment`, `httpStack`, `preferences`, `secretStore`, `locationSource`, `screenWake`, `rideAlerts`) lèvent une erreur sans override ; `lib/main.dart` y branche les adaptateurs de `lib/platform`, les tests y branchent des faux.
- Toute connexion HTTP de l'app prend son adaptateur Dio ou son client `package:http` dans `httpStackProvider` : URLSession sur iOS, seul chiffrement du système (docs/api.md §4.5, docs/publication.md §5.2), dart:io sur Android. Un provider qui construit un service HTTP lui passe cet adaptateur ; un écran n'utilise ni `Image.network` ni `HttpClient` (`HttpImage` de `lib/ui/widgets/http_image.dart` pour une image distante).
- Les classes de service ne sont pas `final` : un test les remplace avec `implements`. Les modèles et les valeurs le sont.
- Le temps se lit par `clock.now()` (package `clock`) dans `core`, `data`, `domain` et `state`. Une fonction qui dépend de l'heure peut aussi la recevoir en argument (`isActiveAt(now)`).
- Une clé de préférence se déclare dans `lib/core/pref_keys.dart`, nulle part ailleurs.

## TDD

- Toute logique de `core`, `data` et `domain` s'écrit test d'abord : le test rouge, puis le code. Les tests de ces couches restent du Dart pur.
- Un bug corrigé commence par le test qui le reproduit.
- Outils partagés :
  - `test/support/fake_http.dart` : `FakeAdapter` (enregistre les requêtes), `FakeResponse.json/.error/.bytes`, `routes({...})`, `readFixture`.
  - `test/support/builders.dart` : `station(...)`, positions (`east`, `north`, `capitole`).
  - `test/support/fakes.dart` : faux des coutures (`MemorySecretStore`, `FakeLocationSource`, `FakeScreenWake`, `MemoryDiskCache`, `FakeStationsApi`), `testOverrides()`, `testContainer()`.
- Fixtures sous `test/fixtures/<domaine>/`, tirées de vraies réponses et réduites. Jamais de jeton, d'adresse e-mail, d'identifiant de compte ni de donnée personnelle.
- Un widget test ne fait aucune E/S réelle (fichiers, réseau, plugins) : les fichiers ne se terminent jamais dans l'horloge simulée. Passer par `testOverrides()`.

## API Cyclocity

- `docs/api.md` est la carte. Une affirmation sur l'API y cite sa source ; sans source, elle est écrite comme hypothèse. Une mesure nouvelle s'y ajoute avec sa date.
- Toute requête est une route de `lib/data/api/routes.dart` : méthode, chemin, `Accept`, `Content-Type`, genre de corps, source (`docs/api.md` §4.6). `ApiClient` ne prend rien d'autre. Une route nouvelle ou modifiée cite la requête d'un client officiel qu'elle reproduit (`android <interface>`, `web <fonction>`) ou, à défaut, `live` ; puis le scan en direct est relancé et `tool/api_reference/live_scan.json` remplacé. Le serveur doit aussi la décrire, avec sa méthode et ses types de média, dans `tool/api_reference/server_wadl.json` (`docs/api.md` §4.7) : avant d'écrire une route, chercher dans `docs/api_server.md` ce que le serveur sert vraiment. `test/data/api/route_conformance_test.dart` échoue tant que ce n'est pas fait.
- `ApiClient` (`lib/data/api/api_client.dart`) applique les règles de `docs/api.md` §4 :
  - lecture reprise jusqu'à 3 fois sur 502, 503, 504, connexion refusée ou coupée ; jamais après un délai dépassé ;
  - un 401, ou la page 403 de Tomcat sur une route de compte, renouvelle les jetons une fois ;
  - une écriture part une fois, sur une connexion neuve. Elle n'est rejouée après un 401 que si l'appel la déclare `idempotent: true` ;
  - `WriteResult` dit si l'échec est certain ou incertain (`writeCertainlyFailed`). Une écriture incertaine se tranche par une relecture ciblée (`docs/api.md` §4.4), jamais par un second envoi ;
  - débit : 9 requêtes `/bikes` par 8 s, 40 requêtes par 10 s.
- Le classement des échecs est dans `lib/data/api/failure_classifier.dart`, en fonctions pures.

## Riverpod

- Riverpod 3 avec génération de code. `ProviderScope(retry: (_, _) => null)` : la seule politique de reprise est celle d'`ApiClient`.
- Rafraîchissement périodique : une minuterie unique armée dans le `build`, qui appelle `ref.invalidateSelf`, annulée par `ref.onDispose`. Les requêtes ne se chevauchent jamais, la valeur précédente reste affichée pendant le rafraîchissement, et la minuterie s'arrête avec le provider quand plus aucun écran visible ne l'écoute. Exemple : `lib/state/stations.dart`.
- `keepAlive` pour les services, les préférences et la session seulement, avec un commentaire `// keepAlive: <raison>`.
- Un provider lié au compte regarde `accountKeyProvider` (`lib/state/session.dart`) : la déconnexion ou le changement de compte le reconstruit sans liste d'invalidations à tenir.
- L'argument d'une famille est une valeur : `String`, `int` ou record.

## Erreurs et journal

- Toute erreur devient une `AppFailure` (`lib/core/error/failure.dart`) : genre, code de l'API, statut, opération, et une référence de 6 caractères montrée à l'usager et écrite au journal.
- Le texte français d'une erreur vient de `describeFailure` (`lib/ui/failure_text.dart`). Un nouveau code d'`ApiError` y reçoit son texte.
- Journal JSONL quotidien, crash dans `last_crash.json`, export en un fichier : `docs/diagnostics.md`. Appels : `log.d/i/w/e`, `log.failure(tag, failure)`. Le journal masque les secrets ; ne pas y mettre de donnée personnelle (nom, adresse, téléphone).

## Interface

- Thèmes clair et sombre (Préférences, Thème ; système par défaut), jetons dans `lib/ui/theme/tokens.dart` (`Palette`, `Space`, `Radii`, `TextStyles`). Pas de couleur, de marge ni de style en dur dans un écran.
- Les couleurs de `Palette` et les `TextStyles` colorés sont des getters du schéma en cours (`PaletteScheme.dark` ou `.light`) : ni `const` devant une expression qui les lit, ni valeur par défaut de paramètre (paramètre nullable, repli dans `build`). `PaletteScope` (`lib/ui/theme/palette_scope.dart`) reconstruit tout l'arbre au changement de thème.
- Icônes `lucide_icons_flutter`. Polices Inter (texte) et Bricolage Grotesque (titres, chiffres).
- Import `package:material_ui/material_ui.dart` ; `package:flutter/material.dart` est déprécié. `cupertino_ui` pour les classes Cupertino.
- Tout texte visible vient de `lib/l10n/app_fr.arb`.
- Cible tactile de 44 points minimum (`Space.touch`).

## Site biclou-city.fr

Le site est dans son propre dépôt, privé (`poka-IT/biclou-website`), cloné à côté de celui-ci : `../biclou-website`. Son README dit comment le construire et le mettre en ligne, et son AGENTS.md donne ses règles. Une nouvelle version de l'app ne lui demande rien : son lien de téléchargement suit la dernière release GitHub. Il change quand l'app change :

- un écran montré sur le site : `tool/screenshots/capture.sh` y écrit les captures ;
- ce que l'app envoie, garde ou journalise : sa page de confidentialité et sa date ;
- le parcours « Supprimer mon compte » : sa page de suppression du compte ;
- les villes (`docs/api.md` §8.1), les jetons de `lib/ui/theme/tokens.dart`, le logo ou les polices : leur copie dans le site.

Puis, dans le dépôt du site : construction, commit, push et mise en ligne, comme le dit son README.

## Écriture

- Code et commentaires en anglais, documents en français.
- Pas de tiret cadratin ni demi-cadratin dans les documents.
- Commits : une ligne de sujet, sur demande de l'utilisateur seulement.
