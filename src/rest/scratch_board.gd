extends "res://src/rest/rest_board.gd"
## Scratch ticket board: a ticket lies on the felt; buy one, tap its six silver cells (or
## scratch them all). Three of the same picture wins that picture's prize. The first ticket on
## the floor is free. The ticket and cells are 3D planes; taps are hit-tested on screen.

const TABLE_Z := -0.3
const CARD := Vector2(0.5, 0.28)
## Ticket art is 150x84 px; 1 px in metres.
const S := 0.5 / 150.0
const CELL := Vector2(30, 26) * S
const PICTURE := 18.0 * S

var ticket := {}
var price := 0
var free_available := false
## Optional fixed ticket for mock-ups and tests ({"cells": [...], ...}).
var stacked := {}

var _card: Node3D
var _card_parts: Array[MeshInstance3D] = []
var _pictures: Array[MeshInstance3D] = []
var _covers: Array[MeshInstance3D] = []
var _revealed: Array[bool] = []
var _symbols: Array[Texture2D] = []


func game_id() -> String:
	return "scratch"


func camera_pose() -> Array:
	return [Vector3(0, 1.36, 0.3), Vector3(0, 0.8, -0.3)]


func lamp_at() -> Vector3:
	return Vector3(0, 2.2, -0.25)


func rules() -> Array:
	return [
		"한 장을 사서 은박 칸 여섯 개를 긁는다.",
		"같은 그림 셋이 나오면 그 그림의 상금. (×1 ~ ×10)",
		"이 층의 첫 장은 공짜다. (1칩짜리)",
	]


func actions() -> Array:
	if ticket.is_empty():
		return [{"id": "buy", "text": "공짜 한 장" if free_available else "한 장 사기", "variant": "soul" if free_available else "brass"}]
	return [{"id": "reveal", "text": "모두 긁기", "variant": "dark"}]


func cost(bet: int, action: String) -> int:
	if action != "buy":
		return 0
	return 0 if free_available else bet


func locked() -> bool:
	return busy or not ticket.is_empty()


func _ready() -> void:
	for name in ["chip", "potion", "key", "crown"]:
		_symbols.append(RestUI.tex("sym_" + name))
	world.round_table(TABLE_Z, 1.05)
	var v := world.view
	world.candles(Vector3(-0.55, TABLE_Y, TABLE_Z - 0.3))

	_card = Node3D.new()
	_card.position = _card_home()
	v.add_child(_card)
	var base := RestWorld.decal(RestUI.tex("scratch_ticket"), CARD, Vector3(0, 0.002, 0))
	_card.add_child(base)
	_card_parts.append(base)
	for i in ScratchTicket.CELLS:
		var center := _cell_local(i)
		var picture := RestWorld.decal(_symbols[0], Vector2(PICTURE, PICTURE), center + Vector3(0, 0.004, 0))
		picture.visible = false
		_card.add_child(picture)
		_pictures.append(picture)
		var cover := RestWorld.decal(RestUI.tex("scratch_cover"), CELL, center + Vector3(0, 0.006, 0))
		(cover.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		(cover.material_override as StandardMaterial3D).metallic = 0.6
		(cover.material_override as StandardMaterial3D).roughness = 0.35
		_card.add_child(cover)
		_covers.append(cover)
		_card_parts.append(cover)
		_revealed.append(false)
	_build_prizes()
	_set_idle()


func _card_home() -> Vector3:
	return Vector3(0, TABLE_Y, TABLE_Z)


func _cell_local(i: int) -> Vector3:
	var px := Vector2(31 + (i % 3) * 40, 34 + floori(i / 3.0) * 28)
	return Vector3((px.x - 75) * S, 0, (px.y - 42) * S)


func _build_prizes() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", RestUI.skin("panel_dark", 12))
	panel.position = Vector2(1060, 170)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)
	RestUI.label(column, 14, RestUI.COLOR_MUTED, "같은 그림 셋")
	for k in range(ScratchTicket.PRIZES.size() - 1, -1, -1):
		var prize: Dictionary = ScratchTicket.PRIZES[k]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		column.add_child(row)
		var icon := TextureRect.new()
		icon.texture = _symbols[prize["symbol"]]
		icon.custom_minimum_size = Vector2(40, 40)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(icon)
		var mult := RestUI.label(row, 19, RestUI.COLOR_GOLD, "×%d" % prize["mult"])
		mult.custom_minimum_size = Vector2(60, 40)
		mult.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _tint(color: Color) -> void:
	for part in _card_parts:
		var m := part.material_override as StandardMaterial3D
		m.albedo_color = Color(color, m.albedo_color.a)


