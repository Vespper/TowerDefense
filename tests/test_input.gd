extends SceneTree
## Contrôles simulés : commander une tour à la souris, attendre que le bâtisseur la construise,
## l'améliorer, la vendre, débloquer un élément, déplacer le bâtisseur au clavier.
## Lancer : tools/test.sh tests/test_input.gd

const MAIN_SCENE := preload("res://scenes/main/main.tscn")
const MAX_FRAMES := 3000

const TEST_PROFILE := "user://test_profile.cfg"

var _main: Main
var _frame: int = 0
var _step: int = 0
var _failures: int = 0
var _checks: int = 0
var _cell := Vector2i(2, 4)
var _builder_start: Vector2
var _gold_before_call: int = 0
var _bonus_expected: int = 0
var _ruin_cell: Vector2i
var _paused_enemy: Node2D
var _paused_pos: Vector2
var _paused_site: Tower
var _paused_frames: int = 0


func _initialize() -> void:
	# Profil de test : ne pas toucher aux reliques et records du joueur
	Profile.path = TEST_PROFILE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PROFILE))
	_main = MAIN_SCENE.instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame > MAX_FRAMES:
		_check(false, "délai dépassé à l'étape %d" % _step)
		return _finish()
	match _step:
		0:
			if _frame < 2:
				return false
			# Choix du mode de difficulté au démarrage
			_check(_main.hud.is_mode_choice_visible(), "choix du mode affiché au démarrage")
			_check(_main.is_paused(), "temps arrêté pendant le choix du mode")
			_key(KEY_SPACE)
			_check(_main.wave_index == 0, "Espace ne lance pas de vague pendant le choix du mode")
			_main.hud.mode_chosen.emit(1)
			_check(not _main.hud.is_mode_choice_visible() and not _main.is_paused(), "mode choisi : le temps repart")
			_check(_main.mode == _main.modes[1] and _main.lives == _main.modes[1].start_lives, "le mode Difficile donne ses vies")
			_check(_main.spawner.health_factor == _main.modes[1].health_multiplier, "le mode règle les PV des ennemis")
			_key(KEY_1)
			_click(_main.board.cell_to_world(_cell))
			_step = 1
		1:
			_check(_main.waves.size() == _main.rules.wave_limit, "partie raccourcie à %d vagues" % _main.rules.wave_limit)
			_check(_main.towers().size() == 1, "clic gauche : chantier d'Arbalète posé")
			_check(_main.gold == _main.mode.start_gold - _main.tower_types[0].cost, "coût de l'Arbalète dépensé")
			var site: Tower = _main.towers()[0]
			_check(not site.is_built(), "la tour n'est pas construite tout de suite")
			_check(Sfx.instance() != null, "bruitages actifs")
			var missing: Array = []
			for id in Sfx.SOUNDS:
				if Sfx.instance()._streams[id].size() != Sfx.SOUNDS[id].files.size():
					missing.append(id)
			_check(missing.is_empty(), "tous les fichiers de la table des sons se chargent %s" % str(missing))
			_check(_played(&"ui_select") == 1 and _played(&"build_order") == 1, "sons : choix de la tour, puis chantier commandé")
			_check(not site.can_upgrade(), "pas d'amélioration pendant le chantier")
			_click(_main.board.cell_to_world(_cell))
			_check(_main.towers().size() == 1, "pas de second chantier sur la même case")
			_check(_played(&"ui_error") == 1, "son d'erreur sur une case occupée")
			var sfx := Sfx.instance()
			var volume := sfx.volume()
			for i in Sfx.VOLUME_STEPS.size():
				sfx.cycle_volume()
				_check(AudioServer.is_bus_mute(0) == (sfx.volume() == 0.0), "volume %d %% : Master muet seulement à 0" % roundi(sfx.volume() * 100))
			_check(sfx.volume() == volume, "volume : retour au palier de départ après un tour complet")
			_key(KEY_ESCAPE)
			_step = 2
		2:
			# Attendre que le bâtisseur arrive et construise
			var site: Tower = _main.towers()[0]
			if site.is_built():
				_check(_main.builder.global_position.distance_to(site.global_position) <= _main.builder.data.build_reach + 1.0, "le bâtisseur est allé à la case")
				_check(_main.builder.pending_orders() == 0, "file de chantiers vide")
				_check(_played(&"built") >= 1, "son de fin de chantier")
				_check(site.is_popping(), "fin de chantier : la tour fait « pop »")
				_click(_main.board.cell_to_world(_cell))
				_key(KEY_I)
				_step = 3
		3:
			var t: Tower = _main.towers()[0]
			_check(t.level == 2, "I : amélioration vers le niveau 2 payée")
			_check(t.branch == 1 and t.chosen_branch().display_name == "Rafale", "I : branche Rafale choisie")
			_check(t.fire_rate() > t.data.fire_rate, "Rafale : la cadence augmente")
			_check(t.is_upgrading() and not t.is_built(), "la tour est hors service pendant l'amélioration")
			_check(t.chosen_branch().emblem() == TowerBranch.Emblem.FIRE_RATE, "Rafale : emblème de cadence")
			_check(load("res://data/towers/trebuchet.tres").branches[1].emblem() == TowerBranch.Emblem.SPLASH, "Mitraille : emblème de zone")
			_check(load("res://data/towers/crossbow.tres").branches[0].emblem() == TowerBranch.Emblem.POWER, "Carreaux lourds : emblème de puissance (portée +10 % ne compte pas)")
			_step = 30
		30:
			var t: Tower = _main.towers()[0]
			if t.is_built():
				_check(t.level == 2, "le bâtisseur a fini l'amélioration")
				_key(KEY_V)
				_step = 4
		4:
			_check(_main.towers().is_empty(), "V : tour vendue")
			_check(_played(&"sell") == 1, "son de vente")
			_check(_main.board.can_build(_cell), "case libérée")
			_check(not _main.is_unlocked(3), "tour de Ferveur bloquée au départ")
			# Interface : la carte verrouillée se débloque d'un clic quand on a un stigmate
			var fervor_card := _main.hud.card(3)
			_check(fervor_card.state == TowerCard.State.UNLOCKABLE, "carte de Ferveur débloquable (1 stigmate)")
			fervor_card.pressed.emit()
			_check(_main.is_unlocked(3) and _main.essences == _main.rules.start_essences - 1, "clic sur la carte : Ferveur débloquée")
			_check(_played(&"unlock") == 1 and _played(&"ui_click") >= 1, "sons : clic sur la carte et déblocage")
			_check(_main.hud.card(4).state == TowerCard.State.LOCKED, "plus de stigmate : les autres corruptions restent verrouillées")
			var gold_saved := _main.gold
			_main.gold = 0
			_main._refresh_hud()
			_check(_main.hud.card(0).state == TowerCard.State.TOO_EXPENSIVE, "sans or : carte « trop chère »")
			_main.gold = gold_saved
			_main._refresh_hud()
			_check(_main.hud.card(0).state == TowerCard.State.READY, "avec de l'or : carte disponible")
			_main.hud.set_info("[b]Ruine[/b]")
			_check(_main.hud.is_tooltip_visible(), "survol de la carte : bulle affichée")
			_main.hud.set_info("")
			_check(not _main.hud.is_tooltip_visible(), "rien sous la souris : pas de bulle")
			_check(_main.hud._strip.waves.size() == _main.waves.size(), "frise : une case par vague")
			# Un chantier vendu avant la fin est remboursé en entier
			var gold := _main.gold
			var site := _main.try_build(0, _cell)
			_main.sell(site)
			_check(_main.gold == gold, "chantier annulé remboursé en entier")
			_builder_start = _main.builder.global_position
			Input.action_press("move_right")
			_step = 5
		5:
			if _main.builder.global_position.x > _builder_start.x + 40.0:
				Input.action_release("move_right")
				_check(true, "le bâtisseur se déplace au clavier")
				_check(_main.wave_index == 0 and _main.next_wave_in > 1.0, "la première vague attend son compte à rebours")
				_gold_before_call = _main.gold
				_bonus_expected = _main.rules.early_call_bonus(_main.next_wave_in)
				_key(KEY_SPACE)
				_step = 6
		6:
			_check(_main.wave_index == 1 and _main.spawner.is_spawning(), "Espace : vague lancée en avance")
			_check(_played(&"wave_start") == 1, "son de début de vague")
			_check(_bonus_expected > 0 and _main.gold == _gold_before_call + _bonus_expected, "bonus d'or pour l'avance (+%d)" % _bonus_expected)
			# Terres corrompues : la Ferveur (débloquée plus haut) sur une terre de Ferveur, puis de Cendre (opposée)
			_main.gold += 500
			var fervor := _main.tower_types.find(load("res://data/towers/fervor.tres"))
			var on_own := _main.try_build(fervor, _terrain_cell(Element.Type.FERVOR))
			_check(on_own != null and is_equal_approx(on_own.terrain_multiplier(), _main.rules.terrain_bonus), "Ferveur sur terre de Ferveur : bonus")
			var on_opposite := _main.try_build(fervor, _terrain_cell(Element.Type.ASH))
			_check(on_opposite != null and is_equal_approx(on_opposite.terrain_multiplier(), _main.rules.terrain_malus), "Ferveur sur terre de Cendre : malus")
			_check(is_equal_approx(on_opposite.damage(), on_opposite.data.damage * _main.rules.terrain_malus), "le malus réduit les dégâts")
			# Élites : choix de leur corruption, stigmate qui renforce une corruption déjà débloquée
			var elite_wave := _main.waves.find_custom(func(w: WaveData) -> bool: return w.elite != null and w.elite_count > 0)
			_check(not _main.choose_elite(0, Element.Type.ABYSS), "pas de choix d'élite sur une vague sans élite")
			_check(_main.choose_elite(elite_wave, Element.Type.ABYSS) and _main.elite_choices[elite_wave] == Element.Type.ABYSS, "élites d'Abîme appelés")
			var before := on_own.damage()
			_main._grant_elite_stigma(Element.Type.FERVOR)
			_check(is_equal_approx(on_own.damage(), before * (1.0 + _main.rules.elite_stigma_boost)), "stigmate d'élite d'une corruption déjà débloquée : +dégâts")
			_main._grant_elite_stigma(Element.Type.BONE)
			_check(_main.has_element(Element.Type.BONE), "stigmate d'élite d'une nouvelle corruption : débloquée")
			_main.sell(on_own)
			_main.sell(on_opposite)
			# Ruines : case bloquée, clic = démolition payée, le bâtisseur la démolit
			var ruin := _main.ruins()[0]
			_ruin_cell = ruin.cell
			_check(not _main.board.can_build(_ruin_cell), "une ruine bloque sa case")
			var gold := _main.gold
			_click(_main.board.cell_to_world(_ruin_cell))
			_check(ruin.ordered and _main.gold == gold - _main.rules.ruin_clear_cost, "clic sur une ruine : démolition payée")
			_step = 7
		7:
			if _main.board.can_build(_ruin_cell):
				_check(_main.ruins().size() == _main.board.map.ruins.size() - 1, "ruine démolie, case libérée")
				_key(KEY_P)
				_step = 8
		8:
			_check(_main.is_paused(), "P : pause")
			_main.hud.announce("+1 stigmate")
			_check(_main.hud.announcement() == "+1 stigmate", "annonce affichée")
			_paused_enemy = _main.enemies_root.get_child(0) if _main.enemies_root.get_child_count() > 0 else null
			_paused_pos = _paused_enemy.global_position if _paused_enemy else Vector2.ZERO
			_paused_site = _main.try_build(0, Vector2i(3, 7))
			_check(_paused_site != null, "en pause, on peut encore commander une tour")
			_paused_frames = 0
			_step = 9
		9:
			_paused_frames += 1
			if _paused_frames >= 30:
				_check(_paused_enemy == null or _paused_enemy.global_position == _paused_pos, "en pause, les ennemis ne bougent pas")
				_check(_paused_site.build_progress == 0.0, "en pause, le chantier n'avance pas")
				_key(KEY_P)
				_step = 10
		10:
			_check(not _main.is_paused(), "P : reprise")
			_check_feedback()
			_key(KEY_H)
			_step = 11
		11:
			_check(_main.hud.is_help_visible(), "H : aide affichée")
			_check(_main.hud.play_area().size.x > 900, "la zone de jeu garde l'essentiel de l'écran")
			_key(KEY_H)
			_check_end_screen()
			return _finish()
	return false


