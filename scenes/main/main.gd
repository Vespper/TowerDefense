class_name Main
extends Node2D
## Une partie : or, vies, essences et éléments, vagues, pose des tours.
## Relie le terrain, les vagues et l'interface.

signal game_ended(won: bool)

enum State { PLAYING, WON, LOST }

const TOWER_SCENE := preload("res://scenes/towers/tower.tscn")
const SPEEDS: Array[float] = [1.0, 2.0, 3.0]

@export var rules: GameRules
@export var tower_types: Array[TowerData] = []
@export var waves: Array[WaveData] = []
## Modes de difficulté proposés au début de la partie (le premier est le mode par défaut).
@export var modes: Array[DifficultyMode] = []

## Mode imposé sans afficher le choix (index dans `modes`, -1 = demander au joueur). Utilisé par les tests.
static var preset_mode: int = -1
## Dernier mode choisi, gardé quand on relance la partie (R).
static var last_mode: int = 0

## Mode de la partie en cours (null tant que le joueur n'a pas choisi).
var mode: DifficultyMode

var gold: int = 0
var lives: int = 0
## Nombre de vagues déjà lancées (= index de la prochaine vague).
var wave_index: int = 0
## Nombre de vagues entièrement vaincues.
var waves_cleared: int = 0
## Secondes avant le lancement automatique de la prochaine vague.
var next_wave_in: float = 0.0
var state: State = State.PLAYING
## Essences pas encore dépensées.
var essences: int = 0
## Éléments débloqués (Element.Type -> true).
var elements: Dictionary = {}
## Corruption des élites choisie par le joueur (index de vague -> Element.Type), fixée au lancement.
var elite_choices: Dictionary = {}
## Stigmates d'élite reçus pour une corruption déjà débloquée (Element.Type -> nombre).
var element_boosts: Dictionary = {}
## Vagues dont un élite a atteint la sortie (stigmate perdu).
var _elite_escaped: Dictionary = {}

## Bilan de la partie : ennemis tués, or gagné (primes, intérêts, bonus), temps de jeu.
var kills: int = 0
var gold_earned: int = 0
var game_time: float = 0.0
## Tours vendues, gardées pour le bilan (tour la plus meurtrière).
var _sold_towers: Array[Dictionary] = []
## Bilan de la partie, rempli à la fin.
var result: GameResult

## Ennemis encore en vie par vague (index de vague -> nombre).
var _alive_by_wave: Dictionary = {}
## Vagues dont toutes les apparitions sont faites.
var _spawn_done: Dictionary = {}
var _build_index: int = -1
var _selected: Tower
var _towers_by_cell: Dictionary = {}
## Ruines encore debout (case -> Ruin).
var _ruins_by_cell: Dictionary = {}
var _speed_index: int = 0
## Dernière position de la souris dans le monde (lue dans les événements, pas dans le système).
var _mouse_world: Vector2 = Vector2(-1000, -1000)

@onready var board: Board = $Board
@onready var towers_root: Node2D = $Towers
@onready var ruins_root: Node2D = $Ruins
@onready var enemies_root: Node2D = $Enemies
@onready var projectiles_root: Node2D = $Projectiles
@onready var spawner: WaveSpawner = $WaveSpawner
@onready var hud: Hud = $Hud
@onready var builder: Builder = $Builder
@onready var camera: GameCamera = $Camera
## Effets visuels de courte durée (éclatements, chiffres qui montent), dessinés au-dessus du reste.
var effects_root: Node2D


