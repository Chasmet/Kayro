# KAYRO — préparation Google Play internationale (22/12/2026)

## Identités et séparation
- Dépôt Chasmet/Kayro, branche play-international créée depuis 5cf12279ae9abcee2fd1b75e875a0cefaf9eb853.
- APK personnelle : package actuel com.sync30.kayro, preset Android, code 28, version 0.1.27. Ne pas modifier le canal GitHub ni la clé existante. Tous les chapitres restent accessibles selon la progression.
- Édition Play : package proposé com.sync30.kayro.play (disponibilité et fiche Console à vérifier), preset « Android Play candidate », AAB Gradle, feature play_store, code initial proposé 1.
- Les packages distincts isolent APK, stockage Android et sauvegardes. Aucun transfert automatique ni désinstallation de l'APK personnelle. Signature d'upload Play distincte, à générer/conserver uniquement dans le coffre sécurisé après contrôle de disponibilité. Aucune clé stockée ici.
- Code Play : menu de mise à jour par Google Play, blocage des chapitres 2+ dans le prototype public ; aucune fausse transaction. **Historique de la première étape : candidat non publiable à cette date. Voir reprise autonome ci-dessous pour l’intégration Billing.**

## Localisation
Sélecteur LANGUE en accueil et réglages, locale appareil et choix persistant : fr, en, es, ja, zh_CN, ar, ko. Interface principale, paramètres essentiels, boutons de combat et noms des mondes traduits via TranslationServer. Les données de sauvegarde et identifiants restent inchangés.
À terminer lors de la première étape : quêtes, dialogues, PNJ, HUD dynamique, descriptions d'équipement, messages et textes intégrés aux images. Vérifier espacement portrait, rendu arabe de droite à gauche, police CJK et rendu sur Android réel.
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

## Reprise autonome — 22/12/2026, 19h
- Source de jeu synchronisée avec main a648bf6064066c019081e6836555b2db41e21ef2 (0.1.28, APK personnelle code 29, inchangée sur main). Le tree commercial reprend les assets, le catalogue vocal de 188 lignes par langue et le générateur audio à 1316 clips; aucune modification de main.
- L'interface a désormais les 10 titres des histoires et les 50 noms de quête en sept langues, en plus des premiers menus et du jeu. Le choix de langue utilisateur synchronise voix/sous-titres à la sélection; le réglage de voix séparé reste disponible. Les dialogues passent par le catalogue de voix déjà créé; dans les menus les libellés de mission, noms des mondes et textes essentiels sont traduits. Reste notamment la traduction de tous les objets, guides et descriptions dynamiques, ainsi que l'inspection visuelle RTL/CJK.
- Correction du démarrage headless en français afin de ne pas modifier la langue des tests initiaux; le premier CI avait échoué à tests/surface_update.gd:52 après réussite des tests de localisation et de Néox.
- Déblocage réel codé avec singleton du plugin officiel GodotGooglePlayBilling 3.3.0 (Billing 9.1.0), prix local affiché par Google, restauration et acquittement. Vérification locale de reçu RSA signé, contrôle du package, produit, token et état. Cache hors ligne des droits confirmés; seul un retour Play réussi sans droit révoque le cache. Une panne réseau ne révoque pas un achat confirmé. Pas de clé de test en production.
- Les tests locaux sur Godot 4.8 ont validé localisation et reçus synthétiques RSA (accès APK personnelle, chapitre gratuit, refus chapitre 2+, achat signé, tentative falsifiée, état en attente signé, erreur réseau, révocation). Ils ne sont pas un achat réel Google Play.
- Fiche internationale préparée dans play/store_listing.json; 7 traductions, limites de longueur vérifiées.
- Workflow commercial distinct play-aab.yml : préflight des secrets, Godot 4.7 / Android SDK 36, plugin officiel 3.3.0 (digest épinglé), génération voix, tests, signature JKS distincte, validation bundletool. Aucun envoi automatique à Google Play.
- Secrets requis (noms uniquement) : KAYRO_PLAY_UPLOAD_JKS_B64, KAYRO_PLAY_UPLOAD_ALIAS, KAYRO_PLAY_UPLOAD_PASSWORD, KAYRO_PLAY_BILLING_PUBLIC_KEY_PEM (clé publique RSA de licence Play au format PEM). Ne pas réutiliser la clé debug de l'APK personnelle. Créer/configurer ces éléments après contrôle de la fiche Play. Si secrets absents, le workflow signale explicitement BLOQUÉ, pas d'AAB prétendument publié.
- La limite actuelle du module de base Play est de 500 Mo compressés; au-delà de 200 Mo un avertissement de téléchargement apparaît. Mesurer l'AAB et la configuration de l'appareil réel avant import.
- Accès Console Local 3 et Local 2 : erreurs internes. Aucun achat Play, fiche créée, AAB signé ni déploiement n'ont été constatés. Relire le statut réel.
- Complément localisation : les 50 intitulés, 50 objectifs de navigation et 50 libellés d'objets des missions (dont les doublons intentionnels) sont tous couverts dans les sept langues. Test de couverture de ces clés ajouté.
- Play Console consultée sur le compte Organisation Sync 30 Numérique : aucun KAYRO existant dans la liste. Package com.sync30.kayro.play explicitement déclaré disponible par Console. Formulaire prérempli : « KAYRO : Fragments de l'Infini », français France, jeu gratuit. Création bloquée au stade des certifications réglementaires, en attente de confirmation explicite de l'éditeur.
- CI 51132881867 : tests 4.3 localisation/droits et catalogue vocal réussis; suite de campagne encore en cours lors de cette note. CI AAB 51132881870 : préflight OK mais compilation ignorée faute de secrets dédiés; aucun AAB.
