# KAYRO • Campagne Android 0.1.14

Le modèle de chaque monde suit la numérotation des fichiers V3. Les sources restent intactes sur assets/bosses. Après un clonage, exécuter `sh tools/prepare.sh` avant l'import dans Godot 4.3. Les quatre archives du dépôt contiennent chacune un GLB portant le même nom. Les deux workflows les extraient avant l'import. Un seul gardien est instancié à la fois.

## Jouer

Un pouvoir est prêt lorsque le bouton au-dessus du joystick affiche son nom. Sur clavier, appuyer sur R. Les trois anneaux rendent chacun jusqu’à 18 PV et le troisième ajoute quatre points de dégâts aux coups. Après la troisième arène, surveiller les marques rouges au sol et le mot au-dessus du gardien. Un saut évite les disques bas. Quitter les couloirs ou esquiver au moment de l’impact. Les phases changent à 120 et 60 PV. Traverser le portail après la victoire.

| Monde | Gardien | Pouvoir local et obstacle |
|---|---|---|
| Noxara | Colosse de fer | Impulsion sur la cible la plus proche. Passage bas, arbre et liane. |
| Sylvaris | Thornyx | Grappin près du bord indiqué ou attraction d'un adversaire léger. |
| Kharzon | Neonix | Résonance contre le front mobile et les ennemis proches. |
| Néopolis | Fenryx | Ionisation pour désactiver les lasers oscillants. |
| Abyssia | Leviathor | Bulle pour passer les barrières de pression. |
| Cryon | Malakar | Ancrage pour traverser les zones qui balaient le pont. |
| Ignaros | Zarkhos | Surcharge de zone et extinction temporaire des barres tournantes. |
| Astralis | Vorthex | Faille au bord marqué ou décharge au contact. |
| Oméga | Ignaroth | Bouclier temporaire contre les salves. |
| L’Infini | Varkhan | Cœur et trois échos. Les anneaux manqués reviennent dans l’arène au cours du duel. |

## Audit et limites

La 0.1.11 utilisait un personnage géométrique pour tous les boss. Huit fichiers ont un squelette et des clips. Leviathor utilise des couleurs par sommet et Ignaroth une texture. Le shader anime ces deux personnages sans squelette. Les sols utilisent un bruit continu, des normales dérivées et des joints. Le mixage PCM local suit le monde et le combat.

Les chapitres partagent neuf plateformes, trois vagues et le modèle Krazek. L’intégralité des missions scénarisées du dossier V3, la faune, les cinématiques, les autres PNJ et les kits de décors sur mesure restent à produire. Les pouvoirs sont liés au monde. La reprise en arène vaut pour la partie en cours. Les fragments et chapitres débloqués sont sauvegardés.

Le test de campagne place le joueur aux points à contrôler et règle les PV pour isoler les phases. Il ne valide ni une traversée manuelle complète, ni le rendu et la fluidité sur téléphone. La vérification des mises à jour se règle au démarrage. Le bouton de téléchargement ouvre l'APK GitHub dans le navigateur. Android demande confirmation.

Le test routes.gd pilote les déplacements et les 80 sauts au rythme fixe de 60 images par seconde. Il retire les ennemis pour isoler les collisions et les distances. L’IA et les coups sont contrôlés séparément.

Dans Réglages, le mode léger réduit les décors et les particules et désactive les ombres. Le choix reste enregistré pour les parties suivantes. Les deux modes utilisent les mêmes collisions et gardiens.
