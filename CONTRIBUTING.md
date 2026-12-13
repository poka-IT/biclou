# Contribuer à Biclou

Merci de votre aide. Ce guide tient en une page ; les règles détaillées du code sont dans [`AGENTS.md`](AGENTS.md).

## Signaler un problème ou proposer une idée

- Cherchez d'abord dans les [issues](https://github.com/poka-IT/biclou/issues) si le sujet existe.
- Pour un bug : la ville, ce que vous faisiez, ce qui s'est passé, la référence d'erreur à 6 caractères si l'application en a affiché une, et si possible l'export du journal (écran Aide, rubrique Diagnostic).
- Ne publiez jamais un jeton, un mot de passe, votre adresse e-mail ou votre numéro de compte.
- Une question sur votre facturation, un vélo bloqué ou votre compte relève du service client de l'opérateur de votre ville : Biclou n'y a pas accès.

## Proposer du code

1. Installez [fvm](https://fvm.app), puis `fvm flutter pub get`.
2. Créez une branche depuis `main`.
3. Une règle métier (couches `core`, `data`, `domain`) s'écrit test d'abord. Un bug corrigé commence par le test qui le reproduit.
4. Avant d'ouvrir la pull request :
   - `fvm dart run build_runner build --delete-conflicting-outputs` et `fvm flutter gen-l10n` si vous avez touché aux providers ou aux textes ;
   - `fvm flutter analyze` sans aucun avertissement ;
   - `fvm flutter test` entièrement vert.
5. Décrivez dans la pull request ce qui change pour l'usager et comment vous l'avez vérifié.

Repères :

- Tout texte visible vient de `lib/l10n/app_fr.arb`, en français.
- Couleurs, marges et styles viennent des jetons de `lib/ui/theme/tokens.dart`.
- Un comportement de l'API qui n'est pas encore décrit va dans `docs/api.md`, avec sa source et sa date. Sans source, il est écrit comme hypothèse.
- Code et commentaires en anglais, documents en français.

## Licence

En proposant une contribution, vous acceptez qu'elle soit publiée sous la licence du projet, la [GNU GPL version 3](LICENSE) ou ultérieure.
