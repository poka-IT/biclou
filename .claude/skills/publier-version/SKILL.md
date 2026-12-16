---
name: publier-version
description: Publier une nouvelle version de Biclou partout d'un seul push de tag (release GitHub avec l'APK signée, Google Play, App Store) par la CI fastlane de .github/workflows/release.yml, avec les notes de version en français. À utiliser quand on demande de publier, sortir, livrer ou déployer une version, une release, une mise à jour sur les stores, ou de suivre la CI de publication.
---

# Publier une version de Biclou

Un tag `v<version>` poussé lance `.github/workflows/release.yml`. Il vérifie le dépôt (analyse, tests), puis appelle les voies de `fastlane/Fastfile` avec les secrets de l'environnement GitHub `stores` :

| Job | Voie fastlane | Résultat |
| --- | --- | --- |
| `android` | `android github` | release GitHub `v<version>`, APK `Biclou-<version>.apk` signée par la clé d'envoi |
| `android` | `android release` | App Bundle sur Google Play, piste et statut donnés par les variables `PLAY_TRACK` et `PLAY_RELEASE_STATUS`, fiche du store synchronisée |
| `ios` | `ios release` | IPA signée sur App Store Connect, fiche mise à jour, soumission à la revue sauf si `IOS_SUBMIT` vaut `false` |

Chaque voie saute ce qui est déjà publié : un run échoué se relance sans doublon. Comptes, secrets et renouvellements : `docs/publication.md` §9.

## 1. Préalables

