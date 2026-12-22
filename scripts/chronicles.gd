extends RefCounted

# Index des escales dans une vallée : village, forêt, grotte, ruines, sanctuaire.
# L'ordre des chapitres suit Game.CHAPTERS. Les textes restent indépendants des états de sauvegarde.
const STORIES = [
	{
		"title": "Le courrier de minuit",
		"intro": "À minuit, toutes les horloges du canyon de Mars sautent une minute. Néox gratte sous une épave au rythme de trois petits coups.",
		"ending": "Le Colosse de fer s’écroule. Dans le premier fragment, une enfant chuchote « Maman, je vois des arbres dans le ciel. »",
		"gear": "Brassard de la poste orbitale",
		"quests": [
			{
				"name": "Une lettre pour personne", "npc": "Sila", "kind": "collect", "item": "Plaque postale",
				"line": "Un sac de courrier vient de crever mon toit. Retrouve les trois plaques qui ont sauté au choc.",
				"reply": "Tu reconnais ce timbre, Néox ?",
				"done": "L’Aurore ! Ce paquebot a disparu il y a dix-neuf ans. Son courrier est encore tiède."
			},
			{
				"name": "Les mâts de cuivre", "npc": "Oren", "kind": "explore", "item": "Entaille",
				"line": "Deux mâts ont gardé la trace de la chute. Regarde de quel côté le cuivre a brûlé.",
				"reply": "Côté sol ? Le sac serait tombé vers le ciel ?",
				"done": "Les deux traces partent du ravin. Quelqu’un essaie de nous écrire de là-dessous."
			},
			{
				"name": "À travers la tôle", "npc": "Jal", "kind": "rescue", "item": "Verrou",
				"line": "Hé, derrière la cloison ! Les deux verrous ont sauté quand j’ai touché ce gantelet.",
				"reply": "Éloigne tes mains de la porte. Je m’en occupe.",
				"done": "Enfin de l’air ! Tiens, le gantelet s’allume quand tu le portes. Il capte les trois coups."
			},
			{
				"name": "Défense d’émettre", "npc": "Sila", "kind": "guard", "item": "Assaillant",
				"line": "Je branche ton gantelet sur le vieux poste. Couvre-moi, trois silhouettes dévalent la pente.",
				"reply": "Continue à émettre. Néox et moi, on tient l’entrée.",
				"done": "Le poste a reçu une adresse. Une cabine de l’Aurore nous écoute depuis la Terre."
			},
			{
				"name": "Un coup pour oui", "npc": "Oren", "kind": "signal", "item": "Émetteur",
				"line": "Les trois émetteurs reproduisent le code des cabines. Réponds dans l’ordre indiqué.",
				"reply": "Si tu m’entends, petite, cogne encore une fois.",
				"done": "Tu as entendu ? Un coup ! Le Colosse de fer garde le fragment qui ouvre la route."
			}
		]
	},
	{
		"title": "La forêt qui écoute",
		"intro": "Dans les Alpes, sur Terre, un pont suspendu relie les sapins. Depuis que l’enfant a parlé, les racines répètent les mêmes douze secondes.",
		"ending": "Thornyx desserre ses griffes. La sève du deuxième fragment dessine le plan d’un temple de Mercure et une signature maladroite, Iria.",
		"gear": "Semelles de sève",
		"quests": [
			{
				"name": "Les pieds au plafond", "npc": "Amba", "kind": "escort", "item": "Passerelle",
				"line": "Les passerelles ont pivoté cette nuit. Guide-moi jusqu’aux deux appuis où je peux tendre ma corde.",
				"reply": "Pose le pied où Néox pose la patte.",
				"done": "La corde tient. Les petits vont pouvoir rentrer de l’école avant la prochaine secousse."
			},
			{
				"name": "Les mangeurs de voix", "npc": "Yor", "kind": "hunt", "item": "Prédateur",
				"line": "Trois bêtes rongent les racines qui portent la voix. Chasse-les avant qu’elles atteignent le cœur.",
				"reply": "Dès que ça se calme, écoute les paroles entre les coups.",
				"done": "Elle dit « la cloche sous terre ». Notre cloche est tombée dans la caverne au dernier séisme."
			},
			{
				"name": "Miel de mémoire", "npc": "Lume", "kind": "collect", "item": "Goutte d’ambre",
				"line": "La cloche a fendu trois poches d’ambre. Rapporte les gouttes, elles ont gardé sa dernière vibration.",
				"reply": "On pourrait entendre ce qui a précédé l’appel.",
				"done": "J’entends un homme crier « Iria, sous la couchette ! » Puis une vitre éclate."
			},
			{
				"name": "La classe à ciel ouvert", "npc": "Amba", "kind": "explore", "item": "Dessin",
				"line": "Mes élèves dessinent en rêve. Compare les deux dessins laissés sur les pupitres de pierre.",
				"reply": "Même fenêtre ronde, même petite main sur la vitre.",
				"done": "Mis côte à côte, les dessins forment un temple. Il nous manque seulement son adresse."
			},
			{
				"name": "La greffe de minuit", "npc": "Yor", "kind": "guard", "item": "Rôdeur",
				"line": "Je greffe l’ambre à la racine mère. Tiens ces trois rôdeurs à distance le temps que la sève monte.",
				"reply": "À ton signal, je laisse passer le courant.",
				"done": "La greffe a pris. Sous Thornyx, les racines éclairent déjà le chemin du deuxième fragment."
			}
		]
	},
	{
		"title": "La dette des horloges",
		"intro": "Sur Mercure, le temple dessiné par les enfants flotte au-dessus d’une plaine de cratères. Son ombre avance à rebours.",
		"ending": "Le rayon de Neonix s’éteint. Sur le troisième fragment défile un reçu de Vénus pour dix-neuf années de minutes volées.",
		"gear": "Visière des cadraniers",
		"quests": [
			{
				"name": "Le marché sans midi", "npc": "Daro", "kind": "explore", "item": "Cadran",
				"line": "Mon pain brûle avant de lever. Compare les deux cadrans de la place, tu comprendras.",
				"reply": "L’un mesure le soleil. Que compte l’autre ?",
				"done": "Les minutes disparues. À chaque tour, une dent du grand mécanisme sous les sondes se brise."
			},
			{
				"name": "Dents de soleil", "npc": "Esra", "kind": "collect", "item": "Dent dorée",
				"line": "Trois dents d’or sont tombées dans la poussière. J’en ai besoin pour arrêter la roue.",
				"reply": "Néox a déjà flairé la graisse.",
				"done": "La roue est calée. Tu peux descendre sous le temple sans te faire broyer."
			},
			{
				"name": "L’accord du puits", "npc": "Bor", "kind": "signal", "item": "Diapason",
				"line": "Les bâtisseurs ont laissé trois diapasons. Fais-les vibrer dans l’ordre gravé pour lire la paroi.",
				"reply": "Mon gantelet connaît cette mélodie.",
				"done": "La paroi parle d’un Cœur divisé en dix fragments. Ensemble, ils peuvent suspendre un instant."
			},
			{
				"name": "Le prix d’une seconde", "npc": "Esra", "kind": "hunt", "item": "Sentinelle",
				"line": "Trois sentinelles effacent les comptes du temple. Arrête-les avant qu’elles dévorent la dernière page.",
				"reply": "Je veux savoir qui paie pour garder cet instant en vie.",
				"done": "Nos mondes le paient, chacun à son minuit. Et la facture double à chaque éclipse."
			},
			{
				"name": "La porte du copiste", "npc": "Tali", "kind": "rescue", "item": "Sceau",
				"line": "Neonix m’a enfermée quand j’ai copié les comptes. Brise les deux sceaux du confessionnal.",
				"reply": "Garde la copie contre toi, le sable entre partout.",
				"done": "Je suis libre ! Le destinataire a masqué son nom, mais Neonix en porte la preuve dans son fragment."
			}
		]
	},
	{
		"title": "L’adresse interdite",
		"intro": "Sur Vénus, la tour des archives vend les minutes prélevées sur les autres mondes. Une seule cabine reçoit toute la livraison.",
		"ending": "Fenryx lâche le quatrième fragment. L’ordre de transfert porte la voix de Varkhan, commandant de l’Aurore et père d’Iria.",
		"gear": "Gants à fibre ionique",
		"quests": [
			{
				"name": "Station fantôme", "npc": "Mika", "kind": "signal", "item": "Relais",
				"line": "Le reçu indique un quai démoli. Rejoue l’ancienne séquence sur les trois relais du quartier.",
				"reply": "Voyons si le réseau se souvient du dernier départ.",
				"done": "Le quai vient de répondre ! Un train de données file encore sous la ville."
			},
			{
				"name": "Sous les passerelles", "npc": "Sol", "kind": "escort", "item": "Prise de relais",
				"line": "Mon viseur est grillé. Guide-moi aux deux prises cachées sous les passerelles, je dériverai la ligne.",
				"reply": "J’avance doucement. Préviens-moi si le câble se tend.",
				"done": "Branchement réussi. Un coffre de maintenance s’est ouvert sous nos pieds."
			},
			{
				"name": "Trois places libres", "npc": "Nima", "kind": "collect", "item": "Ticket",
				"line": "Il manque trois tickets au registre souterrain. Ramasse-les pour que je reconstitue la liste.",
				"reply": "Trois absents peuvent suffire à fausser un décompte.",
				"done": "Trois billets annulés. Il y avait donc 312 personnes à bord quand l’Aurore a disparu."
			},
			{
				"name": "Radio de fortune", "npc": "Mika", "kind": "guard", "item": "Poursuivant",
				"line": "Je diffuse les noms sur les écrans de la vieille ville. Retiens les trois poursuivants de Fenryx.",
				"reply": "Lis chaque nom. Leurs proches doivent savoir.",
				"done": "Une femme vient d’appeler. Elle attend depuis dix-neuf ans le retour de sa fille Iria."
			},
			{
				"name": "La berceuse inachevée", "npc": "Maïa", "kind": "explore", "item": "Enregistrement",
				"line": "Écoute les deux messages du mémorial. Dans le second, on entend mon mari interrompre la berceuse.",
				"reply": "Je reconnais la voix entendue dans l’ambre.",
				"done": "C’est le commandant. Fenryx garde son dernier ordre. Rapporte-moi ses mots, même s’ils font mal."
			}
		]
	},
	{
		"title": "L’océan dans la cabine",
		"intro": "Sur Titan, une capsule dérive sur un lac de méthane. Le journal de Varkhan est coincé sous le couvercle.",
		"ending": "Leviathor replonge. Dans le cinquième fragment, Varkhan arrête le temps à bord une minute avant la rupture de la coque.",
		"gear": "Plastron des marées",
		"quests": [
			{
				"name": "Les amarres noyées", "npc": "Yane", "kind": "rescue", "item": "Attache",
				"line": "Ma combinaison est coincée sous le ponton ! Libère les deux attaches avant que la marée remonte.",
				"reply": "Respire au rythme de ma voix, j’arrive.",
				"done": "Merci. Cette vase vient du fond du lac où l’Aurore a failli sombrer."
			},
			{
				"name": "La pompe des marées", "npc": "Iko", "kind": "guard", "item": "Chasseur",
				"line": "Je dois ouvrir la vanne à méthane. Garde ces trois chasseurs loin de ma pompe.",
				"reply": "Tiens bon, je les attire sur la berge.",
				"done": "La pression baisse dans la baie. Les anciens capteurs viennent de se rallumer."
			},
			{
				"name": "Le bruit de la coque", "npc": "Yane", "kind": "explore", "item": "Capteur",
				"line": "Lis les deux capteurs de pression. Le journal de Varkhan s’arrête juste avant le choc.",
				"reply": "Une vague de cette taille aurait pu casser le vaisseau en deux.",
				"done": "Il restait soixante secondes avant la rupture. La dernière mesure dure encore aujourd’hui."
			},
			{
				"name": "L’écluse renversée", "npc": "Ola", "kind": "signal", "item": "Vanne",
				"line": "Ces vannes règlent le débit du méthane. Respecte leur ordre pour vider l’écluse.",
				"reply": "Je sens la pression changer sous mes doigts.",
				"done": "Le fond est sec. Regarde la marque de l’Aurore, elle se prolonge jusque dans le sanctuaire."
			},
			{
				"name": "La dernière bulle", "npc": "Iko", "kind": "hunt", "item": "Traqueur",
				"line": "Trois traqueurs encerclent la bulle qui protège la boîte noire. Écarte-les.",
				"reply": "Je veux entendre les dernières secondes du vol.",
				"done": "La boîte est intacte. Récupère le fragment de Leviathor pour la lire sans briser le sceau."
			}
		]
	},
	{
		"title": "La femme qui comptait les hivers",
		"intro": "Maïa rejoint Kayro sur Europe, la lune glacée de Jupiter. Dans la glace, les appels d’Iria se sont empilés hiver après hiver, comme les pages d’un livre.",
		"ending": "Malakar se fissure. Le sixième fragment libère un plan tracé par Iria sur la buée de son hublot. Elle a entouré la fissure à colmater pour sauver la coque.",
		"gear": "Manteau des longues nuits",
		"quests": [
			{
				"name": "Le livre de givre", "npc": "Maïa", "kind": "collect", "item": "Feuillet de gel",
				"line": "J’ai reconnu l’écriture de ma fille. Ramasse les trois feuillets avant que la lumière ne les efface.",
				"reply": "Je les garderai à l’ombre du gantelet.",
				"done": "Elle a dessiné sa cabine trois fois. À chaque dessin, la fissure du hublot s’allonge."
			},
			{
				"name": "La piste qui craque", "npc": "Enn", "kind": "escort", "item": "Pieu",
				"line": "Je porte le dernier ancrage thermique. Guide-moi entre les deux pieux sans quitter la piste.",
				"reply": "Néox entend les fissures avant nous. Suivons-le.",
				"done": "L’ancrage tient. Nous pouvons réchauffer la crevasse sans faire céder le plafond."
			},
			{
				"name": "La vitre témoin", "npc": "Avi", "kind": "signal", "item": "Résistance",
				"line": "Fais chauffer les trois résistances dans l’ordre prévu. Une montée brutale briserait la vitre.",
				"reply": "Un peu de chaleur à la fois, comme au réveil.",
				"done": "Regarde la buée. Le temps fuit par la fissure et chaque minute volée l’élargit un peu plus."
			},
			{
				"name": "La réserve blanche", "npc": "Enn", "kind": "hunt", "item": "Pillard",
				"line": "Trois pillards démontent les réservoirs du refuge. Chasse-les, ou nous manquerons de chaleur.",
				"reply": "Garde les portes fermées jusqu’à mon retour.",
				"done": "Les réserves sont sauves. J’y ai retrouvé un échantillon de verre vivant forgé sur Io."
			},
			{
				"name": "L’autre côté du verre", "npc": "Maïa", "kind": "guard", "item": "Ombre",
				"line": "Je vais souffler sur la vitre pour répondre à Iria. Tiens ces trois ombres à distance.",
				"reply": "Dis-lui qu’on cherche un moyen de réparer la coque.",
				"done": "Elle a vu mon message ! Sa réponse reste prisonnière du fragment de Malakar."
			}
		]
	},
	{
		"title": "Une étoile à repriser",
		"intro": "Les verriers d’Io savent souder une coque en plein vol. Leur atelier vient de s’éteindre pour la première fois en neuf siècles.",
		"ending": "Le septième fragment tombe des mâchoires de Zarkhos. Le verre vivant prend la forme du dessin d’Iria et pointe vers la Lune.",
		"gear": "Cotte de verre vivant",
		"quests": [
			{
				"name": "La flamme bleue", "npc": "Bahi", "kind": "explore", "item": "Brûleur",
				"line": "Compare les deux brûleurs du four communal. L’un d’eux a laissé du givre sur ma pince.",
				"reply": "Du givre à cette température ? Quelqu’un aspire la chaleur.",
				"done": "Une conduite a été déviée vers les évents de soufre. Le four s’est vidé par là."
			},
			{
				"name": "Les voleurs de braise", "npc": "Rin", "kind": "hunt", "item": "Siphonneur",
				"line": "Trois siphonneurs vident la conduite pour nourrir Zarkhos. Fais-leur lâcher prise.",
				"reply": "Rouvre la vanne dès que le métal rougit.",
				"done": "La chaleur revient. J’entends la cloche du fondeur sous la coulée, il est vivant !"
			},
			{
				"name": "Sous la croûte", "npc": "Keb", "kind": "rescue", "item": "Rivet",
				"line": "Ma nacelle est soudée au rail. Fais sauter ses deux rivets de secours et je pourrai sortir.",
				"reply": "Baisse la tête, ça va faire des étincelles.",
				"done": "Je te dois la vie. Pour ton hublot, il me faut du sable qui a déjà voyagé dans l’espace."
			},
			{
				"name": "Sable de comète", "npc": "Bahi", "kind": "collect", "item": "Perle noire",
				"line": "Le toit de l’ancien observatoire a pris une pluie de comètes. Rapporte trois perles noires.",
				"reply": "Assez pour colmater un vaisseau entier ?",
				"done": "Une seule suffit. Les deux autres nourriront le verre pendant la traversée."
			},
			{
				"name": "La trempe du vide", "npc": "Keb", "kind": "signal", "item": "Soufflet",
				"line": "Actionne les trois soufflets selon le rythme du four. Je plierai le verre entre deux pulsations.",
				"reply": "Je connais ce rythme. C’est celui des coups d’Iria.",
				"done": "Le verre respire. Le fragment de Zarkhos lui donnera la forme exacte de la brèche."
			}
		]
	},
	{
		"title": "Le port des îles absentes",
		"intro": "Sur la Lune, les quais du port flottent au-dessus des cratères. L’Aurore y passe une fois par minute, toujours hors de portée.",
		"ending": "Vorthex perd le huitième fragment. Le verre franchit la faille et scelle la coque. Un remorqueur de Ganymède répond enfin à l’appel.",
		"gear": "Bottes de dérive",
		"quests": [
			{
				"name": "Quai sans retour", "npc": "Pio", "kind": "rescue", "item": "Loquet",
				"line": "Mon abri est resté entre deux îles. Débloque les deux loquets avant le prochain passage.",
				"reply": "Accroche-toi, je vais ramener l’abri du bon côté.",
				"done": "Mes pieds touchent le sol ! J’ai vu l’Aurore passer derrière le cratère, à l’envers."
			},
			{
				"name": "Les ombres des îles", "npc": "Ume", "kind": "explore", "item": "Reflet",
				"line": "Observe les deux reflets entre les roches. L’un montre le navire avant l’impact, l’autre après.",
				"reply": "Le hublot fendu est à bâbord. Ce reflet-là nous intéresse.",
				"done": "Tu as trouvé la bonne trajectoire. Il reste à guider notre pilote vers l’ouverture."
			},
			{
				"name": "Le tunnel des vertiges", "npc": "Pio", "kind": "escort", "item": "Ancre",
				"line": "Ici, le plafond attire mes semelles. Conduis-moi aux deux ancres de la galerie.",
				"reply": "Regarde le dos de Néox. Lui sait encore où est le bas.",
				"done": "J’ai repris mes repères. Depuis le vieux quai, je peux viser le hublot d’Iria."
			},
			{
				"name": "Un tir à travers le temps", "npc": "Ume", "kind": "guard", "item": "Intrus",
				"line": "J’arme le lance-courrier avec ton verre vivant. Empêche ces trois intrus de dérégler ma visée.",
				"reply": "Sila aurait aimé voir ce qu’on expédie aujourd’hui.",
				"done": "Le colis attend devant la faille. Nous avons une seule chance de l’envoyer."
			},
			{
				"name": "L’œil du passage", "npc": "Pio", "kind": "hunt", "item": "Guetteur",
				"line": "Trois guetteurs brouillent la mire du lanceur. Élimine-les avant que l’Aurore repasse.",
				"reply": "À la prochaine ouverture, vise la marque sur le verre.",
				"done": "La mire est nette. Dès que Vorthex relâchera son fragment, le colis passera."
			}
		]
	},
	{
		"title": "Les prisonniers de Ganymède",
		"intro": "Sur Ganymède, le remorqueur est vide. Depuis dix-neuf ans, les mécaniciens qui ont refusé de voler du temps pour Varkhan sont enfermés dans la forteresse.",
		"ending": "Ignaroth replie ses ailes. Avec le neuvième fragment, les mécaniciens accrochent l’Aurore au remorqueur. Varkhan refuse de lâcher les commandes.",
		"gear": "Écu des mutins",
		"quests": [
			{
				"name": "Une voix dans la citerne", "npc": "Zel", "kind": "signal", "item": "Antenne",
				"line": "Les captifs utilisent les canalisations comme radio. Raccorde nos trois antennes dans le bon ordre.",
				"reply": "Ici Kayro. Est-ce que quelqu’un m’entend ?",
				"done": "Le chef des mécaniciens a répondu. L’entrée de service se cache derrière les sillons."
			},
			{
				"name": "La relève", "npc": "Zel", "kind": "hunt", "item": "Patrouilleur",
				"line": "Trois patrouilleurs se relaient devant l’accès aux cellules. Ouvre un passage pour les captifs.",
				"reply": "Une fois la voie libre, fais approcher le remorqueur.",
				"done": "La route est sûre. Le moteur tourne et les portes de la soute sont ouvertes."
			},
			{
				"name": "Le matricule zéro", "npc": "Tao", "kind": "rescue", "item": "Verrou maître",
				"line": "Les deux verrous de ma cellule commandent tout le bloc. Brise-les et nous sortirons ensemble.",
				"reply": "Fais circuler le mot. Le remorqueur vous attend.",
				"done": "Toutes les portes sont ouvertes ! J’ai gardé le code des treuils pendant dix-neuf ans."
			},
			{
				"name": "Le treuil des mutins", "npc": "Tao", "kind": "guard", "item": "Geôlier",
				"line": "Protège-moi de ces trois geôliers. J’ai besoin de mes deux mains pour remettre le câble en place.",
				"reply": "Tu as tout le temps qu’il te faut.",
				"done": "Le treuil répond. Il nous manque les trois autorisations de départ de l’amirauté."
			},
			{
				"name": "Permission de décoller", "npc": "Zel", "kind": "collect", "item": "Insigne",
				"line": "Les amiraux ont laissé leurs trois insignes au sanctuaire. Rapporte-les, je validerai le départ.",
				"reply": "Moteurs prêts. On va enfin ramener ce navire.",
				"done": "Départ autorisé ! Ton bouclier de phase peut te protéger du souffle d’Ignaroth."
			}
		]
	},
	{
		"title": "La minute d’après",
		"intro": "Sur Pluton, Kayro franchit les portes du palais de glace et entre dans la dernière minute de l’Aurore. Derrière une vitre réparée, Iria lève la main pour frapper une quatrième fois.",
		"ending": "Varkhan ouvre la main. Le dixième fragment rejoint le Cœur et l’horloge avance enfin. Au quai, Iria reconnaît sa mère à la berceuse. Les 312 passagers rentrent chez eux.",
		"gear": "Cœur de l’équipage",
		"quests": [
			{
				"name": "Le village des souvenirs", "npc": "Maïa", "kind": "escort", "item": "Repère",
				"line": "Varkhan a reconstruit notre village de mémoire. Guide-moi aux deux endroits où Iria aimait jouer.",
				"reply": "Elle nous verra peut-être depuis le navire.",
				"done": "Elle m’a fait signe ! J’ai les cheveux blancs maintenant, mais elle connaît encore ma voix."
			},
			{
				"name": "Les bêtes de l’oubli", "npc": "Sila", "kind": "hunt", "item": "Dévoreur",
				"line": "Trois dévoreurs effacent les noms du registre. Chasse-les, sinon le portail oubliera des passagers.",
				"reply": "Personne ne restera derrière cette fois.",
				"done": "Les 312 noms sont lisibles. Celui de Varkhan aussi. Tu comptes le ramener ?"
			},
			{
				"name": "Le serment du père", "npc": "Tao", "kind": "explore", "item": "Journal",
				"line": "Lis les deux journaux du commandant. Il faut comprendre pourquoi il refuse le remorquage.",
				"reply": "Il croit que la coque se brisera dès que le temps reprendra.",
				"done": "Les instruments sont figés avant la réparation. Seule Iria peut lui dire ce qu’elle voit."
			},
			{
				"name": "Le quatrième coup", "npc": "Iria", "kind": "signal", "item": "Balise",
				"line": "Papa ne m’entend plus. Active les trois balises dans l’ordre du gantelet, je donnerai le dernier coup.",
				"reply": "À toi de jouer, petite postière.",
				"done": "Il a tourné la tête ! Il m’a vue poser la main sur la vitre neuve."
			},
			{
				"name": "Jusqu’au dernier nom", "npc": "Maïa", "kind": "guard", "item": "Ombre",
				"line": "Je vais chanter pour les guider vers le quai. Éloigne les trois ombres qui couvrent ma voix.",
				"reply": "Cette fois, tu pourras finir ta chanson.",
				"done": "Le passage est ouvert. Réunis les trois anneaux pour briser le bouclier de Varkhan et ramène-les tous."
			}
		]
	}
]