func _ready() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	add_child(Sfx.new())
	effects_root = Node2D.new()
	effects_root.name = "Effects"
	add_child(effects_root)
	gold = rules.start_gold
	lives = rules.start_lives
	essences = rules.start_essences
	# Partie raccourcie : seulement les premières vagues
	if rules.wave_limit > 0 and waves.size() > rules.wave_limit:
		waves = waves.slice(0, rules.wave_limit)
	var board_rect := Rect2(board.global_position, Vector2(board.columns, board.rows) * board.cell_size)
	builder.bounds = board_rect.grow(-12)
	builder.global_position = board.cell_to_world(Vector2i(board.columns / 2, board.rows / 2))
	# Caméra fixe : toute la carte est visible dans la zone de jeu
	camera.frame(board_rect, Hud.play_area())
	next_wave_in = rules.first_wave_delay
	_spawn_ruins()
	spawner.enemy_spawned.connect(_on_enemy_spawned)
	spawner.spawning_finished.connect(_on_spawning_finished)
	hud.build_requested.connect(select_build)
	hud.start_wave_requested.connect(start_next_wave)
	hud.upgrade_requested.connect(func(branch_index: int) -> void: try_upgrade(_selected, branch_index))
	hud.sell_requested.connect(func() -> void: sell(_selected))
	hud.speed_toggled.connect(_toggle_speed)
	hud.volume_toggled.connect(func() -> void: hud.set_volume(Sfx.instance().cycle_volume()))
	hud.set_volume(Sfx.instance().volume())
	hud.element_requested.connect(buy_element)
	hud.elite_chosen.connect(choose_elite)
	hud.set_tower_types(tower_types, rules.strong_multiplier, rules.weak_multiplier)
	hud.mode_chosen.connect(choose_mode)
	hud.restart_requested.connect(func() -> void: get_tree().reload_current_scene())
	if modes.is_empty():
		_refresh_hud()
	elif preset_mode >= 0:
		choose_mode(preset_mode)
	else:
		# Le temps est arrêté tant que le joueur n'a pas choisi son mode
		get_tree().paused = true
		hud.show_mode_choice(modes, last_mode, Profile.load_profile())
		_refresh_hud()


## Applique le mode de difficulté `index` (vies, or de départ, PV des ennemis) et lance le temps.
func choose_mode(index: int) -> void:
	if modes.is_empty() or wave_index > 0:
		return
	index = clampi(index, 0, modes.size() - 1)
	mode = modes[index]
	last_mode = index
	lives = mode.start_lives
	gold = mode.start_gold
	spawner.health_factor = mode.health_multiplier
	hud.hide_mode_choice()
	hud.set_mode(mode.display_name)
	get_tree().paused = false
	_refresh_hud()


func _process(delta: float) -> void:
	if is_finished() or is_paused():
		return
	game_time += delta
	if not spawner.is_spawning() and wave_index < waves.size():
		next_wave_in -= delta
		if next_wave_in <= 0.0:
			_launch_wave()
	_refresh_wave_hud()
	# Avancement du chantier de la tour choisie
	if _selected != null and not _selected.is_built():
		hud.show_selection(_selected)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse_world = get_canvas_transform().affine_inverse() * (event as InputEventMouse).position
	if event.is_action_pressed("restart") and is_finished():
		get_tree().reload_current_scene()
		return
	if is_finished():
		return
	if event.is_action_pressed("pause_game"):
		toggle_pause()
		return
	if event.is_action_pressed("toggle_help"):
		hud.toggle_help()
		return
	for i in tower_types.size():
		if event.is_action_pressed("select_tower_%d" % (i + 1)):
			select_build(i)
			return
	if event.is_action_pressed("cancel_build"):
		select_build(-1)
		_select_tower(null)
	elif event.is_action_pressed("start_wave"):
		start_next_wave()
	elif event.is_action_pressed("upgrade_tower"):
		_upgrade_or_error(0)
	elif event.is_action_pressed("upgrade_tower_alt"):
		_upgrade_or_error(1)
	elif event.is_action_pressed("sell_tower"):
		sell(_selected)
	elif event.is_action_pressed("toggle_speed"):
		_toggle_speed()
	elif event is InputEventMouseMotion:
		_update_ghost()
		hud.set_info(_info_at(board.world_to_cell(_mouse_world)))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var cell := board.world_to_cell(_mouse_world)
		if _ruins_by_cell.has(cell):
			if toggle_demolition(_ruins_by_cell[cell]):
				Sfx.play(&"build_order")
			else:
				Sfx.play(&"ui_error")
		elif _build_index >= 0:
			if try_build(_build_index, cell) == null and board.is_inside(cell):
				Sfx.play(&"ui_error")
		else:
			_select_tower(_towers_by_cell.get(cell))