- `main` propre et poussée, `fvm flutter analyze` à zéro, `fvm flutter test` vert.
- Une route de l'API ajoutée ou modifiée depuis la dernière version : scan en direct refait (`AGENTS.md`, tableau des commandes).
- Un écran montré sur les stores a changé : captures refaites (`tool/screenshots/capture.sh` sur l'émulateur, `tool/screenshots/capture_ios.sh` sur le simulateur), elles partent avec la version.

## 2. Numéro

Dans `pubspec.yaml`, `version: x.y.z+N` : relever `z` (ou `y` pour une version qui change l'usage), et toujours `N` de 1. `N` est le `versionCode` Android et le numéro de build iOS ; Google Play et App Store Connect refusent un numéro déjà envoyé.

## 3. Notes de version, en français

Lire ce qui a changé pour l'usager depuis la dernière version : `git log --oneline v<précédente>..HEAD` et les diffs de `lib/`. Ne garder que ce qu'un usager voit ou ressent ; le ménage du dépôt, les outils et la CI n'y vont pas.

Deux fichiers :

1. `fastlane/metadata/android/fr-FR/changelogs/<N>.txt` : notes des stores (Google Play, et App Store à partir de la deuxième version publiée). 500 caractères au plus, une puce `• ` par changement, phrases courtes.
2. `fastlane/release_notes/<x.y.z>.md` : liste « Dans cette version » de la release GitHub, une puce `- ` par changement, avec le détail utile (écran, ville, chiffre). La voie ajoute l'en-tête, l'installation, l'empreinte de l'APK et le certificat.

Règles d'écriture (celles de l'utilisateur) : français simple et affirmatif, pas de tiret cadratin ni demi-cadratin, pas de tournure « X, pas Y », pas de formule qui annonce son propre ton, pas de chute en maxime. Relire chaque phrase avant d'écrire le fichier.

Vérifier la longueur : `wc -m fastlane/metadata/android/fr-FR/changelogs/<N>.txt` (500 au plus).

## 4. Commit, tag, push

1. Scan de secrets du diff (le dépôt est public) : clé CARTO, jetons, identifiants de l'équipe Apple et de la clé App Store Connect, adresses e-mail, nom de l'utilisateur.
2. `git commit -m "Version x.y.z"` (une seule ligne), `git push origin main`.
3. `git tag -a vx.y.z -m "Biclou x.y.z"` puis `git push origin vx.y.z`. Le tag doit nommer exactement la version de `pubspec.yaml` : le job `check` refuse sinon. Les tags `v*` sont réservés aux administrateurs du dépôt (ruleset « Release tags ») ; les messages « Cannot create ref » du push sont le contournement accordé à l'administrateur, le tag passe.

## 5. Suivre la CI

- `gh run list --repo poka-IT/biclou --limit 3`, puis `gh run watch <id> --repo poka-IT/biclou --exit-status` en arrière-plan.
- Durées relevées le 2026-12-14 : `check` 5 min, `android` 10 min, `ios` 20 à 30 min.
- Causes extérieures relevées le 2026-12-14, à relancer telles quelles (`gh run rerun <id> --failed`, une fois le run terminé) : Maven Central qui répond `429 Too Many Requests` au build Android ; le job iOS annulé après 15 minutes d'attente avec « The job was not acquired by Runner of type hosted even after multiple attempts » (le parc `xcode-27` était saturé). Si ce parc reste indisponible, `runs-on: macos-26` avec `/Applications/Xcode_26.6.app` convient : App Store Connect accepte Xcode 26 jusqu'en avril 2027. Le 2026-12-16 au soir, deux essais de suite ont fini ainsi (v1.0.10) ; la voie lancée depuis ce Mac, qui a Xcode 27.2 comme la CI, a envoyé et soumis la version en 30 min, traitement du build compris : `bundle exec fastlane ios release` depuis la racine (§9). Elle prend la clé App Store Connect, le certificat et les coordonnées de revue sur ce Mac.
- « A required agreement is missing or has expired » au job iOS (2026-12-16, v1.0.9, sur la lecture `GET /builds` que fastlane répète en attendant le build) : regarder d'abord les accords de l'équipe. Sur developer.apple.com/account, section Contrats : l'« Apple Developer Program License Agreement » de l'équipe (accepté le 2026-12-13). Dans App Store Connect, Business : le contrat des applications gratuites (actif du 2026-12-13 au 2027-12-13). La section « Associé à votre compte de développement » peut montrer un contrat d'un autre programme Apple, en attente, qui refuse toute signature (« Un problème est survenu lors du traitement de votre demande ») : il ne bloque rien, les versions 1.0.6 à 1.0.10 sont passées avec lui. Ce jour-là, la même lecture (`Spaceship::ConnectAPI::Build.all` avec `app_id`, `version`, `build_number` et `platform`) répondait normalement 2 h 30 plus tard, et la 1.0.10 est passée sans rien accepter : cause inconnue, côté Apple. Les accords en ordre, relancer : `gh run rerun <id> --failed` ou la voie locale. Le build déjà envoyé n'est pas refait, et la version déjà renommée n'est pas retirée de nouveau.
- Échec : `gh api repos/poka-IT/biclou/actions/jobs/<job>/logs --allow-escape-sequences | sed 's/\x1b\[[0-9;]*m//g'` et chercher `[!]`. Corriger, commiter sur `main`, puis relancer : `gh run rerun <id> --failed` si le correctif est hors du dépôt (secret, variable, store), sinon déplacer le tag sur le commit corrigé (`git push origin :refs/tags/vx.y.z`, `git tag -d`, recréer, pousser) tant qu'aucune release GitHub n'existe pour lui.

## 6. Après la CI

- `gh release download vx.y.z -p '*.apk' -D ~/Downloads` : l'APK de la release, nommée `Biclou-x.y.z.apk`.
- Google Play : la release est publiée sur la piste `PLAY_TRACK` (`PLAY_RELEASE_STATUS` vaut `completed` depuis la première publication, 2026-12-14) et passe par la revue de Google.
- App Store : avec `IOS_SUBMIT` à `false`, la version attend dans App Store Connect ; sinon elle part en revue et sort d'elle-même une fois acceptée. Une version précédente encore en revue en est retirée par la voie (`withdraw_from_review` du `Fastfile`) et la nouvelle prend sa place : un tag n'attend pas la décision d'Apple (`docs/publication.md` §9.1).
- F-Droid, une fois la demande d'inclusion fusionnée (`docs/publication.md` §6.5) : le robot de F-Droid lit le tag, construit et publie seul en quelques jours. Ses notes viennent de `changelogs/<N>.txt` du commit tagué.
- Le site biclou-city.fr suit seul la dernière release GitHub. Ses captures et ses pages changent seulement dans les cas que liste `AGENTS.md` (section « Site biclou-city.fr »).
- Dire à l'utilisateur, en français : le numéro, les notes, l'état de chaque store, le lien de la release.

## 7. Variables de l'environnement `stores`

`gh variable set <NOM> --env stores --repo poka-IT/biclou --body <valeur>`

| Variable | Valeur au 2026-12-14 | À changer quand |
| --- | --- | --- |
| `PLAY_TRACK` | `alpha` (test fermé) | l'accès à la production est accordé : `production` |
| `PLAY_RELEASE_STATUS` | `completed` | une release doit attendre en brouillon dans la Play Console : `draft` |
| `IOS_SUBMIT` | absente (chaque version part en revue) | une version doit attendre dans App Store Connect sans revue : `false` |

## 8. Renouvellements

- Certificat Apple Distribution et profil « Biclou App Store » : expirent le 2027-12-14. Avant, sur ce Mac : `bundle exec fastlane ios certificates renew:true`. La voie crée le certificat et le profil, range le `.p12` dans `~/.config/biclou/ios-signing/`, son mot de passe dans le trousseau (`biclou-ios-p12`), et met à jour les secrets `IOS_P12_BASE64` et `IOS_P12_PASSWORD`.
- Clé App Store Connect, compte de service Google Play, clé d'envoi Android : sans expiration. En cas de fuite, les remplacer et refaire les secrets (`docs/publication.md` §9).

## 9. Lancer une voie à la main

Depuis la racine, avec les secrets de `~/.config/biclou/` et du trousseau : `bundle exec fastlane <android|ios> <voie>`. `ios signed_ipa` construit l'IPA signée sans rien envoyer (contrôle de la signature). `android metadata` et `ios metadata` ne publient que la fiche (textes, images, captures).
