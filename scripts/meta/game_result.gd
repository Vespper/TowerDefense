class_name GameResult
extends RefCounted
## Bilan d'une partie terminée : statistiques, score et reliques gagnées (monnaie de méta).
## Les formules sont ici pour qu'on puisse les régler et les tester à un seul endroit.

## Points de score par vague vaincue, par ennemi tué, pour une victoire et par vie gardée (victoire seulement).
const SCORE_PER_WAVE := 100
const SCORE_PER_KILL := 5
const SCORE_VICTORY := 500
const SCORE_PER_LIFE := 40
## Reliques : une par vague vaincue, plus un bonus de victoire, plus jusqu'à 5 selon les vies gardées.
const RELICS_PER_WAVE := 1
const RELICS_VICTORY := 5
const RELICS_MAX_LIFE_BONUS := 5

var won: bool = false
var mode_name: String = ""
## Multiplicateur de récompense du mode (score et reliques).
var reward_multiplier: float = 1.0
var waves_cleared: int = 0
var waves_total: int = 0
var lives: int = 0
var start_lives: int = 1
var kills: int = 0
var gold_earned: int = 0
## Secondes de jeu (vitesse x2 et x3 comptées comme du temps de jeu, pauses exclues).
var game_time: float = 0.0
## Tour la plus meurtrière : { name, level, branch, damage, kills }, vide s'il n'y a eu aucune tour.
var best_tower: Dictionary = {}
## Rempli par Profile.record : meilleur score avant cette partie, total de reliques après.
var previous_best: int = 0
var relics_total: int = 0


func score() -> int:
	var points := waves_cleared * SCORE_PER_WAVE + kills * SCORE_PER_KILL
	if won:
		points += SCORE_VICTORY + lives * SCORE_PER_LIFE
	return roundi(points * reward_multiplier)


func relics() -> int:
	var r := waves_cleared * RELICS_PER_WAVE
	if won:
		r += RELICS_VICTORY + floori(RELICS_MAX_LIFE_BONUS * float(lives) / maxf(start_lives, 1))
	return roundi(r * reward_multiplier)


func is_new_record() -> bool:
	return score() > previous_best
