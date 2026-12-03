class_name DifficultyMode
extends Resource
## Un mode de difficulté, choisi avant la partie. Il s'applique par-dessus les vagues et les règles.

@export var display_name: String = "Normal"
## Une ligne qui dit au joueur à quoi s'attendre.
@export_multiline var description: String = ""
## Multiplicateur des PV de tous les ennemis (élites comprises).
@export var health_multiplier: float = 1.0
## Multiplicateur de l'or gagné par ennemi tué (arrondi à l'unité, au moins 1).
@export var bounty_multiplier: float = 1.0
@export var start_lives: int = 20
@export var start_gold: int = 80
## Multiplicateur du score et des reliques gagnées en fin de partie.
@export var reward_multiplier: float = 1.0
