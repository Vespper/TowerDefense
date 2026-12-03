class_name Hud
extends CanvasLayer
## Interface (maquette v2 validée le 2026-12-02, `docs/design/img/interface_v2.svg`) :
## - barre du haut : or, vies, stigmates, mode, numéro de la vague, Lancer, vitesse, aide ;
## - colonne droite : frise des vagues, prochaine vague (et choix de ses élites), tour choisie ;
## - barre du bas : une carte par tour (touche, icône, nom, prix ou cadenas), corruptions dans l'ordre du cycle ;
## - bulle de survol : détail d'une carte de tour, ou de ce qu'on survole sur la carte.
## Construite en code dans `_build_layout`. Ne contient pas de règle : elle affiche ce que Main lui donne
## et lui renvoie les clics par signaux.

signal build_requested(index: int)
signal start_wave_requested
signal upgrade_requested(branch_index: int)
signal sell_requested
signal speed_toggled
signal volume_toggled
signal element_requested(element: Element.Type)
signal elite_chosen(wave_index: int, element: Element.Type)
signal mode_chosen(index: int)
signal restart_requested

## Taille des zones (px, écran de 1280 × 720). La zone de jeu visible est le reste.
const TOP_HEIGHT := 44.0
const SIDE_WIDTH := 252.0
const BOTTOM_HEIGHT := 140.0
## Lignes de stats disponibles dans la fiche de la tour choisie.
const STAT_ROWS := 7

const COLOR_BG := Color(0.086, 0.082, 0.078)
const COLOR_BG_DARK := Color(0.078, 0.075, 0.07)
const COLOR_LINE := Color(0.17, 0.165, 0.15)
const COLOR_TEXT := Color(0.9, 0.88, 0.82)
const COLOR_DIM := Color(0.6, 0.58, 0.52)
const COLOR_GOLD := Color(0.95, 0.82, 0.42)
const COLOR_LIVES := Color(0.94, 0.48, 0.43)
const COLOR_STIGMA := Color(0.78, 0.61, 0.88)

const HELP_TEXT := """[b]Commandes[/b]

ZQSD / WASD / flèches : déplacer le bâtisseur
1 à 9 : choisir une tour, puis clic sur une case pour la commander
Clic sur une tour : la choisir · Clic sur une ruine : la démolir (or)
U / I : améliorer (au niveau 1, U = branche A, I = branche B)
V ou Suppr : vendre · Échap ou clic droit : annuler
Espace : lancer la vague en avance (contre de l'or)
P : pause (on peut encore donner des ordres) · F : vitesse · H : cette aide

[b]Rappels[/b]

Corruptions : rangées dans l'ordre du cycle, chacune fait ×2 à la suivante et ×0,5 à la précédente.
Une corruption verrouillée se débloque en cliquant dessus avec un stigmate.
Élites : choisis leur corruption dans « Prochaine vague » ; tue-les tous pour un stigmate de cette corruption.
Arbalète > Chair · Trébuchet > Carapace · Encensoir > Spectre
Terre de sa corruption : +25 % · terre de la corruption opposée : −25 %"""


## Icône d'une tour, pour la fiche de la tour choisie.
class TowerIconView extends Control:
	var data: TowerData
	var level: int = 1
	var branch: TowerBranch

	func _draw() -> void:
		if data != null:
			TowerLook.draw_icon(self, data, size / 2.0, minf(size.x, size.y) - 6.0, level, branch)


## Forme d'un ennemi comme sur la carte : rond, carré (Carapace) ou triangle (volant).
class EnemyShape extends Control:
	var shape: String = "circle"
	var color: Color = Color.WHITE

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0 - 1.0
		match shape:
			"triangle":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, r * 0.8), c + Vector2(-r, r * 0.8)]), color)
			"square":
				draw_rect(Rect2(c - Vector2(r, r) * 0.85, Vector2(r, r) * 1.7), color)
			_:
				draw_circle(c, r, color)


var _gold_label: Label
var _lives_label: Label
var _stigma_icon: HudIcon
var _stigma_label: Label
var _mode_label: Label
var _wave_label: Label
var _start_button: Button
var _speed_button: Button
var _volume_button: Button
var _strip: WaveStrip
var _next_title: Label
var _next_box: VBoxContainer
var _selection_empty: Label
var _selection_box: VBoxContainer
var _selection_icon: TowerIconView
var _selection_title: Label
var _selection_sub: Label
var _stat_names: Array[Label] = []
var _stat_values: Array[Label] = []
var _upgrade_button: Button
var _upgrade_button_alt: Button
var _sell_button: Button
## Vrai quand l'amélioration est impossible quel que soit l'or (chantier, niveau max).
var _upgrade_blocked: bool = false
var _base_row: HBoxContainer
var _corruption_row: HBoxContainer
var _corruption_header: Label
var _cards: Array[TowerCard] = []
var _towers: Array[TowerData] = []
var _strong: float = 2.0
var _weak: float = 0.5
var _gold: int = 0
var _unlocked: Array[bool] = []
var _essences: int = 0
var _can_buy: bool = false
var _tooltip: PanelContainer
var _tooltip_label: RichTextLabel
## Carte de tour survolée (-1 = aucune) ; sinon la bulle suit la souris sur la carte.
var _hovered_card: int = -1
var _map_info: String = ""
var _last_upcoming: Array = []
var _message_panel: PanelContainer
var _message_label: Label
var _announce_label: Label
var _announce_tween: Tween
var _help_panel: PanelContainer
var _mode_panel: PanelContainer
var _end_panel: PanelContainer
var _score_label: Label
var _relics_label: Label
var _damage_flash: TextureRect
var _damage_tween: Tween


