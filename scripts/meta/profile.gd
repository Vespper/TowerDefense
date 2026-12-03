class_name Profile
extends RefCounted
## Progression gardée d'une partie à l'autre : reliques (monnaie de méta), meilleurs scores par mode, parties jouées.
## Fichier user://profile.cfg. Les tests utilisent un autre fichier (`Profile.path`) pour ne pas toucher au vrai.

static var path: String = "user://profile.cfg"

var relics: int = 0
## Nom du mode -> meilleur score.
var best_scores: Dictionary = {}
var games: int = 0
var wins: int = 0


static func load_profile() -> Profile:
	var p := Profile.new()
	var config := ConfigFile.new()
	if config.load(path) == OK:
		p.relics = int(config.get_value("meta", "relics", 0))
		p.games = int(config.get_value("meta", "games", 0))
		p.wins = int(config.get_value("meta", "wins", 0))
		p.best_scores = config.get_value("meta", "best_scores", {})
	return p


func save() -> Error:
	var config := ConfigFile.new()
	config.set_value("meta", "relics", relics)
	config.set_value("meta", "games", games)
	config.set_value("meta", "wins", wins)
	config.set_value("meta", "best_scores", best_scores)
	return config.save(path)


func best_score(mode_name: String) -> int:
	return int(best_scores.get(mode_name, 0))


## Ajoute la partie au profil (reliques, record, compteurs), complète `result` et enregistre.
func record(result: GameResult) -> void:
	result.previous_best = best_score(result.mode_name)
	relics += result.relics()
	games += 1
	if result.won:
		wins += 1
	if result.score() > result.previous_best:
		best_scores[result.mode_name] = result.score()
	result.relics_total = relics
	save()