# Impératifs courts, en parallèle des dialogues pour la lecture pendant la course.
const TASKS = [
	["Ramasse les plaques postales","Examine les mâts brûlés","Libère Jal des deux verrous","Protège Sila","Active les émetteurs"],
	["Guide Amba sur les passerelles","Chasse les prédateurs","Recueille les gouttes d’ambre","Compare les dessins","Protège Yor"],
	["Compare les cadrans","Ramasse les dents d’or","Accorde les diapasons","Élimine les sentinelles","Brise les sceaux de Tali"],
	["Active les relais","Conduis Sol aux prises","Retrouve les tickets","Protège Mika","Écoute les messages"],
	["Détache la combinaison de Yane","Protège Iko","Lis les capteurs de pression","Ouvre les vannes","Élimine les traqueurs"],
	["Ramasse les feuillets gelés","Accompagne Enn aux pieux","Active les résistances","Chasse les pillards","Protège Maïa"],
	["Inspecte les brûleurs","Chasse les siphonneurs","Libère Keb de la nacelle","Ramasse les perles noires","Actionne les soufflets"],
	["Débloque les loquets de Pio","Compare les reflets","Guide Pio vers les ancres","Protège Ume","Élimine les guetteurs"],
	["Active les antennes","Élimine les patrouilleurs","Ouvre la cellule de Tao","Protège Tao","Récupère les insignes"],
	["Guide Maïa dans le village","Chasse les dévoreurs","Lis les journaux de bord","Active les balises","Protège Maïa"]
]
