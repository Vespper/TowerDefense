# TowerDefense

Tower defense classique à corruptions, qui reprend le fonctionnement d'Element TD (Warcraft 3), fait avec Godot 4.7.

Les ennemis suivent un chemin fixe ; on pose des tours de base (Arbalète, Trébuchet, Encensoir) et, en dépensant des stigmates, on débloque les tours des six corruptions. Chaque vague a une corruption : Ferveur > Démence > Abîme > Cendre > Os > Pourriture > Ferveur (× 2 contre la corruption suivante, × 0,5 contre la précédente).

- Lancer : ouvrir le dossier dans Godot 4.7 puis **F5**, ou `tools/run.sh`.
- Règles et vision : [`docs/design/gdd.md`](docs/design/gdd.md)
- Contenu et stats : [`docs/wiki/`](docs/wiki/README.md)
- Où on en est : [`docs/roadmap.md`](docs/roadmap.md)
- Installer le poste : [`docs/setup.md`](docs/setup.md)

## Contrôles

| Touche | Action |
|---|---|
| ZQSD / WASD / flèches | Déplacer le bâtisseur |
| 1 à 9 | Choisir une tour à commander (reste active pour en commander plusieurs) |
| Carte d'une corruption verrouillée | Clic : dépenser un stigmate pour la débloquer |
| Pastilles « Élites » (cadre « Prochaine vague ») | Choisir la corruption des élites de cette vague : les tuer tous donne un stigmate de cette corruption |
| Clic gauche | Commander la tour (le bâtisseur va la construire), ou choisir une tour posée. Sur une ruine : la faire démolir (20 or, re-clic pour annuler) |
| Clic droit, Échap | Annuler |
| U / I | Améliorer la tour choisie : au niveau 1, U prend la branche A et I la branche B |
| V (ou Suppr) | Vendre la tour choisie (annuler un chantier rembourse tout) |
| Espace, Entrée | Lancer la vague suivante en avance (les vagues partent seules sinon), contre de l'or |
| F | Vitesse x1, x2, x3 |
| P (ou Pause) | Pause : le temps s'arrête, on peut lire et donner des ordres |
| H | Afficher / cacher l'aide (commandes et rappels) |
| Bouton « Son » (en haut) | Volume : 100 %, 60 %, 30 %, muet (gardé d'une partie à l'autre) |
| Survol | Le détail d'une carte de tour, d'une tour posée, d'une ruine ou d'une terre s'affiche dans une bulle |
| R | Rejouer après la fin |