## No ticket in hand: a dim, covered ticket waits on the felt.
func _set_idle() -> void:
	for i in _covers.size():
		_covers[i].visible = true
		_covers[i].scale = Vector3.ONE
		(_covers[i].material_override as StandardMaterial3D).albedo_color.a = 1.0
		_pictures[i].visible = false
		_pictures[i].scale = Vector3.ONE
		_revealed[i] = false
	_tint(Color(0.55, 0.52, 0.58))


func act(bet: int, action: String) -> void:
	if action == "reveal":
		for i in _covers.size():
			if not _revealed[i]:
				_scratch(i, i * 0.08)
		return
	price = 1 if free_available else bet
	free_available = false
	ticket = stacked if not stacked.is_empty() else ScratchTicket.make(rng)
	stacked = {}
	_set_idle()
	_tint(Color.WHITE)
	for i in ScratchTicket.CELLS:
		(_pictures[i].material_override as StandardMaterial3D).albedo_texture = _symbols[ticket["cells"][i]]
	sound.emit("deal")
	_card.position = _card_home() + Vector3(0, 0.12, 0.25)
	_card.rotation.y = 0.25
	var tween := create_tween()
	tween.tween_property(_card, "position", _card_home(), 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_card, "rotation:y", 0.0, 0.28)
	actions_changed.emit()


func _unhandled_input(event: InputEvent) -> void:
	var down: bool = _tapped(event) or (event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0)
	if not down or ticket.is_empty():
		return
	for i in _covers.size():
		if not _revealed[i] and screen_rect(_card.position + _cell_local(i), CELL * 0.5).has_point(event.position):
			_scratch(i, 0.0)


func scratch_cell(i: int) -> void:
	if not ticket.is_empty() and not _revealed[i]:
		_scratch(i, 0.0)


func _scratch(i: int, delay: float) -> void:
	_revealed[i] = true
	_pictures[i].visible = true
	var cover := _covers[i]
	var m := cover.material_override as StandardMaterial3D
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(func() -> void: sound.emit("flip"))
	tween.tween_property(cover, "scale", Vector3(1.08, 1, 0.75), 0.08)
	tween.tween_property(m, "albedo_color:a", 0.0, 0.18)
	tween.parallel().tween_property(cover, "scale", Vector3(1.0, 1, 0.1), 0.18)
	tween.tween_callback(func() -> void: cover.visible = false)
	if not _revealed.has(false):
		tween.tween_callback(_finish)


func _finish() -> void:
	if ticket.is_empty():
		return
	var symbol := ScratchTicket.winning_symbol(ticket["cells"])
	var won := ScratchTicket.payout(ticket, price)
	var names := ["영혼 칩", "물약", "열쇠", "왕관"]
	var line := "꽝"
	if symbol >= 0:
		line = "%s 셋! ×%d" % [names[symbol], ScratchTicket.mult_for(symbol)]
		for k in ScratchTicket.CELLS:
			if ticket["cells"][k] == symbol:
				var pop := create_tween().set_loops(3)
				pop.tween_property(_pictures[k], "scale", Vector3(1.25, 1, 1.25), 0.15)
				pop.tween_property(_pictures[k], "scale", Vector3.ONE, 0.2)
	else:
		for s in ScratchTicket.PICTURES:
			if ticket["cells"].count(s) == 2 and s >= 2:
				line = "꽝… %s 둘" % names[s]
	ticket = {}
	finished.emit(won, line)
	actions_changed.emit()


## Mock-up helper: scratch only the given cells.
func scratch_some(cells: Array) -> void:
	for i in cells:
		scratch_cell(i)
