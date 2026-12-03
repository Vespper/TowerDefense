# Décisions

Une ligne par décision, la plus récente en bas. Ce qui est écrit ici n'est plus à rediscuter, sauf si Vespper le rouvre.

| Date | Sujet | Décision |
|---|---|---|
| 2026-11-25 | Projet | Le roguelike (`Gameproject`) est mis en pause. On fait d'abord un tower defense classique, dans un dépôt séparé ; on l'intégrera au roguelike plus tard. |
| 2026-11-25 | Référence | Element TD (mod Warcraft 3) : tours et vagues à éléments. |
| 2026-11-25 | Moteur et méthode | Mêmes que le roguelike : Godot 4.7 (GDScript, rendu Compatibility), données en `.tres`, une PR par petite étape jouable, Claude gère git. |
| 2026-11-25 | Carte | Chemin fixe et connu (comme Flash Element TD), défini par carte ; plusieurs cartes au fur et à mesure. Le labyrinthe construit avec les tours est abandonné pour l'instant (mode « cartes libres » plus tard). |
| 2026-11-25 | Éléments | Six éléments dès maintenant, cycle d'Element TD : Lumière > Ténèbres > Eau > Feu > Nature > Terre > Lumière. |
| 2026-11-25 | Tours de base | Flèche, Mortier, Magie (neutres, toujours disponibles). |
| 2026-11-25 | Référence | Reprendre vraiment le fonctionnement d'Element TD et des TD Warcraft 3 les plus connus. |
| 2026-11-25 | Bâtisseur | Un personnage se déplace et construit les tours, avec un temps de construction (garder un pied dans le futur jeu à personnage). |
| 2026-11-25 | Carte | Circuit plus long : la carte Serpent passe à 93 cases. |
| 2026-11-25 | Améliorations | Améliorer une tour prend du temps : la tour est hors service jusqu'à ce que le bâtisseur ait fini. |
| 2026-11-25 | Vagues | Lancement automatique avec compte à rebours ; on peut lancer la vague suivante plus tôt. |
| 2026-11-25 | Éléments | Afficher les forces et faiblesses sous forme de roue (schéma façon pierre-feuille-ciseaux). |
| 2026-11-25 | Vagues | Toutes les vagues ne sont pas élémentaires : vagues neutres avec armure en pierre-feuille-ciseaux contre Flèche / Mortier / Magie, élites à élément dans les vagues neutres, vagues d'éléments surtout en fin de partie, des volants. |
| 2026-11-25 | Rythme | Quand une vague est entièrement vaincue, le compte à rebours de la suivante tombe à 3 s. |
| 2026-11-25 | Améliorations | Arbre à 2 branches par tour : le choix se fait au passage au niveau 2 et il est définitif ; le niveau 3 renforce la même branche. |
| 2026-11-26 | Univers | Les éléments d'Element TD deviennent les **Six Corruptions** (ton grimdark, inspiration Vermis) : Ferveur > Démence > Abîme > Cendre > Os > Pourriture > Ferveur. Essences → Stigmates ; tours de base Arbalète / Trébuchet / Encensoir ; armures Chair / Carapace / Spectre. L'Indicible, hors de la roue, est la corruption ultime. |
| 2026-11-26 | Corruptions | Les fusions (tours à 2 corruptions) se débloqueront par des défis. Opposés : « Schisme » (malus de placement) et « fusions hérétiques » (plus fortes, avec un prix) ; « Rejet » gardé pour un mod de difficulté. |
| 2026-11-26 | Carte | Terres corrompues (+25 % pour la tour de cette corruption, −25 % pour l'opposée) et ruines que le bâtisseur démolit contre de l'or. Portes, aiguillages, chemin qui grandit et biomes notés pour plus tard. |
| 2026-11-27 | Interface | Maquette validée : barre du haut (ressources, vague), colonne droite (3 prochaines vagues, roue, minicarte), barre du bas (tour choisie, construction façon Warcraft 3, infos au survol). Carte plus grande que l'écran avec caméra qui suit le bâtisseur. Pause (P) avec ordres possibles. |
| 2026-11-27 | Stigmates | Un stigmate libre au départ, puis les stigmates viennent des élites : le joueur choisit la corruption des élites de chaque vague d'élites (hasard sinon) ; les tuer tous donne un stigmate de cette corruption (déblocage, ou +15 % de dégâts si déjà débloquée). Plus de stigmate automatique toutes les 4 vagues. Partie raccourcie à 10 vagues pour les tests. |
| 2026-12-02 | Objectifs | Priorité du projet : un jeu **agréable à jouer** et une **sensation de progression** (pendant la partie et d'une partie à l'autre). Plan issu d'un audit : difficulté, retours visuels, sons, tours qui grandissent, fin de partie et score, méta-progression, rôle actif du joueur. |
| 2026-12-02 | Difficulté | Trois **modes** choisis au début de la partie (Normal, Difficile, Cauchemar) plutôt qu'un seul réglage. Courbe de PV des vagues en pente régulière, sans paliers. |
| 2026-12-02 | Progression | D'une partie à l'autre : **fusions débloquées par des défis** et **monnaie de méta** (talents permanents). |
| 2026-12-02 | Bâtisseur | Raison d'être : **le joueur ne reste jamais passif**. Le déplacement jusqu'aux tours n'est qu'un moyen, qu'on peut changer ; on cherchera un rôle actif pendant les vagues. |
| 2026-12-02 | Sons | Packs libres de droits CC0 (Kenney) acceptés ; Claude annonce les packs avant de les télécharger. |
| 2026-12-02 | Carte | Retour de la session de test : la carte était trop grande. Nouvelle carte « Fosse » (25 × 13, chemin en S de 73 cases) qui tient **entièrement à l'écran** : caméra fixe, plus de minicarte ni de défilement. Des zones qui s'ouvrent au fil de la partie pourront agrandir la carte plus tard. Chaque carte a son multiplicateur de PV (`MapData.health_multiplier`). |
| 2026-12-02 | Ruines | Les ruines ne servaient à rien : il restait toujours assez de bonnes cases. Elles bloquent maintenant **les cases clés** (intérieur des virages, qui couvrent le plus de chemin) : les démolir devient un vrai investissement. |
| 2026-12-02 | Durée | Une partie doit durer **environ 10 minutes** au plus. Attente avant la première vague et entre deux vagues ramenée de 30 s à 20 s. |
| 2026-12-02 | Interface | L'interface est à refaire : trop d'infos à la fois, boutons des tours et roue des corruptions peu clairs. Maquette proposée et validée avant de coder. |
| 2026-12-02 | Interface v2 | Maquette validée (`docs/design/img/interface_v2.svg`) : barre du haut réduite à l'essentiel ; frise des vagues et prochaine vague en clair ; fiche de la tour choisie seulement quand une tour est choisie ; une carte par tour avec 3 états lisibles ; plus de roue (les corruptions sont rangées dans l'ordre du cycle, on débloque en cliquant) ; le détail ne s'affiche qu'au survol, dans une bulle. |
| 2026-12-03 | Sons | Bruitages en deux temps : d'abord l'interface et les moments de la partie avec le pack Interface Sounds (déjà sur le disque), puis tirs, impacts, morts, or et jingles de fin avec Impact Sounds, RPG Audio et Music Jingles. Seuls les fichiers utilisés vont dans le dépôt, avec leur licence. Volume général en 4 paliers (bouton en haut). |
| 2026-12-03 | Sons | Retour de Vespper : trop « interface de bureau », trop rétro. Direction sonore : **sons matériels** (tissu, cuir, bois, métal, porte, cloche) joués plus graves, plus de bips ni de jingles enjoués. Packs Interface Sounds et Music Jingles retirés. |
| 2026-12-03 | Sons | Plus de son d'impact sur les tirs : avec beaucoup de tours, c'était trop bruyant. Musique d'ambiance à prévoir plus tard (le bus Music est prêt). |
| 2026-12-03 | Tours | Les tours **grandissent** à chaque niveau (créneaux, puis couleur et cadre) et portent l'**emblème de leur branche**, tiré du bonus dominant de la branche (pas besoin de le saisir dans les .tres). Les points de niveau disparaissent : la forme suffit. |
| 2026-12-03 | Tours | Retour de Vespper : Vermine, Murmures, Litanie et Braises se ressemblaient trop (même emblème de cadence, seule la couleur changeait). Chaque corruption a maintenant son **symbole au centre** de la tour (soleil, œil, vagues, flamme, os, spores) ; l'emblème de branche reste lié au bonus. |
| 2026-12-03 | Tours | Emblèmes harmonisés (retour de Vespper) : tous en **cimier** clair cerclé de noir qui dépasse du haut de la tour, comme les canons ; seule la forme change. |
| 2026-12-03 | Visuels | Les dessins actuels des tours (créneaux, cimiers, symboles) restent **provisoires** : Vespper veut tout reprendre de zéro plus tard, en même temps que les visuels des fusions (tours à 2 corruptions). |
| 2026-12-03 | Méta | Monnaie de méta : les **reliques**. Une par vague vaincue, +5 à la victoire, jusqu'à +5 selon les vies gardées, × le mode (1 ; 1,5 ; 2). Score et record par mode. Profil dans `user://profile.cfg` ; les tests utilisent un profil à part. |
