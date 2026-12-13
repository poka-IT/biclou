# Biclou

Biclou est une application libre pour les vélos en libre-service JCDecaux Cyclocity : vélôToulouse, Vélo'v, Villo!, dublinbikes et 16 autres villes. Elle remplace l'application officielle de l'opérateur, reprend toutes ses fonctions et ajoute un planificateur de trajet qui choisit une station d'arrivée avec de la place.

Biclou est une application indépendante. Elle n'est ni éditée ni approuvée par JCDecaux, Tisséo ou les villes concernées. Elle utilise votre propre compte chez l'opérateur, et vos trajets restent facturés par lui comme avec l'application officielle.

Site : [biclou-city.fr](https://biclou-city.fr) · Licence : [GPL-3.0](LICENSE)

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
| Android | APK dans les [versions publiées](https://github.com/poka-IT/biclou/releases) ; Google Play et F-Droid en préparation |
| iOS | App Store en préparation ; en attendant, compilation depuis les sources avec Xcode |

## Vie privée

Biclou n'a pas de serveur, ne contient ni traceur ni publicité, et ne collecte rien. L'application parle directement à ces services :

| Service | Pour quoi | Ce qu'il reçoit |
| --- | --- | --- |
| API Cyclocity de JCDecaux (`api.cyclocity.fr`, `iam.cyclocity.fr`) | stations, vélos, compte, trajets | ce que l'application officielle lui envoie |
| [Photon](https://photon.komoot.io) (komoot) | recherche d'adresses, nom du point appuyé sur la carte | le texte tapé et le centre de la ville, ou le point appuyé ; jamais votre position |
| [OSRM de FOSSGIS](https://routing.openstreetmap.de) | itinéraires dans les rues | départ et arrivée, arrondis à 10 m environ |
| CARTO ou Esri | fond de carte | les tuiles affichées |

Les jetons de connexion restent dans le stockage sécurisé du téléphone. Le journal reste sur le téléphone ; il n'en sort que si vous l'exportez vous-même. Politique complète : [biclou-city.fr/confidentialite](https://biclou-city.fr/confidentialite).

## Comment Biclou utilise l'API

L'API Cyclocity n'a pas de documentation publique. [`docs/api.md`](docs/api.md) en fait la carte : chaque affirmation y cite sa source (documentation communautaire, mesure datée, capture), et ce qui n'est pas mesuré y est écrit comme hypothèse.

- Deux identités se cumulent : un jeton client qui identifie l'application, et le jeton Keycloak de l'usager pour les routes de compte (`docs/api.md` §1.3, §2).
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
| `website/` | site [biclou-city.fr](https://biclou-city.fr) (Astro) |
| `fastlane/` | fiches des stores (Google Play, App Store, F-Droid) |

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