## Amélioration demandée au clavier : son d'erreur si elle est impossible (pas d'or, niveau max).
func _upgrade_or_error(branch_index: int) -> void:
	if _selected != null and not try_upgrade(_selected, branch_index):
		Sfx.play(&"ui_error")


## Pause : le temps s'arrête (ennemis, tours, bâtisseur, compte à rebours), mais on peut lire,
## regarder la carte et donner des ordres, qui s'exécuteront à la reprise.
func toggle_pause() -> void:
	if is_finished() or is_choosing_mode():
		return
	get_tree().paused = not get_tree().paused
	Sfx.play(&"ui_toggle")
	hud.show_message("Pause\nP pour reprendre" if is_paused() else "")


## Vrai tant que le joueur n'a pas choisi son mode de difficulté.
func is_choosing_mode() -> bool:
	return mode == null and not modes.is_empty()


func is_paused() -> bool:
	return get_tree().paused


func is_finished() -> bool:
	return state == State.WON or state == State.LOST


## Choisit le type de tour à poser (-1 = aucun).
func select_build(index: int) -> void:
	_build_index = index if index != _build_index else -1
	if _build_index >= 0:
		Sfx.play(&"ui_select")
		_select_tower(null)
	hud.set_build_selection(_build_index)
	_update_ghost()


func has_element(element: Element.Type) -> bool:
	return element == Element.Type.NONE or elements.has(element)


## Une tour est disponible si son élément est débloqué (les tours neutres le sont toujours).
func is_unlocked(index: int) -> bool:
	return has_element(tower_types[index].element)


func can_build(index: int, cell: Vector2i) -> bool:
	return is_unlocked(index) and tower_types[index].cost <= gold and board.can_build(cell)


## Dépense une essence pour débloquer un élément.
## Vrai si cette vague (index) contient des élites.
func has_elites(index: int) -> bool:
	return index >= 0 and index < waves.size() and waves[index].elite != null and waves[index].elite_count > 0


## Choisit la corruption des élites d'une vague pas encore lancée.
func choose_elite(index: int, element: Element.Type) -> bool:
	if is_finished() or index < wave_index or not has_elites(index):
		return false
	elite_choices[index] = element
	_refresh_hud()
	return true


## Multiplicateur de dégâts des tours de cette corruption (stigmates d'élite en plus).
func element_boost(element: Element.Type) -> float:
	return 1.0 + rules.elite_stigma_boost * element_boosts.get(element, 0)


## Stigmate d'une corruption gagné sur les élites : la débloque, ou la renforce si on l'a déjà.
func _grant_elite_stigma(element: Element.Type) -> void:
	var name := Element.display_name(element)
	if not has_element(element):
		elements[element] = true
		Sfx.play(&"unlock")
		hud.announce("Stigmate de %s : corruption débloquée !" % name)
	else:
		element_boosts[element] = element_boosts.get(element, 0) + 1
		for t in towers():
			if t.data.element == element:
				t.corruption_boost = element_boost(element)
		hud.announce("Stigmate de %s : ses tours font +%d %% de dégâts" % [name, roundi((element_boost(element) - 1.0) * 100.0)])


func buy_element(element: Element.Type) -> bool:
	if is_finished() or essences <= 0 or has_element(element):
		return false
	essences -= 1
	elements[element] = true
	Sfx.play(&"unlock")
	_refresh_hud()
	return true