func _ready() -> void:
	_build_layout()
	show_selection(null)
	show_message("")
	set_info("")
	set_speed(1.0)


func _process(_delta: float) -> void:
	if _tooltip == null or not _tooltip.visible:
		return
	# Bulle de la carte : elle disparaît dès que la souris quitte la zone de jeu
	if _hovered_card < 0 and not play_area().has_point(_tooltip.get_viewport().get_mouse_position()):
		_tooltip.visible = false
		return
	_place_tooltip()


## Zone de l'écran où l'on voit la carte (hors interface).
static func play_area() -> Rect2:
	return Rect2(0, TOP_HEIGHT, 1280 - SIDE_WIDTH, 720 - TOP_HEIGHT - BOTTOM_HEIGHT)


# --- Construction de l'interface ---------------------------------------------------------------

func _build_layout() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_damage_flash(root)
	_build_top_bar(root)
	_build_side_column(root)
	_build_bottom_bar(root)
	_build_overlays(root)


## Flash rouge sur le bord de la zone de jeu (vie perdue), sous les panneaux de l'interface.
func _build_damage_flash(root: Control) -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.55, 1.0])
	gradient.colors = PackedColorArray([Color(0.8, 0.05, 0.05, 0.0), Color(0.8, 0.05, 0.05, 0.55)])
	var vignette := GradientTexture2D.new()
	vignette.gradient = gradient
	vignette.fill = GradientTexture2D.FILL_RADIAL
	vignette.fill_from = Vector2(0.5, 0.5)
	vignette.fill_to = Vector2(1.0, 0.5)
	_damage_flash = TextureRect.new()
	_damage_flash.texture = vignette
	_damage_flash.stretch_mode = TextureRect.STRETCH_SCALE
	_damage_flash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_damage_flash.position = play_area().position
	_damage_flash.size = play_area().size
	_damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_damage_flash.modulate.a = 0.0
	root.add_child(_damage_flash)


## Barre du haut : ressources à gauche, numéro de la vague au centre, commandes à droite.
func _build_top_bar(root: Control) -> void:
	var top := _panel(root, Rect2(0, 0, 1280, TOP_HEIGHT), COLOR_BG)
	var row := HBoxContainer.new()
	_margin(top, row, 14, 6)
	var left := HBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	left.add_child(HudIcon.make(HudIcon.Shape.COIN, COLOR_GOLD))
	_gold_label = _label(left, "", 19, COLOR_GOLD)
	_spacer(left, 12)
	left.add_child(HudIcon.make(HudIcon.Shape.HEART, COLOR_LIVES))
	_lives_label = _label(left, "", 19, COLOR_LIVES)
	_spacer(left, 12)
	_stigma_icon = HudIcon.make(HudIcon.Shape.STAR, COLOR_STIGMA)
	left.add_child(_stigma_icon)
	_stigma_label = _label(left, "", 19, COLOR_STIGMA)
	_spacer(left, 16)
	_mode_label = _label(left, "", 14, COLOR_DIM)
	_wave_label = _label(row, "", 19, COLOR_TEXT)
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var right := HBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.alignment = BoxContainer.ALIGNMENT_END
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	_start_button = _button(right, "", 14)
	_start_button.add_theme_stylebox_override("normal", _style(Color(0.18, 0.165, 0.12), COLOR_GOLD.darkened(0.15), 4))
	_start_button.add_theme_stylebox_override("hover", _style(Color(0.24, 0.215, 0.15), COLOR_GOLD, 4))
	_start_button.add_theme_color_override("font_color", COLOR_GOLD)
	_start_button.add_theme_color_override("font_hover_color", COLOR_GOLD.lightened(0.2))
	_start_button.pressed.connect(start_wave_requested.emit)
	_speed_button = _button(right, "", 14)
	_speed_button.pressed.connect(speed_toggled.emit)
	_volume_button = _button(right, "", 14)
	_volume_button.tooltip_text = "Volume (clic : 100 %, 60 %, 30 %, muet)"
	_volume_button.pressed.connect(volume_toggled.emit)
	var help_button := _button(right, "?  H", 14)
	help_button.pressed.connect(toggle_help)


