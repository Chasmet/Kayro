# Commandes à pied 0.1.4
Disposition inspirée des captures utilisateur : joystick à gauche, saut/sprint, poing/pied alternés G/D, accroupi/coups, esquives gauche/centre/droite. Le menu Coups permet les attaques individuelles et le double pied (deux animations successives). Sprint et accroupi basculent par pression. Le code privilégie les clips spécifiques puis le clip générique si absent ; vérifier la liste du GLB dans CI. La collision accroupie reste à améliorer. Test réel Android requis.


## 0.1.5
Les logs de Godot 0.1.4 confirment les clips punch_left, punch_right, kick_left, kick, dodge_left, dodge_right, crouch et sprint. Le clip générique kick est exposé sous kick_right, avec contrôle de différence des pistes de rotation ; son côté anatomique doit encore être confirmé visuellement. Les impacts sont déclenchés à 38 % du clip (estimation, pas un marqueur issu du rig), une seule fois par attaque. L'esquive annule les attaques en attente. File bornée à trois coups, double pied atomique. Le bouton Esquive central est élargi. Test headless dédié avant publication ; collision accroupie et mesures Android restent à faire.

## 0.1.6
Capsule du joueur 1,80 m debout / 1,02 m accroupi, pieds au même niveau. Une requête de collision empêche de se relever sous un plafond ; sprint, saut, esquive et attaque demandent de se relever avant exécution. Le bouton reste synchronisé avec l'état réel. Passage bas optionnel sur la première plateforme de Noxara. Test headless de déplacement sous le toit et remise debout en zone libre ajouté à la CI et à la publication. La pose du GLB et la fluidité sur appareil réel restent à contrôler.