func try_build(index: int, cell: Vector2i) -> Tower:
	if is_finished() or not can_build(index, cell):
		return null
	var data := tower_types[index]
	gold -= data.cost
	var tower: Tower = TOWER_SCENE.instantiate()
	tower.setup(data, rules, cell, board.cell_size, projectiles_root)
	tower.terrain = board.terrain_at(cell)
	tower.corruption_boost = element_boost(data.element)
	towers_root.add_child(tower)
	tower.global_position = board.cell_to_world(cell)
	_towers_by_cell[cell] = tower
	board.set_occupied(cell, true)
	tower.built.connect(func(_t: Tower) -> void:
		Sfx.play(&"built")
		_refresh_hud())
	Sfx.play(&"build_order")
	builder.order(tower)
	_refresh_hud()
	_update_ghost()
	return tower


## Améliore la tour. Au niveau 1, `branch_index` (0 ou 1) choisit la branche de l'arbre ;
## ensuite la tour reste sur sa branche et `branch_index` est ignoré.
func try_upgrade(tower: Tower, branch_index: int = 0) -> bool:
	if tower == null or is_finished() or not tower.can_upgrade() or tower.upgrade_cost() > gold:
		return false
	gold -= tower.upgrade_cost()
	tower.upgrade(branch_index)
	builder.order(tower)
	Sfx.play(&"upgrade_order")
	_refresh_hud()
	return true


## Ruines encore debout.
func ruins() -> Array[Ruin]:
	var list: Array[Ruin] = []
	for r in _ruins_by_cell.values():
		list.append(r)
	return list


## Commande la démolition d'une ruine (or payé tout de suite), ou l'annule et rembourse si elle était commandée.
func toggle_demolition(ruin: Ruin) -> bool:
	if ruin == null or is_finished() or ruin.is_built():
		return false
	if ruin.ordered:
		gold += rules.ruin_clear_cost
		ruin.set_ordered(false)
		builder.cancel(ruin)
	else:
		if gold < rules.ruin_clear_cost:
			return false
		gold -= rules.ruin_clear_cost
		ruin.set_ordered(true)
		builder.order(ruin)
	_refresh_hud()
	return true


func _spawn_ruins() -> void:
	for cell in board.map.ruins:
		if not board.is_inside(cell) or board.is_path(cell):
			continue
		var ruin := Ruin.new()
		ruin.setup(cell, board.cell_size, rules.ruin_clear_time)
		ruins_root.add_child(ruin)
		ruin.global_position = board.cell_to_world(cell)
		ruin.cleared.connect(_on_ruin_cleared)
		_ruins_by_cell[cell] = ruin
		board.set_blocked(cell, true)


func _on_ruin_cleared(ruin: Ruin) -> void:
	Sfx.play(&"ruin_cleared")
	_ruins_by_cell.erase(ruin.cell)
	board.set_blocked(ruin.cell, false)
	ruin.queue_free()
	_update_ghost()
	_refresh_hud()


func sell(tower: Tower) -> void:
	if tower == null or is_finished():
		return
	gold += tower.sell_value()
	_sold_towers.append(_tower_record(tower))
	Sfx.play(&"sell")
	_towers_by_cell.erase(tower.cell)
	board.set_occupied(tower.cell, false)
	if tower == _selected:
		_select_tower(null)
	tower.queue_free()
	_refresh_hud()


## Le joueur lance la prochaine vague en avance : il gagne de l'or pour le temps gagné.
func start_next_wave() -> bool:
	if not can_call_wave() or is_choosing_mode():
		return false
	var bonus := rules.early_call_bonus(next_wave_in)
	gold += bonus
	gold_earned += bonus
	_launch_wave()
	return true


## On peut lancer la prochaine vague si aucune n'est en train d'apparaître.
func can_call_wave() -> bool:
	return not is_finished() and not spawner.is_spawning() and wave_index < waves.size()


