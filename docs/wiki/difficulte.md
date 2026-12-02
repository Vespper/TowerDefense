# Modes de difficulté

On choisit le mode au début de la partie, dans une fenêtre qui arrête le temps. Le dernier mode choisi est proposé en premier quand on relance (R). Le mode s'applique par-dessus les vagues : il multiplie les PV de tous les ennemis (élites comprises) et fixe les vies et l'or de départ.

| Mode | Vies | Or au départ | PV des ennemis | Or par ennemi | Pilote auto (10 vagues) | Fichier |
|---|---|---|---|---|---|---|
| Normal | 20 | 80 | × 1 | × 1 | victoire, 14/20 vies ; en « rush » : défaite à la vague 10 | `data/difficulty/normal.tres` |
| Difficile | 15 | 80 | × 1,05 | × 1 | victoire, 5/15 vies ; en « rush » : défaite à la vague 8 | `data/difficulty/hard.tres` |
| Cauchemar | 10 | 80 | × 1,22 | × 1 | défaite à la vague 7 | `data/difficulty/nightmare.tres` |

Le pilote automatique joue moins bien qu'un humain attentif : en Cauchemar, il doit perdre, alors qu'un bon joueur doit pouvoir gagner.

Calibrage : `tools/balance.sh` joue chaque mode, avec et sans « rush », et affiche les résultats. À relancer après chaque changement d'équilibrage et à recopier dans ce tableau.
