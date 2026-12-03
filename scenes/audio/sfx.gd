class_name Sfx
extends Node
## Bruitages du jeu. Main en crée un au démarrage ; ailleurs, on appelle simplement `Sfx.play(&"id")`
## (sans effet s'il n'y a pas de Sfx dans l'arbre, par exemple dans les tests du terrain).
## Chaque son a plusieurs variantes tirées au hasard, une légère variation de hauteur, un délai minimal
## entre deux lectures (pour qu'une rafale de tirs ne sature pas) et un nombre de voix limité.
## Les fichiers sont dans assets/sounds/ (packs CC0 de Kenney, voir assets/sounds/CREDITS.md).

## Bus créés au démarrage s'ils n'existent pas, tous reliés à Master.
const BUSES: Array[StringName] = [&"Sfx", &"Ui", &"Music"]
## Volume général proposé par le bouton de l'interface (1 = plein volume, 0 = muet).
const VOLUME_STEPS: Array[float] = [1.0, 0.6, 0.3, 0.0]
const SETTINGS_PATH := "user://settings.cfg"
## Voix jouées en même temps au maximum (les sons de trop sont ignorés).
const MAX_VOICES := 14
const SOUND_DIR := "res://assets/sounds/"

## id -> { files: variantes, bus, db: volume, pitch: variation de hauteur (±), gap: secondes min. entre deux lectures }
const SOUNDS := {
	# Interface
	&"ui_click": {files = ["interface/click_001.ogg", "interface/click_002.ogg", "interface/click_003.ogg"], bus = &"Ui", db = -10.0, pitch = 0.06, gap = 0.04},
	&"ui_select": {files = ["interface/select_001.ogg", "interface/select_002.ogg"], bus = &"Ui", db = -8.0, pitch = 0.04, gap = 0.05},
	&"ui_error": {files = ["interface/error_006.ogg"], bus = &"Ui", db = -8.0, pitch = 0.0, gap = 0.25},
	&"ui_toggle": {files = ["interface/toggle_001.ogg", "interface/toggle_002.ogg"], bus = &"Ui", db = -8.0, pitch = 0.0, gap = 0.05},
	# Construction (ordres donnés au bâtisseur)
	&"build_order": {files = ["interface/drop_001.ogg", "interface/drop_002.ogg"], bus = &"Sfx", db = -6.0, pitch = 0.08, gap = 0.05},
	&"upgrade_order": {files = ["interface/switch_002.ogg", "interface/switch_003.ogg"], bus = &"Sfx", db = -6.0, pitch = 0.05, gap = 0.05},
	&"sell": {files = ["rpg/handleCoins.ogg", "rpg/handleCoins2.ogg"], bus = &"Sfx", db = -4.0, pitch = 0.05, gap = 0.05},
	&"built": {files = ["impact/impactMining_000.ogg", "impact/impactMining_001.ogg", "impact/impactMining_002.ogg"], bus = &"Sfx", db = -6.0, pitch = 0.06, gap = 0.08},
	&"ruin_cleared": {files = ["impact/impactWood_heavy_000.ogg", "impact/impactWood_heavy_001.ogg", "impact/impactWood_heavy_002.ogg"], bus = &"Sfx", db = -4.0, pitch = 0.05, gap = 0.1},
	# Progression
	&"unlock": {files = ["interface/maximize_008.ogg"], bus = &"Sfx", db = -3.0, pitch = 0.0, gap = 0.2},
	&"wave_start": {files = ["interface/bong_001.ogg"], bus = &"Sfx", db = -4.0, pitch = 0.0, gap = 0.5},
	&"wave_cleared": {files = ["interface/confirmation_002.ogg"], bus = &"Sfx", db = -6.0, pitch = 0.0, gap = 0.3},
	&"life_lost": {files = ["impact/impactBell_heavy_000.ogg", "impact/impactBell_heavy_001.ogg", "impact/impactBell_heavy_002.ogg"], bus = &"Sfx", db = -3.0, pitch = 0.04, gap = 0.15},
	&"victory": {files = ["jingles/jingles_HIT00.ogg"], bus = &"Music", db = -2.0, pitch = 0.0, gap = 1.0},
	&"defeat": {files = ["jingles/jingles_PIZZI03.ogg"], bus = &"Music", db = -2.0, pitch = 0.0, gap = 1.0},
	# Combat : impacts selon l'attaque de la tour (délai court : une rafale reste lisible sans saturer)
	&"hit_light": {files = ["impact/impactWood_light_000.ogg", "impact/impactWood_light_001.ogg", "impact/impactWood_light_002.ogg"], bus = &"Sfx", db = -14.0, pitch = 0.12, gap = 0.06},
	&"hit_heavy": {files = ["impact/impactPunch_heavy_000.ogg", "impact/impactPunch_heavy_001.ogg", "impact/impactPunch_heavy_002.ogg"], bus = &"Sfx", db = -9.0, pitch = 0.1, gap = 0.1},
	&"hit_chain": {files = ["impact/impactGlass_light_000.ogg", "impact/impactGlass_light_001.ogg", "impact/impactGlass_light_002.ogg"], bus = &"Sfx", db = -12.0, pitch = 0.12, gap = 0.08},
	&"hit_poison": {files = ["impact/impactSoft_medium_000.ogg", "impact/impactSoft_medium_001.ogg", "impact/impactSoft_medium_002.ogg"], bus = &"Sfx", db = -12.0, pitch = 0.1, gap = 0.08},
	&"enemy_death": {files = ["impact/impactSoft_heavy_000.ogg", "impact/impactSoft_heavy_001.ogg", "impact/impactSoft_heavy_002.ogg"], bus = &"Sfx", db = -8.0, pitch = 0.12, gap = 0.05},
	&"gold": {files = ["rpg/handleCoins.ogg", "rpg/handleCoins2.ogg"], bus = &"Sfx", db = -16.0, pitch = 0.1, gap = 0.12},
}