func _launch_wave() -> void:
	_alive_by_wave[wave_index] = 0
	# Élites : la corruption choisie, sinon tirée au hasard
	if has_elites(wave_index) and not elite_choices.has(wave_index):
		elite_choices[wave_index] = Element.ALL[randi() % Element.ALL.size()]
	spawner.start(waves[wave_index], elite_choices.get(wave_index, Element.Type.NONE))
	Sfx.play(&"wave_start")
	wave_index += 1
	_refresh_hud()


func towers() -> Array[Tower]:
	var result: Array[Tower] = []
	for t in _towers_by_cell.values():
		result.append(t)
	return result


func _on_enemy_spawned(enemy: Enemy) -> void:
	var w := wave_index - 1
	enemy.set_meta("wave", w)
	_alive_by_wave[w] += 1
	enemy.died.connect(_on_enemy_died)
	enemy.reached_exit.connect(_on_enemy_reached_exit)


func _on_enemy_died(enemy: Enemy) -> void:
	var bounty := bounty_of(enemy)
	gold += bounty
	gold_earned += bounty
	kills += 1
	Sfx.play(&"enemy_death")
	Sfx.play(&"gold")
	var burst := DeathBurst.new()
	burst.color = Element.color(enemy.element)
	burst.radius = enemy.data.radius
	_add_effect(burst, enemy.global_position)
	_float_text("+%d" % bounty, Hud.COLOR_GOLD, enemy.global_position + Vector2(0, -enemy.data.radius))
	_on_enemy_removed(enemy)


## Ajoute un effet visuel à la carte, au-dessus des ennemis et des projectiles.
func _add_effect(effect: Node2D, at: Vector2) -> void:
	effects_root.add_child(effect)
	effect.global_position = at


func _float_text(text: String, color: Color, at: Vector2) -> void:
	var label := FloatingText.new()
	label.text = text
	label.color = color
	_add_effect(label, at)


## Vies perdues : chiffre rouge à la sortie, bord de l'écran rouge, secousse (plus forte pour un boss).
func _feedback_life_lost(at: Vector2, amount: int) -> void:
	Sfx.play(&"life_lost")
	_float_text("-%d" % amount, Hud.COLOR_LIVES, at)
	hud.flash_damage()
	camera.shake(4.0 + 2.0 * amount)


## Or gagné en tuant cet ennemi, selon le mode de difficulté.
func bounty_of(enemy: Enemy) -> int:
	if mode == null:
		return enemy.data.bounty
	return maxi(1, roundi(enemy.data.bounty * mode.bounty_multiplier))


func _on_enemy_reached_exit(enemy: Enemy) -> void:
	if enemy.has_meta("elite"):
		_elite_escaped[enemy.get_meta("wave")] = true
	lives = maxi(lives - enemy.data.lives_cost, 0)
	_feedback_life_lost(enemy.global_position, enemy.data.lives_cost)
	if lives == 0 and state != State.LOST:
		_end_game(false)
		return
	_on_enemy_removed(enemy)


func _on_spawning_finished() -> void:
	var w := wave_index - 1
	_spawn_done[w] = true
	next_wave_in = rules.wave_gap
	_check_wave_cleared(w)
	_refresh_hud()


func _on_enemy_removed(enemy: Enemy) -> void:
	var w: int = enemy.get_meta("wave")
	_alive_by_wave[w] -= 1
	_check_wave_cleared(w)
	_refresh_hud()


## Une vague est vaincue quand elle a fini d'apparaître et qu'il ne reste aucun de ses ennemis.
func _check_wave_cleared(w: int) -> void:
	if is_finished() or not _spawn_done.has(w) or _alive_by_wave[w] > 0:
		return
	_alive_by_wave.erase(w)
	_spawn_done.erase(w)
	waves_cleared += 1
	Sfx.play(&"wave_cleared")
	var number := w + 1
	# Intérêts sur l'or gardé, puis bonus de fin de vague
	var earned := rules.interest(gold) + rules.wave_bonus(number)
	gold += earned
	gold_earned += earned
	if rules.gives_essence(number):
		essences += 1
		hud.announce("+1 stigmate ! Clique sur une corruption verrouillée, en bas, pour la débloquer")
	if has_elites(w):
		if _elite_escaped.has(w):
			hud.announce("Un élite est passé : stigmate de %s perdu" % Element.display_name(elite_choices[w]))
		else:
			_grant_elite_stigma(elite_choices[w])
	if waves_cleared >= waves.size():
		_end_game(true)
		return
	# Plus aucun ennemi sur le terrain : la vague suivante arrive vite
	if _alive_by_wave.is_empty() and not spawner.is_spawning():
		next_wave_in = minf(next_wave_in, rules.cleared_wave_delay)
	_refresh_hud()


