# KAYRO 0.1.15 • Expédition

Depuis Jouer, Chapitres ou Monde suivant, chaque arrivée commence près d’un véhicule, en amont du parcours de combat. Deux pistes contournent le bassin. Un pont les relie. Les arches signalent la direction des arènes. Dans chaque vallée, trois reliques hors piste rapportent chacune jusqu’à 25 PV et deux points de dégâts au corps à corps pour la durée du chapitre. Les anneaux du parcours d’origine restent accessibles.

## Commandes

- Le bouton VUE en haut à gauche alterne entre suivi rapproché, première personne et vue éloignée. Sur clavier, utiliser V.
- Glisser au centre de l’écran pour regarder autour de soi. Le joystick se déplace en fonction de la direction de la caméra.
- S’approcher du véhicule à pied et sélectionner Conduire. Pour descendre, choisir une surface dégagée. Les deux avions survolent les vallées et ne sont pas pilotables.
- Néox décide de s’arrêter, d’explorer ou de rejoindre Kayro. Il teste plusieurs directions devant les obstacles, saute certains passages et peut frapper une menace proche. Si le terrain le bloque durablement ou si le joueur le distance de plus de 23 m, il réapparaît près du joueur au sol.
- Le mode léger des réglages réduit la densité de végétation et conserve le tracé du terrain.

## Mondes

| Chapitre | Longueur du terrain avant les arènes | Véhicule | Faune et rencontres |
|---|---:|---|---|
| Noxara | 180 m | Orion | Renard, lapin, survol Alcyon |
| Sylvaris | 228 m | Basalte | Chevreuil, hérisson, écureuil |
| Kharzon | 198 m | Rivage | Tricératops, survol Sirocco |
| Néopolis | 192 m | Horizon | Blaireau, survol Alcyon |
| Abyssia | 216 m | Basalte | Sanglier, chevreuil, variante aquatique de Leviathor |
| Cryon | 222 m | Basalte | Lynx, ourson, survol Sirocco |
| Ignaros | 204 m | Atlas | Tricératops |
| Astralis | 234 m | Orion | Lapin, renard |
| Oméga | 210 m | Atlas | Blaireau, lynx, survol Sirocco |
| L’Infini | 240 m | Horizon | Ourson, chevreuil, survol Alcyon |

Les longueurs décrivent l’étendue longitudinale paramétrée. Le départ est à neuf mètres du bord. Le passage aux anciennes arènes se fait à six mètres de l’autre extrémité. Les reliefs, les détours et la recherche des reliques modifient la distance réellement parcourue.

## Import reproductible

Utiliser un dossier de travail propre. Exécuter `node tools/unpack.cjs` avec Node 20 et `sh tools/prepare.sh` avant d’ouvrir Godot. Le premier outil reconstruit localement les tampons de 14 modèles Meshopt et conserve les clips. Il réécrit les fichiers de travail. Ne pas ajouter ces copies décompressées au dépôt. Les versions originales sont conservées sur les branches assets et dans Git. Le décodeur Meshoptimizer 0.23 est distribué sous licence MIT dans tools/meshopt. Les crédits des matériaux se trouvent dans assets/nature/README.md.

Les tests expedition.gd et trails.gd contrôlent les trois vues, les ressources, les collisions, les reliques, l’intervention de Néox et les deux pistes des dix chapitres. Le second contrôle déplace la capsule du personnage sur les chemins via le moteur physique. Il ne reproduit pas une partie complète au doigt. Les scénarios Android et OpenGL expérimentaux sont isolés sur la branche qa/expedition.
