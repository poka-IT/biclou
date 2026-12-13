# Site de Biclou

Site public de Biclou, `https://biclou-city.fr`. Astro, sortie statique, aucun script côté navigateur, aucune ressource externe.

## Lancer et construire

Node 22.23.4 ou plus récent (`.node-version` : 26).

```sh
cd website
npm install
npm run dev       # http://localhost:4321
npm run build     # produit dist/
npm run preview   # sert dist/
```

`dist/` se publie tel quel sur Cloudflare. `public/_headers` y règle la politique de sécurité (aucun script autorisé) et le cache. Garder désactivés les ajouts de Cloudflare qui injectent du code dans les pages (Web Analytics, Rocket Loader, protection des adresses e-mail) : la politique de confidentialité dit que le site n'a ni cookie ni mesure d'audience.

## Où changer quoi

| Quoi | Fichier |
| --- | --- |
| Liens de téléchargement, état « bientôt » | `src/config.ts`, tableau `downloads` : passer `status` à `'available'` et remplir `href` |
| Éditeur, adresse, contact, directeur de la publication | `src/config.ts`, objet `publisher` (valeurs entre crochets à remplacer) |
| Date de la politique de confidentialité et des mentions légales | `src/config.ts`, objet `legalDates` |
| Liste des villes | `src/data/cities.ts` (source : `docs/api.md` §8.1) |
| Textes de l'accueil (guide, fonctions, FAQ) | `src/pages/index.astro` |
| Couleurs, espacements, typographie | `src/styles/global.css` (jetons repris de `lib/ui/theme/tokens.dart`) |

## Captures d'écran

Les captures sont dans `src/assets/screens/`, au format PNG 1080 × 2400. Les fichiers actuels sont des gabarits marqués « Capture à fournir » : remplacer chaque fichier par une vraie capture du même nom. Le build les redimensionne et les sert en AVIF et WebP.

| Fichier | Où | Écran attendu |
| --- | --- | --- |
| `carte.png` | accueil, téléphone central | carte des stations, thème sombre, fiche de la station la plus proche |
| `carte-clair.png` | accueil, téléphone de gauche | la carte en thème clair |
| `itineraire.png` | accueil (droite) et guide, étape 2 | trajet planifié : départ, arrivée, marche |
| `station.png` | guide, étape 1 | fiche d'une station avec la liste des vélos à la borne |
| `liberer.png` | guide, étape 3 | écran de libération, bouton à glisser |
| `trajet.png` | guide, étape 4 | trajet en cours, places libres à l'arrivée |
| `fin-trajet.png` | guide, étape 5 | fin de trajet : durée, coût, points, avis |
| `ami.png` | guide, étape 6 | location d'un vélo pour un ami |
| `ville.png` | guide, étape 7 | choix de la ville |

Les textes alternatifs de ces images sont dans `src/data/screens.ts` : les relire une fois les vraies captures en place.

## Images de marque

`public/` contient le favicon, les icônes, `og.png` (aperçu de partage, 1200 × 630) et les polices Inter et Bricolage Grotesque en WOFF2. Ils sont tirés de `assets/brand/` et `assets/fonts/` du dépôt.
