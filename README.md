# Biclou

Biclou est une application libre pour les vélos en libre-service JCDecaux Cyclocity : vélôToulouse, Vélo'v, Villo!, dublinbikes et 16 autres villes. Elle remplace l'application officielle de l'opérateur, reprend toutes ses fonctions et ajoute un planificateur de trajet qui choisit une station d'arrivée avec de la place.

Biclou est une application indépendante. Elle n'est ni éditée ni approuvée par JCDecaux, Tisséo ou les villes concernées. Elle utilise votre propre compte chez l'opérateur, et vos trajets restent facturés par lui comme avec l'application officielle.

Site : [biclou-city.fr](https://biclou-city.fr) · [Google Play](https://play.google.com/store/apps/details?id=legal.p2p.biclou) · [App Store](https://apps.apple.com/fr/app/biclou-v%C3%A9lo-en-libre-service/id6847208932) · Licence : [GPL-3.0](LICENSE)

<p align="center">
  <img src="fastlane/metadata/android/fr-FR/images/phoneScreenshots/1.jpg" width="190" alt="Carte en direct des stations en thème sombre" />
  <img src="fastlane/metadata/android/fr-FR/images/phoneScreenshots/3.jpg" width="190" alt="Planificateur de trajet avec vélo au départ et place à l'arrivée" />
  <img src="fastlane/metadata/android/fr-FR/images/phoneScreenshots/5.jpg" width="190" alt="Surveillance des places à l'arrivée pendant le trajet" />
  <img src="fastlane/metadata/android/fr-FR/images/phoneScreenshots/8.jpg" width="190" alt="Carte en thème clair" />
</p>

## Quand s'en servir

- Vous cherchez un vélo, un vélo électrique ou une place libre autour de vous : la carte affiche les disponibilités en direct, et la station la plus proche s'ouvre d'elle-même.
- Vous allez quelque part : indiquez la destination, ou appuyez longuement sur la carte. Biclou propose la station de départ la plus proche, la station d'arrivée la plus proche qui a de la place, l'itinéraire à vélo dans les rues et l'heure d'arrivée.
- Vous partez à plusieurs : louez un vélo pour un ami depuis votre compte, jusqu'à 5 vélos.
- Vous roulez : le mode trajet affiche le temps écoulé, surveille les places à l'arrivée et propose une autre station si elle se remplit. Une notification suit le trajet, appli fermée.
- Vous gérez votre compte : tickets et abonnements, achat par carte, historique des trajets, points de fidélité, réservation d'un vélo là où la ville la permet.

## Fonctions

| Domaine | Ce que fait Biclou |
| --- | --- |
| Carte | Vélos mécaniques, électriques et places en direct ; filtres, dont les stations à terminal de paiement ; stations favorites ; état du réseau |
| Station | Liste des vélos avec batterie et note ; glisser une tuile pour libérer ou réserver le vélo, ou passer par son menu |
| Trajet | Planificateur avec place à l'arrivée, itinéraires dans les rues, mode trajet, écran de fin de trajet, notation du vélo et signalement d'un défaut |
| À plusieurs | Un vélo pour un ami, avec un ticket acheté ou obtenu avec des points |
| Compte | Connexion à plusieurs villes à la fois, session renouvelée sans vous redemander votre mot de passe, profil, offres, paiements, historique, points, aide |
| Confort | Thème clair ou sombre, journal local exportable pour signaler un problème |

## Villes

Toulouse (vélôToulouse), Lyon (Vélo'v), Bruxelles (Villo!), Dublin (dublinbikes), Nantes (Naolib), Séville (Sevici), Valence (Valenbisi), Luxembourg (vel'OH!), Ljubljana (BicikeLJ), Maribor (MBajk), Vilnius, Lund (Lundahoj), Lillestrøm (Bysykkel), Namur (Li Bia Velo), Nancy (vélOstan'lib), Cergy-Pontoise (vélO2), Besançon (Ginko VéloCité), Amiens (Velam), Toyama (CyclOcity) et Mulhouse (carte seulement).

## Installer

| Plateforme | Où |
| --- | --- |
| Android | [Google Play](https://play.google.com/store/apps/details?id=legal.p2p.biclou), APK signé dans les [versions publiées](https://github.com/poka-IT/biclou/releases/latest) (F-Droid en cours de revue : [fdroiddata!62313](https://gitlab.com/fdroid/fdroiddata/-/merge_requests/62313)) |
| iOS | [App Store](https://apps.apple.com/fr/app/biclou-v%C3%A9lo-en-libre-service/id6847208932) |

## Vie privée

Biclou n'a pas de serveur, ne contient ni traceur ni publicité, et ne collecte rien. L'application parle directement à ces services :

| Service | Pour quoi | Ce qu'il reçoit |
| --- | --- | --- |
| API Cyclocity de JCDecaux (`api.cyclocity.fr`, `iam.cyclocity.fr`) | stations, vélos, compte, trajets | ce que l'application officielle lui envoie |
| [Photon](https://photon.komoot.io) (komoot) | recherche d'adresses, nom du point appuyé sur la carte | le texte tapé et le centre de la ville, ou le point appuyé ; jamais votre position |
| [OSRM de FOSSGIS](https://routing.openstreetmap.de) | itinéraires dans les rues | départ et arrivée, arrondis à 10 m environ |
| CARTO ou Esri | fond de carte | les tuiles affichées |

Les jetons de connexion restent dans le stockage sécurisé du téléphone. Le journal reste sur le téléphone ; il n'en sort que si vous l'exportez vous-même. Politique complète : [biclou-city.fr/confidentialite](https://biclou-city.fr/confidentialite).

## Comment fonctionne l'API

L'API Cyclocity n'a pas de documentation publique. Ce dépôt en tient la carte, en trois documents :

| Document | Contenu |
| --- | --- |
| [`docs/api.md`](docs/api.md) | chaque route, chaque parcours (déverrouiller, réserver, acheter), chaque code d'erreur ; chaque affirmation cite sa source (documentation communautaire, mesure datée, capture), et ce qui n'est pas mesuré est écrit comme hypothèse |
| [`docs/api_server.md`](docs/api_server.md) | ce que le serveur lui-même déclare servir : chaque ressource, chaque méthode avec son nom côté serveur, ses paramètres de requête, les types de média qu'elle accepte et rend, et les clients qui l'utilisent. Fichier généré |
| [`tool/api_reference/server_openapi.json`](tool/api_reference/server_openapi.json) | la même description en OpenAPI 3.0, pour les générateurs de code, Swagger UI ou Postman. Fichier généré |

L'essentiel, avec les sections de `docs/api.md` qui le détaillent :

- **Hôtes.** `api.cyclocity.fr` porte l'API métier, `iam.cyclocity.fr` les comptes (Keycloak, un seul realm pour toutes les villes). Toute ressource vit sous `/contracts/{ville}` (`toulouse`, `lyon`...), et les 21 villes partagent la même API (§1).
- **Le serveur se décrit.** Les ressources sont servies par Jersey 3.1.6 (JAX-RS). Une requête `OPTIONS` sur une ressource rend sa description WADL : méthodes, nom Java de chaque méthode, paramètres, types de média, sous-ressources. `tool/api_reference/crawl_server.dart` interroge ainsi toutes les ressources atteignables depuis les chemins connus, sur un compte inventé, et les deux fichiers générés en sortent. Le serveur ne décrit pas les corps : leurs champs sont dans `docs/api.md` (§4.7).
- **Deux identités.** Un jeton client (`Authorization: Taknv1 ...`), obtenu sans compte avec un couple public de l'app officielle, identifie l'application. Les routes `/accounts/{id}/...` exigent en plus l'access token Keycloak de l'usager, dans l'en-tête `Identity` (§1.3, §2).
- **Versions par type de média.** Une ressource se versionne par `Accept` et `Content-Type` : `application/vnd.trip.v6+json`. Un type que la méthode ne déclare pas reçoit `406` ou `415`, et un `Content-Type` en trop peut faire échouer une requête (§3.1, §10.1 point 22).
- **Erreurs.** Corps `{ "code", "message" }` doublé de l'en-tête `Bloot-Error-Code`. Les refus de routage (`404`, `405`, `406`, `415`) et le `403` d'une session de compte expirée sont des pages HTML de Tomcat (§3.2). Dates ISO sans fuseau, en UTC ; montants en centièmes (§3.3, §3.4).
- **Débit.** Environ 40 requêtes par 10 s, moins pour `/bikes`. Au-delà, `429` sur toutes les routes ; après un débit excessif, une machine n'a plus pu joindre l'API pendant plus d'une heure, cause non établie (§4.1).
- **Disponibilités.** Le flux GBFS, public et sans jeton, donne l'état de toutes les stations en une requête (§9).
- **Déverrouiller.** `POST .../subscriptions/{s}/trips` ouvre la borne, qui laisse 60 s pour appuyer sur son bouton. Une autre libération du compte est refusée pendant environ 60 s, et aucune route n'annule une libération. Une réponse perdue se tranche en relisant les trajets, jamais en renvoyant (§4.4, §6.1).
- **Réserver.** 15 min pour 10 points à Toulouse, une réservation à la fois, aucune annulation (§6.2, §5.10).

## Comment Biclou utilise l'API

- Chaque requête est déclarée une fois dans `lib/data/api/routes.dart`. Un test la compare à la requête de l'app Android ou du site officiel qu'elle reproduit, à la description du serveur et au dernier scan en direct sur un compte de test (`docs/api.md` §4.6, §4.7).
- Les disponibilités viennent du flux public GBFS, rafraîchi toutes les 20 s, fusionné avec le catalogue des stations, rafraîchi toutes les 3 min (§9.4).
- `ApiClient` respecte les limites de débit de l'opérateur, reprend une lecture qui échoue sur une erreur passagère, et n'envoie jamais deux fois une écriture : un déverrouillage dont la réponse se perd se vérifie par une relecture (§4).
- Les sondes de `tool/probe/` vérifient l'API réelle sans jamais afficher un jeton.

Cette carte s'appuie sur le travail de la communauté, en particulier [cyclocity-api-doc](https://github.com/yannlombard/cyclocity-api-doc) et [Vélo'v+](https://github.com/DailyXplorer/velov-plus).

## Architecture

Flutter, Riverpod 3 avec génération de code, go_router, flutter_map, dio. Le code de `lib/` est rangé en huit couches ; `test/architecture_test.dart` vérifie leurs imports à chaque lancement des tests.

| Couche | Contenu |
| --- | --- |
| `core` | Dart pur : JSON, erreurs, journal, formats, géographie, interfaces des services de la plateforme |
| `data` | Dart pur : client de l'API, Keycloak, modèles, cache disque |
| `domain` | Dart pur : règles métier (fusion des sources, stations proches, planificateur) |
| `platform` | Adaptateurs des plugins (préférences, trousseau, géolocalisation, notifications) |
| `state` | Providers Riverpod qui branchent `data` et `domain` |
| `ui` | Design system : jetons, thèmes, widgets, textes d'erreur |
| `features` | Écrans |
| `app` | Démarrage, routeur, navigation |

Les règles métier sont des fonctions pures, écrites test d'abord. Toute erreur devient une `AppFailure` avec une référence courte, montrée à l'usager et écrite au journal (`docs/diagnostics.md`). Les règles complètes du code sont dans [`AGENTS.md`](AGENTS.md).

Contenu du dépôt :

| Dossier | Contenu |
| --- | --- |
| `lib/`, `test/` | application et tests |
| `android/`, `ios/` | projets natifs |
| `docs/` | carte de l'API, journal et diagnostics |
| `tool/` | sondes de l'API, génération des icônes et des polices |
| `fastlane/` | fiches des stores (Google Play, App Store, F-Droid) |

Le site [biclou-city.fr](https://biclou-city.fr) a son propre dépôt.

## Développer

Le dépôt fixe la version de Flutter dans `.fvmrc` : passez par [fvm](https://fvm.app).

```sh
fvm flutter pub get
fvm dart run build_runner build --delete-conflicting-outputs   # providers
fvm flutter gen-l10n                                           # textes
fvm flutter analyze
fvm flutter test
fvm flutter run
```

Fond de carte CARTO : placez une clé dans `keys.json` à la racine (`{"CARTO_KEY": "…"}`, ignoré par git) et ajoutez `--dart-define-from-file=keys.json` à `run` ou `build`. Sans clé, la carte prend le fond d'Esri.

Pour un APK : `fvm flutter build apk --release --dart-define-from-file=keys.json`.

## Contribuer

Biclou se construit avec ses usagers. Un bug, une idée, une ville qui se comporte autrement : ouvrez une [issue](https://github.com/poka-IT/biclou/issues). Joignez si possible l'export du journal (écran Aide, rubrique Diagnostic) : il ne contient ni mot de passe ni jeton.

Pour proposer du code, lisez [`CONTRIBUTING.md`](CONTRIBUTING.md). En bref : `flutter analyze` à zéro, tests verts, règles métier testées d'abord, textes visibles en français dans `lib/l10n/app_fr.arb`.

## Licence

Biclou est distribué sous licence [GNU GPL version 3](LICENSE) ou ultérieure. Vous pouvez l'utiliser, l'étudier, le modifier et le redistribuer ; une version modifiée que vous distribuez reste sous la même licence, avec ses sources.

vélôToulouse, Vélo'v, Villo!, dublinbikes et les autres noms de services cités sont des marques de leurs propriétaires.