## Retours visuels : flash du coup, éclatement et « +or » à la mort, bord rouge et secousse à la perte de vie.
func _check_feedback() -> void:
	var enemy: Enemy = null
	for node in _main.enemies_root.get_children():
		if node is Enemy and (node as Enemy).is_alive():
			enemy = node
			break
	_check(enemy != null, "un ennemi en vie pour tester les retours visuels")
	if enemy == null:
		return
	enemy.take_damage(0.001)
	_check(enemy.is_flashing(), "ennemi touché : flash blanc")
	var other: Enemy = null
	for node in _main.enemies_root.get_children():
		if node is Enemy and node != enemy and (node as Enemy).is_alive():
			other = node
	if other != null:
		other.apply_poison(1.0, 1.0)
		other._update_effects(0.1)
		_check(not other.is_flashing(), "le poison ne fait pas flasher")
	# Bilan : la tour qui frappe compte ses dégâts et ses victimes
	var shooter: Tower = _main.towers()[0] if not _main.towers().is_empty() else null
	if shooter != null:
		var hp := enemy.health
		enemy.take_damage(1.0, true, shooter)
		_check(is_equal_approx(shooter.damage_dealt, minf(1.0, hp)), "la tour compte les dégâts infligés")
	var deaths_before := _played(&"enemy_death")
	var effects_before := _main.effects_root.get_child_count()
	var kills_before := _main.kills
	var dealt_before: float = shooter.damage_dealt if shooter != null else 0.0
	var hp_left := enemy.health
	enemy.take_damage(enemy.health + 1.0, true, shooter)
	_check(_main.kills == kills_before + 1, "ennemi tué compté pour le bilan")
	if shooter != null:
		_check(shooter.kills == 1 and is_equal_approx(shooter.damage_dealt, dealt_before + hp_left), "la tour compte sa victime, sans dégâts en trop")
	_check(_played(&"enemy_death") == deaths_before + 1, "ennemi tué : son de mort")
	var kinds := _main.effects_root.get_children().map(func(n: Node) -> String: return n.get_script().get_global_name())
	_check(_main.effects_root.get_child_count() >= effects_before + 2 and kinds.has("DeathBurst") and kinds.has("FloatingText"),
			"ennemi tué : éclatement et « +or »")
	_main._feedback_life_lost(Vector2.ZERO, 1)
	_check(_main.hud.is_damage_flash_visible(), "vie perdue : bord rouge")
	_check(_main.camera.is_shaking(), "vie perdue : secousse")