func _end_game(won: bool) -> void:
	state = State.WON if won else State.LOST
	Sfx.play(&"victory" if won else &"defeat")
	spawner.stop()
	enemies_root.process_mode = Node.PROCESS_MODE_DISABLED
	towers_root.process_mode = Node.PROCESS_MODE_DISABLED
	projectiles_root.process_mode = Node.PROCESS_MODE_DISABLED
	# Les effets de zone figés au milieu de l'écran de fin gênent la lecture
	for p in projectiles_root.get_children():
		p.queue_free()
	select_build(-1)
	_select_tower(null)
	Engine.time_scale = 1.0
	_refresh_hud()
	result = _make_result(won)
	Profile.load_profile().record(result)
	hud.show_end_screen(result)
	game_ended.emit(won)


func _select_tower(tower: Tower) -> void:
	if is_instance_valid(_selected):
		_selected.selected = false
	_selected = tower
	if _selected != null:
		_selected.selected = true
	_refresh_hud()


func _toggle_speed() -> void:
	_speed_index = (_speed_index + 1) % SPEEDS.size()
	Engine.time_scale = SPEEDS[_speed_index]
	hud.set_speed(SPEEDS[_speed_index])


func _update_ghost() -> void:
	if _build_index < 0 or is_finished():
		board.clear_ghost()
		return
	var cell := board.world_to_cell(_mouse_world)
	var mult := rules.terrain_multiplier(tower_types[_build_index].element, board.terrain_at(cell))
	board.set_ghost(cell, can_build(_build_index, cell), tower_types[_build_index].attack_range, mult)


func _wave_preview(index: int) -> String:
	if index >= waves.size():
		return ""
	var w := waves[index]
	var kind := Element.display_name(w.element) if w.element != Element.Type.NONE else Armor.display_name(w.armor)
	var text := "%d × %s (%s)" % [w.count, w.enemy.display_name, kind]
	if w.enemy.flying:
		text += ", volants"
	if w.elite != null and w.elite_count > 0:
		var chosen: Element.Type = elite_choices.get(index, Element.Type.NONE)
		text += " + %d élite%s %s" % [w.elite_count, "s" if w.elite_count > 1 else "",
				Element.display_name(chosen) if chosen != Element.Type.NONE else "(à choisir)"]
	return text


func _refresh_hud() -> void:
	var unlocked: Array[bool] = []
	for i in tower_types.size():
		unlocked.append(is_unlocked(i))
	hud.set_gold(gold, tower_types, unlocked)
	hud.set_elements(essences, elements, not is_finished())
	hud.set_lives(lives)
	hud.set_upcoming(_upcoming_waves())
	_refresh_wave_hud()
	hud.show_selection(_selected)
	if _selected != null:
		hud.set_upgrade_affordable(_selected.upgrade_cost() <= gold)