## Colonne droite : frise des vagues, prochaine vague, tour choisie.
func _build_side_column(root: Control) -> void:
	var side := _panel(root, Rect2(1280 - SIDE_WIDTH, TOP_HEIGHT, SIDE_WIDTH, 720 - TOP_HEIGHT - BOTTOM_HEIGHT), COLOR_BG_DARK)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_margin(side, box, 12, 10)
	_header(box, "Vagues")
	_strip = WaveStrip.new()
	box.add_child(_strip)
	var next_panel := PanelContainer.new()
	next_panel.add_theme_stylebox_override("panel", _style(Color(0.114, 0.11, 0.1), Color(0, 0, 0, 0), 4))
	box.add_child(next_panel)
	var next_inner := VBoxContainer.new()
	next_inner.add_theme_constant_override("separation", 5)
	_margin(next_panel, next_inner, 8, 6)
	_next_title = _label(next_inner, "", 12, COLOR_DIM)
	_next_box = VBoxContainer.new()
	_next_box.add_theme_constant_override("separation", 4)
	next_inner.add_child(_next_box)
	_spacer(box, 4, true)
	_header(box, "Tour choisie")
	_selection_empty = _label(box, "Clique sur une tour posée\npour voir ses stats et l'améliorer.", 12, COLOR_DIM.darkened(0.15))
	_selection_box = VBoxContainer.new()
	_selection_box.add_theme_constant_override("separation", 3)
	box.add_child(_selection_box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	_selection_box.add_child(head)
	_selection_icon = TowerIconView.new()
	_selection_icon.custom_minimum_size = Vector2(40, 40)
	_selection_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_selection_icon)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	_selection_title = _label(titles, "", 17, COLOR_TEXT)
	_selection_sub = _label(titles, "", 12, COLOR_DIM)
	_spacer(_selection_box, 2, true)
	for i in STAT_ROWS:
		var line := HBoxContainer.new()
		_selection_box.add_child(line)
		var n := _label(line, "", 13, COLOR_DIM)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := _label(line, "", 13, COLOR_TEXT)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_stat_names.append(n)
		_stat_values.append(v)
	_spacer(_selection_box, 4, true)
	var branches := HBoxContainer.new()
	branches.add_theme_constant_override("separation", 6)
	_selection_box.add_child(branches)
	_upgrade_button = _branch_button(branches)
	_upgrade_button.pressed.connect(upgrade_requested.emit.bind(0))
	_upgrade_button_alt = _branch_button(branches)
	_upgrade_button_alt.pressed.connect(upgrade_requested.emit.bind(1))
	_sell_button = _button(_selection_box, "", 13)
	_sell_button.pressed.connect(sell_requested.emit)


## Barre du bas : cartes des tours de base, puis des corruptions dans l'ordre du cycle.
func _build_bottom_bar(root: Control) -> void:
	var bottom := _panel(root, Rect2(0, 720 - BOTTOM_HEIGHT, 1280, BOTTOM_HEIGHT), COLOR_BG)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	_margin(bottom, row, 16, 8)
	var base_box := VBoxContainer.new()
	base_box.add_theme_constant_override("separation", 5)
	row.add_child(base_box)
	_header(base_box, "Base")
	_base_row = HBoxContainer.new()
	_base_row.add_theme_constant_override("separation", 8)
	base_box.add_child(_base_row)
	var corruption_box := VBoxContainer.new()
	corruption_box.add_theme_constant_override("separation", 5)
	row.add_child(corruption_box)
	_corruption_header = _header(corruption_box, "Corruptions")
	_corruption_row = HBoxContainer.new()
	_corruption_row.add_theme_constant_override("separation", 3)
	corruption_box.add_child(_corruption_row)


## Bulle de survol, message central, annonce, aide.
func _build_overlays(root: Control) -> void:
	var area := play_area()
	_tooltip = PanelContainer.new()
	_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip.visible = false
	root.add_child(_tooltip)
	_tooltip_label = RichTextLabel.new()
	_tooltip_label.bbcode_enabled = true
	_tooltip_label.fit_content = true
	_tooltip_label.scroll_active = false
	_tooltip_label.custom_minimum_size = Vector2(250, 0)
	_tooltip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_label.add_theme_font_size_override("normal_font_size", 13)
	_tooltip_label.add_theme_font_size_override("bold_font_size", 15)
	_tooltip_label.add_theme_color_override("default_color", COLOR_TEXT)
	_margin(_tooltip, _tooltip_label, 10, 8)
	(_tooltip.get_child(0) as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Message au centre de la zone de jeu (pause, victoire, défaite)
	_message_panel = PanelContainer.new()
	_message_panel.add_theme_stylebox_override("panel", _style(Color(0, 0, 0, 0.7), COLOR_GOLD.darkened(0.4), 8))
	_message_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_message_panel)
	_message_label = _label(null, "", 26, COLOR_GOLD)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_margin(_message_panel, _message_label, 24, 12)
	_message_panel.resized.connect(func() -> void:
		_message_panel.position = area.get_center() - _message_panel.size / 2.0)

	# Annonce temporaire en haut de la zone de jeu (stigmate gagné…)
	_announce_label = _label(root, "", 18, COLOR_STIGMA)
	_announce_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_announce_label.add_theme_constant_override("outline_size", 6)
	_announce_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_announce_label.position = Vector2(area.position.x, area.position.y + 16)
	_announce_label.size = Vector2(area.size.x, 30)
	_announce_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_announce_label.visible = false

	# Fenêtre d'aide (H)
	_help_panel = PanelContainer.new()
	_help_panel.add_theme_stylebox_override("panel", _style(Color(0.05, 0.05, 0.045, 0.95), COLOR_LINE.lightened(0.2), 8))
	_help_panel.visible = false
	root.add_child(_help_panel)
	var help := RichTextLabel.new()
	help.bbcode_enabled = true
	help.fit_content = true
	help.custom_minimum_size = Vector2(640, 0)
	help.text = HELP_TEXT
	help.add_theme_font_size_override("normal_font_size", 14)
	help.add_theme_font_size_override("bold_font_size", 16)
	help.add_theme_color_override("default_color", COLOR_TEXT)
	_margin(_help_panel, help, 22, 16)
	_help_panel.resized.connect(func() -> void:
		_help_panel.position = area.get_center() - _help_panel.size / 2.0)