func _finish() -> bool:
	print("Résultat : %s — %d/%d vérifications" % ["OK" if _failures == 0 else "ÉCHEC", _checks - _failures, _checks])
	quit(1 if _failures > 0 else 0)
	return true


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = pressed
		root.push_input(e)


## Première case de terre de cette corruption sur la carte, sans ruine.
func _terrain_cell(element: Element.Type) -> Vector2i:
	for c in _main.board.map.corrupted_cells:
		if _main.board.map.corrupted_cells[c] == element and _main.board.can_build(c):
			return c
	return Vector2i(-1, -1)


func _click(world: Vector2) -> void:
	# Coordonnées de la fenêtre (en headless elle est minuscule et l'image est mise à l'échelle)
	var pos: Vector2 = root.get_final_transform() * (root.get_canvas_transform() * world)
	var move := InputEventMouseMotion.new()
	move.position = pos
	root.push_input(move)
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = pos
		e.pressed = pressed
		root.push_input(e)


## Nombre de fois où le son `id` a été joué depuis le début de la partie.
func _played(id: StringName) -> int:
	return Sfx.instance().played.get(id, 0) if Sfx.instance() != null else 0


func _check(ok: bool, label: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("ERROR: échec : %s" % label)


## Fin de partie : bilan, score, reliques sauvegardées dans le profil (de test), record.
func _check_end_screen() -> void:
	var waves := _main.waves_cleared
	_main._end_game(false)
	var r := _main.result
	_check(r != null and not r.won and r.mode_name == _main.mode.display_name, "fin de partie : bilan rempli")
	_check(_main.hud.is_end_screen_visible(), "écran de fin affiché")
	_check(r.relics() == roundi(waves * GameResult.RELICS_PER_WAVE * _main.mode.reward_multiplier), "défaite : une relique par vague vaincue, × le mode")
	_check(r.kills == _main.kills and r.kills >= 1, "bilan : ennemis tués")
	_check(not r.best_tower.is_empty() and r.best_tower.damage > 0.0, "bilan : tour la plus meurtrière trouvée")
	var p := Profile.load_profile()
	_check(p.games == 1 and p.relics == r.relics() and p.relics == r.relics_total, "profil : partie et reliques enregistrées")
	_check(p.best_score(r.mode_name) == r.score() and r.is_new_record() == (r.score() > 0), "profil : record enregistré")
	_check(_main.hud.end_screen_texts()[0] == _main.hud._thousands(r.score()), "écran de fin : score affiché")
	# Une deuxième partie identique n'est pas un nouveau record
	var again := GameResult.new()
	again.mode_name = r.mode_name
	again.waves_cleared = r.waves_cleared
	again.kills = r.kills
	again.reward_multiplier = r.reward_multiplier
	p.record(again)
	_check(not again.is_new_record() and Profile.load_profile().games == 2, "même score : pas de nouveau record")
	# Victoire : bonus de victoire et de vies
	var win := GameResult.new()
	win.won = true
	win.waves_cleared = 10
	win.lives = 15
	win.start_lives = 20
	_check(win.relics() == 10 + GameResult.RELICS_VICTORY + 3, "victoire avec 15/20 vies : 18 reliques en Normal")
	_check(_main.hud._thousands(1234567) == "1 234 567" and _main.hud._duration(345.0) == "5 min 45 s", "format des nombres et des durées")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PROFILE))