static var _instance: Sfx

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
## id -> instant (ms) de la dernière lecture.
var _last_played: Dictionary = {}
var _volume_step: int = 0
## Nombre de lectures demandées par id (pour les tests).
var played: Dictionary = {}
## Sans affichage (tests headless) : on compte les sons sans les jouer. Le pilote audio factice ne
## termine jamais les lectures, et Godot signalerait des ressources encore utilisées à la fermeture.
var _silent: bool = false


func _enter_tree() -> void:
	_instance = self


func _exit_tree() -> void:
	if _instance == self:
		_instance = null


func _ready() -> void:
	# Les clics de l'interface doivent sonner même en pause
	process_mode = Node.PROCESS_MODE_ALWAYS
	_silent = DisplayServer.get_name() == "headless"
	for bus in BUSES:
		if AudioServer.get_bus_index(bus) < 0:
			var i := AudioServer.bus_count
			AudioServer.add_bus(i)
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, &"Master")
	for id in SOUNDS:
		var list: Array[AudioStream] = []
		for file in SOUNDS[id].files:
			var stream := load(SOUND_DIR + file) as AudioStream
			if stream != null:
				list.append(stream)
		_streams[id] = list
	for i in MAX_VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	# Clic sur tous les boutons de l'interface, y compris ceux créés plus tard
	_hook_buttons(get_tree().root)
	get_tree().node_added.connect(_on_node_added)
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		_volume_step = clampi(int(config.get_value("audio", "volume_step", 0)), 0, VOLUME_STEPS.size() - 1)
	_apply_volume()


## Joue le son `id` (variante au hasard). Sans effet si aucun Sfx n'est actif.
static func play(id: StringName) -> void:
	if _instance != null:
		_instance._play(id)


## Sfx actif, ou null.
static func instance() -> Sfx:
	return _instance


func _play(id: StringName) -> void:
	var def: Dictionary = SOUNDS.get(id, {})
	var list: Array = _streams.get(id, [])
	if def.is_empty() or list.is_empty():
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(id, -100000)) < def.gap * 1000.0:
		return
	var player := _free_player()
	if player == null:
		return
	_last_played[id] = now
	played[id] = played.get(id, 0) + 1
	if _silent:
		return
	player.stream = list[randi() % list.size()]
	player.bus = def.bus
	player.volume_db = def.db
	player.pitch_scale = 1.0 + randf_range(-def.pitch, def.pitch)
	player.play()


func _hook_buttons(node: Node) -> void:
	_on_node_added(node)
	for child in node.get_children():
		_hook_buttons(child)


func _on_node_added(node: Node) -> void:
	var button := node as BaseButton
	if button != null and not button.pressed.is_connected(_on_button_pressed):
		button.pressed.connect(_on_button_pressed)


func _on_button_pressed() -> void:
	_play(&"ui_click")


func _free_player() -> AudioStreamPlayer:
	for p in _players:
		if not p.playing:
			return p
	return null


## Volume général (0 à 1).
func volume() -> float:
	return VOLUME_STEPS[_volume_step]


## Passe au palier de volume suivant (plein, 60 %, 30 %, muet) et l'enregistre.
func cycle_volume() -> float:
	_volume_step = (_volume_step + 1) % VOLUME_STEPS.size()
	_apply_volume()
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("audio", "volume_step", _volume_step)
	config.save(SETTINGS_PATH)
	return volume()


func _apply_volume() -> void:
	var master := AudioServer.get_bus_index(&"Master")
	AudioServer.set_bus_volume_db(master, linear_to_db(maxf(volume(), 0.0001)))
	AudioServer.set_bus_mute(master, volume() <= 0.0)
