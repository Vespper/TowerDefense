extends SceneTree
## Planche de toutes les tours : niveau 1, puis branche A aux niveaux 2 et 3, puis branche B aux niveaux 2 et 3.
## Pas un test automatique : sert à vérifier le dessin (TowerLook). Fenêtre nécessaire (pas en headless).
## Lancer : "$GODOT" --path . -s res://tests/tower_gallery.gd -- out=<fichier.png> [zoom=2]

const COLUMNS := ["niv. 1", "A niv. 2", "A niv. 3", "B niv. 2", "B niv. 3"]

var _out: String = "user://tower_gallery.png"
var _zoom: float = 2.0
var _frames: int = 0


class Sheet extends Node2D:
	var towers: Array[TowerData] = []
	var zoom: float = 2.0

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var cell := 52.0 * zoom
		var left := 150.0
		draw_rect(Rect2(0, 0, 2000, 2000), Color(0.11, 0.11, 0.12))
		for c in COLUMNS.size():
			draw_string(font, Vector2(left + c * cell, 24), COLUMNS[c], HORIZONTAL_ALIGNMENT_CENTER, cell, 14, Color(0.8, 0.78, 0.7))
		for r in towers.size():
			var t := towers[r]
			var y := 40.0 + r * cell
			draw_string(font, Vector2(10, y + cell / 2.0 + 5), t.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Element.color(t.element))
			var combos := [[1, null], [2, 0], [3, 0], [2, 1], [3, 1]]
			for c in combos.size():
				var level: int = combos[c][0]
				var b: TowerBranch = null
				if combos[c][1] != null and combos[c][1] < t.branches.size():
					b = t.branches[combos[c][1]]
				var center := Vector2(left + c * cell + cell / 2.0, y + cell / 2.0)
				TowerLook.draw_icon(self, t, center, 34.0 * zoom, level, b)
				if b != null and level == 2:
					draw_string(font, Vector2(left + c * cell, y + cell - 2), b.display_name, HORIZONTAL_ALIGNMENT_CENTER, cell, 11, Color(0.7, 0.68, 0.62))


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.trim_prefix("out=")
		elif arg.begins_with("zoom="):
			_zoom = float(arg.trim_prefix("zoom="))
	var sheet := Sheet.new()
	sheet.zoom = _zoom
	for f in DirAccess.get_files_at("res://data/towers"):
		if f.ends_with(".tres"):
			sheet.towers.append(load("res://data/towers/" + f))
	root.add_child(sheet)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 3:
		return false
	var err := root.get_texture().get_image().save_png(_out)
	print("Résultat : planche %s (%s)" % [_out, error_string(err)])
	return true
