# KAYRO — préparation Google Play internationale (22/12/2026)

## Identités et séparation
- Dépôt Chasmet/Kayro, branche play-international créée depuis 5cf12279ae9abcee2fd1b75e875a0cefaf9eb853.
- APK personnelle : package actuel com.sync30.kayro, preset Android, code 28, version 0.1.27. Ne pas modifier le canal GitHub ni la clé existante. Tous les chapitres restent accessibles selon la progression.
- Édition Play : package proposé com.sync30.kayro.play (disponibilité et fiche Console à vérifier), preset « Android Play candidate », AAB Gradle, feature play_store, code initial proposé 1.
- Les packages distincts isolent APK, stockage Android et sauvegardes. Aucun transfert automatique ni désinstallation de l'APK personnelle. Signature d'upload Play distincte, à générer/conserver uniquement dans le coffre sécurisé après contrôle de disponibilité. Aucune clé stockée ici.
- Code Play : menu de mise à jour par Google Play, blocage des chapitres 2+ dans le prototype public ; aucune fausse transaction. **Candidat non publiable : le plugin Billing et la restauration ne sont pas encore implémentés.**

## Localisation
Sélecteur LANGUE en accueil et réglages, locale appareil et choix persistant : fr, en, es, ja, zh_CN, ar, ko. Interface principale, paramètres essentiels, boutons de combat et noms des mondes traduits via TranslationServer. Les données de sauvegarde et identifiants restent inchangés.
À terminer : toutes les quêtes, dialogues, PNJ, HUD dynamique, descriptions d'équipement, messages et textes intégrés aux images. Vérifier espacement portrait, rendu arabe de droite à gauche, police CJK et rendu sur Android réel.
Test local isolé tests/localization_smoke.gd : sept colonnes, chaque traduction, formats numériques, sélection et persistance ; exécuté localement sur Godot 4.8 (le projet utilise 4.3). Ce n'est pas un test de campagne Android, ni un export signé.

## Vente mondiale
- Téléchargement gratuit + premier monde complet et boss gratuits.
- Produit non consommable proposé kayro_full_unlock, 1,19 EUR en France, prix locaux affichés par Play Billing (aucun prix codé en dur). Déblocage chapitres 2-10, restauration de l'achat, aucune facturation répétée.
- Microtransactions supplémentaires à définir : apparences de Kayro, variantes visuelles de Néox, véhicules/effets cosmétiques ; pas de prix fixé sans décision, pas de caisse aléatoire ni d'achat nécessaire pour progresser une fois le jeu débloqué.
- Catalogue séparé de la monnaie RPG existante. Achats tests uniquement dans l'APK personnelle, aucune transaction réelle. Ne pas intégrer une fausse preuve d'achat dans l'AAB de production.
- Utiliser Google Play Billing compatible avec les exigences courantes (8+), confirmer PURCHASED, authentifier reçu, acquitter, restaurer, traiter PENDING, annulation et remboursement. Accès hors ligne après droit validé, sans imposer un achat supplémentaire.
- Play Store : pays autorisés par Google Play, traductions de fiche, prix locaux, classification, fiche 512x512, captures réelles, confidentialité et sécurité des données, tests internes. Le chinois simplifié est une langue du jeu ; distribution Google Play distincte de la présence en Chine continentale.
- Android 16 / API 36 : exigence Google Play pour nouvelles applications au 22/12/2026. Vérifier moteur/templates compatibles, alignement natif 16 Ko, taille compressée du bundle ; le dernier APK v0.1.26 fait 378879878 octets, il faudra mesurer les APK générés et si nécessaire optimiser ou utiliser Play Asset Delivery.
- Pas de soumission ni d'achat test confirmé. CHK Local 3 a renvoyé une erreur pendant l'accès à Play Console. Relire le statut réel au prochain accès.
