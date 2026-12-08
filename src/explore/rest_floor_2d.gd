extends "res://src/explore/floor_2d.gd"
## Floor 5, the rest floor: the same walkable 2D floor, but instead of two monster tables
## there are four game booths run by the house. Walk up to one (or tap it) to play; the
## stairs are open from the start. Booth art comes from tools/make_floor5_art.py.

## Booth centres in game px; must match BOOTHS in tools/make_floor5_art.py (the rugs).
const BOOTHS := {
	"horse": Vector2(84, 72),
	"slots": Vector2(236, 72),
	"dice": Vector2(84, 128),
	"scratch": Vector2(236, 128),
}
const BOOTH_ART := {"horse": "booth_race", "slots": "booth_slots", "dice": "booth_dice", "scratch": "booth_lottery"}
## A host stands behind every booth except the machines.
const HOSTED := ["horse", "dice", "scratch"]

var booths := {}


func _build_tables() -> void:
	var glow := _light_texture()
	var body := StaticBody2D.new()
	_world.add_child(body)
	for id in BOOTHS:
		var center: Vector2 = BOOTHS[id]
		booths[id] = center
		var texture := _tex(BOOTH_ART[id])
		var w := float(texture.get_width())
		if HOSTED.has(id):
			var host := Node2D.new()
			host.position = center + Vector2(0, -8)
			_world.add_child(host)
			host.add_child(_sprite(_tex("dealer")))
		var booth := Node2D.new()
		booth.position = center + Vector2(0, 14)
		_world.add_child(booth)
		booth.add_child(_sprite(texture))
		var lamp := PointLight2D.new()
		lamp.texture = glow
		lamp.texture_scale = 0.7
		lamp.color = Color(1.0, 0.8, 0.95) if id == "slots" else Color(1.0, 0.86, 0.6)
		lamp.energy = 1.0
		lamp.position = center + Vector2(0, -2)
		_world.add_child(lamp)
		_add_box(body, Rect2(center.x - w * 0.5, center.y - 6, w, 18))


func _build_props() -> void:
	var body := StaticBody2D.new()
	_world.add_child(body)
	for spot in [Vector2(28, 52), Vector2(30, 152)]:
		_prop("barrel", spot)
		_add_box(body, Rect2(spot.x - 7, spot.y - 6, 14, 6))
	for spot in [Vector2(290, 152), Vector2(276, 152)]:
		_prop("crate", spot)
		_add_box(body, Rect2(spot.x - 8, spot.y - 7, 16, 7))


func _build_hud() -> void:
	super()
	# The base floor walks to, and sits at, `tables`; the booths take their place.
	tables = booths.duplicate()
	var root: Control = _hint_label.get_parent()
	for id in booths:
		var plate := _label(root, 16, COLOR_TEXT)
		plate.text = RestFloor.GAME_NAMES[id]
		plate.add_theme_constant_override("outline_size", 6)
		plate.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plate.size = Vector2(240, 24)
		plate.position = (booths[id] + Vector2(0, 15)) * PX - Vector2(120, 0)
	_hint_label.text = "바닥을 탭하면 걸어가고, 부스를 탭하면 앉아요" + ("" if Game.touch_ui else "  ·  키보드: WASD·방향키, E")


func _sit_spot(id: String) -> Vector2:
	return tables[id] + Vector2(0, 24)


func _table_hit_rect(id: String) -> Rect2:
	var center: Vector2 = tables[id]
	return Rect2(center.x - 32, center.y - 22, 64, 48)


func _update_prompt() -> void:
	if near_table == "" or not booths.has(near_table):
		super()
		return
	_prompt_label.text = "탭 또는 E: %s · 한 판 %d~%d칩" % [RestFloor.GAME_NAMES[near_table], RestFloor.BET_MIN, RestFloor.BET_CAP]
	_prompt_panel.visible = true
	_prompt_panel.reset_size()
	var screen: Vector2 = (booths[near_table] + Vector2(0, -24)) * PX
	_prompt_panel.position = Vector2(clampf(screen.x - _prompt_panel.size.x * 0.5, 12, 1268 - _prompt_panel.size.x), clampf(screen.y - _prompt_panel.size.y, 90, 640))


func _interact() -> void:
	if near_table != "" and booths.has(near_table):
		Game.enter_rest_game(near_table, player.position)
		return
	super()