# --- Choix du mode de difficulté ---------------------------------------------------------------

## Fenêtre de choix du mode de difficulté, au début de la partie. `selected` : mode mis en avant.
func show_mode_choice(modes: Array[DifficultyMode], selected: int, profile: Profile = null) -> void:
	hide_mode_choice()
	var area := play_area()
	_mode_panel = PanelContainer.new()
	_mode_panel.add_theme_stylebox_override("panel", _style(Color(0.05, 0.05, 0.045, 0.97), COLOR_LINE.lightened(0.2), 8))
	add_child(_mode_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_margin(_mode_panel, box, 26, 20)
	var title := _label(box, "Choisis ta difficulté", 22, COLOR_TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if profile != null and profile.games > 0:
		var meta := _label(box, "%d reliques · %d parties, %d victoires" % [profile.relics, profile.games, profile.wins], 13, COLOR_DIM)
		meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in modes.size():
		var m := modes[i]
		var b := _button(box, m.display_name, 18)
		b.custom_minimum_size = Vector2(420, 40)
		if i == selected:
			b.add_theme_color_override("font_color", COLOR_GOLD)
		b.pressed.connect(mode_chosen.emit.bind(i))
		var details := "%s\n%d vies · %d or au départ · PV des ennemis × %s" % [
			m.description, m.start_lives, m.start_gold, _decimal(m.health_multiplier)]
		if not is_equal_approx(m.bounty_multiplier, 1.0):
			details += " · or par ennemi × %s" % _decimal(m.bounty_multiplier)
		if not is_equal_approx(m.reward_multiplier, 1.0):
			details += " · score et reliques × %s" % _decimal(m.reward_multiplier)
		if profile != null and profile.best_score(m.display_name) > 0:
			details += "\nRecord : %s" % _thousands(profile.best_score(m.display_name))
		var l := _label(box, details, 13, COLOR_DIM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(420, 0)
	_mode_panel.resized.connect(func() -> void:
		_mode_panel.position = area.get_center() - _mode_panel.size / 2.0)


func hide_mode_choice() -> void:
	if _mode_panel != null:
		_mode_panel.queue_free()
		_mode_panel = null


func is_mode_choice_visible() -> bool:
	return _mode_panel != null


## Écran de fin de partie : bilan, score (record) et reliques gagnées.
func show_end_screen(result: GameResult) -> void:
	hide_end_screen()
	show_message("")
	var area := play_area()
	_end_panel = PanelContainer.new()
	var accent := COLOR_GOLD if result.won else COLOR_LIVES
	_end_panel.add_theme_stylebox_override("panel", _style(Color(0.05, 0.05, 0.045, 0.97), accent.darkened(0.35), 8))
	add_child(_end_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_margin(_end_panel, box, 30, 22)
	var title := _label(box, "Victoire" if result.won else "Défaite", 30, accent)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := _label(box, "%s · %s" % [result.mode_name, _duration(result.game_time)], 14, COLOR_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 4)
	box.add_child(grid)
	_end_row(grid, "Vagues vaincues", "%d / %d" % [result.waves_cleared, result.waves_total])
	_end_row(grid, "Vies gardées", "%d / %d" % [result.lives, result.start_lives])
	_end_row(grid, "Ennemis tués", _thousands(result.kills))
	_end_row(grid, "Or gagné", _thousands(result.gold_earned))
	if not result.best_tower.is_empty():
		var t := result.best_tower
		var name := "%s niv. %d" % [t.name, t.level] + (" · %s" % t.branch if t.branch != "" else "")
		_end_row(grid, "Tour la plus meurtrière", name, Element.color(t.element).lerp(COLOR_TEXT, 0.35))
		_end_row(grid, "", "%s dégâts · %d tués" % [_thousands(roundi(t.damage)), t.kills], COLOR_DIM)
	var line := ColorRect.new()
	line.color = COLOR_LINE.lightened(0.15)
	line.custom_minimum_size = Vector2(0, 1)
	box.add_child(line)
	var score := HBoxContainer.new()
	score.add_theme_constant_override("separation", 12)
	score.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(score)
	_label(score, "Score", 16, COLOR_DIM)
	_score_label = _label(score, _thousands(result.score()), 26, COLOR_GOLD)
	if result.is_new_record():
		_label(score, "Nouveau record !", 15, COLOR_STIGMA)
	else:
		_label(score, "record : %s" % _thousands(result.previous_best), 14, COLOR_DIM)
	var relics := HBoxContainer.new()
	relics.add_theme_constant_override("separation", 8)
	relics.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(relics)
	relics.add_child(HudIcon.make(HudIcon.Shape.SKULL, COLOR_TEXT, 16))
	_relics_label = _label(relics, "+%d reliques" % result.relics(), 18, COLOR_TEXT)
	_label(relics, "· total %s" % _thousands(result.relics_total), 14, COLOR_DIM)
	var note := _label(box, "Les reliques serviront à débloquer des talents permanents.", 12, COLOR_DIM)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var again := _button(box, "Rejouer   [R]", 18)
	again.custom_minimum_size = Vector2(0, 40)
	again.add_theme_color_override("font_color", COLOR_GOLD)
	again.pressed.connect(restart_requested.emit)
	_end_panel.resized.connect(func() -> void:
		_end_panel.position = area.get_center() - _end_panel.size / 2.0)


func hide_end_screen() -> void:
	if _end_panel != null:
		_end_panel.queue_free()
		_end_panel = null


func is_end_screen_visible() -> bool:
	return _end_panel != null


## Texte du score et des reliques affichés (pour les tests).
func end_screen_texts() -> PackedStringArray:
	if _end_panel == null:
		return PackedStringArray()
	return PackedStringArray([_score_label.text, _relics_label.text])


func _end_row(grid: GridContainer, key: String, value: String, color: Color = COLOR_TEXT) -> void:
	_label(grid, key, 14, COLOR_DIM)
	var v := _label(grid, value, 15, color)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## 345 s -> « 5 min 45 s ».
func _duration(seconds: float) -> String:
	var s := roundi(seconds)
	return "%d min %02d s" % [s / 60, s % 60] if s >= 60 else "%d s" % s


## 12345 -> « 12 345 ».
func _thousands(n: int) -> String:
	var digits := str(absi(n))
	var out := ""
	while digits.length() > 3:
		out = " " + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-" if n < 0 else "") + digits + out


func set_mode(display_name: String) -> void:
	_mode_label.text = display_name


# --- Petits outils de construction --------------------------------------------------------------

## Nombre à la française : 1,05 ; 2 (pas de « ,0 » pour un entier).
static func _decimal(value: float) -> String:
	var v := snappedf(value, 0.01)
	if is_equal_approx(v, roundf(v)):
		return str(roundi(v))
	return str(v).replace(".", ",")


func _style(bg: Color, border: Color, radius: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	return s


func _panel(parent: Control, rect: Rect2, bg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.position = rect.position
	p.size = rect.size
	p.custom_minimum_size = rect.size
	p.add_theme_stylebox_override("panel", _style(bg, COLOR_LINE))
	parent.add_child(p)
	return p


func _margin(parent: Node, child: Control, h: int, v: int) -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", h)
	m.add_theme_constant_override("margin_right", h)
	m.add_theme_constant_override("margin_top", v)
	m.add_theme_constant_override("margin_bottom", v)
	m.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(m)
	m.add_child(child)


func _label(parent: Node, text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if parent:
		parent.add_child(l)
	return l


func _header(parent: Node, text: String) -> Label:
	return _label(parent, text.to_upper(), 11, COLOR_DIM.darkened(0.1))


func _button(parent: Node, text: String, font_size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	parent.add_child(b)
	return b


## Bouton d'amélioration : touche, nom de la branche et prix sur deux lignes.
func _branch_button(parent: Node) -> Button:
	var b := _button(parent, "", 12)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 50)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


## Espace vide ; `vertical` pour une colonne.
func _spacer(parent: Node, px: float, vertical: bool = false) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, px) if vertical else Vector2(px, 0)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)


## Pastille de texte colorée (armure ou corruption d'une vague).
func _pill(text: String, color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(color.darkened(0.7), color.darkened(0.3), 9))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := _label(null, text, 11, color.lightened(0.25))
	_margin(p, l, 7, 0)
	return p


# --- Cartes des tours (barre du bas) ------------------------------------------------------------

## `strong` / `weak` : multiplicateurs de dégâts du cycle des corruptions (pour les textes).
func set_tower_types(towers: Array[TowerData], strong: float = 2.0, weak: float = 0.5) -> void:
	_towers = towers
	_strong = strong
	_weak = weak
	_corruption_header.text = ("Corruptions — chacune ×%s contre la suivante →" % _decimal(strong)).to_upper()
	for c in _base_row.get_children() + _corruption_row.get_children():
		c.queue_free()
	_cards.clear()
	var corruptions: Array[int] = []
	for i in towers.size():
		var card := TowerCard.new()
		card.data = towers[i]
		card.key = i + 1
		card.pressed.connect(_on_card_pressed.bind(i))
		card.mouse_entered.connect(_on_card_hovered.bind(i, true))
		card.mouse_exited.connect(_on_card_hovered.bind(i, false))
		_cards.append(card)
		if towers[i].element == Element.Type.NONE:
			_base_row.add_child(card)
		else:
			corruptions.append(i)
	corruptions.sort_custom(func(a: int, b: int) -> bool:
		return Element.ALL.find(towers[a].element) < Element.ALL.find(towers[b].element))
	for k in corruptions.size():
		if k > 0:
			_label(_corruption_row, "→", 13, COLOR_DIM.darkened(0.25))
		_corruption_row.add_child(_cards[corruptions[k]])
	if corruptions.size() > 1:
		# Le cycle reboucle : la dernière bat la première
		_label(_corruption_row, " → " + Element.display_name(towers[corruptions[0]].element), 11, COLOR_DIM.darkened(0.25))
	_update_cards()


func card(index: int) -> TowerCard:
	return _cards[index]


func _on_card_pressed(index: int) -> void:
	var c := _cards[index]
	if c.state == TowerCard.State.UNLOCKABLE:
		element_requested.emit(_towers[index].element)
	elif c.state != TowerCard.State.LOCKED:
		build_requested.emit(index)


func _on_card_hovered(index: int, entered: bool) -> void:
	if entered:
		_hovered_card = index
		_show_tooltip(_card_tooltip(index), Element.color(_towers[index].element).darkened(0.1))
	elif _hovered_card == index:
		_hovered_card = -1
		_tooltip.visible = false


## État de chaque carte selon l'or, les corruptions débloquées et les stigmates.
func _update_cards() -> void:
	for i in _cards.size():
		var unlocked := i < _unlocked.size() and _unlocked[i]
		if not unlocked:
			_cards[i].state = TowerCard.State.UNLOCKABLE if _essences > 0 and _can_buy else TowerCard.State.LOCKED
		elif _towers[i].cost > _gold:
			_cards[i].state = TowerCard.State.TOO_EXPENSIVE
		else:
			_cards[i].state = TowerCard.State.READY
	if _hovered_card >= 0:
		_show_tooltip(_card_tooltip(_hovered_card), Element.color(_towers[_hovered_card].element).darkened(0.1))


## Texte de la bulle d'une carte : nom et prix, forces et faiblesses, description, action possible.
func _card_tooltip(index: int) -> String:
	var t := _towers[index]
	var c := _cards[index]
	var text := "[b][color=#%s]%s[/color][/b] · %d or" % [Element.color(t.element).to_html(false), t.display_name, t.cost]
	if t.element != Element.Type.NONE:
		var beats: Element.Type = Element.BEATS[t.element]
		text += "\n×%s contre %s · ×%s contre %s" % [_decimal(_strong), Element.display_name(beats),
				_decimal(_weak), Element.display_name(Element.beaten_by(t.element))]
	if t.description != "":
		text += "\n[color=#%s]%s[/color]" % [COLOR_DIM.to_html(false), t.description]
	var action := ""
	var color := COLOR_DIM
	match c.state:
		TowerCard.State.READY:
			action = "Clic ou touche %d : choisir, puis clic sur une case" % c.key
		TowerCard.State.TOO_EXPENSIVE:
			action = "Pas assez d'or : il en faut %d" % t.cost
			color = COLOR_LIVES
		TowerCard.State.UNLOCKABLE:
			action = "Clic : débloquer %s (1 stigmate)" % Element.display_name(t.element)
			color = COLOR_STIGMA
		TowerCard.State.LOCKED:
			action = "Verrouillée : tue tous les élites d'une vague pour gagner un stigmate"
	return text + "\n[color=#%s]%s[/color]" % [color.to_html(false), action]


func set_build_selection(index: int) -> void:
	for i in _cards.size():
		_cards[i].chosen = i == index


# --- Mises à jour appelées par Main ------------------------------------------------------------

## `unlocked[i]` : la tour i est disponible (corruption débloquée).
func set_gold(gold: int, _towers_unused: Array[TowerData], unlocked: Array[bool]) -> void:
	_gold = gold
	_unlocked = unlocked
	_gold_label.text = str(gold)
	_update_cards()


## Stigmates restants et corruptions débloquées (Element.Type -> true).
func set_elements(essences: int, owned: Dictionary, can_buy: bool) -> void:
	_essences = essences
	_can_buy = can_buy and owned.size() < Element.ALL.size()
	_stigma_label.text = str(essences)
	var tint := COLOR_STIGMA if essences > 0 else COLOR_DIM.darkened(0.2)
	_stigma_label.add_theme_color_override("font_color", tint)
	_stigma_icon.color = tint
	_stigma_icon.queue_redraw()
	_update_cards()


func set_lives(lives: int) -> void:
	_lives_label.text = str(lives)


## `spawning` : la vague `number` est en train d'apparaître ; sinon `number` est la prochaine,
## lancée automatiquement dans `seconds_left` secondes (ou plus tôt, contre `early_bonus` or).
func set_wave(number: int, total: int, _preview: String, spawning: bool, seconds_left: float, early_bonus: int) -> void:
	if spawning:
		_wave_label.text = "Vague %d / %d" % [number, total]
		_start_button.text = "Vague en cours"
		_next_title.text = "Prochaine : vague %d · après celle-ci" % (number + 1) if number < total else "Dernière vague en cours"
	elif number <= total:
		_wave_label.text = "Vague %d / %d" % [number - 1, total] if number > 1 else "Préparation"
		_start_button.text = "Lancer la %d  +%d or  [Espace]" % [number, early_bonus]
		_next_title.text = "Prochaine : vague %d · dans %d s" % [number, ceili(seconds_left)]
	else:
		_wave_label.text = "Vague %d / %d" % [total, total]
		_start_button.text = "Dernière vague"
		_next_title.text = "Plus de vague à venir"
	_start_button.disabled = spawning or number > total


## Toutes les vagues de la partie : liste de dictionnaires (voir `Main._upcoming_waves`).
## La frise les montre toutes ; le cadre « Prochaine » détaille la première pas encore lancée.
func set_upcoming(waves: Array) -> void:
	if waves == _last_upcoming:
		return
	_last_upcoming = waves.duplicate(true)
	_strip.set_waves(waves)
	for c in _next_box.get_children():
		c.queue_free()
	var next: Dictionary = {}
	for w in waves:
		if w.state == "upcoming":
			next = w
			break
	if next.is_empty():
		return
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	_next_box.add_child(line)
	var shape := EnemyShape.new()
	shape.shape = next.shape
	shape.color = COLOR_TEXT
	shape.custom_minimum_size = Vector2(14, 14)
	shape.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(shape)
	var name := _label(line, "%d × %s" % [next.count, next.enemy_name], 15, COLOR_TEXT)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.clip_text = true
	line.add_child(_pill(next.kind, next.kind_color))
	if next.flying:
		_label(line, "vole", 11, COLOR_DIM)
	if next.boss:
		_label(_next_box, "Boss : %d vies perdues s'il passe" % next.lives_cost, 12, COLOR_LIVES)
	if next.elite:
		_add_elite_choice(_next_box, next)
	if next.stigma:
		_label(_next_box, "Vaincre la vague : +1 stigmate", 11, COLOR_STIGMA)


## Élites de la prochaine vague : 6 pastilles pour choisir leur corruption, et le stigmate promis.
func _add_elite_choice(parent: Control, w: Dictionary) -> void:
	var chosen: Element.Type = w.elite_choice
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 3)
	parent.add_child(line)
	line.add_child(HudIcon.make(HudIcon.Shape.CROWN, COLOR_GOLD, 12))
	_label(line, "%d élite%s%s" % [w.elite_count, "s" if w.elite_count > 1 else "", " :" if w.choosable else ""], 12, COLOR_TEXT)
	if w.choosable:
		for element in Element.ALL:
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(18, 16)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var col := Element.color(element)
			var selected: bool = element == chosen
			b.add_theme_stylebox_override("normal", _style(col if selected else col.darkened(0.55), Color.WHITE if selected else col.darkened(0.2), 3))
			b.add_theme_stylebox_override("hover", _style(col, Color.WHITE, 3))
			b.add_theme_stylebox_override("pressed", _style(col, Color.WHITE, 3))
			b.tooltip_text = "Élites de %s : les tuer tous donne un stigmate de %s" % [Element.display_name(element), Element.display_name(element)]
			var index: int = w.index
			b.pressed.connect(func() -> void: elite_chosen.emit(index, element))
			line.add_child(b)
	var hint := "Tous tués : stigmate de %s" % Element.display_name(chosen) if chosen != Element.Type.NONE else "Choisis leur corruption (sinon hasard)"
	_label(parent, hint, 11, Element.color(chosen) if chosen != Element.Type.NONE else COLOR_DIM)


## Affiche le volume général (0 à 1).
func set_volume(value: float) -> void:
	_volume_button.text = "Son %d %%" % roundi(value * 100.0) if value > 0.0 else "Muet"


func set_speed(multiplier: float) -> void:
	_speed_button.text = "×%d  F" % int(multiplier)


# --- Bulle de survol ----------------------------------------------------------------------------

## Détail de ce qu'on survole sur la carte (texte BBCode), affiché dans la bulle près de la souris.
## Vide : pas de bulle.
func set_info(text: String) -> void:
	_map_info = text
	if _hovered_card < 0:
		_show_tooltip(text, COLOR_LINE.lightened(0.3))


func _show_tooltip(text: String, border: Color) -> void:
	_tooltip_label.text = text
	_tooltip.add_theme_stylebox_override("panel", _style(Color(0.05, 0.047, 0.043, 0.96), border, 5))
	_tooltip.visible = text != ""
	if _tooltip.visible:
		_tooltip.reset_size()
		_place_tooltip()


## Bulle d'une carte : au-dessus de la carte. Bulle de la carte du jeu : à côté de la souris, dans la zone de jeu.
func _place_tooltip() -> void:
	_tooltip.reset_size()
	var s := _tooltip.size
	var pos: Vector2
	if _hovered_card >= 0:
		var r := _cards[_hovered_card].get_global_rect()
		pos = Vector2(r.get_center().x - s.x / 2.0, r.position.y - s.y - 8.0)
	else:
		var area := play_area()
		pos = _tooltip.get_viewport().get_mouse_position() + Vector2(18, 18)
		if pos.x + s.x > area.end.x:
			pos.x -= s.x + 36.0
		if pos.y + s.y > area.end.y:
			pos.y -= s.y + 36.0
	pos.x = clampf(pos.x, 4.0, 1276.0 - s.x)
	pos.y = clampf(pos.y, 4.0, 716.0 - s.y)
	_tooltip.position = pos


func is_tooltip_visible() -> bool:
	return _tooltip.visible


## Fiche d'une tour (BBCode), pour la bulle de survol d'une tour posée.
static func tower_info(t: TowerData) -> String:
	var text := "[b][color=#%s]%s[/color][/b]\n%s" % [Element.color(t.element).to_html(false), t.display_name, t.description]
	if t.branches.size() >= 2:
		text += "\nBranches : %s / %s" % [t.branches[0].display_name, t.branches[1].display_name]
	return text


# --- Aide, tour choisie, annonces --------------------------------------------------------------

func toggle_help() -> void:
	_help_panel.visible = not _help_panel.visible


func is_help_visible() -> bool:
	return _help_panel.visible


func show_selection(tower: Tower) -> void:
	var has := tower != null
	_selection_box.visible = has
	_selection_empty.visible = not has
	if not has:
		return
	var d := tower.data
	_selection_icon.data = d
	_selection_icon.level = tower.level - 1 if tower.is_upgrading() else tower.level
	_selection_icon.branch = tower.chosen_branch()
	_selection_icon.queue_redraw()
	_selection_title.text = d.display_name
	_selection_title.add_theme_color_override("font_color", Element.color(d.element).lerp(COLOR_TEXT, 0.35))
	var progress := roundi(tower.build_progress * 100.0)
	var sub := "niveau %d" % tower.level
	if tower.chosen_branch():
		sub += " · " + tower.chosen_branch().display_name
	if tower.is_upgrading():
		sub = "amélioration → niv. %d : %d %%" % [tower.level, progress]
	elif not tower.is_built():
		sub = "chantier : %d %%" % progress
	_selection_sub.text = sub
	var stats: Array = [
		["Dégâts", "%.0f" % tower.damage()],
		["Cadence", "%s / s" % _decimal(snappedf(tower.fire_rate(), 0.1))],
		["Portée", "%s cases" % _decimal(snappedf(tower.attack_range() / 40.0, 0.1))],
	]
	if tower.splash_radius() > 0.0:
		stats.append(["Zone", "%.0f px" % tower.splash_radius()])
	if tower.chain_count() > 0:
		stats.append(["Rebonds", str(tower.chain_count())])
	if tower.slow_factor() < 1.0:
		stats.append(["Ralentit", "%d %% · %s s" % [roundi((1.0 - tower.slow_factor()) * 100.0), _decimal(d.slow_duration)]])
	if d.poison_dps > 0.0:
		stats.append(["Poison", "%.0f / s · %s s" % [tower.poison_dps(), _decimal(d.poison_duration)]])
	if tower.terrain != Element.Type.NONE:
		var m := tower.terrain_multiplier()
		var effect := "sans effet" if is_equal_approx(m, 1.0) else "%+d %%" % roundi((m - 1.0) * 100.0)
		stats.append(["Terre de %s" % Element.display_name(tower.terrain), effect])
	for i in STAT_ROWS:
		var shown := i < stats.size()
		_stat_names[i].visible = shown
		_stat_values[i].visible = shown
		if shown:
			_stat_names[i].text = stats[i][0]
			_stat_values[i].text = stats[i][1]
	_upgrade_button_alt.visible = false
	_upgrade_button.tooltip_text = ""
	_upgrade_blocked = false
	if not tower.is_built():
		_upgrade_button.text = "En chantier"
		_upgrade_blocked = true
	elif not tower.can_upgrade():
		_upgrade_button.text = "Niveau max"
		_upgrade_blocked = true
	elif tower.needs_branch_choice():
		# Niveau 1 : choisir une des deux branches de l'arbre
		var branches := d.branches
		_upgrade_button.text = "U · %s\n%d or" % [branches[0].display_name, tower.upgrade_cost()]
		_upgrade_button.tooltip_text = branches[0].description
		if branches.size() > 1:
			_upgrade_button_alt.visible = true
			_upgrade_button_alt.text = "I · %s\n%d or" % [branches[1].display_name, tower.upgrade_cost()]
			_upgrade_button_alt.tooltip_text = branches[1].description
	else:
		var b := tower.chosen_branch()
		_upgrade_button.text = "U · %s niv. %d\n%d or" % [b.display_name if b else "Améliorer", tower.level + 1, tower.upgrade_cost()]
		_upgrade_button.tooltip_text = b.description if b else ""
	_upgrade_button.disabled = _upgrade_blocked
	_upgrade_button_alt.disabled = false
	_sell_button.text = ("Vendre +%d or  [V]" if tower.is_built() or tower.is_upgrading() else "Annuler +%d or  [V]") % tower.sell_value()


func set_upgrade_affordable(affordable: bool) -> void:
	if not _upgrade_blocked:
		_upgrade_button.disabled = not affordable
		_upgrade_button_alt.disabled = not affordable


## Texte qui s'affiche quelques secondes en haut de la zone de jeu, puis s'efface.
func announce(text: String, seconds: float = 5.0) -> void:
	_announce_label.text = text
	_announce_label.visible = true
	_announce_label.modulate.a = 1.0
	if _announce_tween:
		_announce_tween.kill()
	_announce_tween = create_tween()
	_announce_tween.tween_interval(seconds)
	_announce_tween.tween_property(_announce_label, "modulate:a", 0.0, 1.0)
	_announce_tween.tween_callback(func() -> void: _announce_label.visible = false)


## Bord de la zone de jeu qui rougit un instant (vie perdue).
func flash_damage() -> void:
	_damage_flash.modulate.a = 1.0
	if _damage_tween:
		_damage_tween.kill()
	_damage_tween = create_tween()
	_damage_tween.tween_property(_damage_flash, "modulate:a", 0.0, 0.45).set_ease(Tween.EASE_OUT)


func is_damage_flash_visible() -> bool:
	return _damage_flash.modulate.a > 0.0


func announcement() -> String:
	return _announce_label.text if _announce_label.visible else ""


func show_message(text: String) -> void:
	_message_label.text = text
	_message_panel.visible = text != ""
