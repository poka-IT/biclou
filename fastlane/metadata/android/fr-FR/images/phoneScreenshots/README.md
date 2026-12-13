# Captures de téléphone

Générées par `tool/screenshots/capture.sh` (émulateur Android, données fictives : `integration_test/screenshots_test.dart`). Ne pas les retoucher à la main : relancer le script.

Google Play : de 2 à 8 captures de téléphone, PNG 24 bits sans transparence ou JPEG, 8 Mo au plus, chaque côté entre 320 et 3 840 px, le grand côté au plus 2,3 fois le petit (support.google.com/googleplay/android-developer/answer/9866151, lu le 2026-12-13). Les fichiers sont des JPEG 1080 × 2400 sans canal alpha. `fastlane supply` envoie les `*.png`, `*.jpg` et `*.jpeg` de ce dossier, triés par nom (fastlane 2.238.0, `supply/lib/supply/uploader.rb`) : ce fichier n'est pas envoyé. F-Droid lit le même dossier.

1. Carte de Toulouse, thème sombre : stations, fiche de la station la plus proche.
2. Fiche d'une station : vélos à la borne, batterie, avis.
3. Trajet planifié : station de départ, station d'arrivée, itinéraire dans les rues.
4. Libération d'un vélo : bouton « Glissez pour libérer ».
5. Trajet en cours : la station d'arrivée se remplit, une autre est proposée.
6. Fin de trajet : vélo bien raccroché, durée, coût, itinéraire estimé.
7. Vélo d'un ami : ticket prêt sur le compte, bouton « Glissez pour libérer le vélo de l'ami ».
8. Carte en thème clair.

Aucune donnée personnelle à l'écran : compte fictif, stations publiques de Toulouse, nombres inventés.

Les captures de l'App Store vont dans `fastlane/screenshots/ios/fr-FR/` (voir `docs/publication.md`).
