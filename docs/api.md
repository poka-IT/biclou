# API Cyclocity : cartographie pour Biclou

Biclou remplace les applications officielles des vélos en libre-service JCDecaux (marque Cyclocity) : Vélô Toulouse d'abord, puis les 21 contrats de la plateforme, servis par la même API. Ce fichier décrit cette API telle que Biclou l'utilise ou l'utilisera. Le code de `lib/` y renvoie.

## Sources et notation

Chaque fait porte un repère de source. Une affirmation sans repère est écrite « hypothèse : ».

| Repère | Source | Copie lue pour ce fichier |
| --- | --- | --- |
| DC §x.y | Documentation communautaire `yannlombard/cyclocity-api-doc` (https://github.com/yannlombard/cyclocity-api-doc), avec la numérotation de ses sections. Elle décrit Lyon | `/tmp/vt-research/cyclocity-api-doc/README.md` (2862 lignes) |
| VP §x | Rapport sur Vélo'v+ web (W, https://github.com/DailyXplorer/velov-plus) et iOS (I), avec les références `fichier:ligne` qu'il donne | `/tmp/vt-research/reports/velov-plus.md` |
| WT §x | Rapport de recherche web sur vélôToulouse du 2026-12-12 | `/tmp/vt-research/reports/velotoulouse-web.md` |
| CAP | Capture du 2026-12-12 : réponses de l'API, bundle du site de Toulouse, pages Keycloak (fichier cité entre parenthèses) | `/tmp/vt-live/`, `/tmp/vt-research/api-dl/`, `/tmp/vt-research/gbfs-dl/` |
| MB | Mesuré pour Biclou le 2026-12-12 (relevés transmis par le mainteneur) | |
| SD | Sonde de rédaction du 2026-12-12 : requête envoyée ou source lue pour écrire ce fichier | |
| `lib/...` | Code de Biclou au 2026-12-12 | |

Les commentaires de `lib/` citent ce fichier sous la forme « docs/api.md §x », avec la numérotation ci-dessous (alignée le 2026-12-12). Un fait que ce fichier ne reprend pas cite directement sa source, avec les repères du tableau (« DC §5.3 »).

## Sommaire

1. Vue d'ensemble
2. Authentification
3. Conventions
4. Robustesse
5. Référence des endpoints
6. Parcours
7. Énumérations et codes
8. Multi-villes
9. GBFS
10. Questions ouvertes
11. Services tiers

---

## 1. Vue d'ensemble

### 1.1 Hôtes

| Hôte | Rôle | Authentification | Source |
| --- | --- | --- | --- |
| `https://api.cyclocity.fr` | API métier : `/auth/...` (jeton client), `/contracts/...` (ressources par ville), `/identities/...` (ancien service d'identité), `/documents/...` | jeton client ; en plus, jeton d'identité sous `/accounts/` | DC §2 |
| `https://api.cyclocity.fr/contracts/{c}/gbfs/...` | flux GBFS 2.3 et 3.0 | aucune | DC §10.1 ; MB |
| `https://iam.cyclocity.fr/realms/vls-default` | Keycloak : comptes des usagers, un realm pour tous les contrats | OpenID Connect | DC §3.2 ; CAP (`chunk-L34FY4KI.js`, `iam.realm`) |
| `https://payment.direct.worldline-solutions.com` | page de paiement hébergée (carte bancaire, 3-D Secure) | session Worldline | DC §5.7 |
| `https://api.jcdecaux.com/vls/v3` | open data JCDecaux | clé `apiKey` gratuite | DC §10.2 ; WT §3.2 |

L'API tourne sur Apache devant Spring et Tomcat ; ses erreurs portent un en-tête `Bloot-Error-Code` (DC §2). Les réponses capturées portent `Server: Apache` (CAP, `gbfs_status.h`). Les ressources sont servies par Jersey 3.1.6 (JAX-RS), qui décrit chacune d'elles en réponse à `OPTIONS`, et une adresse hors des chemins de l'API reçoit une page 404 de nginx (mesures du 2026-12-13, §4.7).

### 1.2 Contrats

- Toute ressource métier vit sous `/contracts/{contract}`, où `{contract}` est le `name` du contrat en minuscules. Le segment est sensible à la casse : `/contracts/Toulouse/...` répond 404 (WT §3.1).
- `GET /contracts` rend les 21 contrats, `features` comprises (CAP, `contracts.json` ; DC §11).
- Toulouse : `id` 10001, `name` `toulouse`, `commercialName` `vélôToulouse`, `type` `VLS2`, `url` `https://velotoulouse.tisseo.fr/`, langues `fr` (par défaut), `en` et `es`, 169 features, `inMaintenance: false` (CAP, `contract.json`). Contrat créé le 2024-03-06 (WT §1.1).
- Les règles propres à une ville sont des `features` : `{ active, name, description, parameter: { name, defaultValue, value } }` (DC §9). Biclou ne retient que les features actives (`lib/data/contract/contract.dart`).

### 1.3 Deux couches d'identité

- Le jeton client (`Taknv1`) identifie l'application. Il s'obtient avec un couple `code`/`key` public, sans compte (DC §3, §3.1).
- L'access token Keycloak identifie l'usager. Il part dans l'en-tête `Identity` des routes `/accounts/...` (DC §3).
- Les deux systèmes sont indépendants et se cumulent : une route de compte exige les deux (DC §3).
- Valeurs publiques : couples `code`/`key`, `client_id` Keycloak, URI de redirection, toutes présentes dans les ressources des apps et les bundles des sites (DC §3.1, §3.2). Valeurs personnelles : jetons Keycloak, `accountId`, `device_id`, adresse e-mail.

### 1.4 Le client de Biclou

| Fichier | Rôle |
| --- | --- |
| `lib/data/api/api_client.dart` | `ApiClient` : en-têtes, limites de débit, reprise des lectures, classement des écritures, journal |
| `lib/data/api/client_token_store.dart` | jeton client |
| `lib/data/api/api_config.dart` | hôtes, couple `code`/`key` Android de Toulouse, délais |
| `lib/data/api/media_types.dart` | types de média |
| `lib/data/api/rate_limiter.dart` | fenêtre glissante des limites de débit |
| `lib/data/auth/keycloak_client.dart`, `auth_tokens.dart`, `identity_store.dart` | connexion Keycloak sans navigateur, jetons d'identité, une session par ville |
| `lib/data/auth/city_vault.dart` | entrée du stockage sécurisé qui range un enregistrement par ville |
| `lib/data/stations/stations_api.dart`, `station.dart`, `bike.dart` | stations, GBFS, vélos |
| `lib/state/stations.dart` | rafraîchissements et fusion GBFS et `/stations` v4 |
| `lib/data/contract/contract.dart`, `lib/state/city.dart` | contrats, choix de la ville |
| `lib/data/account/account_api.dart` | routes `/accounts/{id}/...` et devis |
| `lib/data/account/contract_content_api.dart` | contenus publics du contrat : offres, FAQ, CGAU, règles de points, motifs de défaut, événements, actualités |
| `lib/data/account/models/process.dart` | process et paramètres typés |
| `lib/core/error/error_codes.dart`, `lib/core/error/failure.dart` | codes métier, catégories d'échec |
| `lib/core/json.dart` | lecture des dates |

---

## 2. Authentification

### 2.1 Jeton client (`Taknv1`)

**Création.**

```http
POST https://api.cyclocity.fr/auth/environments/PRD/client_tokens
Content-Type: application/json

{ "code": "<code public>", "key": "<clé publique>" }
```

Réponse `200 { "refreshToken": "<uuid>", "accessToken": "<JWT>" }` (DC §3.1 ; CAP, `takn` et `takn_android`). La requête part sans `Taknv1` (DC §4.5). Le couple web de Toulouse obtient 200 (WT §4.1).

**Renouvellement.**

```http
POST https://api.cyclocity.fr/auth/access_tokens
Content-Type: application/json

{ "refreshToken": "<uuid>" }
```

Réponse `200 { "accessToken": "..." }` ; le refresh token reste le même (DC §3.1). Refresh token expiré : `401`, en-tête `Bloot-Error-Code: auth.error.token.expiredRefreshToken` ; il faut alors refaire `client_tokens` (DC §3.1). Un refresh token Keycloak envoyé ici reçoit `401 auth.error.token.badRefreshToken` (DC §3.3, rapporté par VLSKit). La durée de vie du refresh token client n'est relevée dans aucune source.

**Usage.** `Authorization: Taknv1 <accessToken>` sur toutes les routes de `api.cyclocity.fr` hors `/auth/...` ; le GBFS s'en passe (DC §3, §10.1 ; MB). VLSKit rapporte que `Authorization: Bearer <jeton client>` est accepté comme alias (DC §3.3, non revérifié).

**Durée de vie : 2 h.** `exp` moins l'heure de capture vaut 7 199 s pour chacun des deux couples de Toulouse (CAP, `takn`, `takn_android`) ; DC §3 donne 2 h.

**Format.** JWT `RS256`, en-tête `{"alg":"RS256","zip":"DEF"}`. Une fois décodé du base64url, le payload est un flux zlib avec en-tête (premiers octets `78 9c`) ; un décodeur DEFLATE brut échoue (CAP ; SD : Python `zlib` réussit en `wbits=15` et échoue en `wbits=-15` sur « invalid stored block lengths » ; Dart 3.14.2 `ZLibDecoder(raw: false)` réussit, `ZLibDecoder(raw: true)` lève `FormatException`). Claims : `sub` (le `code`), `aud` (`urn:takn-domain:cyclo:PRD`), `exp`, `ver` (`"1"`), `prm` ; aucun `iat` (CAP). `prm` associe chaque micro-service `com.jcdecaux.cyclocity.<service>` à `ten` (contrats autorisés) et `rol` (rôles) (DC §3.1 ; CAP).

**Rôles des deux couples de Toulouse** (CAP, décodage des jetons du 2026-12-12) :

| Rôles | Couple web `vls.web.toulouse:PRD` | Couple Android `vls.android.toulouse:PRD` |
| --- | --- | --- |
| `accounts:client`, `bikes:read`, `contents:read`, `contracts:read`, `documents:client`, `events:read`, `faqs:read`, `identities:client`, `news:read`, `offers:read`, `parkings:read`, `rewards:read`, `shops:read`, `stationevents:read`, `stations:read` | oui | oui |
| `cards:read`, `pricing:read`, `stationbikes:read`, `processes.patch.mail:read`, `processes.patch.mail:write`, `processes.patch.mail:resume` | oui | non |
| `defects:read`, `rewards-read-status:write` | non | oui |
| contrats listés dans `ten` | 21 | 21 |

Effets relevés :

- `GET /contracts/{c}/defect-type-groups` : `403 role.not.allowed` avec le couple web, 200 avec le couple Android (MB). Même constat à Lyon (DC §5.1).
- `GET /contracts/toulouse/stations/1/bikes` : `403 role.not.allowed` avec le couple Android, 200 avec le couple web (SD). Hypothèse : cette route exige `stationbikes:read`, d'après le nom du rôle.
- Le couple Android ne porte aucun rôle `processes`. L'app Android officielle lance pourtant des process (DC §6) : `POST .../processes` ne dépend donc pas de ces rôles. Hypothèse : `processes.patch.mail:*` sert au changement d'adresse e-mail du site ; son absence sur `PATCH .../processes/{id}` (reprise d'un process) n'a pas été mesurée (§10.1).

**Contrats couverts.** Les `ten` du jeton Android de Toulouse listent les 21 contrats (MB ; CAP). Biclou utilise donc un seul jeton client pour toutes les villes (`lib/data/api/api_config.dart`). L'usage est mesuré sur `toulouse` (SD : `GET /contracts/toulouse/bikes?stationNumber=1` répond 200 avec ce jeton). Hypothèse : les 20 autres contrats l'acceptent de même, puisqu'ils figurent dans `ten`.

**Origine des couples `code`/`key`.** Ils sont identiques pour tous les usagers, liés à aucun compte, et JCDecaux peut les changer (DC §3.1).

- Site web d'une ville : le bundle Angular porte `oAuth:{authHost, env:"PRD", clientKey, clientCode}` ; pour Toulouse, `https://velotoulouse.tisseo.fr/chunk-L34FY4KI.js`, `clientCode: "vls.web.toulouse:PRD"` (WT §4.1 ; CAP).
- App Android : `res/values/strings.xml` de l'APK, clés `auth_code` et `auth_key`, à côté de `iam_client`, `redirect_uri`, `api_url` (DC §3.1).
- App iOS : capture réseau du `POST client_tokens` au premier lancement (DC §3.1). Hypothèse : le code iOS de Toulouse est `vls.ios.toulouse:PRD`, par analogie avec Lyon (WT §4.1, non testé).
- Biclou emploie le couple Android de Toulouse, `vls.android.toulouse:PRD`, pour son accès à `defect-type-groups` (MB). Le code et la clé sont dans `lib/data/api/api_config.dart` ; ce fichier ne les recopie pas.

**Dans Biclou** (`lib/data/api/client_token_store.dart`) :

- un seul appel à la fois (single flight) ; cache disque (préférence `api.clientToken`) pour démarrer sans attendre ;
- renouvellement 10 min avant `exp` (`ApiConfig.clientTokenMargin`) : `access_tokens` d'abord, `client_tokens` si ce renouvellement est refusé, sauf sur un échec réseau ;
- invalidation sur un 401 (`ApiClient._renewAuth`, §4.5).
- `jwtExpiry` décode le payload en zlib quand son premier octet vaut `0x78`, en DEFLATE brut sinon. Corrigé le 2026-12-12 : le décodage brut seul échouait sur un vrai jeton (SD), et un jeton relu du cache disque passait pour frais quel que soit son âge (`test/data/api/client_token_store_test.dart`).
- Une page HTML servie en 200 (portail Wi-Fi) devient `badResponse` (`clientToken.notJson`) ; une erreur de transport suit le classement commun (`classifyTransport`, §4.2).
- **Conséquence.** Hypothèse : un jeton client expiré reçoit un 401 (comportement non relevé). Une lecture publique s'en remet par une invalidation et un second essai. Une route de compte ne renouvelle que l'identité (`_renewAuth(Auth.account)`), reçoit un second 401 et finit en `sessionExpired`.

### 2.2 Keycloak

**Points d'entrée** du realm `vls-default`, découverte sur `/.well-known/openid-configuration` (DC §3.2). URL relatives à `https://iam.cyclocity.fr/realms/vls-default` :

| Rôle | Chemin |
| --- | --- |
| autorisation | `/protocol/openid-connect/auth` |
| jeton | `/protocol/openid-connect/token` |
| déconnexion | `/protocol/openid-connect/logout` |
| userinfo | `/protocol/openid-connect/userinfo` |
| clés publiques (JWKS) | `/protocol/openid-connect/certs` |
| introspection, révocation | `/protocol/openid-connect/token/introspect`, `/protocol/openid-connect/revoke` |
| compte de l'usager (JSON) | `/account`, avec `Authorization: Bearer <access token>` et `Accept: application/json` |

PKCE `plain` et `S256` sont déclarés ; parmi les grants déclarés, seuls `authorization_code` et `refresh_token` servent aux clients publics (DC §3.2).

**Clients**, tous publics et sans secret (DC §3.2) :

| `client_id` | Front | `redirect_uri` | Source |
| --- | --- | --- | --- |
| `vls-web-{c}` | site de la ville | `{url}openid_connect_login` | DC §11 ; CAP (bundle : `iam.client: "vls-web-toulouse"`, `iam.scope: "openid email"`) ; MB |
| `vls-android-{c}` | app Android | même URI, interceptée par l'app | DC §3.2 ; CAP (`kc_login.html` : `client_id=vls-android-toulouse`, `client_data.ru` = `https://velotoulouse.tisseo.fr/openid_connect_login`) |
| `vls-ios-{c}` | app iOS | même URI | DC §3.2 pour Lyon ; hypothèse pour Toulouse (WT §4.1) |

`{url}` est le champ `url` du contrat, barre finale comprise (CAP, `contracts.json`). Le client web avec cette redirection répond 200 pour chaque contrat sauf `mulhouse` (400 pour le client web comme pour le client Android) et `jcdecauxbike` (400 pour le client web, 200 pour le client Android) (MB). Un `redirect_uri` hors du chemin `/openid_connect_login`, sur un autre domaine ou avec un schéma personnalisé reçoit `400 Paramètre invalide : redirect_uri` (DC §3.2).

**Un compte, un appareil.** Keycloak lie un compte à un `device_id`. Un autre `device_id`, ou une session restée ouverte ailleurs, reçoit une page 400 « Accès refusé. Ce compte est déjà en cours d'utilisation sur un autre appareil. » (DC §3.2). À Lyon, `vls-ios-lyon` applique cette règle et `vls-web-lyon` laisse le site et une app tierce connectés ensemble, « observé, non confirmé par l'opérateur » (VP §2.3 ; I `DECISIONS.md:39`, W `docs/api-notes.md:22`). Le comportement de `vls-web-toulouse` n'est pas vérifié (§10.1). Biclou utilise `vls-web-{c}` pour cette raison (`ApiConfig.keycloakClientId`). Pour libérer une liaison : se déconnecter dans l'app officielle ; ou, dans la console `https://iam.cyclocity.fr/realms/vls-default/account/#/security/device-activity`, « Déconnecter tous les appareils » ; ou « Code secret oublié ? » ; ou le service client. Selon VP, une déconnexion par API et un changement de code ne la libèrent pas (VP §2.3, W `docs/api-notes.md:25-27`).

**Connexion sans navigateur, étape par étape** (DC §3.2 ; VP §2.3 ; CAP, `kc_login.html`, `kc_device.js`) :

1. Générer `state`, `nonce` et `code_verifier`, puis `code_challenge = base64url(SHA-256(code_verifier))` (VP §2.3).
2. `GET /protocol/openid-connect/auth?client_id=vls-web-{c}&response_type=code&scope=openid email&ui_locales=fr&redirect_uri={url}openid_connect_login&code_challenge=…&code_challenge_method=S256&state=…&nonce=…`. Les redirections se suivent à la main, avec un jeu de cookies privé, et seulement vers `https://iam.cyclocity.fr` sous `/realms/vls-default/` (VP §2.3, W `auth-protocol.ts:35-39`). `kc_idp_hint={alias}` saute la page et part chez un fournisseur d'identité (DC §3.2).
3. Réponse 200 HTML avec `form#kc-form-login`. Action : `https://iam.cyclocity.fr/realms/vls-default/login-actions/authenticate?session_code=…&execution=…&client_id=…&tab_id=…&client_data=…`. Champs : `username` (« Votre email »), `password` (« Votre code secret (6 chiffres) »), `credentialId` caché et vide. Lien du fournisseur de Toulouse : `/realms/vls-default/broker/toulouse-tisseo/login?client_id=…`. Thème `vls-toulouse` (CAP, `kc_login.html`). `client_data` (JSON base64url `{ru, rt, st}` : redirection, type de réponse, état) et `tab_id` se renvoient tels quels (DC §3.2 ; CAP).
4. `POST` du formulaire en `application/x-www-form-urlencoded`, sur l'action suivie de `&kc_locale=fr`, avec les champs cachés recopiés, `username`, `password` (6 chiffres) et `credentialId=` vide (DC §3.2 ; VP §2.3). Réponses possibles :
   - 200 avec `form#vls-form-device-id` et un champ caché `device_id` : étape 5 ;
   - 200 avec de nouveau `form#kc-form-login` et un message : identifiants refusés (DC §3.2 ; VP §2.3) ;
   - 400 HTML contenant « autre appareil » : refus un compte, un appareil (DC §3.2) ;
   - 302 vers la redirection : connexion achevée sans formulaire d'appareil ; VP gère ce cas sans l'avoir observé (VP §2.3) ;
   - toute autre page : action requise par Keycloak (CGU, profil, vérification d'e-mail) ; VP renvoie alors l'usager vers l'app ou le site officiel (VP §2.3).
5. `POST` du formulaire d'appareil avec ses champs cachés et un `device_id` stable (DC §3.2). Dans un navigateur, `kc_device.js` calcule une empreinte broprint.js, la place dans `#device_id` et clique `#vls-device-id-submit` (CAP, `kc_device.js`). L'app mobile envoie un identifiant numérique persistant (DC §3.2) ; Vélo'v+ iOS garde un UUID dans le trousseau, déconnexion comprise (VP §2.3, I `Session.swift:51-62`).
6. 302 `Location: {redirect_uri}?state=…&session_state=…&iss=…&code=…`, avec les cookies `KEYCLOAK_SESSION` et `KEYCLOAK_IDENTITY` (Max-Age 2 592 000 s, soit 30 jours) (DC §3.2). Le client s'arrête sur cette redirection sans la charger, vérifie `state` et l'absence d'`error`, et lit `code` (VP §2.3).
7. `POST /protocol/openid-connect/token` avec `grant_type=authorization_code`, `code`, `code_verifier`, `redirect_uri`, `client_id`. Réponse : `{ access_token, expires_in, refresh_expires_in, refresh_token, token_type: "Bearer", id_token, session_state, scope }` (DC §3.2).
8. Vérifier l'`id_token` : signature RS256 contre `/certs`, `iss`, `aud`, `nonce` (VP §2.3, W `auth-protocol.ts:157-158`).

Si le parcours expire (validation d'e-mail trop longue, par exemple), la redirection porte `error=temporarily_unavailable&error_description=authentication_expired` : repartir de l'étape 2 (DC §3.2, §4.2).

La page de connexion charge `authChecker.js`, qui relit toutes les 2 s le cookie de session dans le navigateur et recharge la page quand une session apparaît (CAP, `kc_authChecker.js`). DC §3.2 décrit à la place un appel réseau vers `login-actions/restart` toutes les 2 s. Ni l'un ni l'autre ne concerne un client sans navigateur.

**Fournisseurs d'identité (brokers).** Relevé par contrat (MB) : `lyon`, `seville`, `bruxelles`, `valence` et `amiens` proposent Google et Apple ; `besancon` propose `besancon-ginko` ; `toulouse` propose `toulouse-tisseo`. La feature `external_idp.enabled` vaut `true` pour `besancon` et `toulouse` seulement (CAP, `contracts.json`). Parcours observé à Lyon (DC §3.2) : `/broker/{alias}/login` -> 303 chez le fournisseur -> retour sur `/broker/{alias}/endpoint` -> à la première connexion, `login-actions/first-broker-login` puis `broker/after-first-broker-login` -> `login-actions/post-broker-login` sert le même formulaire `vls-form-device-id` -> redirection avec `code`. La page du fournisseur est hors de Keycloak : hypothèse, elle demande un navigateur intégré, et Biclou la range dans le cas `needsBrowser`. Un compte créé par un fournisseur n'a pas de code secret tant que l'usager n'en définit pas un par `login-actions/reset-credentials` (DC §3.2, comportement standard de Keycloak non testé).

Hôtes des fournisseurs, relevés le 2026-12-13 sans compte : `GET` de la page d'autorisation publique (avec `kc_idp_hint`, ou en lisant les liens de la page de Lyon), puis du lien `/broker/{alias}/login`, avec un jeu de cookies jeté ensuite. Chaque lien répond `303` vers le fournisseur :

| Alias | Hôte du fournisseur |
| --- | --- |
| `toulouse-tisseo` | `authentification-client.tisseo.fr` (`/auth/realms/ceic/protocol/openid-connect/auth`) |
| `besancon-ginko` | `connect.ginko.voyage` (`/realms/ginko/protocol/openid-connect/auth`) |
| `lyon-apple` | `appleid.apple.com` (`/auth/authorize`) |
| `lyon-google` | `accounts.google.com` (`/o/oauth2/v2/auth`) |

Les alias de Séville, Bruxelles, Valence et Amiens n'ont pas été relevés.

**Rafraîchissement.** `POST /protocol/openid-connect/token` avec `grant_type=refresh_token`, `refresh_token`, `client_id` (DC §3.2). L'app officielle en envoie jusqu'à quatre en parallèle au démarrage et tous répondent 200 (DC §3.2) ; VP §6 point 4 décrit les refresh tokens comme à usage unique. Un rafraîchissement unique à la fois, qui enregistre aussitôt le nouveau refresh token, convient dans les deux cas. Seul un 400 ou un 401 du point jeton signifie une session révoquée ; tout autre échec garde la session (VP §2.4). Compte supprimé : `400 invalid_grant` « Session not active » (DC §6.5).

**Déconnexion.**

- DC §3.2 et §7.5 : `GET /protocol/openid-connect/logout?id_token_hint={id_token}&post_logout_redirect_uri={url}openid_connect_logout&state={state}` -> 302 vers cette URI. Un `POST /logout` avec `refresh_token` ferme la session mais ne libère pas toujours la liaison d'appareil.
- VP §2.4 : `POST /logout` (`client_id`, `refresh_token`), confirmé sur un 2xx à corps vide ; sans refresh token, le `GET` avec `id_token_hint`, confirmé sur 2xx, 302 ou 303.
- L'app officielle retire ensuite son jeton de notification : `DELETE /accounts/{id}/devices` (DC §7.5).
- L'API accepte encore l'access token après la fermeture de la session Keycloak, vraisemblablement jusqu'à son expiration (DC §7.5).

**Durées de vie** (DC §3) : access token `expires_in: 1800` (30 min) depuis le 2026-11-18, 900 s avant ; refresh token `refresh_expires_in` d'environ 2 590 000 s (30 jours) ; cookies `KEYCLOAK_*` 30 jours (DC §3.2). VP §2.4 cite 15 min, d'après une copie antérieure de DC. Un client lit `expires_in` à chaque réponse.

**Contenu de l'access token** (Lyon, DC §3.2) : `sub` et `preferred_username` portent l'identifiant Keycloak, en général l'adresse e-mail ; aucun claim `email` ; `azp` porte le client ; rôles du realm `contract-lyon-user`, `default-roles-vls-default`, `offline_access`, `uma_authorization`. Certains comptes ont un identifiant sans `@` (DC §3.2).

**Création de compte.** Elle se fait dans Keycloak : `login-actions/registration`, formulaire `kc-register-form` (`email`, `password`, `password-confirm`), puis vérification de l'adresse. Le compte Cyclocity naît au premier `GET /accounts/{email}/id` (DC §3.2). L'app Android y mène directement par `prompt=create` (DC §3.2).

**Dans Biclou** (`lib/data/auth/keycloak_client.dart`, `auth_tokens.dart`, `identity_store.dart`) :

- le parcours ci-dessus, avec `response_mode=query`, `scope=openid email`, `ui_locales=fr`, `kc_idp_hint` optionnel et un `device_id` stable (préférence `auth.deviceId`, `lib/core/pref_keys.dart`, tirée par `SignInService.deviceId`) ;
- redirections et formulaires suivis seulement sous `https://iam.cyclocity.fr/realms/vls-default/`, comme VP ; ailleurs : `needsBrowser` et une ligne de journal (corrigé le 2026-12-12) ;
- vue web de connexion (`lib/features/login/web_login_screen.dart`, règle `webLoginNavigation` de `lib/domain/web_login_policy.dart`, tests dans `test/domain/web_login_policy_test.dart`, ajouté le 2026-12-13) : la page reste dans la vue web sous `https://iam.cyclocity.fr/realms/vls-default/` et sur les quatre hôtes de fournisseurs du tableau ci-dessus ; l'URI de redirection termine la connexion ; tout autre lien (page web, `mailto:`, `tel:`) s'ouvre hors de l'app, sans être chargé. Les cadres qu'une page intègre chargent librement : la règle porte sur le cadre principal, le seul qu'Android soumet à l'app (`webview_flutter_android` 4.14.1, `_handleNavigation`). Hypothèse : les contrats à Google et Apple dont l'alias n'est pas relevé passent par les mêmes hôtes ; un fournisseur absent de la liste s'ouvrirait dans le navigateur, où la connexion ne peut pas revenir à l'app ;
- refus classés : page « autre appareil » -> `otherDevice` ; formulaire de connexion -> identifiants refusés ou compte bloqué ; autre page -> `needsBrowser` ;
- `id_token` : `iss`, `aud` et `nonce` vérifiés ; signature non vérifiée, le code s'appuyant sur TLS (OIDC Core §3.1.3.7) ;
- expiration tirée de `expires_in` (300 s si absent), marge de 60 s ; rafraîchissement en single flight par ville ; stockage sécurisé sous la clé `sessions.v2` (§2.2, plusieurs villes) ;
- **plusieurs villes** (`lib/data/auth/identity_store.dart`, `city_vault.dart`, `lib/state/session.dart`, tests dans `test/data/auth/` et `test/state/session_test.dart`) :
  - une session par contrat, autant de villes que l'usager le veut. Se connecter à une ville ne touche pas les autres ;
  - stockage sécurisé : une entrée `sessions.v2` qui contient un objet JSON indexé par contrat (jetons, client, `accountId`). L'adresse et le code de la reconnexion silencieuse suivent la même forme sous `auth.credentials.v2`. Aucune préférence ni aucun fichier de cache ne contient de jeton ;
  - reprise des versions à une seule ville : au premier lancement, l'enregistrement de `session.v1` (et de `auth.credentials.v1`) passe sous son contrat dans la nouvelle entrée, puis l'ancienne clé est effacée. Si l'écriture échoue, l'ancienne clé reste et le lancement suivant recommence. L'usager reste connecté et ne voit rien ;
  - chaque ville se renouvelle seule : un rafraîchissement à la fois par ville, le nouveau refresh token enregistré avant de servir. Un refus, une reconnexion silencieuse ou une fin de session dans une ville ne modifie pas les autres ;
  - la ville à l'écran donne la session affichée ; changer de ville change de compte sans nouvelle connexion. Une ville sans session s'affiche déconnectée ;
  - le même `device_id` (préférence `auth.deviceId`) sert pour toutes les villes, faute de source qui en demande un par ville (§10.1 point 18) ;
  - déconnexion d'une ville (les autres restent connectées) ou de toutes à la fois (Préférences) ;
  - un trajet, une réservation ou un déverrouillage à vérifier dans une autre ville connectée reste visible sur la carte de la ville à l'écran (`lib/state/city_activity.dart`, lecture de `trips/ongoing` et des réservations de cette ville avec son propre jeton, toutes les 60 s) ;
- **tenue de la session** (`lib/data/auth/identity_store.dart`, `sign_in.dart`, tests dans `test/data/auth/`) :
  - portée `openid email offline_access` : le point d'autorisation l'accepte pour `vls-web-toulouse` et `vls-web-lyon`, et refuse une portée inconnue par `302 ...?error=invalid_scope` (SD, 2026-12-12, requête sans compte sur la page de connexion publique). Sur `invalid_scope`, la connexion repart avec `openid email`. Hypothèse, à vérifier avec un compte : le refresh token reçu est une session hors ligne (`refresh_expires_in` à 0, ou `typ: Offline`), qui survit aux limites de la session SSO ;
  - les dates d'expiration locales ne déconnectent jamais : le refresh token est toujours présenté à Keycloak ;
  - un échec réseau garde la session ;
  - refus du refresh token (400 ou 401) : reconnexion silencieuse avec l'adresse et le code gardés dans le stockage sécurisé après une connexion par code, avec le même `device_id`. Le code refusé est oublié ; un refus « autre appareil » ou « compte bloqué » ferme la session et le motif s'affiche à l'écran de connexion. Une connexion par la page web (fournisseur d'identité) ne garde aucun code ;
  - renouvellement anticipé au lancement et à chaque retour au premier plan quand l'access token expire dans moins de 5 min ;
  - la déconnexion efface la session et le code de cette ville seulement.

  Hypothèses sur les déconnexions fréquentes de l'app officielle, aucune mesurée : expiration de la session SSO de Keycloak (durées du realm inconnues) ; refresh tokens à usage unique (VP §6) et rafraîchissements parallèles au démarrage (DC §3.2) ; liaison d'appareil reprise par une connexion sur un autre appareil ou sur le site.
- **déconnexion** (`KeycloakClient.logout`) : d'abord `GET /logout?id_token_hint={id_token}&client_id={client}`, la forme que DC recommande pour libérer l'appareil, puis `POST /logout` avec le refresh token. Le `POST` reste nécessaire : dans Keycloak, une session hors ligne (`offline_access`) survit à la déconnexion du navigateur et ne se ferme que par son propre jeton (comportement documenté de Keycloak, non mesuré ici). Le `GET` part sans `post_logout_redirect_uri` : hypothèse, Keycloak ferme alors la session sans page de confirmation puisque `id_token_hint` est présent. Chaque appel est journalisé avec son statut ; un échec ne bloque pas la déconnexion locale. Après une déconnexion ou un changement de ville, Biclou efface aussi les cookies de la page de connexion web (`lib/features/login/sign_out.dart`, `lib/features/city/switch_city.dart`) : une connexion web commencée dans une ville ne se poursuit pas dans une autre. Les sessions déjà ouvertes n'en dépendent pas : chaque connexion sans navigateur a son propre jeu de cookies (`_CookieJar`, `lib/data/auth/keycloak_client.dart`).

### 2.3 Résolution de l'`accountId`

```http
GET https://api.cyclocity.fr/contracts/{c}/accounts/{email}/id
Authorization: Taknv1 <jeton client>
Identity: <access token Keycloak>
Accept: application/json
```

Réponse `200 "<uuid>"`, une chaîne JSON (DC §3.3 ; VP §2.4).

- `{email}` : `preferred_username`, à défaut `sub`, encodé dans le chemin (VP §2.4).
- Valeur sans `@` : `400 accounts.exception.invalid.path.param`. L'adresse se lit alors dans `GET https://iam.cyclocity.fr/realms/vls-default/account` (`Authorization: Bearer <access token>`, `Accept: application/json`), champ `email` (DC §3.2, §4.2).
- Une adresse arbitraire avec `@` répond `404 accounts.exception.notfound.contract.account` (sondé à Lyon, DC §4.2). Juste après une première connexion Keycloak, le même appel crée le compte Cyclocity et rend son UUID (DC §3.2).
- L'UUID est accepté en majuscules comme en minuscules (DC §3.3).
- Vélo'v+ le garde 10 min en cache (VP §2.4).
- Hypothèse : un même e-mail a un `accountId` distinct dans chaque contrat. DC §9 lit `user.multiple.contracts` comme « même email sur plusieurs villes » ; la description de cette feature à Toulouse parle d'un nouveau parcours d'inscription sur les sites (CAP, `contract.json`).
- **Dans Biclou** : `AccountApi.resolveAccountId` (`lib/data/account/account_api.dart`), adresse prise dans le premier de `email`, `preferred_username`, `sub` qui contient un `@` (`lib/data/auth/auth_tokens.dart`) ; sinon, champ `email` de `GET /realms/vls-default/account` (`KeycloakClient.accountEmail`, appelé par `SignInService`). Un refus ou une coupure de cet appel remonte comme un échec de connexion ; un compte sans adresse donne `session.noEmail`.

### 2.4 En-têtes par famille de routes

| Famille | `Authorization` | `Identity` | Corps et types | Source |
| --- | --- | --- | --- | --- |
| `POST /auth/...` | aucun | aucun | `Content-Type: application/json` | DC §3.1, §4.5 |
| `/contracts`, `/contracts/{c}/...` hors comptes | `Taknv1 <jeton client>` | aucun | type versionné (§3.1) | DC §3 |
| `/contracts/{c}/accounts/...` | `Taknv1 <jeton client>` | access token brut, sans préfixe | type versionné | DC §3.3 ; VP §2.2 |
| `/contracts/{c}/gbfs/...` | aucun | aucun | aucun | MB ; DC §10.1 |
| `iam.cyclocity.fr` | aucun, sauf `Bearer` sur `/account` | aucun | formulaires `application/x-www-form-urlencoded` | DC §3.2 |

- Biclou choisit le jeton `Identity` d'après le contrat du chemin (`/contracts/{c}/...`, `contractOfPath` dans `lib/data/api/api_client.dart`) : une requête de compte porte toujours le jeton de la ville qu'elle vise, quelle que soit la ville à l'écran. Une route de compte sans contrat dans le chemin ne part pas (`identity.noContract`).
- L'app Android envoie `Identity` dès qu'un segment du chemin vaut `accounts` ; le devis `POST /offers/.../packages` part donc sans ce jeton. L'app iOS l'y ajoute (DC §4.5, §5.4). Biclou l'y ajoute (`AccountApi.quote`, les écritures valant `Auth.account` par défaut).
- Sans `Taknv1`, DC §4.2 relève un `401` sans corps et, dans son tableau de dépannage, un `403 role.not.allowed` ; Vélo'v+ a mesuré le `403 role.not.allowed` sur `/stations`, `/stations/{n}` et `/bikes` le 2026-10-30 (VP §2.5). Les deux réponses signalent un jeton client absent.
- `Accept-Language` : l'app Android envoie la langue du téléphone si le contrat la connaît, puis celle du contrat, puis `*` (`fr, *;q=0.9`) (DC §4.5). Biclou envoie `fr-FR` (`ApiClient`). `statusLabel` reste en français quel que soit `Accept-Language` (DC §8).
- `User-Agent` : l'API accepte `Biclou/1.0.0 (Android 15)` et `Dart/3.14 (dart:io)`, 200 sur `/stations/1` (MB). DC §4.3 : un `User-Agent` littéral `node` est bloqué par le pare-feu sur certaines routes (403 ou coupure TLS). Vélo'v+ envoie un `User-Agent` de navigateur parce que « le pare-feu de Cyclocity refuse les User-Agent de scripts » (VP §2.1, W `docs/guest-mode.md:7`), sans dire lesquels. Biclou envoie `Biclou/<version> (<os> <version de l'os>)` (`lib/app/bootstrap.dart`).

---

## 3. Conventions

### 3.1 Types de média versionnés

Les ressources se versionnent par `Accept` (lectures) et `Content-Type` (corps) sous la forme `application/vnd.{ressource}.v{n}+json` (DC §4.1). Un `Accept` inconnu reçoit `406 Not Acceptable` ; `Accept: */*`, ou aucun `Accept`, reçoit `415 Unsupported Media Type` sur `rewards/configurations`, `bikes/ratings`, `defects` et `transactions` (DC §3.3, §4.2). D'autres routes répondent sans `Accept` précis avec un type par défaut (`application/json`, `application/booking+json`, `application/station+json`...) (DC §4.1, §3.3). Les pages 406 et 415 sont des pages HTML de Tomcat (DC §5.1 ; SD).

Un `Content-Type` sur une lecture compte aussi. Mesure du 2026-12-12 (SD, `tool/probe/get_content_type.dart`, jeton client, Toulouse) : avec le bon `Accept`, `GET /bikes?stationNumber=1` et `GET /rewards/configurations` répondent 200 sans `Content-Type` et `415` (page Tomcat de 453 caractères) avec `Content-Type: application/json` ; `GET /stations/1` et `GET /contracts/toulouse` répondent 200 dans les deux cas. La facture (`/transactions/{tx}/bill`) exige au contraire son type en `Content-Type` (DC §5.7 ; tableau ci-dessous). **Dans Biclou** (`lib/data/api/api_client.dart`) : une lecture part sans `Content-Type`, sauf si l'appel en déclare un.

| Ressource | Type | Routes | Versions et différences connues | `MediaType` de Biclou | Source |
| --- | --- | --- | --- | --- | --- |
| Stations | `vnd.station.v4+json` | `stations`, `stations/{n}` | Sans `Accept` : `application/station+json`, mêmes champs que v4 depuis le 2026-10-23 (l'ancienne forme `{label, nbBikes, bikes[]}` a disparu). À Toulouse, v4 porte aussi `operatorId` et `lastCheck` | `station` | DC §3.3, §5.2 ; CAP (`stations_all.json`) |
| Vélos | `vnd.bikes.v4+json` | `bikes` | v3 (app Android) ; v4 (site) ajoute `isReserved`, `energySource`, `lastControlDateTime`, `nextCheck`, `lastRevisionDateTime`, `nextReview`, `lastTripDateTime`. Une réservation : v3 rend `status: RESERVED`, v4 garde `AVAILABLE` et lève `isReserved`. v5 répond 200, ajouts non relevés ; v6 répond 406. À Toulouse, v4 rend aussi `bikeBatteryMv` | `bikes` | DC §5.2 ; SD (`/bikes?stationNumber=1`, 17 vélos) |
| Vélos d'une station | `vnd.station.v4+json` ou `application/json` | `stations/{n}/bikes` | `vnd.bikes.v4+json` reçoit 406. Forme réduite : `number`, `type`, `stationNumber`, `standNumber`, `status` en minuscules, `battery` ; ni `id`, ni `isReserved`, ni `rating` | aucun | SD (couple web) |
| Trajets | `vnd.trip.v6+json` | `trips`, `trips/ongoing`, `POST .../trips`, `POST .../rate` | v5 (bundle web) et v6 (apps 3.6.1) rendent le même corps de trajet. `/rate` : v6 porte `rating`, v5 (app 3.3.10) portait `cdrCode`. Le déverrouillage accepte v5 et v6 | `trip` | DC §4.1, §5.6 ; CAP (bundle, `trips` en v5) |
| Abonnements | `vnd.subscription.v6+json` | `subscriptions`, `/statuses`, `/rentbike`, `periods`, `PATCH`, `via` | | `subscription` | DC §4.1 ; CAP (bundle) |
| Offres de renouvellement | `vnd.renewalOffer.v2+json` | `subscriptions/{s}/renewaloffers` | | aucun | DC §4.1 ; CAP (bundle) |
| Compte | `vnd.account.v4+json` | `accounts/{id}`, `/alerts`, `/cgau`, `/offers`, `/offerGroups/{g}/offers`, `/stationbookmarks/{n}`, `/cases` | v3 pour `GET /accounts` (liste, bundle web) | `account` | DC §4.1 ; CAP (bundle) |
| Offres | `vnd.offer.v2+json` | `offers`, `offers/{id}`, `offerGroups`, `offerGroups/{g}/offers`, `/picture`, `/price` | | `offer` | DC §4.1 |
| Récompenses | `vnd.rewards.v5+json` | `rewards`, `rewards/history`, `rewards/configurations`, `consume/promocode` | 415 sans ce type sur `configurations` | `rewards` | DC §4.1, §4.2 |
| Paiement | `vnd.payment.v3+json` | `payment`, `payment/mandate` | | `payment` | DC §4.1 |
| Checkout | `vnd.pay.v1+json` | `pay/checkout`, `pay/payment-infos/register` | | `pay` | DC §4.1 |
| Solde | `vnd.balance.v1+json` | `balance` | | `balance` | DC §4.1 |
| Transactions | `vnd.transaction.v1+json` | `transactions`, `/{tx}`, `/{tx}/bill` | La facture se demande avec ce type en `Content-Type` et sans `Accept` versionné ; `Accept: application/pdf` reçoit 406 | `transaction` | DC §5.7 |
| Ventes | `vnd.sale.v1+json` | `sales` | L'app l'envoie en `Content-Type` sur un `GET` ; en `Accept`, il marche aussi | `sale` | DC §4.1, §5.7 |
| Process | `vnd.processes.v2+json` | `processes`, `processes/{id}` | | `processes` | DC §4.1, §6 |
| Statistiques | `vnd.stats.v1+json` | `stats` | | `stats` | DC §4.1 |
| Groupes de défauts | `vnd.defect-type-group.v1+json` | `defect-type-groups` | | `defectTypeGroup` | DC §4.1, §5.1 |
| Types de défauts | `vnd.defect-type.v1+json` | `defect-types` | | aucun | DC §4.1 |
| CGU | `vnd.cgau.v2+json` | `cgau`, `cgau/{type}/valid`, `.../file`, `.../versions/{v}` | Fichiers : 415 sans `Accept`, 406 en `application/json` ou `application/pdf` ; `cgau/valid` sans type répond en `application/json` | `cgau` | DC §5.1 |
| Documents | `vnd.document.v3+json` | `assets/{id}`, `accounts/{id}/documents` | | `document` | DC §4.1 |
| Appareils (push) | `vnd.message.v2+json` | `POST`/`DELETE .../devices` (en `Content-Type`) | | `message` | DC §4.1 |
| Cartes partenaires | `vnd.card.v3+json` | `cards/search`, `POST`/`DELETE cards` | | aucun | DC §4.1, §5.4 |
| Modèles de vélo | `vnd.bikemodel.v1+json` | `accounts/{id}/bikemodel` | | aucun | DC §4.1 |
| Boutiques | `vnd.shop.v1+json` | `shops` | | aucun | DC §4.1 |
| FAQ, thèmes | `vnd.faq.v2+json`, `vnd.topic.v2+json` | `faqs/search`, `faqs/{id}`, `topics` | L'app Android envoie `faqs/search` sans `Accept` | `any` | DC §4.1, §5.1 |
| Parkings | `vnd.parkings.v2+json` | `parkings`, `parkings/{id}/open` | | aucun | DC §5.1, §7.8 |
| Actualités | `application/rss+xml` | `news/feed/{platform}` | | texte | DC §4.1, §7.8 |
| Réservations | réponse `application/booking+json` | `bookings` | L'app Android envoie le `POST` en `application/json; charset=UTF-8`, sans `Accept` | `json`, `any` | DC §4.1, §5.9 |
| Autres | `application/json` | contrats, features, `accounts/{email}/id`, devis `packages`, GBFS, reçus `reports` | | `json` | DC §7.8 ; CAP (bundle, groupe `unversioned`) |

### 3.2 Erreurs

- Corps JSON `{ "code": "...", "message": "..." }`, doublé de l'en-tête `Bloot-Error-Code` (DC §4.2). Certains corps ajoutent `statusCode` en chaîne : `{"statusCode":"403","code":"role.not.allowed","message":"Access forbidden: role not allowed"}` (SD).
- `403` avec une page HTML de Tomcat sur `/accounts/...` : `Identity` absent ou expiré, ou `accountId` invalide (DC §3.3, §4.2). Un compte supprimé donne la même page (DC §6.5).
- `401` sans corps : `Taknv1` absent (DC §4.2). `403 {"message":"Invalid Takn"}` : un JWT Keycloak mis dans `Authorization` (DC §3.3).
- `406` et `415` : type de média, §3.1.
- `2xx` avec une page HTML de maintenance : se produit, et ne vaut pas succès (VP §3.2 point 5).
- `502` nu sur environ une requête sur cinq selon les auteurs de Vélo'v+ (VP §3.2 point 1).
- Pare-feu : `User-Agent` `node` bloqué (DC §4.3) ; `429 Too Many Requests` sur toutes les routes après un débit excessif (DC §4.6, §4.1 ici).
- Process : la réponse HTTP vaut 200 même en échec ; l'échec se lit dans `inError` et `error` (DC §6, §6.3).
- `Bloot-Error-Code` est aussi la source du code quand le corps n'en porte pas (VP §2.2).

Mapping de Biclou (`kindForStatus`, `lib/data/api/failure_classifier.dart`, testé dans `test/data/api/failure_classifier_test.dart`) : code de maintenance -> `maintenance` ; `expiredRefreshToken` -> `sessionExpired` ; 401 sur une route de compte -> `sessionExpired`, autre 401 -> `forbidden` ; 403 HTML sur une route de compte -> `sessionExpired` (lecture DC ci-dessus), ailleurs -> `forbidden` ; 403 `role.not.allowed` ou sans code -> `forbidden` ; 404 sans code, ou avec un code « liste vide » (`ApiError.meansEmpty`) -> `notFound` ; 408 -> `timeout` ; 429 -> `rateLimited` ; 5xx sans code ou en HTML -> `serviceDown` ; le reste -> `business`. Avant de classer, `ApiClient` renouvelle une fois les jetons sur un 401 ou un 403 HTML de route de compte (§4.2).

### 3.3 Dates

- Date-heure ISO 8601 **sans fuseau, en UTC** : `"2026-03-02T09:32:14"` (DC §4.3 ; VP §3.2 point 7). Lire en ajoutant `Z`.
- Fractions de seconde de longueur variable : jusqu'à 9 chiffres (`"updatedAt":"2026-12-12T09:18:15.248790277"`, SD).
- Exceptions : `startTime` des process en UTC explicite (`...+00:00`) ; `startDate` des process en millisecondes epoch (DC §4.3) ; dates seules `yyyy-MM-dd` (`birthDate`, certains mouvements de points) (VP §3.2 point 7 ; DC §5.3).
- Paramètres de requête : `stats` prend des bornes UTC sans fuseau (DC §5.6) ; `sales?saleDateAfter=` prend une date locale sans fuseau d'après DC (DC §5.7). Hypothèse : `saleDateAfter` est lu en UTC comme les autres ; l'écart d'une heure n'a pas d'effet sur une fenêtre de six mois.
- GBFS : `last_reported` en secondes epoch (2.3) ou ISO avec `Z` (3.0) ; `last_updated` ISO en 3.0 (WT §3.1 ; CAP).
- Fuseau du contrat : champ `timezone`, IANA ; `toyama` porte `Japan`, `luxembourg` porte `Europe/Paris` (CAP, `contracts.json`).
- **Dans Biclou** : `parseApiDate` (`lib/core/json.dart`) ajoute `Z` aux dates sans fuseau, coupe la fraction à 6 chiffres et lit un entier comme des millisecondes.

### 3.4 Montants

- Entiers en centièmes de la devise du contrat : `180` vaut 1,80 € (DC §4.3). Toulouse : 1100801 « Liberté 1 trajet » vaut `100`, soit 1,00 € (CAP, `contract_offers.json` ; WT §1.7).
- Points de fidélité : la règle `CURRENCY` donne la valeur d'un point ; 1 centime à Toulouse, 2 à Lyon (CAP, `contract_rewards_configurations.json` ; WT §1.6 ; DC §5.8).
- Devises : EUR partout sauf `lund` (SEK), `lillestrom` (NOK), `toyama` (JPY) (CAP, `contracts.json`). Les montants sont en centièmes de la devise, yen compris, bien que le yen n'ait pas de subdivision : à `toyama`, `GET /offers` donne `price: 100000` pour la passe de 7 jours et `50000` pour la passe de 2 jours et le mois (`tool/probe/offer_prices.dart`, 2026-12-12), que la grille de l'opérateur affiche à 1 000 ¥ et 500 ¥ (abo-toyama.cyclocity.fr et site de la ville de Toyama, lus le 2026-12-12). `lib/core/format.dart` divise donc par 100 dans tous les cas, et le format du yen n'affiche pas de décimales.

### 3.5 Paramètres typés des process

Les `parameters` d'un `POST .../processes` forment une map plate ; certaines valeurs sont des chaînes préfixées par un type Java (DC §4.4, §6.3) :

| Préfixe | Champs |
| --- | --- |
| `<[Format:java.lang.Long]>` (l'app iOS écrit `<[Format : java.lang.Long]>`, avec espaces) | `offerId`, `badgeId`, `kiwiId`, `bikeModelId`, `bikeNumber` |
| `<[Format:java.util.Date]>`, suivi d'un timestamp en millisecondes | `startDate`, `subscriptionStart`, `endDate` |
| `<[Format:java.util.UUID]>` | `subscriptionId`, `transactionId`, `parkingId`, `deliveryShopId`, `tripId`, `saleId`, `bikeDefectTypeId`, `accountId`, `documentId` |

- L'app Android 3.6.1 écarte des `parameters` toute chaîne vide et toute valeur `null`, et garde les listes vides (`supplements`, `proofs` en `[]`) (DC §6).
- `nbTickets` part en nombre nu (DC §6.1). `results` de la réponse se lit en clair, sans préfixe (DC §6.3).
- **Dans Biclou** : `ProcessFormat` et `ProcessRequest` (`lib/data/account/models/process.dart`).

### 3.6 Pagination

- Pages Spring `{ content, pageable, totalPages, totalElements, size, number, numberOfElements, first, last, sort }` sur `events?page=&size=` (DC §5.1), `rewards/history?page=` (200 éléments par page ; l'app Android y ajoute `limit`) (DC §5.8, §7.8), `accounts/{id}/cases?page=&size=` (CAP, bundle de Toulouse, `getCasesPage`).
- `trips` rend un tableau. Vélo'v+ y passe `page` et `size=100` et s'arrête sur une page vide ou sans identifiant nouveau, pour le cas où le serveur ignorerait `page` (VP §2.10). DC n'a obtenu aucun trajet de plus de 13 mois avec `?page=0&size=200` (DC §5.6).
- Les autres listes sont des tableaux complets.
- **Dans Biclou** : `ApiPage` (`lib/data/account/models/common.dart`) pour les pages Spring ; `AccountApi.tripHistory` lit `trips` page à page et s'arrête sur une page vide, sans nouveauté ou incomplète.

### 3.7 Autres conventions

- Barre oblique finale indifférente : `/accounts/{id}` et `/accounts/{id}/` sont équivalents (DC §4.3).
- Ressources publiques servies avec `ETag`, d'où des `304 Not Modified` (DC §4.3).
- Encodage UTF-8 ; des « Ã© » à l'affichage viennent d'un `charset` non déclaré (DC §4.3).
- CORS : seule l'origine du site officiel est autorisée ; sans effet pour une app native (DC §4.3).
- `GET /accounts/{id}/bookings` peut rendre `null`, à lire comme une liste vide (VP §3.2 point 8).
- Les noms de stations de `/stations` portent un préfixe à 5 chiffres (`"00001 - POIDS DE L'HUILE"`) ; ceux du GBFS non (WT §3.1 ; CAP).

---

## 4. Robustesse

### 4.1 Limite de débit et blocage

Relevé de DC du 2026-12-01, depuis une seule adresse et un seul jeton client (DC §4.6) :

- 41 requêtes toutes les 5 s (20 `GET /bikes?stationNumber=`, 20 `GET /stations/{n}`, le GBFS) : `429 Too Many Requests` environ 25 s sur 30. Vingt `/bikes` passent, puis 9 ou 10, puis plus rien jusqu'à la fenêtre suivante. Hypothèse de DC : une trentaine de `/bikes` par fenêtre de 30 s.
- Le refus touche alors toutes les routes, `station_status.json` compris.
- 22 requêtes toutes les 5 s sans `/bikes`, pendant 5 min : aucun refus. 9 requêtes toutes les 8 s (GBFS, 4 `/stations/{n}`, 4 `/bikes`), pendant 7 min : aucun refus.
- Non déterminé : comptage par adresse ou par jeton client, taille exacte de la fenêtre.
- Après le relevé à 41 requêtes, la machine n'a plus ouvert de connexion TCP vers `api.cyclocity.fr`, `iam.cyclocity.fr` ni le site pendant plus d'une heure. La cause n'est pas établie ; DC retient un blocage de l'adresse au niveau réseau comme hypothèse la plus simple.

Pour tout le réseau, une lecture du GBFS (7,3 Ko compressés à Toulouse, CAP `gbfs_status.h`) remplace des centaines de lectures de stations (DC §4.6).

**Dans Biclou** (`lib/data/api/api_client.dart`) : `RateLimiter` à fenêtre glissante, 9 requêtes par 8 s pour tout chemin contenant `/bikes`, 40 requêtes par 10 s pour le reste ; une requête attend un créneau libre. Rafraîchissements : GBFS toutes les 20 s, catalogue des stations toutes les 3 min (20 s après un échec), vélos d'une station toutes les 15 s, tant qu'un écran les regarde (`lib/state/stations.dart`).

### 4.2 Lectures

Règles de Vélo'v+ (VP §3.1, §6 point 7) :

- délai de 8 s par tentative ;
- au plus 3 tentatives, seulement sur 502, 503 et 504 (W aussi sur une erreur réseau `TypeError`), attente de 0,4 s × numéro de tentative ; aucune reprise après un délai dépassé ;
- sur un 401 : jeter le jeton client, en reprendre un, refaire la lecture une fois ; un second 401 sur une route de compte signifie une session expirée ;
- une seule lecture en vol par clé ; aucun échec mis en cache ; la dernière liste de stations reste servie quand le rafraîchissement échoue.

**Dans Biclou** (`ApiClient.read`, `classifyTransport`) : 3 tentatives, reprises sur 502, 503, 504, connexion refusée et connexion coupée ; aucune reprise après un délai dépassé, comme Vélo'v+ ; attentes de 400 puis 1 200 ms ; sur un 401, ou un 403 HTML de route de compte, un renouvellement (jeton client jeté, identité rafraîchie pour une route de compte) puis une reprise ; délais de 8 s (connexion) et 12 s (réception) (`ApiConfig`). Sur iOS, un seul délai d'inactivité de 12 s couvre la connexion et la réception (§4.5, transport iOS).

### 4.3 Écritures

Règles de Vélo'v+ (VP §2.6, §3.2 point 3, §3.3) :

- une confirmation de l'usager, une requête ; jamais de reprise automatique ;
- jamais de redirection suivie ;
- une connexion neuve pour chaque écriture. Raison mesurée : une connexion keep-alive réutilisée perd des `POST` (iOS : déverrouillage échoué en « Connexion perdue après 0 s », I `DECISIONS.md:9`) ; Node/undici rejoue une requête après un 421, ce qui pouvait envoyer deux déverrouillages (W commit `d564bdc`, `lib/write-transport.ts:15-39`) ;
- délai de 30 s pour un déverrouillage ou une réservation, 15 à 25 s pour les autres (VP §3.1) ;
- toute écriture et ses relectures sont liées à la session qui les a lancées ; une réponse arrivée après une déconnexion est jetée (VP §3.3).

### 4.4 Classer le résultat d'une écriture

| Résultat | Vélo'v+ (VP §3.3, W `lib/outcome.ts:8-14`, I `Models.swift:243-248`) | Biclou (`ApiClient.write`, `writeCertainlyFailed`, `classifyTransport`) |
| --- | --- | --- |
| Échec avant l'envoi (lecture préalable, jeton) | refus certain, « rien n'a été envoyé » | certain |
| 2xx lisible | succès (W exige en plus l'écho documenté) | succès |
| 2xx illisible ou HTML | incertain | incertain |
| Aucune réponse, délai dépassé | incertain | selon l'étape : **délai de connexion, connexion refusée, nom introuvable, réseau injoignable, TLS refusé, autre `SocketException` certains** ; délai d'envoi ou de réception, connexion coupée, erreur inconnue incertains. Sur iOS (URLSession, §4.5) : **connexion impossible (`-1004`), nom introuvable (`-1003`), pas de réseau (`-1009`, `-1020`), TLS refusé (`-1200` à `-1206`) certains** ; tout délai dépassé (`-1001`), connexion perdue (`-1005`), code inconnu incertains |
| 5xx | incertain | incertain |
| Page de passerelle | incertain | incertain |
| 4xx avec code | certain | certain |
| 4xx sans code, 408 | incertain | incertain |
| Redirection 3xx | incertain | incertain |
| 401 nu, ou 403 HTML sur une route de compte | incertain : la passerelle peut le rendre après que la requête a atteint la borne | renouvellement des jetons, puis incertain sans second envoi ; second envoi pour une écriture déclarée `idempotent: true` seulement |
| 429 | non décrit | **certain** |
| `transactionState` `NOK`, `ABORT`, `NOT_CONNECTED` (statut < 500) | certain | certain (`AccountApi.classifyUnlock`) |
| `transactionState` `TIME_OUT` | incertain | incertain, comme tout état inconnu |

Biclou suit Vélo'v+ (aligné le 2026-12-12, `test/data/api/failure_classifier_test.dart`, `test/data/api/api_client_test.dart`), avec deux ajouts en gras. Les erreurs de transport avant l'ouverture de la connexion sont certaines : la requête n'est jamais partie. Le 429 est certain : un limiteur refuse avant tout traitement (RFC 6585) ; hypothèse, celui de Cyclocity est placé devant l'application, puisqu'il refuse toutes les routes à la fois (DC §4.6, §4.1 ici).

Écritures déclarées `idempotent: true` dans `lib/data/account/` : profil, ajout et retrait d'un favori, reçu de période, points automatiques, devis, FAQ. Le second envoi d'une de ces requêtes laisse le même état qu'un seul.

**Régler une écriture incertaine** (VP §3.3) : la garder par compte, sans limite de temps, bloquer tout nouvel envoi de la même action, et la trancher par une relecture ciblée :

| Écriture | Relecture | Confirmée si | Réfutée si |
| --- | --- | --- | --- |
| Déverrouillage | `trips/ongoing`, puis `trips?status=FINISHED` | trajet en cours avec ce vélo, ou dernier trajet terminé avec ce vélo commencé après l'envoi moins 2 min (I) ou 5 min (W) | aucun trajet après 2 min |
| Réservation | `bookings` | réservation de ce vélo à cette station | absente après relecture |
| Notation, favori, points automatiques, profil, renouvellement | champ correspondant du compte | valeur demandée présente | valeur ancienne après 2 min |
| Code « inviter un ami » | historique complet des points | débit `PROMOCODE` présent | absent |
| Achat (process) | hypothèse : `transactions` et `subscriptions?periods=CURRENT` | nouvelle transaction ou nouvel abonnement | aucun des deux |
| Suppression du compte (process) | `GET /accounts/{id}` avec l'access token en cours, identité non renouvelée (§6.6) | page 403 de Tomcat (DC §6.5) | profil rendu |

Dans Biclou : registre `writes.pending` pour le déverrouillage et la réservation (`lib/domain/ride_pending.dart`, `lib/state/ride_pending.dart`), `pay.pendingPurchase` pour un achat (`lib/domain/purchase.dart`, `lib/state/offers.dart`) ; clés dans `lib/core/pref_keys.dart`.

### 4.5 L'`ApiClient` de Biclou, règle par règle

| Règle | Source | `lib/data/api/api_client.dart` | Écart |
| --- | --- | --- | --- |
| `Taknv1` sur toute route hors GBFS et `/auth` | DC §3 | `Auth.client` par défaut des lectures, `Auth.account` des écritures, `Auth.none` pour le GBFS | aucun |
| `Identity` sur les routes de compte | DC §3.3 | `Auth.account` ajoute l'access token de la ville nommée dans le chemin ; sans ville dans le chemin, la requête ne part pas | aucun |
| Type versionné exact | DC §4.1 | `Accept` et `Content-Type` déclarés par la route (`lib/data/api/routes.dart`, §4.6), nulle part ailleurs | aucun |
| Débit | DC §4.6 | deux `RateLimiter` | aucun |
| Lecture : reprise sur 502/503/504 | VP §3.1 | 3 tentatives, aussi sur connexion refusée ou coupée | aucun |
| Lecture : jamais après un délai dépassé | VP §3.1 | aucune reprise après un délai | aucun |
| 401 : renouveler une fois | VP §3.1 | `_renewAuth` : jeton client toujours jeté, identité rafraîchie en plus pour `Auth.account` ; même traitement pour le 403 HTML d'une route de compte. Une lecture peut garder l'identité (`renewIdentity: false`) : seule la relecture d'une suppression de compte s'en sert (§6.6) | aucun |
| 2xx HTML refusé | VP §3.2 point 5 | `captivePortal` (lecture : échec ; écriture : incertain) | aucun |
| Écriture : aucune redirection | VP §2.6 | `followRedirects: false` | aucun |
| Écriture : connexion neuve | VP §3.2 point 3 | un `Dio`, donc un `HttpClient`, neuf par écriture, fermé après la réponse (`writeTransport`) ; sur iOS, une session URLSession neuve, invalidée après la réponse | aucun |
| Écriture : jamais renvoyée | VP §2.6 | renvoyée après un 401 seulement si sa route est déclarée `idempotent: true` | aucun pour les écritures non idempotentes |
| Écriture : classement | VP §3.3 | §4.4 | 429 et échecs avant connexion classés certains |
| Délai d'écriture | VP §3.1 | 30 s d'envoi et de réception | aucun |
| Journal | VP §1.2 (I) | une ligne par échange : statut, durée, tentative, `Bloot-Error-Code`, en-têtes de trace, corps des écritures hors multipart | noms, téléphone, date de naissance, adresse postale et commentaires masqués par clé (`lib/core/log/redact.dart`) |

**Connexion neuve.** dio 5.11.1 (`io_adapter.dart`) appelle `httpClient.openUrl` (vers la ligne 80) avant de fixer `request.persistentConnection` (ligne 140), et `_ConnectionTarget.connect` de dart:io (SDK 3.14.2, `sdk/lib/_http/http_impl.dart`, lignes 2653 à 2665) prend une connexion inactive du pool quand il en existe une (SD, lecture des sources). `persistentConnection: false` ne fait donc que fermer la connexion après la réponse. Biclou crée un `HttpClient` par écriture et le ferme après la réponse (recommandation de VP §6 point 8).

**Transport iOS.** Depuis le 2026-12-14, sur iOS, toute requête HTTPS de l'app passe par URLSession, pour que l'app n'utilise que le chiffrement du système (docs/publication.md §5.2) : `UrlSessionAdapter` sous Dio et `urlSessionClient` pour les tuiles et les images des actualités (`lib/platform/url_session.dart`, paquet `cupertino_http` 3.3.0), branchés par `httpStackProvider` (`lib/state/environment.dart`). Android garde dart:io. Les sessions sont éphémères, sans cookie stocké ni envoyé par le système et sans cache d'URL. Une requête sans connexion persistante (écritures, Keycloak) a sa propre session, invalidée après la réponse : sur macOS 27.2, trois lectures sont parties du même port client et trois écritures de trois ports différents (2026-12-14). Les redirections sont suivies pour GET et HEAD seulement, comme dart:io. Mesures sur macOS 27.2 (CFNetwork 3896, 2026-12-14, `cupertino_http` contre un serveur local) ; hypothèse : iOS, dont le système de chargement d'URL est le même, se comporte de même :

- URLSession n'a qu'un minuteur d'inactivité pour la connexion, l'attente de la réponse et les silences du corps (`-1001` au terme du minuteur sur une adresse sans réponse, une réponse lente et un corps envoyé goutte à goutte). Biclou le règle sur le plus long délai de la requête (`urlSessionIdleTimeout`) : 12 s pour une lecture, 30 s pour une écriture. La connexion n'a donc plus son délai propre de 8 s, et un délai dépassé ne dit pas si la requête est partie : une écriture est alors incertaine (§4.4). L'en-tête de la réponse est en outre attendu au plus connexion, envoi et réception additionnés (`answerDeadline`), la borne de dart:io.
- URLSession ajoute `Accept: */*`, `Accept-Language` d'après les langues du système et `Accept-Encoding` à une requête qui n'en porte pas, et `Content-Type: application/x-www-form-urlencoded` à un POST avec corps sans type. Toute requête de Biclou avec corps nomme son type.
- Un GET sans corps part sans `Content-Length`, comme avec dart:io ; un DELETE sans corps part avec `Content-Length: 0`, que dart:io n'envoie pas.
- Foundation joint les lignes `Set-Cookie` d'une réponse par des virgules ; `headerValues` les sépare de nouveau pour la connexion à Keycloak.
- Codes relevés : `-1004` port fermé, `-1003` nom inconnu, `-1005` connexion coupée en cours de réponse, `-1202` certificat refusé. `classifyUrlLoadingError` (`lib/data/api/failure_classifier.dart`) leur donne le sens des erreurs de dart:io : `-1004` comme une connexion refusée, `-1005` comme une connexion coupée, toutes deux reprises par une lecture.

### 4.6 La forme de chaque requête : catalogue, références, scan en direct

Le 2026-12-13, l'ajout et le retrait d'un favori répondaient 500 à Toulouse : Biclou envoyait `Content-Type: application/json` sur un `POST` et un `DELETE` sans corps, une forme qu'aucun client officiel n'envoie (§10.1 point 22). Trois mécanismes vérifient désormais la forme de toutes les requêtes. Une forme est la méthode, le chemin, l'`Accept`, le `Content-Type` et le genre de corps (`none`, `json`, `emptyObject`, `multipart`).

1. **Catalogue.** `lib/data/api/routes.dart` déclare chaque requête de Biclou une seule fois, avec sa forme, son identité, sa rejouabilité et sa source. `ApiClient` ne prend qu'une `RouteCall` tirée de ce catalogue, dont le constructeur est privé au fichier ; il refuse avant l'envoi un corps qui ne correspond pas au genre de la route. `ClientTokenStore` passe par les deux routes `/auth` du catalogue.
2. **Références.** `tool/api_reference/android_routes.json` reprend les 89 routes des interfaces Retrofit de l'app Android 3.6.1 (DC §7.8, commit `32819f1`, script `extract_android.py`). `tool/api_reference/web_routes.json` reprend les 90 appels du site de Toulouse avec les en-têtes qu'ils portent (bundle `chunk-L34FY4KI.js` lu sans être exécuté, script `extract_web.py`). `test/data/api/route_conformance_test.dart` vérifie que chaque route reproduit la requête de la source qu'elle cite : méthode, chemin (la barre finale ne compte pas, §10.1 point 22), `Accept` (absent et `*/*` sont la même demande, RFC 9110 §12.5.1), `Content-Type` (`; charset=UTF-8` ne compte pas, RFC 8259 §11) et genre de corps. Le même test refuse un chemin d'API, un type de média ou l'hôte de l'API écrits hors du catalogue et du client.
3. **Scan en direct.** `lib/app/live_scan.dart` envoie, par les classes d'API de Biclou, toutes les lectures et les écritures sans effet durable : favori ajouté puis retiré, préférence de points et champ de profil remis à leur propre valeur, reçu de période, devis, recherche dans la FAQ. Pendant le scan, `ApiClient` refuse toute route `Scan.never` (déverrouillage, notation, réservation, points, paiement, process, message au service client, jetons client). Le rapport `tool/api_reference/live_scan.json` ne garde que les formes, les statuts et les codes d'erreur, sans chemin ni valeur. Le test exige qu'il couvre chaque route dans sa forme actuelle : modifier une route impose un nouveau scan. Une forme qu'aucun client officiel n'envoie (source `live`) doit y figurer acceptée (2xx, ou 404 avec un code) ; une route que le scan n'envoie pas doit avoir la forme exacte d'un client officiel.

Lancer le scan, sur un émulateur connecté au compte de test :

```sh
fvm flutter run -d emulator-5554 --dart-define-from-file=keys.json --dart-define=BICLOU_LIVE_SCAN=true
adb exec-out run-as legal.p2p.biclou cat files/live_scan.json > tool/api_reference/live_scan.json
```

Le journal de `flutter run` affiche `LIVE SCAN: done`, puis les routes refusées et les routes non envoyées. Une version de production ne lance jamais le scan (`kDebugMode`).

Rafraîchir les références :

```sh
python3 -I tool/api_reference/extract_web.py --fetch https://velotoulouse.tisseo.fr/ > tool/api_reference/web_routes.json
python3 -I tool/api_reference/extract_android.py --fetch <commit du dépôt DC> > tool/api_reference/android_routes.json
```

**Scan du 2026-12-13** (Biclou 1.0.3+4, Toulouse, compte de test) : 54 routes au catalogue, 45 envoyées, 45 réponses 2xx ; les 9 autres sont des routes `Scan.never`, toutes conformes à l'app Android ou au site.

**Écarts relevés par la comparaison et corrigés le 2026-12-13 :**

- déverrouillage (`POST .../subscriptions/{s}/trips`) : Biclou ajoutait `Accept: vnd.trip.v6+json` au `Content-Type` ; l'app Android n'envoie que le `Content-Type` (DC §5.6). Biclou envoie désormais `Accept: */*` ;
- conversion de points (`POST .../rewards/consume/promocode`) : jusqu'au commit `8989636`, cette écriture sans corps partait avec `Content-Type: application/json`, la forme qui valait 500 aux favoris. Elle part sans `Content-Type`, comme l'app Android. Non mesuré en direct : l'appel débite des points ;
- GBFS : `Accept: application/json` remplacé par `*/*` (l'app Android n'en envoie aucun).

**Formes sans équivalent officiel exact, acceptées par le scan :** `GET /contracts` en `json` (aucun client officiel ne lit la liste) ; `GET /bikes` en `vnd.bikes.v4+json` sans `Content-Type` (Android : v3 ; site : v4, répété en `Content-Type`) ; `GET /offerGroups` en `vnd.offer.v2+json` sans `Content-Type` (Android : aucun en-tête ; site : v2 dans les deux).

### 4.7 Ce que le serveur dit de lui-même : la description WADL

**Mesure du 2026-12-13** (SD, `tool/probe/cancel_routes.dart`, compte inventé, jeton client seul). Une requête `OPTIONS` sur une ressource de l'API répond `200` en `application/vnd.sun.wadl+xml` : la description WADL que génère Jersey (`jersey:generatedBy="Jersey: 3.1.6 2024-04-05 08:56:06"`). Pour la ressource visée et les sous-ressources de la même classe Java, elle donne chaque méthode HTTP, le nom de la méthode Java qui répond (`releaseBike`, `getAll`), les paramètres de requête et leur type, et les types de média de la requête et de la réponse. Sur un chemin que le serveur ne sert pas, `OPTIONS` reçoit la page 404 de Tomcat ; une méthode non servie reçoit `405` avec un en-tête `Allow`. Une méthode servie atteint la recherche du compte et répond `404 accounts.exception.notfound.contract.account` pour un compte inventé, comme au §10.1 point 22.

**Limites.**

- **Pas de description d'ensemble, ni des corps.** `GET /application.wadl`, et la grammaire `application.wadl/xsd0.xsd` que chaque description cite, reçoivent une page 404 de nginx : le frontal ne transmet que les chemins de l'API. Les champs des corps restent ceux de ce fichier.
- **Seulement ce qu'un chemin connu atteint.** La description d'une ressource ne liste que les sous-ressources de sa propre classe. La carte part donc des chemins connus et suit chaque sous-ressource nommée ; une ressource qu'aucun de ces chemins n'atteint n'y figure pas.
- **Les types de média décrits ne sont pas ceux de l'entrée de l'API.** Cinq routes acceptées en direct ou envoyées par l'app Android portent un type que la description ne liste pas : `GET .../transactions` et `.../transactions/{tx}` en `vnd.transaction.v1+json` (la description : `vnd.invoices.v2+json` et `v4`) ; `GET .../cgau` du compte en `vnd.account.v4+json` (la description : `application/json`) ; `GET .../offers` du compte en `vnd.account.v4+json` (la description : `vnd.offer.v2+json`, `vnd.account.v3+json`, `json`) ; `POST .../rewards/consume/promocode` en `vnd.rewards.v5+json` (la description : `v4` ; route envoyée par l'app Android, non mesurée en direct). Hypothèse : une couche placée devant Jersey traduit les versions publiques ; la source ne dit pas laquelle. Une méthode qui ne déclare aucun type les accepte tous (règle de JAX-RS) : `consumes` ou `produces` vides se lisent ainsi. Les chemins et les méthodes concordent avec toutes les mesures de ce fichier.
- **Des méthodes réservées à l'exploitant.** La carte montre aussi la gestion du parc et des comptes : blocage d'un vélo (`POST /bikes/{n}/block`), libération forcée (`POST /trips/forceRelease`), clôture d'un trajet (`POST /trips/{tripId}/close`), contrôle des bornes, exports des ventes, défauts. Hypothèse : elles exigent des rôles que les couples publics n'ont pas, comme `DELETE /cards` (`403 role.not.allowed`, DC §5.4). Aucune n'est à essayer, et Biclou n'en appelle aucune.

**La carte.** `tool/api_reference/crawl_server.dart` envoie `OPTIONS` à chaque chemin connu : les routes de Biclou, de l'app Android et du site, les chemins écrits dans ce fichier et dans DC, leurs parents, puis chaque sous-ressource qu'une description nomme. Le compte de chaque chemin est inventé (UUID à zéros), l'adresse est `nobody@example.invalid`, la requête ne porte que le jeton client, à 2,5 requêtes par seconde. Le résultat, `tool/api_reference/server_wadl.json`, garde chaque ressource avec ses méthodes, les chemins cités ailleurs que le serveur ne sert pas, et les chemins qui répondent sans description. `tool/api_reference/render_server.py` en tire `docs/api_server.md`, la référence lisible, avec pour chaque méthode les clients qui l'envoient, et `tool/api_reference/server_openapi.json`, la même description en OpenAPI 3.0 pour les générateurs de code, Swagger UI ou Postman ; ses schémas de corps restent ouverts. `test/data/api/route_conformance_test.dart` vérifie que le serveur sert chaque route de Biclou à son chemin et avec sa méthode, et que les deux rendus viennent du même relevé.

```sh
fvm dart run tool/api_reference/crawl_server.dart --readme <README de cyclocity-api-doc> > tool/api_reference/server_wadl.json
python3 -I tool/api_reference/render_server.py doc > docs/api_server.md
python3 -I tool/api_reference/render_server.py openapi > tool/api_reference/server_openapi.json
python3 -I tool/api_reference/render_server.py --check
```

**Relevé du 2026-12-13** : 487 requêtes `OPTIONS`, aucun refus de débit ; 237 ressources et 473 méthodes décrites. Le serveur sert les 54 routes de Biclou et les 89 routes de l'app Android 3.6.1 à leur chemin et avec leur méthode. Six appels du site de Toulouse reçoivent une page 404 de routage : le mandat SEPA (`fetchMandateDocument`), la migration des comptes VLS1 (`fetchVLS1InfosWithVls2`, `updateAccountMigration`, `checkExistenceOfAccountVLS1`) et les parkings `parks` (`fetchAllODParkingLots`, deux appels). Biclou n'en envoie aucun.

**Ce que la carte a appris le 2026-12-13.**

- Aucune route n'annule une libération ni une réservation (§5.10, §6.1 point 9). `DELETE .../processes/{id}` (méthode `cancelled`) annule un process, et seulement un process.
- Le serveur sert, sous les comptes, des routes qu'aucun client connu n'envoie. Lectures : `GET .../periods/{periodId}`, `GET .../subscriptions/{s}/trips` et `.../trips/ongoing` (trajets d'un abonnement), `GET .../subscriptions/{s}/statuses/{status}`, `GET .../sales/{saleId}`, `GET .../user` (méthode `getIdentityProviderAccountInfo`, `vnd.account.v4+json`), `GET .../documents/{documentId}`. Écritures : `POST .../trips/{tripId}/resume` et `.../reversal`, `POST .../users/reset` (méthode `sendUpdatePasswordMail`), `PATCH .../users/mail`, `POST .../users/password`, `POST .../payment/invalidate`, `DELETE .../devices/account`, et la création ou la suppression d'abonnements, de ventes et de transactions. Le rôle de ces écritures n'est connu que par le nom de leur méthode ; aucune n'a été envoyée.
- `GET .../bookings` prend des filtres (`stationNumber`, `standNumber`, `bikeId`, `endTimeGreaterThan`, `endTimeLessThan`, `limit`, `sort`...) et la réservation a un type versionné, `vnd.booking.v1+json`.
- La passerelle des jetons sert aussi `POST /auth/environments/PRD/account_tokens` (méthodes `createForAccount` et `createForAccountV1`), qu'aucun client connu n'envoie. Pour une requête à `/auth/access_tokens`, sa description donne la base `http://api.cyclocity.fr/` et le chemin `access_tokens` ; hypothèse : le frontal retire `/auth` avant de lui transmettre la requête. `crawl_server.dart` remet le préfixe en alignant chaque chemin décrit sur la fin du chemin demandé.
- L'ancien service `/identities/...` répond `200` à `OPTIONS` sans description : c'est un autre serveur.

---

## 5. Référence des endpoints

**Notation.** Sauf mention, un chemin est relatif à `https://api.cyclocity.fr/contracts/{c}` ; `/accounts/{id}` abrège `/contracts/{c}/accounts/{accountId}`. Les chemins absolus sont écrits en entier.

- **Auth** : `aucune` ; `C` = jeton client (`Taknv1`) ; `C+I` = jeton client et `Identity` ; `Bearer` = access token Keycloak dans `Authorization` ; `OIDC` = route Keycloak publique.
- **Type de média** : abrégé sans `application/` (`vnd.trip.v6+json`). « sans » = aucun type exigé ou relevé.
- **Biclou** : `oui` = une méthode de `lib/` appelle la route au 2026-12-12 ; `prévu` = un parcours du §6, ou un écran de l'app officielle que Biclou reprend, en a besoin et `lib/` ne l'appelle pas encore (jugement de rédaction) ; `non` = aucun des deux.
- **Source** : la plus directe. `bundle` = table de routes du site de Toulouse (CAP, `chunk-L34FY4KI.js`, 100 routes). `apk` = interfaces Retrofit de l'app Android 3.6.1 (DC §7.8).

### 5.1 Jetons et identité

| Méth. | Chemin | Auth | Type de média | Rôle | Biclou | Source |
| --- | --- | --- | --- | --- | --- | --- |
| POST | `https://api.cyclocity.fr/auth/environments/PRD/client_tokens` | aucune | `json` | créer un jeton client | oui | DC §3.1 ; CAP |
| POST | `https://api.cyclocity.fr/auth/access_tokens` | aucune | `json` | renouveler le jeton client | oui | DC §3.1 |
| POST | `https://api.cyclocity.fr/auth/environments/PRD/account_tokens` | inconnue | `json` | déclaré par le site et VLSKit, jamais observé | non | DC §3.2 ; bundle |
| GET | `https://api.cyclocity.fr/identities/users/login?takn=&email=&password=&redirect_uri=` | jeton en query | sans | ancienne connexion, 302 avec `code` ou `error` | non | DC §3.4 |
| GET | `https://api.cyclocity.fr/identities/contracts/{c}/users/login` | C | sans | ancienne connexion par contrat | non | DC §3.4 |
| POST | `https://api.cyclocity.fr/identities/token` | C | sans | ancien échange de code et refresh | non | DC §3.4 |
| POST | `https://api.cyclocity.fr/identities/contracts/{c}/users` | C | sans | ancienne création d'utilisateur | non | DC §3.4 |
| GET, PATCH, DELETE | `https://api.cyclocity.fr/identities/contracts/{c}/users/{email}/` | C | sans | ancien profil | non | DC §3.4 |
| GET | `https://api.cyclocity.fr/identities/contracts/{c}/users/{email}/verify` | C | sans | existence d'un utilisateur | non | DC §3.4 |
| POST | `https://api.cyclocity.fr/identities/contracts/{c}/users/{email}/reset` | C | sans | réinitialiser le mot de passe | non | DC §3.4 |
| GET | `https://api.cyclocity.fr/identities/contracts/{c}/verify/{email}/registration`, `/reset`, `/redefineMail` | C | sans | liens envoyés par e-mail | non | DC §3.4 |
| GET | `https://api.cyclocity.fr/identities/users/{email}`, `/identities/users/{email}/reset` | C | sans | contrôle multi-contrats | non | DC §3.4 |
| GET | `https://api.cyclocity.fr/identities/contracts/{c}/anonymous?password=&stationId=&redirect_uri=` | C | sans | accès anonyme en borne | non | DC §3.4 |
| GET | `https://iam.cyclocity.fr/realms/vls-default/.well-known/openid-configuration` | OIDC | `json` | découverte | non | DC §3.2 |
| GET | `https://iam.cyclocity.fr/realms/vls-default/protocol/openid-connect/auth` | OIDC | HTML | page de connexion, PKCE | oui | DC §3.2 ; CAP |
| POST | `https://iam.cyclocity.fr/realms/vls-default/login-actions/authenticate?…` | cookies | formulaire | identifiants, puis `device_id` | oui | DC §3.2 ; CAP |
| GET, POST | `https://iam.cyclocity.fr/realms/vls-default/login-actions/registration?…` | cookies | formulaire | création de compte | prévu (navigateur) | DC §3.2 |
| GET | `https://iam.cyclocity.fr/realms/vls-default/login-actions/reset-credentials?…` | cookies | HTML | code secret oublié | prévu (navigateur) | DC §3.2 |
| GET | `https://iam.cyclocity.fr/realms/vls-default/login-actions/restart?…` | cookies | HTML | reprise d'un parcours expiré | non | DC §3.2 |
| GET, POST | `https://iam.cyclocity.fr/realms/vls-default/broker/{alias}/login`, `/endpoint`, `login-actions/first-broker-login`, `post-broker-login`, `broker/after-first-broker-login`, `broker/after-post-broker-login` | cookies | HTML | connexion par un fournisseur | oui (`kc_idp_hint`), navigateur requis | DC §3.2 ; MB |
| POST | `https://iam.cyclocity.fr/realms/vls-default/protocol/openid-connect/token` | OIDC | formulaire | code -> jetons ; refresh | oui | DC §3.2 |
| GET, POST | `https://iam.cyclocity.fr/realms/vls-default/protocol/openid-connect/logout` | OIDC | formulaire ou query | déconnexion | oui (`GET` avec `id_token_hint`, puis `POST`) | DC §3.2 ; VP §2.4 |
| GET | `https://iam.cyclocity.fr/realms/vls-default/account` | Bearer (access token) | `json` | adresse d'un compte dont l'identifiant n'a pas de `@` | oui (repli) | DC §3.2, §4.2 |
| GET | `https://iam.cyclocity.fr/realms/vls-default/protocol/openid-connect/userinfo` | Bearer | `json` | profil OIDC | non | DC §3.2, §6.5 |
| GET | `https://iam.cyclocity.fr/realms/vls-default/protocol/openid-connect/certs` | OIDC | `json` | clés de signature | non (signature non vérifiée) | DC §3.2 ; VP §2.3 |
| POST | `https://iam.cyclocity.fr/realms/vls-default/protocol/openid-connect/token/introspect`, `/revoke` | OIDC | formulaire | introspection, révocation | non | DC §3.2 |
| GET | `https://iam.cyclocity.fr/realms/vls-default/account` | Bearer | `json` | adresse e-mail du compte Keycloak | prévu | DC §3.2, §4.2 |
| GET | `https://iam.cyclocity.fr/realms/vls-default/account/#/security/device-activity` | navigateur | HTML | déconnecter tous les appareils | prévu (lien) | VP §2.3 |

### 5.2 Contrat et contenus

| Méth. | Chemin | Auth | Type de média | Rôle | Biclou | Source |
| --- | --- | --- | --- | --- | --- | --- |
| GET | `https://api.cyclocity.fr/contracts` | C | `json` | les 21 contrats, features comprises | oui | DC §5.1 ; CAP |
| GET | `https://api.cyclocity.fr/contracts/{c}` | C | `json` | un contrat et ses features | non (la liste suffit) | DC §5.1 ; CAP |
| GET | `/features`, `/features/{name}` | C | `json` | features seules, une feature | non | DC §5.1 ; bundle |
| GET | `/sponsoring?active=&platform=WEB|MOBILE&type=BANNER|WELCOME_IMAGE` | C | `json` | bannières, image d'accueil | non | DC §5.1 ; WT §1.9 |
| GET | `/assets/{documentId}` | C | `vnd.document.v3+json` | fichier en base64 | prévu | DC §5.1 |
| GET | `/documents/{documentId}`, `https://api.cyclocity.fr/documents/{id}` | C | sans | documents | non | DC §5.1 ; bundle |
| POST, DELETE | `https://api.cyclocity.fr/documents`, `/documents/{id}` | C | sans | forme de 2018 du téléversement | non | DC §5.1 |
| GET | `/shops` | C | `vnd.shop.v1+json` | points de vente | non | DC §5.1 |
| GET | `/events?page=&size=` | C | sans | fermetures et travaux de stations, page Spring | oui | DC §5.1 |
| GET | `/events/{id}`, `/events/{search}` | C | sans | un événement ; recherche (404, paramètre inconnu) | non | DC §5.1 |
| GET | `/news/feed/{platform}` (`/news/feed/:imagesize` dans le bundle) | C | `rss+xml` | actualités ; `news.activated.onmobile` vaut `true` à Toulouse | oui | DC §5.1 ; CAP |
| GET | `/defect-types?domain=&category=&active=` | C | `vnd.defect-type.v1+json` | types de défauts (app 3.3.10) ; 403 au couple web | non | DC §5.1 |
| GET | `/defect-type-groups?locale=&withDefectTypes=true` | C | `vnd.defect-type-group.v1+json` | motifs de « je déconseille », par groupe ; 403 au couple web | oui | DC §5.1 ; MB |
| GET | `/cgau` | C | `vnd.cgau.v2+json` | toutes les versions des CGU | oui | DC §5.1 |
| GET | `/cgau/{VLS|VLD|PARKING}/valid` | C | `vnd.cgau.v2+json` | version valide ; sa `version` part dans les process (`cgauVersion`) | oui | DC §5.1 |
| GET | `/cgau/{type}/valid/file` | C | `vnd.cgau.v2+json` | PDF valide, enveloppe JSON base64 | oui | DC §5.1 ; WT §1.1 |
| GET | `/cgau/{type}/versions/{v}`, `/cgau/{type}/versions/{v}/file` | C | `vnd.cgau.v2+json` | une version, son PDF | non | DC §5.1 |
| GET | `/cgau/valid`, `/cgau/{id}/file` | C | `json` | sans type ; `{id}/file` répond 404 `cgau.exception.notfound.cgau` | non | DC §5.1 |
| GET | `/locales/{locale}/proofs`, `/locales/{locale}/proofs/{id}` | C | `json` | justificatifs demandés par les offres | prévu | DC §5.1 ; bundle |
| GET | `/proofs/{id}`, `/proofs/{id}/content` | C | sans | un justificatif, son modèle | non | DC §5.1 ; apk |
| GET | `/options`, `/options/{id}/logo` | C | sans | options et suppléments (location longue durée) | non | DC §5.1 |
| GET | `/items/{id}/logo` | C | sans | logo d'un supplément | non | DC §5.1 |
| GET | `/bikemodels?isValid=`, `/bikemodels/{id}`, `/bikemodels/{id}/picture` | C | sans | modèles de location longue durée ; `vld.enable` vaut `false` à Toulouse (WT §1.9) | non | DC §5.1 |
| GET | `/parkings[?number=]`, `/parkings/{id}` | C | `vnd.parkings.v2+json` | parkings vélo | non | DC §5.1 ; apk |
| GET | `/parks` | C | sans | dans le bundle ; 404 à Lyon | non | DC §5.1 ; bundle |
| GET | `/campaigns`, `/campaigns/{id}` | C | sans | campagnes et codes promo | non | DC §5.1 ; WT §1.9 |
| GET | `/defects?valid=` | C | inconnu | obsolète, 415 ou 406 | non | DC §5.1 |
| GET, PATCH | `/migrations`, `/migrations/{kiwiId}/login`, `/migrations/{id}` | C | sans | bascule VLS1 vers VLS2 | non | DC §5.1 ; bundle |
| GET | `https://api.cyclocity.fr/open-data-platform-webapp/vls/v3/stations` | inconnue | sans | proxy open data déclaré par le site | non | DC §5.2 ; bundle |

### 5.3 Stations et vélos

| Méth. | Chemin | Auth | Type de média | Rôle | Biclou | Source |
| --- | --- | --- | --- | --- | --- | --- |
| GET | `/stations[?bonus=true]` | C | `vnd.station.v4+json` | toutes les stations, stations de test comprises (471 à Toulouse) ; `?bonus=true` rend `[]` à Toulouse | oui | DC §5.2 ; CAP ; WT §1.4 |
| GET | `/stations/{n}` | C | `vnd.station.v4+json` | une station, avec son UUID `id` (réservation) | oui | DC §5.2 ; VP §2.5 |
| GET | `/stations/{n}/info` | C | sans | `{ label, code, country, agency, district }` | non | DC §5.2 |
| GET | `/stations/{n}/bikes` | C (`stationbikes:read`) | `json` ou `vnd.station.v4+json` | vélos d'une station, forme réduite ; 406 en `vnd.bikes.v4+json` ; 403 au couple Android | non | SD |
| GET | `/bikes?stationNumber={n}` | C | `vnd.bikes.v4+json` | vélos accrochés à une station : `id`, `number`, `type`, `stationNumber`, `standNumber`, `status`, `statusLabel`, `isReserved`, `hasBattery`, `rating {value, count, lastRatingDateTime}`, `checked`, `energySource`, `bikeBatteryMv`, et `battery {percentage, type, level}` sur un vélo électrique ; les vélos hors service n'y figurent pas | oui (`StationsApi.bikes`) | DC §5.2 ; VP §2.5 ; SD (`tool/probe/bikes_route.dart`, 200 et une liste le 2026-12-12) |
| GET | `/bikes?number={n}` | C | `vnd.bikes.v4+json` | un vélo (tableau) | prévu | DC §5.2 ; VP §2.5 |
| GET | `/bikes` | C | `vnd.bikes.v4+json` | tout le parc (17 652 fiches et 1,3 Mo à Lyon) | non | DC §5.2 |
| GET | `/bikes/ratings?id=` | C | `vnd.bikes.v4+json` | notes de vélos, `[]` observé | non | DC §5.2 ; bundle |
| GET, POST | `/accounts/{id}/trips/{tripId}/route` | C+I | `vnd.trip.v6+json` en `Content-Type` | trace GPS d'un trajet (`tracking_gps.enabled` à Toulouse) | non | DC §5.2, §7.8 ; CAP |
| GET | `https://api.jcdecaux.com/vls/v3/stations?contract={c}&apiKey=` | clé | `json` | open data JCDecaux | non | DC §10.2 ; WT §3.2 |
| GET | `https://api.jcdecaux.com/vls/v3/stations/{n}?contract={c}&apiKey=` | clé | `json` | une station open data | non | DC §10.2 |

**Réseaux fermés en entier.** Mesure du 2026-12-13 (`fvm dart run tool/probe/cities.dart`, jeton client seul) : chaque contrat passe par le code de l'app (catalogue v4, `station_status` GBFS, `mergeStations`, `assessHealth`).

- **15 réseaux en service**, avec la quasi-totalité de leurs stations : Toulouse, Lyon, Bruxelles, Séville, Valence, Luxembourg, Dublin, Ljubljana, Maribor, Nancy, Besançon, Namur, Lund, Toyama, Amiens.
  - Amiens : 25 stations fermées sur 69, dont 24 absentes du flux GBFS.
- **5 réseaux sans aucune station en service**, d'après les données mêmes de l'opérateur :
  - Nantes : 125 stations inactives, flux GBFS à jour où aucune n'est installée ;
  - Mulhouse : 41 inactives, flux GBFS figé depuis environ 234 jours ;
  - Cergy : 45 inactives, flux figé depuis environ 272 jours ;
  - Vilnius : 38 fermées ou en maintenance, flux figé depuis environ 20 jours ;
  - Lillestrøm : 6 stations en maintenance sur 7.
- **Le contrat ne signale rien de ces fermetures.** `/contracts` ne dit rien pour ces villes : `inMaintenance` vaut `false`, et aucun champ ne diffère de celui des villes ouvertes.

Dans Biclou :
- un réseau sans aucune station en service, où une station au moins est fermée, prend le bandeau « Aucune station en service sur le réseau … » (`HealthLevel.noService`, `lib/domain/health.dart`) ;
- la « station la plus proche » n'est cherchée qu'à 10 km au plus (`nearbyLimitMetres`, `lib/domain/nearby.dart`).

### 5.4 GBFS

| Méth. | Chemin | Auth | Type de média | Rôle | Biclou | Source |
| --- | --- | --- | --- | --- | --- | --- |
| GET | `/gbfs/gbfs.json`, `/gbfs/v2/gbfs.json` | aucune | `json` | index GBFS 2.3 | non | WT §3.1 ; DC §10.1 |
| GET | `/gbfs/v3/gbfs.json` | aucune | `json` | index GBFS 3.0 | non | WT §3.1 |
| GET | `/gbfs/gbfs_versions.json` (et sous `v2/`, `v3/`) | aucune | `json` | versions 2.3 et 3.0 | non | DC §10.1 ; WT §3.1 |
| GET | `/gbfs/v3/station_status.json` | aucune | `json` | disponibilités, `ttl` 5 s | oui | MB ; CAP |
| GET | `/gbfs/v3/station_information.json` | aucune | `json` | stations publiques, `ttl` 300 s ; Biclou n'y lit que les terminaux de paiement (§9.3) | oui | WT §3.1 ; apk ; SD 2026-12-13 |
| GET | `/gbfs/v3/system_information.json`, `/gbfs/v3/vehicle_types.json` | aucune | `json` | système, types de vélos | non | WT §3.1 |
| GET | `/gbfs/v2/{station_information,station_status,system_information,vehicle_types}.json` | aucune | `json` | mêmes flux en 2.3 | non | DC §10.1 ; WT §3.1 |
| GET | `/gbfs/{station_information,station_status}.json` | aucune | `json` | chemins sans version, rendent la 2.3 | non | WT §3.1 |

### 5.5 Compte

| Méth. | Chemin | Auth | Type de média | Rôle | Biclou | Source |
| --- | --- | --- | --- | --- | --- | --- |
| GET | `/accounts/{email}/id` | C+I | `json` | e-mail -> UUID du compte ; crée le compte à la première connexion | oui | DC §3.3, §5.3 |
| GET | `/accounts/{id}` | C+I | `vnd.account.v4+json` | profil | oui | DC §5.3 |
| PATCH | `/accounts/{id}` | C+I | `vnd.account.v4+json` en `Content-Type` | modifier le profil, corps partiel | oui | DC §5.3 |
| DELETE | `/accounts/{email}` | C+I | sans | ancienne suppression (2018) | non | DC §5.3 |
| GET | `/accounts` | C | `vnd.account.v3+json` | liste, usage de back-office probable | non | DC §5.3 ; bundle |
| GET | `/accounts/{id}/alerts` | C+I | `vnd.account.v4+json` | alertes bloquantes ou non | oui | DC §5.3 |
| GET | `/accounts/{id}/cgau` | C+I | `vnd.account.v4+json` | CGU acceptées par type | oui | DC §5.3 |
| GET | `/accounts/{id}/offers[?platform=]` | C+I | `vnd.account.v4+json` | identifiants des offres accessibles au compte | oui | DC §5.3 |
| GET | `/accounts/{id}/offerGroups/{g}/offers` | C+I | `vnd.account.v4+json` | éligibilité par offre | oui | DC §5.3 |
| POST, DELETE | `/accounts/{id}/stationbookmarks/{n}` | C+I | `vnd.account.v4+json` en `Accept` et en `Content-Type` (`POST` avec `{}`, comme le site de Toulouse) ; `Content-Type: application/json` répond 500 (§10.1 point 22) | ajouter (200, numéro en écho), retirer (204) un favori | oui | DC §5.3 ; VP §2.6 ; CAP (bundle) ; mesure du 2026-12-13 |
| POST, DELETE | `/accounts/{id}/devices` | C+I | `vnd.message.v2+json` en `Content-Type` | jeton de notification `{deviceToken, platform}` | non (hypothèse : le jeton FCM appartient au projet Firebase de l'app officielle) | DC §5.3, §7.5 |
| GET | `/accounts/{id}/devices` | C+I | sans | appareils enregistrés | non | DC §5.3 |
| POST | `/accounts/{id}/documents` | C+I | multipart, part `attachment` | téléverser un justificatif -> `{ documentId }` | prévu | DC §5.3, §6.2 |
| DELETE | `/accounts/{id}/documents` | C+I | `vnd.document.v3+json` en `Content-Type` | retirer des fichiers `{ documentIds }` | prévu | DC §5.3 |
| GET | `/accounts/{id}/documents/{docId}` | C+I | `vnd.document.v3+json` | document du compte | non | DC §5.3 ; bundle |
| GET | `/accounts/{id}/bikemodel` | C+I | `vnd.bikemodel.v1+json` | modèle loué (location longue durée) | non | DC §5.3 ; bundle |
| GET | `/tempAccesses/{phoneNumber}` | C | sans | accès temporaire (2018) | non | DC §5.3 |
| POST | `/accounts/{id}/parkings/{parkId}/open` | C+I | `vnd.parkings.v2+json` | ouvrir un parking | non | DC §7.8 |

### 5.6 Offres et abonnements

| Méth. | Chemin | Auth | Type de média | Rôle | Biclou | Source |
| --- | --- | --- | --- | --- | --- | --- |
| GET | `/offers` | C | `vnd.offer.v2+json` | toutes les offres (27 à Toulouse, privées comprises) | oui | DC §5.4 ; CAP |
| GET | `/offers/{offerId}` | C | `vnd.offer.v2+json` | une offre | oui | DC §5.4 |
| POST | `/offers/{offerId}/price` | C | `vnd.offer.v2+json` | prix calculé ; `GET` répond 405, méthode exacte inconnue | non | DC §5.4 ; bundle |
| GET | `/offers/{offerId}/supplements?isValid=`, `/supplements/{id}`, `/supplements/{id}/items` | C | sans | suppléments | prévu (`supplements?isValid=true`) | DC §5.4, §6.1 |
| POST | `/offers/{offerId}/supplements/badges/{badgeId}/packages` | C (C+I chez iOS) | `json` | devis, sans débit | oui | DC §5.4, §6.1 |
| POST | `/offers/{offerId}/supplements/packages` | C+I | `json` | devis des offres sans badge (VU, VLD) | non | DC §5.4 |
| POST | `/offers/{offerId}/badges/{badgeId}/packages`, `/offers/{offerId}/packages` | C | `json` | devis avec options (`PackageOptions`) | non | DC §5.4, §7.8 |
| GET | `/offers/{offerId}/reports` | C | sans | rapport d'offre | non | DC §5.4 ; bundle |
| GET | `/offerGroups[?platform=MOBILE|WEB]` | C | `vnd.offer.v2+json` | rubriques d'offres | oui | DC §5.4 |
| GET | `/offerGroups/{g}/offers` | C | `vnd.offer.v2+json` | offres d'une rubrique | oui | DC §5.4 |
| GET | `/offerGroups/{g}/picture` | C | `vnd.offer.v2+json` | image (404 à Lyon) | non | DC §5.4 |
| GET | `/badges/{badgeId}`, `/badges/{badgeId}/logo` | C | `json` | support d'accès, logo base64 | prévu | DC §5.4 |
| GET | `/cards/search?badgeId=&firstName=&lastName=&birthDate=` | C (`cards:read`) | `vnd.card.v3+json` | contrôler une carte partenaire | non | DC §5.4 ; bundle |
| POST, DELETE | `/cards` | C | `vnd.card.v3+json` | activer, associer, désactiver une carte ; 403 au couple mobile | non | DC §5.4 |
| GET | `/accounts/{id}/subscriptions[?periods=&type=&typeList=&noStatus=&isLocked=&sort=]` | C+I | `vnd.subscription.v6+json` | abonnements ; sans `periods`, seulement les courants | oui | DC §5.5 |
| GET | `/accounts/{id}/subscriptions/{subId}` | C+I | `vnd.subscription.v6+json` | un abonnement | oui | DC §5.5 |
| GET | `/accounts/{id}/subscriptions/{subId}/statuses` | C+I | `vnd.subscription.v6+json` | statuts | oui | DC §5.5 |
| GET | `/accounts/{id}/subscriptions/{subId}/statuses/{status}` | C+I | `vnd.subscription.v6+json` | un statut | non | DC §5.5 ; bundle |
| GET | `/accounts/{id}/subscriptions/{subId}/rentbike` | C+I | `vnd.subscription.v6+json` | booléen : location en cours sur cet abonnement | prévu | DC §5.5 ; VP §2.5 |
| GET | `/accounts/{id}/subscriptions/{subId}/renewaloffers?platform=` | C+I | `vnd.renewalOffer.v2+json` | offres de renouvellement | prévu | DC §5.5, §7.8 |
| PATCH | `/accounts/{id}/subscriptions/{subId}` | C+I | `vnd.subscription.v6+json` en `Content-Type` | renouvellement automatique ; corps exact non observé | prévu | DC §5.5, §7.8 ; VP §2.6 |
| POST | `/accounts/{id}/subscriptions/{subId}/badges` | C+I | sans | changer de badge (le site passe par `CHANGE_BADGE`) | non | DC §5.5 |
| POST | `/accounts/{id}/subscriptions/{subId}/periods/{periodId}/reports` | C+I | `json` | reçu PDF d'une période (base64), sans corps | oui | DC §5.5 |
| GET | `/accounts/{id}/subscriptions/{subId}/receipts` | C+I | sans | reçu (2018) | non | DC §5.5 |
| GET | `/subscriptions/{kiwiId}/email` | C | sans | e-mail d'un abonnement (2018) | non | DC §5.5 |
| POST | `/accounts/{id}/subscriptions/{subId}/via` | C+I | `vnd.subscription.v6+json` en `Content-Type` | 15 minutes de plus à une station pleine ; corps `CreateVia`, champ exact incertain | prévu | DC §5.5, §7.8 ; VP §2.6 ; WT §1.4 |
| GET | `/accounts/{id}/periods?periodIds=` | C+I | `vnd.subscription.v6+json` | périodes par identifiants ; seul un 404 observé | prévu | DC §5.5 |

### 5.7 Trajets et statistiques

| Méth. | Chemin | Auth | Type de média | Rôle | Biclou | Source |
| --- | --- | --- | --- | --- | --- | --- |
| POST | `/accounts/{id}/subscriptions/{subId}/trips` | C+I | `vnd.trip.v6+json` en `Content-Type` | déverrouiller un vélo -> `{ transactionState }` | oui | DC §5.6 ; VP §2.6 |
| GET | `/accounts/{id}/trips/ongoing` | C+I | `vnd.trip.v6+json` | trajet en cours, `[]` sinon | oui | DC §5.6 |
| GET | `/accounts/{id}/trips[?status=&page=&size=]` | C+I | `vnd.trip.v6+json` | historique, le plus récent d'abord ; `status` répétable | oui | DC §5.6 ; VP §2.5 |
| GET | `/accounts/{id}/subscriptions/{kiwiId}/trips` | C+I | sans | trajets d'un abonnement ; `200 []` observé | non | DC §5.6 |
| POST | `/accounts/{id}/trips/{tripId}/rate` | C+I | `vnd.trip.v6+json` en `Content-Type` | noter le vélo d'un trajet | oui | DC §5.6 |
| GET | `/accounts/{id}/stats?period=&startDate=&endDate=&statsType=` | C+I | `vnd.stats.v1+json` | statistiques ; 404 `stats.exception.stats.not.found` sans trajet | oui | DC §5.6 |

### 5.8 Paiement, solde, transactions, ventes

| Méth. | Chemin | Auth | Type de média | Rôle | Biclou | Source |
| --- | --- | --- | --- | --- | --- | --- |
| GET | `/accounts/{id}/payment` | C+I | `vnd.payment.v3+json` | moyen de paiement, `paymentValid` | oui | DC §5.7 |
| GET | `/accounts/{id}/payment/mandate` | C+I | `vnd.payment.v3+json` | mandat SEPA ; Toulouse n'accepte que `CB` | non | DC §5.7 ; CAP |
| GET | `/accounts/{id}/balance` | C+I | `vnd.balance.v1+json` | dû, dû à contrôler, crédit (centimes) | oui | DC §5.7 |
| GET | `/accounts/{id}/transactions[?showRegulationId=true]` | C+I | `vnd.transaction.v1+json` | prélèvements | oui | DC §5.7 |
| GET | `/accounts/{id}/transactions/{tx}` | C+I | `vnd.transaction.v1+json` | détail, avec `sales[]` | oui | DC §5.7 |
| GET | `/accounts/{id}/transactions/{tx}/bill` | C+I | `vnd.transaction.v1+json` en `Content-Type` | facture PDF | oui | DC §5.7 |
| GET | `/accounts/{id}/sales[?infoType=&natures=&saleDateAfter=&status=&direction=]` | C+I | `vnd.sale.v1+json` | ventes ; avec `infoType=TRIP`, le trajet facturé en entier | oui | DC §5.7 |
| GET | `/accounts/{id}/subscriptions/{kiwiId}/balance` | C+I | sans | solde par abonnement (2018) | non | DC §5.7 |
| POST | `/accounts/{id}/pay/checkout` | C+I | `vnd.pay.v1+json` | ouvre une page Worldline -> `{ id, redirectUrl }` | oui | DC §5.7 |
| POST | `/accounts/{id}/pay/payment-infos/register` | C+I | `vnd.pay.v1+json` | déclaré par le site, inutilisé par les apps | non | DC §5.7 ; bundle |

### 5.9 Récompenses

| Méth. | Chemin | Auth | Type de média | Rôle | Biclou | Source |
| --- | --- | --- | --- | --- | --- | --- |
| GET | `/accounts/{id}/rewards` | C+I | `vnd.rewards.v5+json` | solde ; 404 `rewards.exception.notfound.account` pour un compte neuf | oui | DC §5.8 |
| PATCH | `/accounts/{id}/rewards` | C+I | `vnd.rewards.v5+json` en `Content-Type` | `{ autoSpend }` | oui | DC §5.8 |
| GET | `/accounts/{id}/rewards/history?page=[&limit=]` | C+I | `vnd.rewards.v5+json` | mouvements de points, page Spring | oui | DC §5.8, §7.8 |
| GET | `/rewards/configurations` | C | `vnd.rewards.v5+json` | règles du programme | oui | DC §5.8 ; CAP |
| POST | `/accounts/{id}/rewards/consume/promocode` | C+I | `vnd.rewards.v5+json` en `Accept` | échanger des points contre un code « inviter un ami » ; débite | oui | DC §5.8 |

### 5.10 Réservation

| Méth. | Chemin | Auth | Type de média | Rôle | Biclou | Source |
| --- | --- | --- | --- | --- | --- | --- |
| GET | `/accounts/{id}/bookings` | C+I | `*/*`, réponse `booking+json` | réservations en cours | oui | DC §5.9 ; VP §2.5 |
| POST | `/accounts/{id}/bookings` | C+I | `json` | réserver un vélo accroché | oui | DC §5.9 ; VP §2.6 |

Aucune route n'annule une réservation. L'app Android n'en déclare pas (DC §5.9), et le serveur ne sert que `GET` et `POST` sur cette ressource : `Allow: POST,GET,OPTIONS`, `DELETE`, `PATCH` et `PUT` répondent `405`, `/bookings/{id}` et `/bookings/{id}/cancel` répondent `404` (description du serveur et `tool/probe/cancel_routes.dart`, 2026-12-13, §4.7).

### 5.11 Process

| Méth. | Chemin | Auth | Type de média | Rôle | Biclou | Source |
| --- | --- | --- | --- | --- | --- | --- |
| POST | `/accounts/{id}/processes[?returns=]` | C+I | `vnd.processes.v2+json` | lancer un process ; `returns` répétable | oui | DC §6 |
| PATCH | `/accounts/{id}/processes/{processId}` | C+I | `vnd.processes.v2+json` | reprendre un process `toResume` | prévu | DC §6 ; bundle |
| DELETE | `/accounts/{id}/processes/{processId}` | C+I | sans | annuler (2018) | non | DC §6 |

### 5.12 Selfcare et aide

| Méth. | Chemin | Auth | Type de média | Rôle | Biclou | Source |
| --- | --- | --- | --- | --- | --- | --- |
| POST | `/accounts/{id}/mail` | C+I | multipart ; `Accept: multipart/form-data` chez l'app Android | message au service client : `complaintType`, `message`, `attachments`, et selon l'écran `subscriptionId`, `tripId`, `transactionId`, `date`, `amount`, `status` | oui | DC §5.3, §7.8 ; VP §2.6 |
| GET | `/accounts/{id}/cases?page=&size=` | C+I | `vnd.account.v4+json` | dossiers du compte, forme inconnue | non | CAP (bundle, `getCasesPage`) |
| POST | `/faqs/search` | C | sans (`vnd.faq.v2+json` sur le site) | FAQ d'un thème `{ topicId, language, code }` ; `GET /faqs` répond 405 | oui | DC §5.1 |
| GET | `/topics` | C | `vnd.topic.v2+json` | thèmes de FAQ et leurs codes | prévu | DC §5.1 |
| GET | `/faqs/{faqId}` | C | `vnd.faq.v2+json` | une FAQ | non | DC §5.1 ; bundle |
| GET | `/contents[?contentType=]` | C | `json` | mentions légales, confidentialité, accessibilité (HTML) | prévu | DC §5.1 |

Les process de selfcare (`SELFCARE_*`, `CREATE_SALESFORCE_CASE`, `CREATE_BIKE_DEFECT`, `ACCOUNT_UNSUBSCRIBE`) passent par la route du §5.11 ; leurs paramètres sont au §6.6 et au §7.5.

---

## 6. Parcours

### 6.1 Déverrouiller un vélo

1. **Contrôles de l'app officielle** avant tout appel : usager connecté, compte non verrouillé (`isLocked` de `GET /accounts/{id}`), moyen de paiement valide (`paymentValid` de `GET /accounts/{id}/payment`) (DC §5.6, app Android 3.3.10).
2. **Distance.** La requête ne porte aucune position : le contrôle est local (DC §5.6). L'app officielle refuse au-delà de `bike.release.distance` mètres de la station, sauf si `geolocation.check.disabled` vaut `true` (DC §5.6). Valeurs par contrat au §8 : 200 m à Toulouse, 50 ou 100 m ailleurs, contrôle coupé dans 8 contrats (CAP, `contracts.json`). À Lyon, le serveur ne vérifie pas la position (VP §2.8 ; DC §5.6) ; à Toulouse, non vérifié (WT §1.4). Vélo'v+ avertit au-delà de 200 m : « Si quelqu'un d'autre prend le vélo, le trajet vous sera facturé. » (VP §2.8).
3. **Abonnement.** L'app Android lit `GET /accounts/{id}/subscriptions?periods=CURRENT&typeList=ST&typeList=LT&isLocked=false` et garde les abonnements non verrouillés qui ont au moins une période ; aucun : l'offre `default.short.term.offer.id` ; plusieurs : l'usager choisit (DC §5.6). **À Toulouse, les tickets sont des offres `CT`** : 1100801 « Liberté 1 trajet », 1100752 « Liberté 24h », 1101301 « Ticket Planète » (CAP, `contract_offers.json`), et la feature `default.short.term.offer.id` (1100801) est décrite comme « offre CT par défaut proposée à la libération sans CT valide » (CAP, `contract.json`). Le bundle du site nomme `CT` « ShortTermV1 » et le traite comme un ticket (CAP, `chunk-L34FY4KI.js`, `isShortTermOffer`). Hypothèse : un ticket acheté à Toulouse crée un abonnement de type `CT`, que le filtre `typeList=ST&typeList=LT` écarte ; il faut ajouter `typeList=CT` (§10.1).
4. **Ticket déjà consommé.** Un ticket « 1 trajet » qui a servi reste listé, `statuses: []`, `isLocked: false`, et le déverrouillage est refusé en `403 trips.exception.invalid.customer.credit`. Seul `GET /trips` le révèle : un trajet `FINISHED` dont le `subscriptionId` est celui du ticket (DC §5.6).
5. **Vélo.** `stationNumber`, `standNumber` et `bikeNumber` viennent de `GET /bikes?stationNumber={n}` en `vnd.bikes.v4+json` (DC §5.6 ; VP §2.8). Écarter localement un vélo réservé par quelqu'un d'autre (§6.2, §7.2).
6. **Requête.**

   ```http
   POST /contracts/{c}/accounts/{accountId}/subscriptions/{subscriptionId}/trips
   Authorization: Taknv1 <jeton client>
   Identity: <access token>
   Content-Type: application/vnd.trip.v6+json

   { "stationNumber": 1, "standNumber": 5, "bikeNumber": 24261, "typeFrom": "SMARTPHONE" }
   ```

   Réponse `200 { "transactionState": "OK" }` (DC §5.6). Vélo'v+ ajoute `Accept: application/vnd.trip.v6+json` et `Accept-Language: fr` (VP §2.6). `standNumber` vaut `null` pour un vélo de station virtuelle (DC §5.6) ; aucune station de Toulouse n'en a (WT §1.4). Délai de 30 s (VP §3.1). Jamais renvoyée automatiquement (§4.3).
7. **Résultat.** `OK` seul vaut succès. `ABORT`, `NOK`, `NOT_CONNECTED` sont des échecs certains ; `TIME_OUT` (« le point d'attache n'a pas répondu à temps ») est incertain (VP §2.6 ; DC §5.6). Codes de refus au §7.6.
8. **Geste de l'usager.** Sur `OK`, appuyer sur le bouton du point d'attache dans les **60 s** ; la borne bipe deux fois ; sans retrait du vélo dans les **20 s**, elle se reverrouille (CGAU 5.3, WT §1.4). L'app Android affiche « Votre vélo vous attend au point d'attache n° 12 ! » avec un compte à rebours de 60 s (DC §5.6). Vélo'v+ : « Vous aurez ensuite 60 secondes pour appuyer sur le bouton de la borne N et retirer le vélo. » (VP §2.8).
9. **Verrou de 60 s.** Après tout `POST .../trips`, `OK` ou `NOK`, une autre libération du compte reçoit `400 trips.exception.release.already.requested` pendant environ 60 s (dernier refus à 59,5 s, libération acceptée à 61 s) ; un refus ne prolonge pas ce délai (DC §5.6). Aucune route n'annule une libération ni ne lève ce verrou : la ressource `.../subscriptions/{s}/trips` ne sert que `GET` et `POST` (`DELETE` et `PATCH` répondent `405`), `.../trips/{tripId}` ne sert que `HEAD`, et aucune sous-ressource d'annulation n'existe (description du serveur et `tool/probe/cancel_routes.dart`, 2026-12-13, §4.7). Le seul moyen de libérer un autre vélo est d'attendre la fin du verrou.
10. **Vérification.** Attendre 2 s puis lire `GET /accounts/{id}/trips/ongoing` (VP §2.8). Si le résultat est incertain : relire aux instants cumulés **2, 5, 10, 15, 20, 30, 40, 50, 60, 70 s, puis 120 s**, sans jamais renvoyer la requête (VP §2.8 ; W `lib/bike-action.ts:31-32`, I `Checks.swift:15`). Confirmé par un trajet en cours avec ce vélo, ou par un dernier trajet terminé avec ce vélo et commencé après l'envoi moins 2 min (I) ou 5 min (W). Réfuté seulement sans aucun trajet après 2 min (VP §2.8, §3.1). Le trajet apparaît environ 10 s après le décrochage ; un vélo non retiré ne crée aucun trajet (DC §5.6).

**Dans Biclou** :

- `AccountApi.unlock` et `classifyUnlock` (`lib/data/account/account_api.dart`) ;
- `usableSubscriptions` lit `?periods=CURRENT&isLocked=false` sans `typeList` et garde `ST`, `LT` et `CT` côté client (`AccountApi.rideTypes`), selon l'hypothèse du point 3 ;
- `Contract.releaseDistance` (200 par défaut) et `Contract.geolocationCheckDisabled` (`lib/data/contract/contract.dart`) commandent le contrôle local (`lib/domain/unlock.dart`) : refus au-delà de la distance moins la précision du relevé ; position inconnue, simple avertissement ;
- registre des écritures incertaines par compte, écrit avant l'envoi (`lib/domain/ride_pending.dart`, préférence `writes.pending`) : aucun second envoi tant que l'écriture n'est pas tranchée, reprise de la vérification au lancement ;
- calendrier de vérification du point 10 (`lib/domain/unlock.dart`, `lib/state/ride_unlock.dart`), tolérance de 2 min sur le début du trajet (valeur de I) ; au retour au premier plan, une lecture part aussitôt sans attendre une minuterie figée par la veille, et toute lecture fraîche de `ongoingRidesProvider` tranche aussitôt l'attente ; dès qu'un trajet en cours confirme la libération, la liste lue est remise directement à `ongoingRidesProvider` ;
- verdict « non libéré » (depuis le 2026-12-13) : après un `OK`, sans trajet 95 s après la réponse (60 s pour appuyer, 20 s pour retirer, environ 10 s avant que le trajet apparaisse, 5 s de marge ; `releasedRefuteAfter`), une lecture étant faite à cet instant ; sans réponse connue, 2 min après l'envoi, la borne ayant pu s'ouvrir jusqu'au délai de 30 s de la requête. L'heure de la réponse est gardée dans `writes.pending` (`releasedAt`) et survit à un redémarrage. Le verdict lève le blocage d'une nouvelle libération : le serveur en accepte une à partir de 61 s environ (point 9), Biclou à partir de 95 s après la réponse au lieu de 2 min ;
- suivi dès la libération (depuis le 2026-12-18) : sur Android, le service de premier plan (même notification `_ridingId`, `UnlockingAlert`) démarre dès que la borne répond `OK` (ou en vérification incertaine), alors que l'app est encore au premier plan, et le verrou partiel (`unlockWakeUntil`, plafonné à 3 min) garde le processeur éveillé si l'usager range son téléphone avant de retirer le vélo. Sans cela, la veille figeait les minuteries de vérification et Android 12+ refusait ensuite de démarrer le service depuis l'arrière-plan, si bien que le trajet n'était jamais détecté et que la dépose ne notifiait pas. Quand le trajet apparaît dans `trips/ongoing`, la notification passe en place au chronomètre « Trajet en cours » sans couper le service. L'écran de libération garde aussi l'écran allumé (`KeepScreenOn`) pendant cette attente.

### 6.2 Réserver un vélo

Conditions de l'app Android (DC §5.9) :

- le contrat déclare `bike.booking.duration` (900 s à Toulouse, CAP) ; sa présence suffit ;
- la règle `BIKE_BOOKING` de `GET /rewards/configurations` est présente et active, et le solde de `GET /accounts/{id}/rewards` atteint son `reward` (10 points à Toulouse, CAP) ;
- un abonnement `ST` ou `LT` courant et non verrouillé (même lecture qu'au §6.1 point 3 ; à Toulouse, voir la question des `CT`) ;
- le vélo est accroché à une borne et n'est pas réservé.

```http
POST /contracts/{c}/accounts/{accountId}/bookings
Authorization: Taknv1 <jeton client>
Identity: <access token>
Content-Type: application/json; charset=UTF-8

{ "stationId": "<UUID de la station>", "stationNumber": 1, "standNumber": 5,
  "subscriptionId": "<UUID de l'abonnement>", "bikeId": "<UUID du vélo>" }
```

- `stationId` est l'`id` UUID de `GET /stations/{n}` ; `bikeId` est l'`id` UUID de `GET /bikes?stationNumber=` (DC §5.9 ; VP §2.7).
- Réponse : `{ id, contractName, accountId, subscriptionId, stationId, stationNumber, standNumber, bikeId, endTime }` ; la forme de `endTime` n'a jamais été capturée (DC §5.9).
- Preuve de succès chez Vélo'v+ : un 2xx dont le corps porte le même `stationNumber` et le même `bikeId` ; sinon incertain, tranché par `GET /bookings` (VP §2.6).
- Refus : `400 booking.exception.bike.already.reserved` (vélo réservé par un autre), `400 bookings.exception.not.authorized` (une réservation déjà en cours, ou moins de 10 points) (DC §5.9 ; VP §2.6).
- Une réservation à la fois ; aucune annulation, ni dans l'app Android ni sur le serveur (§5.10) ; elle expire ou se consomme en libérant le vélo (DC §5.9). Les 10 points sont perdus si le vélo n'est pas pris ; la réservation est fermée aux clients d'un ticket acheté en borne (CGAU 5.6 et 13.2, WT §1.5).
- Libérer le vélo réservé : le `POST .../trips` ordinaire, sans référence à la réservation (DC §5.9). Le serveur a refusé ce cas en `404 trips.exception.bookings.already.reserved` pour le propre vélo réservé d'un compte, cause inconnue (DC §5.6).
- Affichage : un vélo est réservé s'il est `RESERVED`, ou `AVAILABLE` avec `isReserved: true` ; l'écarter s'il ne figure pas dans `GET /bookings` du compte (DC §5.9).

**Dans Biclou** : `AccountApi.bookings` et `book` (`lib/data/account/account_api.dart`). L'UUID du vélo demande `GET /bikes?stationNumber=` en v4, que `lib/` n'appelle pas encore (§5.3).

### 6.3 Détecter la fin d'un trajet

- Interroger `GET /accounts/{id}/trips/ongoing`. Vélo'v+ : toutes les 20 s, une requête en vol, attente doublée jusqu'à 2 min après un échec, arrêt 3 h après le début, au premier plan seulement (VP §2.9). L'app officielle relit toutes les 5 à 10 s (DC §5.6, §7.2).
- `ongoing` vide : lire `GET /trips?status=FINISHED` et attendre jusqu'à 2 min que le trajet terminé apparaisse dans l'historique (VP §2.9, I `TripEnd.swift:166-185`).
- Trajet en cours : `{ id, subscriptionId, status: "STARTED", bikeNumber, startDateTime, startStation, startStand, isRated, token, bikeType, origin, ... }` ; terminé : en plus `endDateTime`, `endStation`, `endStand`, `duration` (minutes arrondies au supérieur), `price`, `discount`, `reducedPrice` (centimes), `rewardsEarned`, `rewardsSpent`, `movementRef` (DC §5.6). `bikeType` vaut `0` (mécanique) ou `1` (électrique) (DC §5.6).
- Règles de Toulouse : un trajet de moins de 2 minutes n'est ni facturé ni compté (CGAU 7.1, WT §1.4) ; au-delà de 24 h, le vélo compte comme manquant (WT §1.4) ; `trips.notifylongtrips` vaut 25 (minutes) et `trips.notifycautionoverlylongtrip` 24 (heures) (CAP, `contract.json`).
- Retour mal enregistré : le trajet reste ouvert et le compteur tourne ; la borne indique la réussite par un vert fixe et un double bip (CGAU 5.4(a), WT §1.4 et §2.3).
- L'historique se dégrade : trajets dépouillés de `bikeNumber`, stations et bornes dès 12 jours, disparus vers 13 mois ; `GET /sales?infoType=TRIP` garde les trajets payants en entier (DC §5.6, §5.7 ; VP §2.10). Seuils annoncés à Toulouse : anonymisation à 180 jours, purge à 780 jours, traces GPS à 30 jours (CAP).

**Dans Biclou** : `AccountApi.ongoingTrips`, `trips`, `tripHistory`. `ongoingRidesProvider` (`lib/state/ride.dart`) relit `trips/ongoing` au premier plan toutes les 5 s pendant un trajet et toutes les 60 s sans trajet ; en arrière-plan toutes les 10 s pendant un trajet et toutes les 5 min sans trajet (`ongoingPollPeriod`, `lib/domain/ride_alerts.dart`) ; 20 s après un échec. Jusqu'à la version 1.0.9 : 10 s au premier plan et 20 s en arrière-plan pendant un trajet, trop lent à voir la dépose selon l'utilisateur (2026-12-16). `RideWatcher` (`lib/state/ride_alerts.dart`) l'écoute pendant toute la session. Un trajet qui sort de la liste est traité comme raccroché : la notification de fin donne d'abord une durée estimée (de `startDateTime` à la lecture qui a vu la fin), puis la durée de l'historique quand `endedTripProvider` y trouve le trajet (une lecture toutes les 10 s, 2 min au plus). Le journal note alors `seenAfterS`, l'écart entre l'`endDateTime` du serveur et la lecture qui a vu la fin : le retard du serveur plus celui des lectures. Le retard du serveur seul (entre la dépose à la borne et la sortie de `trips/ongoing`) n'a pas encore été mesuré. Pendant un trajet, sur Android, un service de premier plan garde l'app en vie. Le suivi en arrière-plan s'arrête 3 h après le début du trajet, comme Vélo'v+ ; une notification dit alors que le trajet est toujours ouvert.

**Écran éteint, sur Android.** Le service de premier plan garde le processus, mais le processeur se met en veille : le service du plugin ne prend aucun verrou (`ForegroundService.java` de flutter_local_notifications 23.0.4), et les minuteries Dart comptent `CLOCK_MONOTONIC` (`runtime/bin/eventhandler_linux.cc` du SDK Dart, compilé aussi pour Android), une horloge arrêtée pendant la veille. Une lecture prévue 20 s plus tard attendait donc le réveil suivant de l'appareil. Depuis la version 1.0.10, hors du premier plan et tant que la notification du trajet s'affiche, un verrou partiel (`WAKE_LOCK`, `MainActivity.kt`) garde le processeur éveillé jusqu'à 1 h après le début du trajet (`rideWakeUntil`) : la notification « vélo bien raccroché » sonne téléphone en poche. Android vitals juge excessifs 2 h de verrous partiels en 24 h, au-delà de 5 % des sessions (developer.android.com, « Excessive partial wake locks », lu le 2026-12-16). iOS suspend l'app hors du premier plan : seul le retour au premier plan relit.

### 6.4 Noter le vélo et signaler un défaut

- L'invitation à noter vient du champ `isRated: false` du dernier trajet, pendant 3 h après sa fin ; aucune notification push ne la porte (DC §5.6 ; VP §2.9).
- **Dans Biclou** : `rideRatingInvitationProvider` la montre sur la carte. Sa croix ou un glissement la ferme pour ce trajet (`PrefKeys.ratingDismissed`) ; le trajet suivant invite de nouveau. La fin des 3 h la retire par une minuterie, et de nouveau au retour au premier plan : le 2026-12-16, une invitation était encore affichée 16 min après la fin de sa fenêtre.
- « Je recommande » :

  ```http
  POST /contracts/{c}/accounts/{accountId}/trips/{tripId}/rate
  Content-Type: application/vnd.trip.v6+json

  { "bikeId": 24261, "recommended": true, "contract": "toulouse", "rating": null }
  ```

  `bikeId` porte le **numéro** du vélo ; le nom du contrat est aussi dans le corps (DC §5.6 ; VP §5). Réponse 200, le même objet en écho (DC §5.6).
- « Je déconseille » : deux appels dans cet ordre (DC §5.6, §6.4) :
  1. `GET /defect-type-groups?locale=fr&withDefectTypes=true` (couple Android, MB) ; l'usager choisit un groupe, un motif, un commentaire (exigé si `isCommentMandatory`) et peut demander le retrait du vélo. Le groupe `isElectrical` n'est proposé que pour un vélo électrique.
  2. Process `CREATE_BIKE_DEFECT` : `bikeDefectTypeId` (UUID du motif, préfixé), `bikeNumber` (Long, préfixé), `bikeDefectDomain: "BIKE"`, `bikeDefectIsClosed: false`, `bikeDefectComment` (absent si vide), `bikeDefectUserType: "CUSTOMER"`, `accountId` (UUID, préfixé), `bikeDefectDeclaredBlocked`, `platform: "MOBILE"`, `contract`, et `processOrigin: "Selfcare"` depuis l'aide. Aucun identifiant de trajet.
  3. Si le process réussit seulement : `/rate` avec `recommended: false` et le `rating` du motif.
- Motifs de Toulouse (CAP, `defect_groups.json`, 9 groupes, 26 motifs) : identiques à ceux de Lyon (DC §6.4) sauf « Verrou », sans commentaire obligatoire à Toulouse.

  | Groupe | Motifs (`rating`, et « commentaire » quand il est obligatoire) |
  | --- | --- |
  | 1. Assistance électrique (`isElectrical`) | Autre (60, commentaire), Ne démarre pas (30), Se coupe (30) |
  | 2. Frein | Autre (60, commentaire), Bruit (60), Freine mal (30), Freine pas (30), Freine sec (60) |
  | 3. Feu | Ne fonctionne pas (60) |
  | 4. Roue | A plat (30), A-coup (60), Autre (60, commentaire) |
  | 5. Selle | Réglage impossible (60), Tourne (60, commentaire) |
  | 6. Sonnette | Manquante (60), Ne sonne pas (60) |
  | 7. Bruit | Autre (60, commentaire), Frein (60) |
  | 8. Passage des vitesses | Autre (60, commentaire), Bloqué (60), Qui saute (60) |
  | 9. Autre problème | Autre (60, commentaire), Garde boue (60), Guidon (60), Pédale (60), Verrou (60) |

- `rating.value` d'un vélo est la moyenne de votes valant 100 (recommandé), 60 ou 30 ; elle repart de zéro à chaque contrôle en atelier (`lastControlDateTime`) (DC §5.6).
- Points : `RATE_BIKE`, +5, active à Toulouse (CAP).
- `bikeDefectDeclaredBlocked: true` peut retirer un vélo du service : ne pas l'essayer sur un vélo sain (DC §6.4).
- Le parcours de défaut est lu dans le binaire Android, jamais exercé en capture (DC §6.4).

**Dans Biclou** : `AccountApi.rateTrip` ; `ProcessRequest.createBikeDefect` ; `ContractContentApi` pour les groupes.

### 6.5 Acheter un ticket, enregistrer un moyen de paiement

**Prérequis** chargés par l'app officielle : `GET /accounts/{id}`, `/accounts/{id}/cgau`, `/cgau/VLS/valid` (pour `cgauVersion`), `/accounts/{id}/offers`, `/offers/{o}/supplements?isValid=true`, `/accounts/{id}/subscriptions?periods=PAST,CURRENT,FUTURE`, `/accounts/{id}/payment`, `/offers/{o}` (DC §6.1).

**Offres de Toulouse** visibles sur mobile (CAP, `contract_offers.json` ; WT §1.7) : tickets `CT` 1100801 « Liberté 1 trajet » (100 c), 1100752 « Liberté 24h » (210 c), 1101301 « Ticket Planète » (100 c, jours de pic de pollution ou de canicule), badge 1100401, `nbTickets` 1 ; abonnements `LT` Essentiel et Confort, comptant ou mensualisés, avec les badges partenaires 1100201, 1100251, 1100303, 1100451 (Pastel, montoulouse, MUT). Deux offres `CT` de 2024 restent publiques : 1100601 « 1 jour » et 1100651, sans titre (CAP). Ne retenir que les offres dont `platforms` contient `MOBILE` (WT §1.7).

**Devis** (sans débit) :

```http
POST /contracts/{c}/offers/{offerId}/supplements/badges/{badgeId}/packages
Content-Type: application/json; charset=UTF-8

{ "supplements": [], "promocode": null, "subscriptionStart": "2026-12-12T10:12:00",
  "birthDate": "1990-01-01", "paymentMethod": "CB", "deliveryType": null,
  "bikeModelId": null, "renewal": false }
```

Réponse : `{ offerId, initialPrice, reductionAmount, finalPrice, subscriptionEndDate, paymentMethods, itemSales[], ... }` (DC §5.4, §6.1). `subscriptionStart` est en heure locale `yyyy-MM-dd'T'HH:mm:ss` ; `birthDate` et `paymentMethod` ne sont remplis que pour un compte complet doté d'un moyen de paiement (DC §5.4).

**Enregistrer une carte** (si `paymentValid` vaut `false`) :

1. `POST /accounts/{id}/pay/checkout`, `Content-Type: application/vnd.pay.v1+json`, corps `{ "paymentMethods": ["CB"], "returnUrl": "<url>" }` -> `200 { "id": "<checkoutId>", "redirectUrl": "https://payment.direct.worldline-solutions.com/hostedcheckout/..." }` (DC §5.7). L'app mobile de Lyon passe `returnUrl` = l'URL du site ; le site ajoute les champs `customer.browser` et `customer.details` (DC §5.7). Hypothèse : pour Toulouse, l'`url` du contrat convient.
2. L'usager saisit sa carte sur la page Worldline (champs `autocomplete` standard, sans iframe), qui demande le 3-D Secure (DC §5.7). Toulouse : `payment.threeDSRequestorChallengeIndicator` vaut `04` (CAP).
3. Worldline revient sur `returnUrl` avec les mêmes paramètres (`RETURNMAC`, `hostedCheckoutId`), carte saisie ou page annulée : l'URL ne dit rien du résultat (DC §5.7).
4. Process `REGISTER_PAYMENT_METHOD` : `amount: 0`, `orphan` (vrai pour un changement de carte hors achat), `checkoutId`, paramètres « navigateur » (`browserColorDepth`, `browserJavaEnabled`, `browserScreenHeight`, `browserScreenWidth`, `browserTimeZone` en minutes, `-60` pour UTC+1), sans `platform` (DC §6). Résultats relevés (DC §6) :
   - carte enregistrée : `inError: false`, `results: {}` en 4 s environ ; `GET .../payment` rend la nouvelle carte ;
   - page annulée : 200, `inError: true`, `error.message` « 404:pay.exception.checkout.payment-infos.not.found:... » ;
   - carte refusée : 200, `inError: true`, `error.code` `throwExceptionAction.general.exception`, sans `message`.
5. Pré-autorisation annoncée : 150 € (`amount.cb.authorization.to.ask` = 15000 à Toulouse, CAP ; CGAU 5.2, WT §1.8). La page Worldline et l'écran 3-D Secure ont affiché 0,00 € à Lyon (DC §5.7).

**Achat** : process `SHORT_TERM_SUBSCRIPTION_V2` (DC §6, §6.1) :

```json
{
  "type": "SHORT_TERM_SUBSCRIPTION_V2",
  "parameters": {
    "platform": "MOBILE",
    "badgeType": "EXTERNAL",
    "badgeId": "<[Format:java.lang.Long]>1100401",
    "offerId": "<[Format:java.lang.Long]>1100801",
    "startDate": "<[Format:java.util.Date]>1797070320000",
    "cgauVersion": "<version de /cgau/VLS/valid>",
    "supplements": [], "optionIds": [], "proofs": [],
    "optInSystem": false, "optInPartner": false,
    "browserJavaEnabled": true, "browserTimeZone": -60, "browserColorDepth": 32,
    "browserScreenWidth": 390, "browserScreenHeight": 844
  }
}
```

- Réponse `{ executionId, type, inError, toResume, startTime, endTime, results, error }` en 3 s environ ; débit sur la carte enregistrée sans 3-D Secure ; ensuite `GET .../subscriptions?isLocked=0&periods=CURRENT` et `GET .../transactions` montrent l'abonnement et la transaction `SUBSCRIPTION` `PAID` (DC §6.1). Les valeurs ci-dessus sont celles de Lyon adaptées à Toulouse ; le badge `badgeType` de 1100401 est à lire dans l'offre (CAP).
- `toResume: true` : une étape externe est attendue (3-D Secure) ; la reprendre par `PATCH .../processes/{executionId}` (DC §6, §4.2).
- Plusieurs tickets : `"nbTickets": n` en nombre nu, pour une offre dont `nbTickets > 1` ; total calculé par l'app, `finalPrice + (n - 1) × initialPrice` (DC §6.1). À Toulouse, `nbTickets` vaut 1 sur toutes les offres (CAP), les CGAU annoncent « jusqu'à 5 tickets par achat » (CGAU 5.1, WT §1.4), et `max.nb.tickets` vaut 10, « the maximum ticket printable for one offer » (CAP).
- Hypothèse : `SHORT_TERM_SUBSCRIPTION_V2` vaut aussi pour les offres `CT` de Toulouse ; aucune source ne le montre (§10.1).
- Jamais renvoyé automatiquement ; un résultat incertain se tranche par `transactions` et `subscriptions` (§4.4).

**Dans Biclou** : `AccountApi.quote`, `openCheckout`, `runProcess` ; `ProcessRequest` (`lib/data/account/models/process.dart`).

### 6.6 Selfcare et contestation

Le menu « Besoin d'aide » de l'app officielle est un arbre fixe, piloté par `selfcare.enabled` (vrai à Toulouse, CAP) (DC §7.4) :

| Racine | Entrées |
| --- | --- |
| Un trajet passé | justificatif de paiement ; désaccord sur le montant |
| Mes abonnements | changer de formule ; renouveler ; justificatif d'abonnement ; résilier |
| Mon support d'accès (conditionnel) | changer de support ; vol ou perte de la carte |
| Mes paiements | mettre à jour la carte ; régulariser un impayé |
| Mon compte | supprimer le compte ; modifier le code secret ; modifier l'e-mail |
| D'autres demandes | signaler un vélo défectueux ; signaler un vélo abandonné (`cab.enabled`) ; nous contacter (`contactus.enabled`) |
| Un trajet en cours (pendant un trajet) | pas de place pour restituer ; vélo déjà rendu ; vélo volé |

**Contester le montant d'un trajet** (DC §6.3, §7.4 ; lu dans le binaire Android 3.3.10, jamais exercé) :

1. `GET /accounts/{id}/sales?infoType=TRIP&natures=CONSUMPTION&saleDateAfter={maintenant moins 6 mois}&status=PAID&status=TO_INVOICE&status=TO_CONTROL` liste les trajets contestables et leur `saleId`.
2. `POST /accounts/{id}/processes?returns=incident_type`, type `SELFCARE_TRIP_AMOUNT`, paramètres `tripId`, `subscriptionId`, `saleId` (UUID préfixés), `stationId` (numéro de la station d'arrivée corrigée, en chaîne), `endDate` (Date préfixée), `origin: "WEBFORM_APPLI"`, `platform: "MOBILE"`.
3. Le verdict revient dans `results.incident_type` :

   | `incident_type` | Décision affichée par l'app |
   | --- | --- |
   | `NOT_PAID_AND_TECHNICAL_INCIDENT` | annulation immédiate de la facturation |
   | `PAID_AND_TECHNICAL_INCIDENT` | remboursement immédiat (24 à 48 h selon la banque) |
   | `NOT_PAID_AND_POORLY_HANGED_BIKE`, `PAID_AND_POORLY_HANGED_BIKE` | vélo mal accroché : montant conforme, annulation exceptionnelle la première fois |
   | `NOT_PAID_AND_NO_INCIDENT` | aucun incident : annulation exceptionnelle la première fois |
   | `PAID_AND_NO_INCIDENT` | aucun incident : remboursement exceptionnel la première fois |
   | `NO_COMMERCIAL_GESTURE` | montant maintenu |
   | `TECHNICAL_INCIDENT`, `POORLY_HANGED_BIKE`, `NO_INCIDENT` | causes sans préfixe de facturation |
   | autre | « contacter le service clientèle » |

   À Toulouse, `goodwillgesture.enabled` est inactif (« Geste commercial autorisé sur le contrat, si activé, autorise le process selfcare à attribuer des gestes commerciaux ») (CAP). Hypothèse : les décisions « à titre exceptionnel » n'y sont pas accordées.
4. Accepter le montant : même route sans `returns`, type `CREATE_SALESFORCE_CASE`, avec `status: SOLVED`, `qualification: TRIP`, `subtype: FACTURATION`, `resolution: TRIP_BILLING_NO_ANOMALIES`, `subject: INCORRECT_TRIP_AMOUNT` (DC §6.3).

**Autres entrées** (DC §6.3, §7.4) :

| Entrée | Appel |
| --- | --- |
| Vélo déjà rendu | process `SELFCARE_RETURNED_BIKE`, `?returns=incident_type` ; valeurs `TECHNICAL_INCIDENT`, `POORLY_HANGED_BIKE`, `NO_INCIDENT`, `TOO_MANY_SELFCARE_RETURNED_BIKE_CALLS`. Toulouse : `max.selfcare.returned.bike.per.account` = 1, `max.selfcare.returned.bike` = 2 (« limitation du parcours SELFCARE RETURN BIKE ») (CAP) |
| Résilier | process `SELFCARE_RESCIND_SUBSCRIPTION`, `?returns=subscription_condition_status` |
| Justificatif de paiement | `GET /sales?direction=DEBIT&infoType=TRIP&natures=CONSUMPTION&status=PAID`, puis `GET /transactions/{tx}/bill` |
| Justificatif d'abonnement | `GET /sales?infoType=PERIOD&natures=SUBSCRIPTION&status=PAID` puis `GET /periods?periodIds=` (seul un 404 observé) ; ou `POST /subscriptions/{s}/periods/{p}/reports` |
| Signaler un vélo défectueux | process `CREATE_BIKE_DEFECT` avec `processOrigin: "Selfcare"` (§6.4) |
| Vol ou perte de carte, changer de support | process `CHANGE_BADGE` avec `processOrigin: "Selfcare"` |
| Nous contacter | `POST /accounts/{id}/mail`, multipart : `complaintType` (`SUBSCRIPTION`, `PAYMENT`, `TRIP`, `PARKING`), `message`, une part `attachments` par fichier. Toulouse : 5 fichiers au plus, 5 000 000 octets au plus (`crc.mail.maxattachments`, `crc.mail.maxsize`, CAP). Vélo'v+ tient la réponse pour incertaine faute de forme documentée (VP §2.6) |
| Supprimer le compte | process `ACCOUNT_UNSUBSCRIBE`, `parameters: { platform: "MOBILE" }` (+ `processOrigin: "Selfcare"` depuis l'aide). Exercé à Lyon : 200 en 1,2 à 1,6 s, `inError: false`. Si la réponse se perd : `GET /accounts/{id}` avec un access token encore valable rend 403 HTML pour un compte supprimé, 200 sinon (DC §6.5) |
| Dossiers en cours | `GET /accounts/{id}/cases?page=&size=`, déclaré par le site de Toulouse, forme inconnue (CAP, bundle) |

**Dans Biclou** : `ProcessRequest.selfcareTripAmount` et les types `SELFCARE_*` (`lib/data/account/models/process.dart`) ; `AccountApi.sales`, `transactionBill`, `sendSupportMessage` (`POST /mail`).

**Suppression du compte dans Biclou** (ajoutée le 2026-12-13 ; Préférences, Compte, « Supprimer mon compte », `lib/features/account/delete_account_screen.dart`) :

- l'écran nomme la ville et l'adresse du compte, dit ce qui part et ce qui se perd, puis demande une confirmation. `AccountDeletion` (`lib/data/account/account_deletion.dart`) envoie alors `ACCOUNT_UNSUBSCRIBE` avec `platform: "MOBILE"`, sans `processOrigin` (l'entrée n'est pas dans l'aide), une seule fois ;
- réponse lisible sans `inError` : compte supprimé. `inError`, ou échec certain (§4.4) : refus, rien n'a changé, une nouvelle demande est possible ;
- réponse perdue, ou process laissé `toResume` : relecture `GET /accounts/{id}` (`AccountApi.accountExists`) avec l'access token en cours. La page 403 de Tomcat dit supprimé, le profil dit non appliqué (DC §6.5). Tout autre résultat laisse l'issue inconnue : l'écran propose seulement « Vérifier », qui relit sans renvoyer, et l'issue reste en mémoire tant que l'app tourne (`AccountDeletionFlow`, `lib/state/account_deletion.dart`). Elle n'est pas gardée d'un lancement à l'autre ;
- la relecture ne renouvelle pas l'identité (`renewIdentity: false`, §4.5) : pour un compte supprimé, le rafraîchissement répond `400 invalid_grant` (§2.2) et lancerait la reconnexion silencieuse avec le code gardé. Limite : un access token à moins de 60 s de son expiration est renouvelé avant tout envoi (`IdentityStore.accessToken`), relecture comprise ; et une autre lecture de compte de la même ville peut déclencher ce renouvellement pendant que l'issue est inconnue. Si la session de la ville prend fin ainsi, la relecture n'est plus possible : l'issue reste inconnue et l'écran renvoie au service client ;
- une suppression confirmée déconnecte la ville concernée seulement, efface son code et les cookies de la connexion web ;
- refus, non appliqué ou inconnu : l'écran propose aussi l'e-mail et le téléphone du service client (`crc.mail.to`, `crc.phone`) et le site de la ville (`url`). Ni ce document ni les données des contrats ne donnent de page de suppression chez l'opérateur ;
- jamais exercé par Biclou contre l'API : tests sur des faux (`test/data/account/account_deletion_test.dart`, `test/state/account_deletion_test.dart`, `test/features/account/delete_account_test.dart`).

### 6.7 Louer plusieurs vélos : un vélo pour un ami

**Faits.**

- L'app officielle annonce jusqu'à 5 vélos en même temps sur un compte (description App Store, WT §1.4). Les CGAU permettent jusqu'à 5 tickets par achat (CGAU 5.1, WT §1.4).
- « Inviter un ami » n'envoie rien à l'ami : la personne qui invite reçoit sur son propre compte un ticket 1 trajet, valable 24 h, qui lui permet de libérer un second vélo. Deux appels, §5.8 de DC : `POST /accounts/{id}/rewards/consume/promocode` (50 points, débités à cet appel), puis le process `SHORT_TERM_SUBSCRIPTION_V2` sur le même compte avec `promocode`, `offerId`, `badgeId`, `badgeType` reçus, sans `cgauVersion`. Le ticket est l'offre 579060 « Invitation ami » (DC §5.8, §5.5). Refus `rewards.exception.no.valid.subscription` sans abonnement en cours (DC §5.8).
- Le ticket ami « complète une formule, il n'en tient pas lieu » (DC §5.8). L'app iOS 3.6.1 (septembre 2026) propose aussi d'« acheter un ou plusieurs tickets, sans dépenser vos points » depuis « Inviter un ami » (WT §1.9).
- À Toulouse, `default.short.term.offer.id` vaut 1100801 « Liberté 1 trajet », type `ST`, `price` 100, plateformes mobile et web, un badge (SD du 2026-12-13, `tool/probe/friend_ticket_offer.dart`). À Lyon, 75171 « Vélo'v 1 trajet », `price` 180 (même sonde).
- Entre deux libérations du compte, le verrou de 60 s du §6.1 (point 9) s'applique.

**Hypothèses.**

- Un abonnement libère un vélo à la fois ; le vélo d'un ami demande un autre titre. Appui : la phrase de DC ci-dessus et le refus `trips.exception.invalid.customer.maxBikesRented` (« un autre trajet est en cours », DC §5.6). Non mesuré avec deux trajets simultanés.
- `GET /trips/ongoing` rend un élément par vélo en route, chacun avec son `subscriptionId`. Non mesuré avec deux trajets.

**Dans Biclou** :

- `spareTickets` et `friendTicket` (`lib/domain/group_ride.dart`) : le ticket du vélo de l'ami est un titre non annuel, que n'utilise aucun trajet en cours, celui qui expire le premier ; à défaut, les 50 points si le solde suffit, puis l'achat du ticket `default.short.term.offer.id` avec la carte enregistrée (devis, confirmation du prix, un seul envoi : §6.5).
- `FriendPointsTicket` (`lib/state/group_ride.dart`) enchaîne les deux appels de DC §5.8, chacun envoyé une fois. Si le second échoue, le code reçu s'affiche pour le service client. L'écran « Inviter un ami » du compte passe par le même chemin.
- L'écran de libération (`lib/features/ride/unlock_screen.dart`) prend un nombre de vélos : après le vélo de l'usager, il s'ouvre sur le vélo de l'ami, à la même station, avec un compte à rebours du verrou de 62 s (`releaseLock`, `lib/domain/unlock.dart`). Le planificateur cherche une station avec un vélo et une place pour chacun (`PlanOptions.riders`, `lib/domain/planner.dart`), et l'écran du trajet en cours compte une place par vélo (`checkArrival`).

---

## 7. Énumérations et codes

### 7.1 États d'une station

**Champs v4** (DC §5.2) : `open`, `connected`, `connectionState` (`CONNECTED`, `DISCONNECTED`, ou absent), `maintenance`, `active`. Combinaisons à Toulouse, croisées avec le GBFS 3.0 relevé à quelques minutes d'écart (CAP, `stations_all.json` et `gbfs_status.json` ; SD) :

| `open` | `connected` | `connectionState` | `maintenance` | `active` | Stations v4 | GBFS 3.0 |
| --- | --- | --- | --- | --- | --- | --- |
| true | true | CONNECTED | false | true | 453 | installées, location et retour ouverts, `_is_connected: true` |
| false | false | DISCONNECTED | false | false | 5 | non installées |
| true | false | DISCONNECTED | false | false | 5 | 2 non installées ; 3 absentes |
| true | false | absent | false | false | 3 | non installées |
| true | false | DISCONNECTED | false | true | 3 | 1 installée, location fermée, retour ouvert, `_is_connected: false` ; 2 absentes |
| true | false | CONNECTED | false | true | 1 (n° 409) | installée, location et retour ouverts, `_is_connected: true` |
| false | false | absent | false | false | 1 | non installée |

- `active: false` coïncide avec `is_installed: false` du GBFS pour les 11 stations concernées (SD).
- Les 5 stations absentes du GBFS sont des stations de test et d'atelier : 500 (« BORNE TEST CACHAN »), 1000, 1003, 1032, 1033 (SD ; WT §3.1).
- La station 409 montre `connected: false` avec `connectionState: CONNECTED`, et le GBFS la donne connectée. Hypothèse : `connectionState` et le GBFS sont plus à jour que `connected`.
- `maintenance` vaut `false` partout ce jour-là (CAP).
- Champs GBFS : `is_installed`, `is_renting`, `is_returning`, `_is_connected` (3.0 seulement) (WT §3.1).

**Dans Biclou** (`lib/data/stations/station.dart`) : `state` vaut `closed` si `!active || !open`, puis `maintenance`, puis `offline` si `!connected`, sinon `ok` ; `connectionState` n'est pas lu. `withLive` remplace `open` par `is_installed && open`, `connected` par `_is_connected`, `renting` et `returning` par ceux du GBFS. `canRent` exige `ok` et `renting` ; `canReturn` accepte `ok` ou `offline` avec `returning`.

### 7.2 Statuts d'un vélo

| Groupe | `status` (`statusLabel`) |
| --- | --- |
| en service | `AVAILABLE` (« Accroché », ou « Inconnu » hors station), `RENTED` (« Loué »), `RESERVED` (« Reserved »), `REGULATION` (« En régulation »), `OUTSIDE_STATION` (« Hors station »), `NOT_RECOGNIZED` (« Non reconnu ») |
| maintenance | `MAINTENANCE` (« En Maintenance »), `MAINTENANCE_HEAVY` (« Maintenance lourde »), `TO_BE_REPARED` (« A réparer atelier ») |
| stock | `NEW_BIKE_IN_STOCK`, `AVAILABLE_IN_STOCK`, `TRANSFERRED` |
| fin de vie | `DISMANTLED`, `DESTROYED`, `STOLEN`, `SCRAPPED`, `DELETED` |
| connus de l'app Android seulement | `WAITING_FOR_BINDING`, `TESTED`, `VALIDATED`, `RENTED_MINUTE_DEPOSE`, `BLOCKED`, `UNREACHABLE`, `POWERED_OFF`, `UNKNOWN` |

Source : DC §8, inventaire de Lyon. Règles :

- **Réservé** : `RESERVED`, ou `AVAILABLE` avec `isReserved: true` (v4). `isReserved` ne vaut que sur un vélo `AVAILABLE` : il reste levé sur des vélos partis ou en maintenance (DC §5.9, §5.2).
- **Libre** : `AVAILABLE` et `isReserved` faux. Biclou : `Bike.isFree` (`lib/data/stations/bike.dart`).
- `statusLabel` est un texte du serveur, toujours en français, qui ne suit pas toujours `status` ; traduire depuis `status` et `isReserved` (DC §8).
- Un vélo tout juste rendu sort parfois une lecture en `RENTED` avec son `stationNumber` (DC §5.2).
- Les vélos hors service accrochés n'apparaissent pas dans `/bikes?stationNumber=` ; seul le GBFS les compte, dans `num_vehicles_disabled` (DC §5.2, §10.1).
- Hors station : `stationNumber` vaut `bike.station.disabled`, 101010 à Toulouse (CAP).
- `type` : `MECHANICAL` ou `ELECTRICAL` (DC §5.2). Batterie : `battery: { percentage, type: INTERNAL|REMOVABLE, level }`, `level = ceil(percentage / 25)` ; `percentage` d'un `REMOVABLE` porte parfois des millivolts (DC §5.2). Toulouse : batteries `INTERNAL` seulement (WT §1.3) ; v4 ajoute `bikeBatteryMv` (SD). Seuils d'affichage : haut au-dessus de 60 %, bas sous 10 % (`BATTERY.*.THRESHOLD.ELECTRICAL`, CAP).
- `checked: true` (« Révisé ») : contrôlé, aucun avis depuis (DC §5.6) ; à Toulouse, la mention tombe après 1 location (`bike.rent.resetCheckedThreshold`, CAP).
- Route `/stations/{n}/bikes` : `status` en minuscules (`"available"`) (SD).

### 7.3 Trajets

- `status` : `STARTED`, `FINISHED` (observés) ; `REQUESTED`, `REJECTED`, `TIMEOUT`, `PAUSED`, `AUTO_FINISHED`, `ERROR`, `WARNING`, `REVERSED` (VLSKit) (DC §5.6, §8). L'app filtre l'historique sur `FINISHED`, `ERROR`, `REVERSED`.
- `transactionState` du déverrouillage : `NOT_CONNECTED`, `UNKNOW`, `UNSTARTED`, `RUNNING`, `OK`, `NOK`, `ABORT`, `TIME_OUT` (DC §5.6).
- `typeFrom` : `UNKNOWN`, `STATION_WITH_CREDENTIALS`, `STATION_WITH_BADGE`, `WEB`, `SYSTEM`, `SMARTPHONE`, `CARD` ; un client envoie `SMARTPHONE` (DC §5.6).
- `origin` : `4` pour un trajet lancé du smartphone (DC §5.6).
- `bikeType` : `0` mécanique, `1` électrique (DC §5.6).
- Types de notification de l'app officielle : `RIDE_START`, `RIDE_END`, `LONG_TRIP`, `FORGOTTEN_BATTERY`, `STATION_EVENT` (DC §5.6).

### 7.4 Compte, abonnements, paiements

| Domaine | Valeurs | Source |
| --- | --- | --- |
| Alertes (`value`, avec `key`, `isBlockingStatus`) | `NO_VALID_SUBSCRIPTIONS`, `POST_PAYMENT_REJECTED`, `INVALID_CB`, `EXPIRING_CB`, `PROOF_WAITING` | DC §5.3 |
| Statuts d'abonnement (`value`, `locking`) | `BADGE_WAITING_ASSOCIATION`, `NOT_VALID_YET`, `INCOMPLETE_FILE`, `ADDRESS_EMPTY`, `BADGE_ORDER_IN_PROGRESS`, `EXPIRED`, `CLOSED` ; VLSKit : `BADGE_WAITING_MANDATORY_ASSOCIATION`, `BADGE_TEMPORARY_ASSOCIATED` | DC §5.5 |
| Types d'offre et d'abonnement | `ST`, `LT`, `CT` (« ShortTermV1 »), `VU` (« UniqueBikeV1 »), `UB`, `BATTERY`, `PARKING` | DC §8 ; CAP (bundle) |
| Éligibilité | `ELIGIBLE`, `OFFER_AGE_INVALID`, `ALREADY_VALID_SUBSCRIPTION`, `BATTERY_SUBSCRIPTION_INELIGIBLE` | DC §5.3 |
| Périodes | `CURRENT`, `PAST`, `FUTURE` | DC §5.5 |
| Type de compte | `END_USER`, `ENTERPRISE`, `VIP` | DC §8 |
| Plateformes | `MOBILE`, `WEB`, `PRIVATE`, `TERMINAL` | DC §8 |
| Fréquence de paiement | `IMMEDIATE`, `MONTHLY` | DC §8 |
| Moyens de paiement | `CB`, `ADP` (SEPA), `CH`, `PARTENAIRE` | DC §8 ; CAP (`mulhouse`) |
| Badges | `OWNER`, `EXTERNAL`, `TICKET`, `NO_BADGE` | DC §8 |
| Nature d'une transaction ou vente | `SUBSCRIPTION`, `RENEWAL`, `CONSUMPTION`, `CONSUMPTION_REDUCTION` ; `direction` `DEBIT` ou `CREDIT` ; ventes filtrées sur `PAID`, `TO_INVOICE`, `TO_CONTROL` | DC §5.7 |
| Mouvements de points | `nature` `RULE_ACHIEVED` ou `CONSUMPTION` ; `reason` = nom de la règle ou `REDUCTION` ; `referenceType: TRIP` | DC §5.8 |
| Statistiques | `TRIPS_COUNTS`, `TRIPS_COUNTS_MECA`, `TRIPS_COUNTS_ELEC`, `TRIPS_DURATIONS`, `TRIPS_REWARDS` ; `period` `WEEK`, `MONTH`, `YEAR` | DC §5.6 |
| Opt-in | `UNSEEN`, `SEEN`, `ACTIVATED` | DC §8 |
| Événements de station | `type: CLOSING`, `nature` `WORKS` ou `DETERIORATION` | DC §5.1 |

**Règles de points de Toulouse** (CAP, `contract_rewards_configurations.json` ; WT §1.6) :

| `name` | `type` | Active | `reward` |
| --- | --- | --- | --- |
| `START_STATION_FULL` | RULE | oui | 10 |
| `END_STATION_EMPTY` | RULE | oui | 10 |
| `RATE_BIKE` | RULE | oui | 5 |
| `TRIP_BONUS` | RULE | non | 10 |
| `START_TRIP_OVERFLOW` | RULE | non | 0 |
| `MIGRATE_BONUS` | RULE | non | 0 |
| `CURRENCY` | VALUATION | oui | 1 (centime par point) |
| `PROMOCODE` | VALUATION | oui | 50 |
| `BIKE_BOOKING` | VALUATION | oui | 10 |

Plafond `rewards.credit.maximum.amount` : 150 à Toulouse, 500 à Lyon (CAP ; DC §5.8). Hypothèse : plafond du solde en points (WT §1.6).

### 7.5 Types de process

| `type` | Paramètres connus | Usage | Biclou (`ProcessType`) | Source |
| --- | --- | --- | --- | --- |
| `SHORT_TERM_SUBSCRIPTION_V2` | §6.5 | ticket ou pass | oui | DC §6, §6.1 |
| `LONG_TERM_SUBSCRIPTION_V2` | `badgeId`, `cgauVersion`, `orderCard` (exigé par le site, absent de l'app Android), `offerId`, `platform`, `subscriptionId`, adresse, `proofs` | abonnement annuel | oui | DC §6, §6.2 |
| `MANUAL_RESUBSCRIPTION_V2` | `offerId`, `badgeId`, `cgauVersion`, `subscriptionId`, `platform` | réabonnement manuel | oui | DC §6 |
| `CHANGE_BADGE` | `offerId`, `badgeId`, `badgeType`, `subscriptionId`, `processOrigin` | changer de support ; prix `amountReedit` du badge | oui | DC §6 |
| `REGISTER_PAYMENT_METHOD` | `amount: 0`, `orphan`, `checkoutId`, paramètres navigateur | enregistrer une carte | oui | DC §6 |
| `REGISTER_CB`, `REGISTER_ADP` | ADP : `billingTitle`, `billingLastName`, `billingFirstName`, `billingCountryCode`, `billingZipCode`, `billingCity`, `billingStreet`, `iban` | anciens enregistrements | oui | DC §6 |
| `ADP_SUBSCRIPTION`, `BATTERY_SUBSCRIPTION` | | prélèvement, batterie amovible | oui | DC §6 |
| `INVOICE_TRANSACTION` | `transactionId`, `creditMotif`, `amount`, `subscriptionId` | régularisation | oui | DC §6 |
| `VLD_SUBSCRIPTION`, `VLD_RESUBSCRIPTION` | `offerId`, `cgauVersion`, `subscriptionId`, `platform` | location longue durée | oui | DC §6 |
| `PARKING_SUBSCRIPTION`, `PARKING_RESUBSCRIPTION` | `offerId`, `startDate`, `cgauVersion` | parkings | oui | DC §6 |
| `CREATE_BIKE_DEFECT` | §6.4 | signaler un défaut | oui | DC §6.4 |
| `ACCOUNT_UNSUBSCRIBE` | `platform`, `processOrigin` | supprimer le compte | oui | DC §6.5 |
| `SELFCARE_TRIP_AMOUNT` | §6.6 ; `returns=incident_type` | contester un montant | oui | DC §6.3 |
| `SELFCARE_RETURNED_BIKE` | `tripId`, `stationId`, `subscriptionId` ; `returns=incident_type` | vélo déjà rendu | oui | DC §6.3, §7.4 |
| `SELFCARE_RESCIND_SUBSCRIPTION` | `subscriptionId`, `comment` ; `returns=subscription_condition_status` | résilier | oui | DC §6.3, §7.4 |
| `CREATE_SALESFORCE_CASE` | `qualification`, `subtype`, `subject`, `resolution`, `status` | dossier service client | oui | DC §6.3, §7.4 |
| `SELFCARE_CREATE_CASE`, `SELFCARE_VIA`, `SELFCARE_UNSUBSCRIBE` | inconnus | selfcare (binaire 3.3.10) | oui | DC §7.4 |
| `STATION_SUBSCRIPTION`, `CREATE_CAB`, `REDEFINE_ACCOUNT_EMAIL`, `CREATE_SPONSORSHIP_PROMOCODE` | inconnus | abonnement en borne, vélo abandonné, changement d'e-mail, parrainage | oui | DC §6 |

Valeurs de dossier selfcare (DC §7.4) : `qualification` `TRIP`, `SUBSCRIPTION`, `ACCOUNT` ; `subType` `STOLEN_BIKE`, `LOOKING_FOR_AVAILABLE_SPOTS`, `FACTURATION`, `LOOKING_FOR_INVOICE`, `LOOKING_FOR_SUBSCRIPTION_INVOICE`, `ACCOUNT_CREDENTIALS`, `PAYMENT_INFORMATION`, `RENEWAL` ; `status` `UNKNOWN`, `SOLVED`.

Tous ces types figurent dans l'énumération `ProcessType` (`lib/data/account/models/process.dart`, lignes 10 à 36), à côté d'une valeur `unknown`. Les fabriques de `ProcessRequest` n'existent que pour une partie d'entre eux (`createBikeDefect`, `selfcareTripAmount`...).

### 7.6 Codes d'erreur

| Code | HTTP | Sens | `ApiError` | Source |
| --- | --- | --- | --- | --- |
| `auth.error.token.expiredRefreshToken` | 401 | refresh token client expiré : refaire `client_tokens` | `expiredRefreshToken` | DC §3.1 |
| `auth.error.token.badRefreshToken` | 401 | refresh token Keycloak envoyé à `/auth/access_tokens` | `badRefreshToken` | DC §3.3 |
| `role.not.allowed` | 403 | rôle absent du jeton client, ou aucun `Authorization` | `roleNotAllowed` | DC §4.2 ; SD ; MB |
| message `Invalid Takn` | 403 | JWT Keycloak mis dans `Authorization` | aucun | DC §3.3 |
| `accounts.exception.unauthorized.access` | 401 | `POST .../trips` sans `Taknv1` (VLSKit) | `unauthorizedAccess` | DC §3.3 |
| `accounts.exception.invalid.path.param` | 400 | `/accounts/{email}/id` sans `@` | `accountPathInvalid` | DC §4.2 |
| `accounts.exception.notfound.contract.account` | 404 | aucun compte pour cette adresse | `accountNotFound` | DC §4.2 |
| `accounts.exception.notfound.searched.periods` | 404 | `periods?periodIds=` sans résultat | `periodsNotFound` | DC §5.5 |
| `accounts.exception.validation.failed` | 400 | profil invalide (téléphone hors plage attribuée...) | `accountValidationFailed` | DC §5.3 |
| `accounts.exception.conflict.account.email.exist` | inconnu | adresse déjà utilisée (code du site) | `emailAlreadyUsed` | DC §4.2 |
| `accounts.exception.notacceptable.account.phone.invalid` | inconnu | téléphone refusé (code du site) | `phoneInvalid` | DC §4.2 ; VP §2.6 |
| `contracts.exception.in.maintenance.contract` | inconnu | contrat en maintenance (code du site) | `contractMaintenance` | DC §4.2 |
| `stats.exception.stats.not.found` | 404 | aucun trajet sur la période | `statsNotFound` | DC §5.6 |
| `rewards.exception.notfound.account` | 404 | compte sans historique de points : solde 0 | `rewardsAccountNotFound` | DC §5.8 |
| `document.exception.notfound` | 404 | document absent | `documentNotFound` | DC §4.2 |
| `cgau.exception.notfound.cgau` | 404 | CGU absente | `cgauNotFound` | DC §5.1 |
| `cards.exception.notfound.card` | 404 | carte partenaire inconnue | `cardNotFound` | DC §5.4 |
| `trips.exception.invalid.customer.maxBikesRented` | inconnu | un autre trajet est en cours | `maxBikesRented` | DC §5.6 |
| `kiwi.exception.customer.rent.time.limit` | inconnu | délai entre deux locations non écoulé | `rentTimeLimit` | DC §5.6 |
| `kiwi.exception.customer.insuffisant.right` | inconnu | abonnement hors validité | `insufficientRight` | DC §5.6 |
| `kiwi.exception.customer.paymentmode.not.valid` | inconnu | moyen de paiement à mettre à jour | `paymentModeInvalid` | DC §5.6 |
| `kiwi.exception.no.release.bike` | inconnu | problème technique à la libération | `noReleaseBike` | DC §5.6 |
| `trips.exception.invalid.customer.credit` | 403 | crédit insuffisant ; ticket « 1 trajet » déjà consommé | `insufficientCredit` | DC §5.6 |
| `trips.exception.release.already.requested` | 400 | libération déjà demandée dans les 60 s | `releaseAlreadyRequested` | DC §5.6 |
| `trips.exception.bookings.already.reserved` | 404 | vélo réservé par un autre usager (parfois sa propre réservation) | `bookedElsewhere` | DC §5.6 |
| `booking.exception.bike.already.reserved` | 400 | vélo déjà réservé | `bikeAlreadyReserved` | DC §5.9 |
| `bookings.exception.not.authorized` | 400 | réservation déjà en cours ou points insuffisants | `bookingNotAuthorized` | DC §5.9 ; VP §2.6 |
| `rewards.exception.insufficient.rewards` | inconnu | points insuffisants pour le code ami | `rewardsInsufficient` | DC §5.8 |
| `rewards.exception.locked.account` | inconnu | compte inactif | `rewardsAccountLocked` | DC §5.8 |
| `rewards.exception.no.valid.subscription` | inconnu | aucun abonnement valide | `rewardsNoValidSubscription` | DC §5.8 |
| `lt.subscription.not.found`, `lt.subscription.found` | inconnu | parrainage : abonnement annuel absent, ou déjà présent chez le filleul | `sponsorshipNoLongTermSubscription`, `sponsorshipLongTermSubscriptionFound` | DC §5.8 |
| `pay.exception.ingenico.payment-methods.rejected` | inconnu | moyen de paiement refusé (code du site) | `paymentMethodRejected` | DC §4.2 |
| `pre-authorization.exception` | inconnu | pré-autorisation échouée (code du site) | `preAuthorization` | DC §4.2 |
| `pay.exception.checkout.payment-infos.not.found` | 200 (process) | checkout annulé, aucune carte saisie | `checkoutNotFound` | DC §6 |
| `throwExceptionAction.general.exception` | 200 (process) | carte refusée sur la page Worldline | `paymentGeneral` | DC §6 |
| `identities.exception.bad.logon` | 401 par redirection | ancienne connexion refusée | `badLogon` | DC §3.4 |
| `identities.exception.*` (`bad.token`, `generic`, `notfound.user`, `conflict.user.email`, `internal.send.mail`, `token.invalid`, `token.invalid.contract`, `email.token.expired`, `email.validation.done`, `email.not.verified`, `email.validation.errorRedirect.failed`, `password.validation.failed`, `login.too_many_attempts`) | inconnu | ancien service d'identité | `identity*` | DC §3.4 |
| `transactionState` `ABORT`, `NOK`, `NOT_CONNECTED`, `TIME_OUT` | 200 | libération annulée, échouée, aucun vélo à la borne, borne muette | `release*` | DC §5.6 |
| Keycloak `invalid_grant` « Session not active » | 400 | session fermée ou compte supprimé | aucun | DC §6.5 |
| Keycloak `invalid_token` « user_session_not_found » | 401 | `userinfo` sur une session fermée | aucun | DC §6.5 |

`ApiError.fromCode` cherche d'abord le code exact, puis un code contenu dans la valeur reçue ; `meansEmpty` regroupe les quatre 404 qui signifient « rien à montrer » (`lib/core/error/error_codes.dart`).

---

## 8. Multi-villes

### 8.1 Les 21 contrats

Colonnes `id` à `url`, `keycloak.enabled`, paiement, réservation, distance et contrôle : CAP (`contracts.json`). Client web et fournisseurs : MB. « absente » : feature non déclarée ; « inactive » : déclarée mais `active: false`.

| `id` | `name` | `commercialName` | Devise | Fuseau | `url` | `keycloak.enabled` | Client `vls-web-{c}` | Fournisseurs d'identité | `available.payment.methods` | `bike.booking.duration` (s) | `bike.release.distance` (m) | `geolocation.check.disabled` |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | `lyon` | Vélov | EUR | Europe/Paris | velov.grandlyon.com | true | 200 | Google, Apple | CB | 900 | 200 | inactive |
| 87 | `ljubljana` | BicikeLJ | EUR | Europe/Ljubljana | www.bicikelj.si | true | 200 | aucun relevé | CB, ADP | absente | 200 | inactive |
| 153 | `dublin` | dublinbikes | EUR | Europe/Dublin | www.dublinbikes.ie | true | 200 | aucun relevé | CB, ADP | absente | 50 | inactive |
| 166 | `seville` | Sevici | EUR | Europe/Madrid | www.sevici.es | true | 200 | Google, Apple | CB | absente | 50 | absente |
| 250 | `nantes` | Naolib | EUR | Europe/Paris | velo.naolib.fr | true | 200 | aucun relevé | CB, ADP | absente | 100 | inactive |
| 310 | `luxembourg` | vel'OH! | EUR | Europe/Paris | myveloh.lu | true | 200 | aucun relevé | CB, ADP | absente | 50 | inactive |
| 410 | `vilnius` | Cyclocity | EUR | Europe/Vilnius | www.cyclocity.lt | true | 200 | aucun relevé | CB | absente | 200 | true |
| 450 | `bruxelles` | Villo! | EUR | Europe/Brussels | www.villo.be | true | 200 | Google, Apple | CB, ADP | 600 | 200 | true |
| 580 | `mulhouse` | Compte Mobilité | EUR | Europe/Paris | www.compte-mobilite.fr | absente | 400 (Android aussi) | aucun relevé | PARTENAIRE, CB, ADP | absente | 200 | absente |
| 1021 | `jcdecauxbike` | JCDecaux Bike | EUR | Europe/Paris | www.jcdecauxbike.cyclocity.fr | absente | 400 (Android : 200) | aucun relevé | CB | 600 | 200 | true |
| 1028 | `maribor` | MBajk | EUR | Europe/Ljubljana | www.mbajk.si | true | 200 | aucun relevé | CB, ADP | absente | 200 | inactive |
| 1059 | `valence` | Valenbisi | EUR | Europe/Madrid | www.valenbisi.es | true | 200 | Google, Apple | CB | absente | 50 | absente |
| 1065 | `lund` | Lundahoj | SEK | Europe/Stockholm | www.lundahoj.se | true | 200 | aucun relevé | CB | absente | 200 | true |
| 1072 | `nancy` | vélOstan'lib | EUR | Europe/Paris | www.velostanlib.fr | true | 200 | aucun relevé | CB | absente | 200 | inactive |
| 1111 | `cergy` | vélO2 | EUR | Europe/Paris | velo2.cyclocity.fr | true | 200 | aucun relevé | CB | absente | 200 | true |
| 1113 | `besancon` | Ginko VéloCité | EUR | Europe/Paris | velocite.ginko.voyage | true | 200 | `besancon-ginko` | CB | 900 | 200 | inactive |
| 1162 | `lillestrom` | Bysykkel | NOK | Europe/Oslo | www.bysykkel.org | true | 200 | aucun relevé | CB | 600 | 200 | true |
| 1164 | `namur` | Li Bia Velo | EUR | Europe/Brussels | www.libiavelo.be | true | 200 | aucun relevé | CB, ADP | absente | 200 | true |
| 9951 | `amiens` | Velam | EUR | Europe/Paris | velam.amiens.fr | true | 200 | Google, Apple | CB | 900 | 200 | inactive |
| 10001 | `toulouse` | vélôToulouse | EUR | Europe/Paris | velotoulouse.tisseo.fr | true | 200 | `toulouse-tisseo` | CB | 900 | 200 | inactive |
| 10002 | `toyama` | CyclOcity | JPY | Japan | www.cyclocity.jp | true | 200 | aucun relevé | CB | 600 | 200 | true |

- Toutes les `url` commencent par `https://` et finissent par `/` (CAP).
- `external_idp.enabled` vaut `true` pour `besancon` et `toulouse` (CAP).
- La réservation n'existe que dans les 8 contrats qui déclarent `bike.booking.duration` (DC §5.9 ; CAP).
- Nombre de features : de 116 (`jcdecauxbike`, `lund`) à 187 (`lyon`) ; 169 à Toulouse (CAP).
- Langues : `contractLanguages` de chaque contrat ; Toulouse `fr`, `en`, `es` (CAP).
- Les offres, badges, règles de points, CGU, FAQ et motifs de défaut diffèrent par ville et se lisent dans les routes du contrat (DC §11 ; VP §5). Exemples Lyon contre Toulouse : `CURRENCY` 2 contre 1, plafond de points 500 contre 150, tickets `ST` contre `CT` (WT §4.3 ; CAP).

### 8.2 Choix de la ville dans Biclou

`lib/state/city.dart` et `lib/data/contract/contract.dart` :

- `GET /contracts` une fois par lancement, avec cache disque ;
- `jcdecauxbike`, contrat de démonstration de l'opérateur, est caché (`Contract._hidden`, écrit en dur) ; un contrat sans la feature `keycloak.enabled` active est réduit à la carte, sans compte (`Contract.supportsAccounts`). Au relevé, elle manque à `mulhouse` et `jcdecauxbike` seulement (CAP) ;
- liste publique triée par nom ;
- choix enregistré dans la préférence `city.choice` (`CityChoice`) ;
- changer de ville garde la session de chaque ville (§2.2, plusieurs villes) ; la liste marque les villes connectées, et l'écran Compte liste les autres villes connectées pour y passer d'un geste ;
- `nearestContract` propose le contrat dont `geoPosition` est à moins de 40 km de l'usager ;
- client Keycloak `vls-web-{name}`, redirection `{url}openid_connect_login`, déconnexion `{url}openid_connect_logout` (`Contract.loginRedirectUri`, `Contract.logoutRedirectUri`).

---

## 9. GBFS

### 9.1 Flux et versions

| Flux | 2.3 | 3.0 | `ttl` | Notes |
| --- | --- | --- | --- | --- |
| `gbfs.json` | `/gbfs/gbfs.json`, `/gbfs/v2/gbfs.json` | `/gbfs/v3/gbfs.json` | 3600 | index |
| `gbfs_versions` | oui | oui | 3600 | 2.3 et 3.0 |
| `system_information` | oui | oui | 3600 | `system_id`, `name`, `url`, `purchase_url`, `phone_number`, `timezone`, `terms_url`, `privacy_url`, `rental_apps` ; 3.0 ajoute `languages`, `opening_hours` et des textes localisés |
| `station_information` | oui | oui | 300 | 466 stations à Toulouse |
| `station_status` | oui | oui | 5 | `Cache-Control: no-transform, max-age=5`, ETag faible |
| `vehicle_types` | oui | oui | 3600 | `mechanical` (`human`), `electrical` (`electric_assist`, `max_range_meters` 40000) ; `default_reserve_time` 900 ; `return_constraint` `any_station` |

Sources : WT §3.1 ; CAP (`gbfs_status.h`, `gbfs_status.json`) ; DC §10.1.

- Aucun flux `free_bike_status`, `vehicle_status`, `system_pricing_plans`, `system_alerts`, `geofencing_zones` (WT §3.1).
- Sans authentification : `station_status.json` v3 répond 200 pour `toulouse`, `lyon` et `dublin` (MB).
- `station_status` v3 de Toulouse : 165 Ko, 7 331 octets en gzip (WT §3.1 ; CAP). Le fichier est produit à chaque lecture : 51 `last_updated` distincts sur 51 lectures à Lyon (DC §10.1).
- Le blocage par débit touche aussi le GBFS (DC §4.6).
- Doc officielle de JCDecaux : `https://developer.jcdecaux.com/views/doc/gbfs-usage-fr.md` (DC §10.1). Licence ouverte (WT §3.1).

### 9.2 Champs

- 2.3 : `num_bikes_available`, `num_bikes_disabled`, `vehicle_types_available[{vehicle_type_id, count}]`, `num_docks_available`, `num_docks_disabled`, `is_installed`, `is_renting`, `is_returning`, `last_reported` en secondes epoch (DC §10.1 ; WT §3.1).
- 3.0 : `num_vehicles_available`, `num_vehicles_disabled`, `last_reported` ISO avec `Z`, `name` en tableau `[{text, language}]` (fr, en, es à Toulouse) (DC §10.1 ; WT §3.1 ; CAP).
- Champs propres à JCDecaux : `_is_bonus` et `_has_overflow` dans `station_information` ; `_is_connected` dans `station_status` 3.0 seulement (WT §3.1). Toulouse : aucune station bonus ni à débordement (WT §1.4).
- `num_vehicles_available` vaut le nombre de vélos `AVAILABLE` non réservés de `/bikes?stationNumber=`. `GET /stations/{n}` compte parfois un retour plus tard que le GBFS (de 6 à 44 s, un retour sur trois, à Lyon), jamais plus tôt ; départs et réservations apparaissent en même temps des deux côtés (DC §5.2).
- `num_vehicles_disabled` est le seul signal public de vélos en panne, par station et sans numéro de vélo (DC §10.1).

### 9.3 Particularités relevées à Toulouse (WT §3.1)

- 466 stations, dont 11 `is_installed: false` (141, 303, 404, 405, 413, 9004, 9007, 9009, 9011, 9015, 2005) ; certaines ont un `name` vide et `capacity: 0` ; huit d'entre elles portent un `last_reported` à `-62135596800` en 2.3 et `2015-12-15T05:00:00Z` en 3.0, d'où les 8 erreurs du validateur MobilityData. Filtrer sur `is_installed`.
- La station d'atelier 1031 « BORNE CGB ATELIER » figure dans le flux public (`is_renting: false`, `_is_connected: false`).
- Terminaux de paiement : deux sources, et c'est le GBFS qui décrit l'équipement réel.
  - `rental_methods: ["creditcard"]` dans `station_information` : 57 stations, liste identique en 2.3 et 3.0, les mêmes le 2026-12-12 (WT §3.1) et le 2026-12-13 (sonde `tool/probe/payment_terminals.dart`).
  - `paymentTerminal: true` dans `/stations` v4 : 6 stations le 2026-12-12 (134, 292, 318, 346, 3003, 8002 ; WT §3.1), 9 le 2026-12-13 à 01 h 44 (9, 275, 292, 393, 2006, 2013, 3003, 8002, 9001), 7 à 01 h 48 (275, 393, 2006, 2013, 3003, 8002, 9001). Ces stations figurent toujours dans la liste du GBFS. Le sens de ce drapeau qui varie d'une minute à l'autre est inconnu ; hypothèse : un état du terminal (en service, connecté), et non sa présence.
  - Recoupements : Wikipédia compte 60 stations avec un terminal de paiement (page « VélôToulouse », lue le 2026-12-13) ; la page du quartier des Sept-Deniers (`septdeniersweb.free.fr/ses transports/velo_toulouse.htm`, ancienne) donne un terminal aux stations 131 et 287 et aucun aux 219, 309 et 310. Le GBFS classe ces cinq stations de la même façon ; la v4 ne connaît ni la 131 ni la 287.
  - Autres contrats le 2026-12-13 (même sonde) : Lyon 159 stations `creditcard` au GBFS contre 21 ou 22 en v4, toutes incluses dans les 159 ; Dublin 2 au GBFS, 0 en v4 ; Nantes et Bruxelles 0 des deux côtés.
- Adresses avec retours à la ligne et longues indications (Colomiers) ; certains noms gardent un préfixe numérique.
- `last_reported` donne le dernier changement de la station, souvent vieux de plusieurs heures la nuit ; la fraîcheur du flux se lit dans `last_updated`.
- `/stations` v4 rend 471 stations : les 466 du GBFS et 500, 1000, 1003, 1032, 1033, stations de test et d'atelier (SD ; WT §3.1).

### 9.4 GBFS et `/stations` v4 dans Biclou

- L'app officielle de Toulouse ne lit pas l'open data JCDecaux : `availabilities.based.on.opendata` est inactive (WT §3.2 ; CAP). À Lyon, l'app Android lit l'open data quand cette feature vaut `true`, le GBFS sinon (DC §9).
- Biclou (`lib/data/stations/stations_api.dart`, `station.dart`, `lib/state/stations.dart`) :
  - catalogue : `GET /stations` en v4, toutes les 3 min (noms, positions, capacités, UUID, états) ;
  - disponibilités : `GET /gbfs/v3/station_status.json` sans authentification, toutes les 20 s ;
  - fusion par numéro (`Station.withLive`) si le flux date de moins de 5 min avant le catalogue : compteurs, `is_installed`, `_is_connected`, `is_renting`, `is_returning` ; une station absente du GBFS garde son état v4 ;
  - le GBFS ne donne pas l'UUID de station exigé par la réservation : `/stations` v4 reste nécessaire (DC §5.9) ;
  - terminaux de paiement : `GET /gbfs/v3/station_information.json` sans authentification, une fois par heure, 20 s après un échec (`cardTerminalsProvider`). Une station porte un terminal si l'une de ses `rental_methods` est une méthode de carte du GBFS (`creditcard`, `paypass`, `applepay`, `androidpay`, sans égard à la casse) ou si la v4 la marque `paymentTerminal` (`parseCardTerminals`, `mergeStations`). Sans réponse du GBFS, le drapeau v4 décide seul. Le filtre « Terminal CB » de la carte et la pastille de la fiche station lisent ce résultat.

---

## 10. Questions ouvertes

### 10.1 À vérifier avec un vrai compte

1. **`vls-web-toulouse` et la règle un compte, un appareil.** Le client web laisse-t-il l'app officielle et Biclou connectées ensemble, comme `vls-web-lyon` (VP §2.3) ?
2. **Formulaire d'appareil sur le client web.** `vls-form-device-id` apparaît-il avec `vls-web-{c}` ? VP ne le dit pas et gère les deux cas.
3. **Identité du client web avec le jeton client Android.** L'API accepte-t-elle un access token dont `azp` vaut `vls-web-toulouse` avec un `Taknv1` émis pour `vls.android.toulouse:PRD` ? Aucune source ne combine les deux.
4. **Déverrouillage par QR code.** `qrcode.scan.enabled` vaut `true` à Toulouse, décrit comme un recours pour les stations sans terminal de paiement en état (CAP ; WT §1.4) ; aucune source ne décrit la requête.
5. **Tickets `CT`.** Type de l'abonnement créé par un ticket de Toulouse, filtre `typeList` à utiliser pour le déverrouillage et la réservation, process d'achat d'une offre `CT` (§6.1, §6.5).
6. **Distance de 200 m.** Le serveur de Toulouse la contrôle-t-il ? (WT §6)
7. **`preferred_username` d'un compte créé par `toulouse-tisseo`.** Adresse e-mail ou identifiant sans `@` (§2.3) ?
8. **`PATCH .../processes/{id}` avec le couple Android**, qui n'a pas de rôle `processes.patch.*` (§2.1).
9. **`GET /accounts/{id}/cases`** : forme de la réponse.
10. **`returnUrl` du checkout** pour Toulouse, et page de retour de Worldline.
11. **Réponse de succès de `POST /bookings`**, jamais notée telle quelle (DC §5.9).
12. **Jeton client expiré** : réponse exacte (hypothèse : 401) et durée de vie du refresh token client.
13. ~~**Montants de `toyama`** : yens ou centièmes.~~ Centièmes, mesuré le 2026-12-12 (§3.4).
14. **Code iOS de Toulouse** : `vls.ios.toulouse:PRD` est une inférence (WT §4.1).
15. **Liaison d'appareil après déconnexion** : le `GET /logout` avec `id_token_hint` la libère-t-il, contrairement au `POST` (DC §3.2 contre VP §2.3) ?
16. **Session hors ligne** : avec `offline_access`, la réponse du point jeton porte-t-elle `refresh_expires_in: 0` et un refresh token `typ: Offline` ? Combien de temps tient-elle sans usage (§2.2) ?
17. **Reconnexion silencieuse et liaison d'appareil** : une nouvelle connexion avec le même `device_id` passe-t-elle sans le formulaire d'appareil, et sans fermer une session de l'app officielle sur le même téléphone ?
18. **Liaison d'appareil et plusieurs villes** (ajouté le 2026-12-13). Tous les contrats partagent le realm `vls-default` (DC §3.2) et l'access token porte un rôle par contrat (`contract-lyon-user`, DC §3.2). Hypothèse : une même adresse e-mail est un seul usager Keycloak pour toutes les villes, et la règle un compte, un appareil porte sur cet usager. Biclou envoie alors le même `device_id` à chaque ville pour qu'une deuxième ville ne soit pas prise pour un autre appareil. À vérifier : la connexion à une deuxième ville avec la même adresse et le même `device_id` passe-t-elle sans la page « autre appareil », et garde-t-elle ouverte la session de la première ?
19. **Déconnexion d'une ville et sessions des autres** (ajouté le 2026-12-13). Chaque connexion de Biclou ouvre sa propre session Keycloak (jeu de cookies propre à la tentative, `lib/data/auth/keycloak_client.dart`). Hypothèse : le `GET /logout` avec l'`id_token_hint` d'une ville et le `POST /logout` avec son refresh token ne ferment que cette session. À vérifier : les refresh tokens des autres villes restent-ils acceptés après la déconnexion d'une ville ? Et si la liaison d'appareil est libérée à la déconnexion (point 15), la session des autres villes la garde-t-elle ?
20. **`accountId` par ville** (ajouté le 2026-12-13) : une même adresse a-t-elle un `accountId` distinct dans chaque contrat (§2.3, hypothèse) ? Biclou ne fait pas de supposition : chaque ville garde l'`accountId` résolu à sa connexion.
21. **Suppression du compte et autres villes** (ajouté le 2026-12-13). `ACCOUNT_UNSUBSCRIBE` part sur le chemin d'un contrat (§6.6). Si une même adresse est un seul usager Keycloak pour toutes les villes (point 18), la suppression ferme-t-elle aussi les sessions des autres villes, et l'usager garde-t-il ses comptes ailleurs ? Biclou déconnecte la ville supprimée seulement ; une autre ville dont l'opérateur fermerait la session prendrait fin, ou serait rouverte par la reconnexion silencieuse, au prochain rafraîchissement refusé (§2.2). Inconnu aussi : le sort d'un abonnement en cours (résiliation, remboursement). L'écran dit seulement que les abonnements, tickets et points disparaissent avec le compte.
22. **Favori refusé par un 500 à Toulouse** (ajouté le 2026-12-13). Rapport d'un usager, Biclou 1.0.2 sur Android 10 : `POST /contracts/toulouse/accounts/{id}/stationbookmarks/128/` a répondu `500` avec la page HTML de Tomcat en 257 ms, cinq secondes après la connexion, alors que les lectures du compte des mêmes secondes répondaient `200` (journal de l'usager, réf. `37XKJH`). Même refus en 1.0.3, deux fois de suite (réf. `6FLCBR`, `GKZBSV`), la relecture confirmant le favori absent. **Cause mesurée et corrigée le 2026-12-13.** Biclou envoyait `Content-Type: application/json` sans corps, une forme qu'aucun client officiel n'envoie : le site de Toulouse envoie `{}` avec `vnd.account.v4+json` en `Accept` et en `Content-Type`, sans slash final (CAP, `chunk-L34FY4KI.js`, `addStationToBookMark`) ; l'app Android n'envoie aucun `Content-Type` sur une écriture sans corps (DC §7.8), et le `curl` de DC à Lyon non plus (DC §5.3). Mesures sur un second compte de Toulouse, station 128, depuis l'émulateur :
    - `POST .../128/`, `application/json`, sans corps : `500` (réf. `N25RTF`), donc pas propre au compte de l'usager ;
    - `POST .../128`, `vnd.account.v4+json`, `{}` : `200`, corps `128` ;
    - `DELETE .../128/` puis `DELETE .../128`, `application/json`, sans corps : `500` les deux fois, le slash n'y est pour rien ;
    - `DELETE .../128`, `vnd.account.v4+json`, sans corps : `204`.

    Sans session de compte, les cinq formes (slash ou non, `application/json`, type v4 ou aucun, `{}` ou rien) atteignent la recherche du compte et répondent le même `404 accounts.exception.notfound.contract.account` pour un compte inventé (`tool/probe/bookmark_route.dart`) : le refus vient plus loin, une fois le compte trouvé. Biclou envoie désormais la forme du site, vérifiée sur le second compte (ajout `200`, retrait `204`, compte remis dans son état), et plus aucun `Content-Type` sur une écriture sans corps qui n'en nomme pas (`ApiClient.write`), comme l'app Android : ce défaut touchait aussi le reçu d'une période et le code « inviter un ami ». Depuis, chaque requête de Biclou est déclarée dans un catalogue, comparée aux clients officiels et envoyée en direct quand elle ne laisse pas de trace (§4.6).
23. **Formulaire d'appareil perdu à la connexion** (ajouté le 2026-12-13). Rapport d'un usager, Biclou 1.0.3 sur un Pixel 10a en Wi-Fi : à la première connexion, le `POST` du formulaire d'appareil (`login-actions/authenticate`) a échoué en 31 ms sur `Connection closed before full header was received`, une milliseconde après la réponse `200` du formulaire d'identifiants ; le second essai, 8 s plus tard, est passé (`302` en 124 ms) (journal de l'usager, réf. `B7DV9Y`). L'app a affiché « Pas de connexion, vérifiez le Wi-Fi ». Le `KeycloakClient` gardait ses connexions ouvertes, et dart:io donne à la requête suivante la connexion inactive laissée par la réponse précédente (§4.5). Hypothèse, le journal ne dit pas quelle connexion a servi : le serveur ou un intermédiaire a fermé cette connexion réutilisée, le symptôme du §4.3. Corrigé le même jour : chaque requête du `KeycloakClient` part sur sa propre connexion (`persistentConnection: false` sur toutes, donc aucune connexion inactive à reprendre), et une connexion coupée après son ouverture prend le genre `connectionLost` (« Connexion interrompue ») dans le client de l'API comme dans celui de Keycloak. Les paramètres d'étape (`session_code`, `client_data`) que cite une erreur de transport sont masqués dans le journal.

### 10.2 Points incertains relevés par le rapport web (WT §6)

- Flux du QR code non documenté.
- ~~`rental_methods` (57 stations) contre `paymentTerminal` (6 stations).~~ Tranché le 2026-12-13 en faveur du GBFS (§9.3) ; le sens du drapeau v4 reste inconnu.
- Sens de `rewards.credit.maximum.amount` = 150.
- Le serveur refuse-t-il les versions anciennes ou les clients non officiels (`app_ios.version.min` 3.7.1, `app_android.version.min` 300.500.099) ? Non testé. Biclou envoie son propre `User-Agent`, accepté (MB).
- Codes client Android et iOS de Toulouse inférés par analogie ; depuis, `vls-android-toulouse` est attesté par la page de connexion (CAP, `kc_login.html`) et le couple Android est utilisé par Biclou.
- Contrôle serveur de la distance de 200 m non testé.
- Campagnes de coupons (Petit Tou, SUPERTRI...) : noms seulement.
- Commentaires de totalbug.com et certains avis lus dans des résumés de moteur de recherche.
- Cinq stations de Colomiers (9004, 9007, 9009, 9011, 9015) listées dans le GBFS sans être installées.

### 10.3 Contradictions entre sources

| Sujet | Sources | Résolution |
| --- | --- | --- |
| Durée de l'access token Keycloak | 15 min (VP §2.4, d'après une copie antérieure de DC) ; 30 min depuis le 2026-11-18 (DC §3) | lire `expires_in` |
| `User-Agent` | navigateur requis (VP §2.1) ; seul `node` bloqué (DC §4.3) ; `Biclou/...` et `Dart/...` acceptés (MB) | la mesure du 2026-12-12 tranche : un `User-Agent` honnête passe |
| Refresh token Keycloak | usage unique (VP §6) ; quatre refresh parallèles acceptés (DC §3.2) | single flight et enregistrement immédiat du nouveau jeton, valables dans les deux cas |
| Déconnexion | `GET` avec `id_token_hint`, le `POST` ne libérant pas toujours l'appareil (DC §3.2) ; `POST` d'abord, et aucune déconnexion ne libère l'appareil (VP §2.3, §2.4) ; Biclou : `GET` puis `POST` (§2.2) | non tranché (§10.1 point 15) ; Biclou envoie les deux, au prix d'une requête de plus |
| Jeton client absent | `401` sans corps (DC §4.2) ; `403 role.not.allowed` (DC §4.2 dépannage ; VP §2.5) | les deux signalent un jeton absent |
| `authChecker.js` | appel réseau à `login-actions/restart` (DC §3.2) ; lecture locale des cookies (CAP) | le script capturé fait foi pour Toulouse ; sans effet sans navigateur |
| Moyens de paiement de Lyon | `["CB","ADP"]` (DC §5.7, §9) ; `["CB"]` (CAP, `contracts.json`) | la capture du 2026-12-12 fait foi ; la valeur a changé ou diffère selon la date |
| Nombre de features de Lyon | 175 (DC §5.1, §9) ; 187 (CAP) | idem, DC note déjà 175 à 185 selon la date (DC §11) |
| Tickets par achat à Toulouse | jusqu'à 5 (CGAU 5.1, WT §1.4) ; `nbTickets` 1 sur toutes les offres (CAP) ; `max.nb.tickets` 10 (CAP) | non tranché ; l'API se règle sur `nbTickets` de l'offre (DC §6.1) |
| Unité de `suspiciousDurationThreshold` | minutes (DC §9, Lyon) ; « secondes » dans la description de Toulouse (CAP) | la description du contrat fait foi pour Toulouse |
| Nombre de stations | 466 (GBFS) ; 471 (`/stations` v4) | les 5 de plus sont des stations de test et d'atelier (§9.3) |
| Bornes de paiement | `rental_methods` sur 57 stations ; `paymentTerminal` sur 6 (WT §3.1), puis 9 et 7 à quatre minutes d'écart (SD 2026-12-13) | le GBFS fait foi, recoupé par Wikipédia et une page de quartier (§9.3) ; Biclou prend l'union des deux |
| Commentaire obligatoire du motif « Verrou » | obligatoire à Lyon (DC §6.4) ; non à Toulouse (CAP) | contrats différents, chacun lit le sien |
| `/accounts/{email}/id` pour une adresse inconnue | 404 (DC §4.2) ; création du compte (DC §3.2) | 404 pour une adresse sans session Keycloak ; création juste après une première connexion |

### 10.4 Écarts entre `lib/` et cette carte

Aucun écart connu au 2026-12-12.

Levés le 2026-12-12, avec leurs tests : déconnexion par `POST` seul (§2.2), aucun repli sur `/realms/vls-default/account` pour un identifiant sans `@` (§2.3). Les montants divisés par 100 quelle que soit la devise n'étaient pas un écart : l'API envoie aussi des centièmes de yen (§3.4).

Corrigés le 2026-12-12, chacun avec son test : expiration du jeton client (§2.1), route des vélos d'une station (§5.3), redirections Keycloak hors du realm (§2.2), renouvellement du jeton client sur une route de compte, second envoi d'une écriture après un 401, connexion neuve par écriture, classement des écritures, reprise après un délai dépassé (§4.2 à §4.5), 403 HTML (§3.2), comptes déduits de `keycloak.enabled` (§8.2), commentaires de `rate_limiter.dart`, `api_config.dart` et `contract.dart`, données personnelles dans le journal (§4.5).

---

## 11. Services tiers

### 11.1 Géocodage : Photon

Instance publique de komoot, `https://photon.komoot.io`, sur les données OpenStreetMap. Relevés du 2026-12-12 avec `curl -s -A 'Biclou/0.1.0'` (SD) :

- `GET /api?q=Capitole%20Toulouse&lat=43.6045&lon=1.444&lang=fr&limit=8&bbox=1.07,43.33,1.82,43.88` : 200, `FeatureCollection` GeoJSON de 8 éléments, coordonnées dans l'ordre `[lon, lat]`. `properties.type` vaut `house`, `street`, `locality`, `city` ou `other`.
- `q=blagnac` rend une limite administrative (`osm_key: boundary`) dont `city` vaut Cornebarrieu.
- `q=rue de metz` rend deux tronçons de la même rue, tous deux à 31000 Toulouse.
- `q=` vide : 400 « q parameter is required ». `lang=xx` : 400 ; langues acceptées : `default`, `de`, `en`, `fr`.
- `GET /reverse?lat=&lon=&lang=fr&limit=1` répond 200 (« Hôtel de Ville de Toulouse », quartier « Victor Hugo »).

Relevés du 2026-12-13 avec `curl -s -A 'Biclou/0.1.0'`, `GET /reverse?lat=&lon=&lang=fr&limit=3` en huit points de Toulouse et des environs : 200 en moins de 0,25 s, `FeatureCollection` au même format que `/api`, éléments triés du plus proche au plus loin, en-tête `Cache-Control: max-age=3600`. Distance du premier élément au point demandé : 7 à 33 m en ville (une adresse, un commerce, une rue), 92 m au bord de la Garonne (« Prairie des Filtres »), 169 m en campagne à Daux (« Chemin du Turel »). `radius=0.05` (en km) sur le point de la Garonne rend une collection vide. Réponse réduite : `test/fixtures/geo/reverse_daurade.json`.

**Dans Biclou** (`lib/data/geo/geocoder.dart`, `lib/state/planner.dart`) : recherche biaisée et bornée à environ 30 km autour du centre du contrat (`Contract.center`), limites administratives écartées, tronçons d'une même rue fusionnés, résultats triés sur l'appareil par distance à l'usager. Aucune position de l'usager n'est envoyée, et « Ma position » se nomme d'après la station la plus proche. `/reverse` (`limit=3`, coordonnées à 5 décimales) ne reçoit que le point d'un appui long sur la carte, une destination choisie par l'usager comme l'est un texte tapé : une requête par appui. Le point garde sa position et prend le nom du résultat le plus proche à 150 m au plus (`namePoint`, `lib/domain/plan_places.dart`) ; au-delà, ou sans réponse, il garde le nom donné à l'appui : « Point sur la carte », suivi de « près de » et de la station la plus proche quand elle est à 500 m au plus. `User-Agent` : `Biclou/<version>`. Crédit OpenStreetMap affiché sous les résultats.

### 11.2 Fonds de carte : CARTO, Esri à défaut

**CARTO exige une clé.** Depuis le 25 septembre 2026, les tuiles raster ne sont plus servies sans clé (FAQ CARTO, docs.carto.com/faqs/carto-basemaps, lue le 2026-12-12). Sans clé, `dark_all` répond 200 avec une image de 2 513 octets marquée « API KEY REQUIRED · carto.com/basemaps/apikey », quels que soient l'en-tête `User-Agent`, le `Referer` ou le chemin (`dark_all/` ou `rastertiles/dark_all/`) : mesuré le 2026-12-12 depuis l'émulateur et depuis le Mac. Conditions (carto.com/basemaps/apikey, lue le 2026-12-12) : clé gratuite sans compte CARTO, jusqu'à 5 M de requêtes par mois en usage non commercial et 1 M en usage commercial ; la clé va en paramètre `?key=` de chaque URL de tuile ; crédit « © OpenStreetMap contributors, © CARTO » sur chaque carte. Une clé peut être restreinte à une app Android par les en-têtes `X-Android-Package` et `X-Android-Cert` (FAQ CARTO) ; Biclou ne les envoie pas encore.

**Crédit sur la carte.** Règles de CARTO (carto.com/attributions, lue le 2026-12-13) : « © OpenStreetMap contributors, © CARTO » visible sur la carte, lisible, dans un coin, « not hidden, faded or behind a click » ; le mot OpenStreetMap renvoie à `https://www.openstreetmap.org/copyright`, le mot CARTO à `https://carto.com/attribution/` ; un crédit en texte suffit, sans logo. Lignes directrices de l'OSMF (osmfoundation.org/wiki/Licence/Attribution_Guidelines, lues le 2026-12-13) : sur une carte interactive, le crédit se place dans un coin de la carte (« any corner of the map is acceptable »), se lit sans aucune action de l'usager, et dit que les données sont sous licence ODbL, par exemple par un lien de « OpenStreetMap » vers openstreetmap.org/copyright ; « © OpenStreetMap » est accepté. Dans Biclou, sur la carte principale (`_Attribution`, `lib/features/map/map_screen.dart`), le crédit occupe le coin bas gauche de la partie visible de la carte, posé sur le bord haut du panneau à toutes ses hauteurs ; panneau ouvert, la carte et son crédit sont couverts ensemble. Un toucher sur le crédit ouvre « Sources de la carte » avec les deux liens. Le texte affiché reste « © OpenStreetMap © CARTO », plus court que la ligne proposée par CARTO.

**Avec une clé** (mesuré le 2026-12-12 depuis le Mac, tuile de Toulouse au zoom 16, x 33030, y 23929, sous `rastertiles/dark_all/`) :

| Demande | Réponse |
| --- | --- |
| `16/x/y.png?key=…` | 200, PNG 256 × 256, 29 180 octets |
| `16/x/y@2x.png?key=…` | 200, PNG 512 × 512, 61 894 octets |
| zooms 17 et 18, avec ou sans `@2x` | 200 |
| zooms 19, 20 et 21, avec ou sans `@2x` | 403 `text/plain` de 90 octets : « Forbidden: raster tiles are available up to zoom 18. See https://carto.com/basemaps/apikey » |
| sans clé | 200, l'image de 2 513 octets décrite plus haut |

Le style clair `rastertiles/voyager/` suit les mêmes règles (mesuré le 2026-12-13 depuis le Mac, même tuile) : zoom 16 en 200, PNG 256 × 256 de 26 516 octets, et 512 × 512 de 62 826 octets sous `@2x` ; zooms 17 et 18 en 200 ; zoom 19 en 403 avec le même message ; sans clé, 200 avec une image de 2 049 octets.

Les variantes sans noms et à noms seuls répondent aussi (mesuré le 2026-12-13 depuis le Mac, 16 tuiles `@2x` autour du Capitole à chacun des zooms 14 à 17, toutes en 200) : `voyager_nolabels`, `dark_nolabels`, `light_nolabels`, `voyager_only_labels`, `dark_only_labels`, `light_only_labels`, `voyager_labels_under`. Tuile x 33030, y 23929 au zoom 16 sous `@2x` : `voyager_nolabels` en PNG de 54 346 octets, `dark_only_labels` en PNG de 5 874 octets, toutes deux avec `cache-control: public, max-age=2592000` (30 jours) ; `voyager_only_labels` répond au zoom 19 le même 403 de 90 octets. Les 16 tuiles du zoom 16 pèsent 1 092 654 octets en `voyager`, 933 136 en `dark_all`, 910 870 en `voyager_nolabels`, 210 633 en `voyager_only_labels` et 217 288 en `dark_only_labels`.

**Esri à défaut.** `https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}` et la couche de noms `World_Dark_Gray_Reference` répondent sans clé (mesuré le 2026-12-12). À Toulouse, le zoom 16 montre les rues ; le zoom 17 répond une image « Map data not yet available ». Crédit d'après le service : « Esri, HERE, Garmin, (c) OpenStreetMap contributors ». Hypothèse : les conditions d'Esri pour un usage sans compte ne sont pas établies ; ce fond sert aux builds sans clé. Le fond clair `World_Light_Gray_Base` et ses noms `World_Light_Gray_Reference` se comportent de même (mesuré le 2026-12-13 : zoom 16 en JPEG de 17 324 octets, zoom 17 en image « Map data not yet available »), avec le même crédit (`copyrightText` de `MapServer?f=json`, lu le 2026-12-13).

**Dans Biclou** (`lib/features/map/base_map.dart`, carte et planificateur) : le fond suit le thème de l'app (Préférences, Thème). Avec une clé, deux couches sous `https://basemaps.cartocdn.com/rastertiles/{style}/{z}/{x}/{y}{r}.png?key=…` : le fond `voyager_nolabels`, recoloré selon le thème (paragraphe suivant), puis les noms, `voyager_only_labels` en thème clair et `dark_only_labels` en thème sombre ; zoom natif 18 (agrandi au-delà, les cartes montent au zoom 19) ; sur un écran haute densité, `{r}` devient `@2x` et la tuile reste au zoom demandé (`RetinaMode.server` de flutter_map). Les deux couches doublent le nombre de requêtes à CARTO au premier affichage d'une zone ; en octets, au zoom 16, 3 % de plus que `voyager` seul en thème clair et 21 % de plus que `dark_all` seul en thème sombre ; le cache intégré de flutter_map 8.4, actif par défaut, garde chaque tuile jusqu'à son `max-age` (code du paquet, `tile_metadata.dart`), et le fond sert aux deux thèmes. Sans clé, Esri `World_Light_Gray` ou `World_Dark_Gray` tel que servi, limité au zoom natif 16, sans mode rétina (il demanderait le zoom 17). La clé vient de `--dart-define-from-file=keys.json` (`{"CARTO_KEY": "…"}`, fichier ignoré par git), passe par `AppEnvironment.cartoKey`, n'entre jamais au journal : `redactString` masque `key=` dans un message d'erreur d'image, et le démarrage note seulement `tiles: carto` ou `tiles: esri`. Vérifié le 2026-12-12 sur l'émulateur : carte CARTO affichée, aucune ligne du logcat ne contient la clé. Une tuile en échec y écrivait pourtant son URL et la clé : flutter_map passe l'erreur à `debugPrint` (`tile_layer.dart`, `_onTileLoadError`), qui écrit aussi dans le logcat d'un build release (relevé le 2026-12-13 au journal de l'émulateur après une coupure du réseau). Depuis, `redactConsole` (`lib/app/bootstrap.dart`) fait passer tout `debugPrint` par `redactString`.

**Couleurs du fond** (2026-12-13). Couleurs relevées dans les tuiles de Toulouse autour du Capitole, zooms 14 à 17. Voyager peint presque tout en blanc teinté de beige, plus foncé à mesure que l'élément l'est : rues `#FFFFFF`, sol et cours `#FAF6F0`, bâtiments `#F3EADC` (35 % des pixels au zoom 16, 49 % au zoom 17), bord des bâtiments `#E4DCD0`, îlots du zoom 15 `#EEE5D8`. Seuls l'eau `#CBE1E4`, les parcs `#E3ECD5` et les grands axes `#FEFDD7` ont une autre teinte. Rues et bâtiments ne s'écartent que de 20 niveaux de luminance sur 255. `dark_all` ne dessine pas les parcs : comparés pixel à pixel avec Voyager au zoom 16, ils y ont la couleur du sol, `#0C0C0C` ; ses rues `#414758` ne s'écartent de ses bâtiments `#393939` que de 14 niveaux. `light_all` est en gris neutre, bâtiments `#EDEDED` sur sol `#F6F6F5`, eau `#D4DADC`, parcs `#F0F3F0` (même comparaison au zoom 16).

Biclou part donc de `voyager_nolabels` dans les deux thèmes et le recolore par un `ColorFilter.matrix` : la matrice affine qui envoie au plus près, aux moindres carrés, huit couleurs de Voyager vers huit couleurs choisies (`colorMapMatrix`, `dayMatrix` et `nightMatrix` dans `lib/features/map/base_map.dart`). Les noms restent sur leur propre couche, hors du filtre : la matrice du thème clair ferait du gris `#6A6A69` des noms de rues un bleu marine `#00135C`.

| Élément de Voyager | Clair, visé | Clair, obtenu | Sombre, visé | Sombre, obtenu |
| --- | --- | --- | --- | --- |
| rues `#FFFFFF` | `#FFFFFF` | `#FFFFFF` | `#5F646E` | `#5C606D` |
| sol et cours `#FAF6F0` | `#F3F2EF` | `#F3F0EF` | `#474B53` | `#4E5059` |
| bâtiments `#F3EADC` | `#DCDBD8` | `#E1DCD3` | `#34373D` | `#3A3B3E` |
| bord des bâtiments `#E4DCD0` | `#C6C5C2` | `#C2C6C7` | `#24272C` | `#1B2128` |
| îlots du zoom 15 `#EEE5D8` | `#D7D6D3` | `#D7D4CF` | `#2E3137` | `#2F3236` |
| eau `#CBE1E4` | `#9CCBE6` | `#99CDDE` | `#18324A` | `#0F2F42` |
| parcs `#E3ECD5` | `#BEDDA9` | `#C5D9B8` | `#23402C` | `#39483F` |
| grands axes `#FEFDD7` | `#FFF0B8` | `#FAF2B0` | `#77705A` | `#696A4E` |

Rues, sol et bâtiments de Voyager sont alignés sur une même droite de l'espace des couleurs, du blanc vers le beige. Une matrice affine conserve cet ordre, à l'endroit ou inversé : en sombre, les rues sont au bout le plus clair ou au plus foncé, jamais entre le sol et les bâtiments. Biclou les garde les plus claires. Le même alignement limite l'écart entre visé et obtenu : retirer le beige rapproche aussi l'eau du gris, d'où des bâtiments encore un peu chauds en clair et des parcs vert de gris en sombre. Les pointillés des voies piétonnes, gris neutre `#D7D7D7`, sortent bleu clair `#AAC0D7` en clair et bleu nuit `#07162A` en sombre ; les ajouter aux couples dégradait l'eau et les parcs. En thème sombre, les noms de `dark_only_labels`, gris `#6E6E6E` à `#888888` sur un halo noir, sont éclaircis de 35 % (`nightLabelsFilter`).

Comparé sur des vues de téléphone de 1080 × 1300 pixels (densité 2,75) aux zooms 14 à 17, bulles de station dessinées par-dessus à leur taille et dans leurs couleurs, la bulle choisie en orange, positions et nombres de vélos du GBFS de Toulouse. En clair : Voyager tel que servi ; `light_all` contrasté et saturé (gris froid, eau et parcs à peine visibles) ; Voyager d'une seule couche avec une matrice, à teinte froide (noms bleus) ou ajustée en gardant les noms gris (beige à peine réduit) ; deux couches avec plusieurs jeux de couleurs visées. En sombre : le filtre précédent (`dark_all`, luminance menée d'un bleu nuit `#0F192C` à un blanc bleuté `#E8EEF7`, écart de chaque pixel à son gris multiplié par 1,5), où tout tirait au bleu ; `dark_all` ajusté vers un gris neutre (plat, sans parcs) ; Voyager comprimé en tons sombres d'une seule couche (noms noirs) ; deux couches avec plusieurs jeux de couleurs visées et des noms éclaircis ou non. Retenu : deux couches dans les deux thèmes. En clair, les bâtiments gris chaud se détachent des rues blanches, et les bulles blanches ressortent sur eux. En sombre, le fond reste plus clair que les bulles presque noires, les rues se distinguent des bâtiments, l'eau et les parcs se reconnaissent. Vu le 2026-12-13 sur l'émulateur (1080 × 2400) au zoom d'ouverture, à Toulouse : en clair, rues blanches sur îlots gris clair, grands axes jaunes, Garonne bleue, parcs verts ; en sombre, fond anthracite, grands axes kaki, bulles lisibles dans les deux thèmes.

Sans clé, les fonds Esri sont servis tels quels dans les deux thèmes : comparé au zoom 16, le gris foncé neutre de `World_Dark_Gray` garde les bulles lisibles, et l'ancien filtre bleu nuit n'y apportait qu'une teinte bleue.

Hypothèse : les conditions de CARTO permettent de retoucher les couleurs à l'affichage ; elles n'ont pas été relues sur ce point. Le crédit reste affiché tel quel.

**Tuiles et coupures de réseau** (2026-12-13, émulateur). Le client HTTP par défaut de flutter_map 8.4, `RetryClient(Client())`, attend une réponse sans limite et ne reprend qu'un 503 (code des paquets : `tile_provider.dart` de flutter_map, `retry.dart` de `http` 1.7). Après une coupure du réseau (40 erreurs « Software caused connection abort » au journal de l'app), les tuiles de fond d'une zone nouvelle sont restées grises plus de 30 s sans nouvelle erreur, alors que les noms se chargeaient et que l'API répondait 200 ; un redémarrage de l'app les a chargées. Hypothèse : ces requêtes attendaient sur des connexions mortes. Hors réseau, une tuile échoue tout de suite sur la résolution du nom (« Failed host lookup ») ; flutter_map ne redemande une tuile en échec qu'une fois sortie de l'écran, et une tuile ainsi échouée est restée grise 25 s après le retour du réseau. Biclou passe donc par son propre client (`tileHttpClient`, `lib/features/map/tile_http.dart`) : une requête abandonne après 10 s ; un délai dépassé ou un échec de transport est repris jusqu'à 30 fois, après 1, 2, 4, 8 puis 10 s (environ quatre minutes et demie), et hors réseau ces essais échouent sur l'appareil sans rien envoyer ; un 502, 503 ou 504 est repris deux fois. flutter_map annule la requête d'une tuile qui quitte l'écran (`abortObsoleteRequests`, actif par défaut), ce qui arrête ses reprises. Vérifié le 2026-12-13 sur l'émulateur : réseau coupé, carte déplacée vers une zone jamais affichée, zone grise ; 15 s après le retour du réseau, fond et noms affichés sans geste ni redémarrage.

### 11.3 Itinéraires dans les rues : OSRM de FOSSGIS

Instance publique de FOSSGIS, `https://routing.openstreetmap.de`, moteur OSRM sur les données OpenStreetMap, un profil par mode : `routed-bike` et `routed-foot`.

**Conditions** (page « about » du service, lue le 2026-12-12, SD) : un `User-Agent` qui identifie l'application, au plus une requête par seconde, pas d'usage intensif, crédit OpenStreetMap et lien pour corriger la carte.

**Requête** : `GET /routed-bike/route/v1/driving/{lon},{lat};{lon},{lat}?overview=full&geometries=polyline6&steps=false&alternatives=false` (de même sous `routed-foot`, avec le même segment `driving`). Relevés du 2026-12-12 à Toulouse (SD) :

- vélo : 200, `code: "Ok"`, un itinéraire de 1 377,1 m en 543,5 s ; géométrie en polyline à 6 décimales ;
- à pied : 200, 288,3 m en 230,9 s ;
- coordonnée invalide : 400 `{"code":"InvalidValue"}`.

`valhalla1.openstreetmap.de` (Valhalla, même hébergeur) répond aussi (SD) ; Biclou ne s'en sert pas.

**Dans Biclou** (`lib/data/geo/street_router.dart`, `lib/state/routing.dart`) : trois tronçons par trajet, le trajet à vélo d'abord, puis la marche jusqu'au départ et depuis l'arrivée ; une requête par seconde au plus (`RateLimiter`), délai de 10 s, aucune reprise. Chaque tronçon reste en cache 10 min. Le tracé est prolongé jusqu'aux points demandés quand il s'arrête à plus de 0,5 m (`joinEnds`), pour toucher les épingles. Sans réponse, la carte garde la ligne droite et les durées estimées. La marche jusqu'au départ part de la position de l'usager, arrondie à 4 décimales (environ 11 m) avant l'envoi : le service reçoit donc une position proche de celle de l'usager. Le journal ne note que longueurs et durées. Sous la carte du trajet, au-dessus du panneau : crédit « itinéraires OSRM (FOSSGIS) » et lien « Corriger la carte » vers `https://www.openstreetmap.org/fixthemap`. `User-Agent` : `Biclou/<version>`. L'écran de fin de trajet demande aussi le tronçon à vélo entre la station de départ et celle d'arrivée (`lib/features/ride/ride_end_map.dart`) ; le trajet terminé n'a pas de trace (§6.3), ce tracé est donc présenté comme estimé, avec le même crédit et le même lien.
