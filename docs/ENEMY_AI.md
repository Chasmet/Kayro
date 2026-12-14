# IA ennemie — 0.1.10

Chaque adversaire annonce son attaque par un point d'exclamation visible (0,46 s pour les ennemis, 0,72 s pour les boss). L'impact unique vérifie la portée, la hauteur, le cône de frappe et l'invulnérabilité de Kayro. Une esquive hors du cône ou pendant l'invulnérabilité empêche les dégâts. Les ennemis poursuivent à l'intérieur de leur plateforme d'origine, avec une marge de sécurité. En cas de chute, ils réapparaissent au point de départ avec leurs PV inchangés, sans attribuer de fragment.

Les tests vérifient le délai, les impacts, l'esquive, la chute et les limites d'arène. Ce système est provisoire : pas encore de navigation autour des obstacles, ni de synchronisation exacte de l'impact avec les os, ni de mesure FPS Android.

La poursuite n'est autorisée qu'au sol. Un test contrôle l'arrêt durant la préparation. La signature de référence est celle de la 0.1.8.
