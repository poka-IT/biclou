# Diagnostiquer Biclou : journaux et crashs

Biclou écrit tout ce qui se passe dans un journal sur l'appareil : démarrage, navigation, chaque échange HTTP (statut, durée, code d'erreur de l'API), chaque échec avec sa référence, les erreurs non rattrapées et les crashs. Ce document dit où le trouver, comment le récupérer et comment le lire.

## Ce qui est écrit

Code : `lib/core/log/log.dart` (journal), `lib/core/log/redact.dart` (masquage), `lib/app/bootstrap.dart` (branchement des sources d'erreur).

- Un fichier JSONL par jour : `biclou-AAAA-MM-JJ.jsonl`, puis `biclou-AAAA-MM-JJ.2.jsonl` au-delà de 5 Mo.
- Rotation : 25 Mo au total, 14 jours au plus. Les plus anciens partent au démarrage.
- Écriture différée d'une seconde au premier plan ; une erreur est écrite tout de suite. Hors du premier plan, chaque ligne est écrite tout de suite (`writeThrough`, branché sur le cycle de vie dans `lib/app/app.dart`) : le système peut y tuer le processus sans prévenir. Le 2026-12-16, une course finie en arrière-plan n'a rien laissé au journal après la dernière écriture.
- Un crash (`log.fatal`, erreur non rattrapée de Flutter, de la plateforme ou de l'isolat) écrit `last_crash.json` de façon synchrone : l'entrée fatale et les 300 lignes qui la précèdent. Au démarrage suivant, le fichier est renommé `crash-<horodatage>.json` et le journal note `previous run crashed`.
- Un crash natif (signal dans `libflutter.so`, exception Java) tue le processus sans passer par Dart : pas de `last_crash.json`, le journal s'arrête et une nouvelle session (`app start`) reprend au lancement suivant. Seul le logcat de l'appareil (`adb logcat -b crash`) en garde la pile.
- `nav` note l'adresse de la page au sommet, page poussée comprise (`shownLocation`, `lib/ui/shown_location.dart`). Avant la version 1.0.8, une page poussée (`/ride`, `/ride/end/…`) était notée sous l'adresse de base, `/map` le plus souvent.
- Masqués avant écriture : jetons (`Taknv1`, `Bearer`, JWT), mots de passe et codes, cookies, `device_id`, paramètres OAuth (`code`, `state`, `nonce`), IBAN, adresses e-mail (`a***@domaine`). Les positions sont arrondies à environ 100 m.

## Format d'une ligne

```json
{"t":"2026-12-12T10:04:31.512","n":482,"l":"warn","tag":"http","msg":"POST /contracts/toulouse/accounts/…/trips -> 400 812ms","data":{"status":400,"ms":812,"op":"unlock","errorCode":"trips.exception.invalid.customer.maxBikesRented"},"ref":"7HE3ZX"}
```

| Clé | Contenu |
| --- | --- |
| `t` | heure locale de l'appareil |
| `n` | numéro d'ordre dans la session |
| `l` | `debug`, `info`, `warn`, `error`, `fatal` |
| `tag` | origine : `app`, `http`, `auth`, `state`, `nav`, `map`, `location`, `city`, `stations`, `flutter`, `platform`, `isolate`… |
| `msg` | message court |
| `data` | détails structurés (statut, durée, opération, code d'erreur, en-têtes de trace) |
| `err` | texte de l'exception |
| `ref` | référence de l'échec, celle que l'écran d'erreur montre à l'usager |
| `stack` | pile, pour les erreurs inattendues |

La première ligne de chaque démarrage (`tag: app`, `msg: start`) donne la version, le mode de compilation, l'identifiant de session, l'appareil, la ville choisie et le dossier du journal.

## Où est le journal

| Plateforme | Dossier |
| --- | --- |
| Android | `/sdcard/Android/data/legal.p2p.biclou/files/logs` (stockage externe propre à l'app) |
| iOS | `Documents/logs` dans le conteneur de l'app, visible dans l'app Fichiers (« Sur mon iPhone > Biclou ») |
| Autre, ou dossier indisponible | `logs` dans le dossier de support de l'app |

## Récupérer le journal

Android, appareil ou émulateur branché :

```sh
adb pull /sdcard/Android/data/legal.p2p.biclou/files/logs ./biclou-logs
adb logcat -s flutter          # console en direct : avertissements et erreurs, tout en debug
```

Vérifié le 2026-12-12 sur un émulateur Android 15 : le dossier contient un fichier par jour, `biclou-AAAA-MM-JJ.jsonl`, et `adb pull` le copie sans droit particulier.

Simulateur iOS :

```sh
open "$(xcrun simctl get_app_container booted legal.p2p.biclou data)/Documents/logs"
```

iPhone branché :

```sh
xcrun devicectl list devices
xcrun devicectl device copy from --device <id> \
  --domain-type appDataContainer --domain-identifier legal.p2p.biclou \
  --source Documents/logs --destination ./biclou-logs
```

Depuis l'app (prévu) : écran Diagnostic, bouton « Partager le journal ». Il produit un seul fichier texte (`AppLog.exportBundle`) : un en-tête (version, appareil, ville, noms des villes connectées, sans identifiant de compte), puis tous les journaux et crashs du plus ancien au plus récent.

## Lire le journal

L'usager donne la référence affichée sous un message d'erreur (6 caractères, par exemple `7HE3ZX`) :

```sh
cd biclou-logs
grep -h '"ref":"7HE3ZX"' biclou-*.jsonl                     # l'échec
grep -h -B20 '"ref":"7HE3ZX"' biclou-*.jsonl | jq -c .       # avec ce qui l'a précédé
```

Autres requêtes utiles :

```sh
jq -c 'select(.l=="error" or .l=="fatal")' biclou-*.jsonl    # erreurs
jq -c 'select(.tag=="http" and .data.status>=400)' biclou-*.jsonl
jq -c 'select(.tag=="http") | [.t, .msg, .data.errorCode]' biclou-*.jsonl
jq -c 'select(.msg=="start") | .data' biclou-*.jsonl          # démarrages
jq '.entry, (.recent[-30:][] | .msg)' crash-*.json            # dernier crash
```

## Lire un échec

Chaque échec porte un genre (`FailureKind`, `lib/core/error/failure.dart`) qui dit de quel côté est le problème :

| Genre | Côté | Exemples |
| --- | --- | --- |
| `offline`, `timeout`, `insecureNetwork`, `captivePortal` | réseau de l'usager | pas de DNS, délai dépassé, certificat refusé, portail Wi-Fi |
| `connectionLost` | réseau de l'usager ou serveur, indiscernables | connexion fermée ou réinitialisée après son ouverture (`socket.reset`) |
| `serviceDown`, `maintenance`, `rateLimited` | serveurs de l'opérateur | 5xx, contrat en maintenance, 429 |
| `sessionExpired`, `forbidden` | session et droits | refresh refusé, 401, page 403 de Tomcat |
| `business` | refus métier, avec `errorCode` | `trips.exception.invalid.customer.maxBikesRented` |
| `uncertain` | écriture dont l'issue est inconnue | 401 ou 5xx après un déverrouillage : l'app relit l'état |
| `badResponse`, `unexpected` | bug probable de Biclou | réponse illisible, exception inattendue (pile jointe) |

Les codes métier sont listés dans `lib/core/error/error_codes.dart` et expliqués dans `docs/api.md` §7.6. Les règles de reprise et de classement des écritures sont dans `docs/api.md` §4.

## Symboliser un crash natif

Un crash dans `libflutter.so` laisse au logcat (`adb logcat -b crash`) une pile d'adresses. Pour la lire :

1. Révision du moteur : `fvm flutter --version --machine`, champ `engineRevision`.
2. Symboles du moteur : `https://storage.googleapis.com/flutter_infra_release/flutter/<révision>/<variante>/symbols.zip`, variante `android-arm64` pour un build de débogage (`flutter run`, `flutter drive`), `android-arm64-release` pour un APK de production. Le `Build ID` de la pile doit être celui du `libflutter.so` de l'archive (`llvm-readelf -n`).
3. Chaque adresse `pc` passe par `llvm-symbolizer --obj=libflutter.so <adresse>` (NDK, `toolchains/llvm/prebuilt/darwin-x86_64/bin/`).

Exemple, 2026-12-16 : la pile du crash de fin de course en arrière-plan menait de `display_list_deferred_image_gpu_impeller.cc` (une image de `toImageSync`) à `CreateSnapshotSurface` puis à Impeller GLES sans contexte courant. Les transitions de page en étaient la source (`lib/ui/theme/theme.dart`).