## Infos (BBCode) de ce qui est sous la souris : tour, ruine, terre corrompue, ou rien.
func _info_at(cell: Vector2i) -> String:
	if _towers_by_cell.has(cell):
		var t: Tower = _towers_by_cell[cell]
		var text := Hud.tower_info(t.data)
		text += "\nNiveau %d%s · revente %d or" % [t.level, " · " + t.chosen_branch().display_name if t.chosen_branch() else "", t.sell_value()]
		return text
	if _ruins_by_cell.has(cell):
		var r: Ruin = _ruins_by_cell[cell]
		if r.ordered:
			return "[b]Ruine[/b] · démolition commandée (%d %%)\nClic : annuler (remboursé)" % roundi(r.progress * 100.0)
		return "[b]Ruine[/b]\nBloque cette case. Clic : la faire démolir (%d or, %.0f s de travail du bâtisseur)." % [rules.ruin_clear_cost, rules.ruin_clear_time]
	var terrain := board.terrain_at(cell)
	if terrain != Element.Type.NONE:
		return "[b][color=#%s]Terre de %s[/color][/b]\nTour de %s : dégâts %+d %%\nTour de %s (opposée) : %+d %%" % [
			Element.color(terrain).to_html(false), Element.display_name(terrain),
			Element.display_name(terrain), roundi((rules.terrain_bonus - 1.0) * 100.0),
			Element.display_name(Element.opposite(terrain)), roundi((rules.terrain_malus - 1.0) * 100.0)]
	return ""


## Toutes les vagues pour la colonne de droite : la frise (état, élites, boss) et le détail de la prochaine.
## `state` : « cleared » (vaincue), « current » (lancée, des ennemis restent), « upcoming » (pas lancée).
func _upcoming_waves() -> Array:
	var list := []
	for i in waves.size():
		var w := waves[i]
		var state := "upcoming"
		if i < wave_index:
			# Une vague vaincue n'est plus suivie dans _alive_by_wave (voir _check_wave_cleared)
			state = "current" if _alive_by_wave.has(i) else "cleared"
		var neutral := w.element == Element.Type.NONE
		var shape := "triangle" if w.enemy.flying else ("square" if w.armor == Armor.Type.CARAPACE else "circle")
		list.append({"number": i + 1, "index": i, "state": state, "count": w.count, "enemy_name": w.enemy.display_name,
				"kind": Armor.display_name(w.armor) if neutral else Element.display_name(w.element),
				"kind_color": Color(0.62, 0.6, 0.66) if neutral else Element.color(w.element),
				"shape": shape, "flying": w.enemy.flying,
				"boss": w.enemy.lives_cost >= 5, "lives_cost": w.enemy.lives_cost,
				"stigma": rules.gives_essence(i + 1), "elite": has_elites(i), "elite_count": w.elite_count,
				"elite_choice": elite_choices.get(i, Element.Type.NONE), "choosable": i >= wave_index})
	return list


func _refresh_wave_hud() -> void:
	if spawner.is_spawning():
		hud.set_wave(wave_index, waves.size(), _wave_preview(wave_index - 1), true, 0.0, 0)
	else:
		hud.set_wave(wave_index + 1, waves.size(), _wave_preview(wave_index), false,
				next_wave_in, rules.early_call_bonus(next_wave_in))


## Résumé d'une tour pour le bilan.
func _tower_record(tower: Tower) -> Dictionary:
	var b := tower.chosen_branch()
	return {
		name = tower.data.display_name, level = tower.level, branch = b.display_name if b != null else "",
		damage = tower.damage_dealt, kills = tower.kills, element = tower.data.element,
	}


func _make_result(won: bool) -> GameResult:
	var r := GameResult.new()
	r.won = won
	r.mode_name = mode.display_name if mode != null else "Normal"
	r.reward_multiplier = mode.reward_multiplier if mode != null else 1.0
	r.start_lives = mode.start_lives if mode != null else rules.start_lives
	r.waves_cleared = waves_cleared
	r.waves_total = waves.size()
	r.lives = lives
	r.kills = kills
	r.gold_earned = gold_earned
	r.game_time = game_time
	var records := _sold_towers.duplicate()
	for t in towers():
		records.append(_tower_record(t))
	for rec in records:
		if r.best_tower.is_empty() or rec.damage > r.best_tower.damage:
			r.best_tower = rec
	return r
