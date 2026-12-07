extends "res://src/rest/rest_board.gd"
## Scratch ticket board: buy a ticket, tap its six silver cells (or scratch them all at once).
## Three of the same picture wins that picture's prize. The first ticket on the floor is free.

const TICKET_AT := Vector2(110, 44)
const PX := 4.0
const CELL := Vector2(120, 104)
const PICTURE := Vector2(72, 72)

var ticket := {}
var price := 0
var free_available := false
## Optional fixed ticket for mock-ups and tests ({"cells": [...], ...}).
var stacked := {}

var _ticket_root: Control
var _pictures: Array[TextureRect] = []
var _covers: Array[TextureRect] = []
var _revealed: Array[bool] = []
var _symbols: Array[Texture2D] = []


func game_id() -> String:
	return "scratch"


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
	size = BOARD_SIZE
	for name in ["chip", "potion", "key", "crown"]:
		_symbols.append(RestUI.tex("sym_" + name))
	_ticket_root = Control.new()
	_ticket_root.position = TICKET_AT
	_ticket_root.size = Vector2(150, 84) * PX
	_ticket_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ticket_root)
	RestUI.picture(_ticket_root, RestUI.tex("scratch_ticket"), Vector2.ZERO, Vector2(150, 84) * PX)
	var title := RestUI.label(_ticket_root, 26, RestUI.COLOR_GOLD, "영혼 복권")
	title.position = Vector2(0, 14)
	title.size = Vector2(600, 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in ScratchTicket.CELLS:
		var at := Vector2(16 + (i % 3) * 40, 21 + floori(i / 3.0) * 28) * PX
		var picture := RestUI.picture(_ticket_root, _symbols[0], at + (CELL - PICTURE) * 0.5, PICTURE)
		picture.visible = false
		_pictures.append(picture)
		var cover := RestUI.picture(_ticket_root, RestUI.tex("scratch_cover"), at, CELL)
		cover.pivot_offset = CELL * 0.5
		cover.mouse_filter = Control.MOUSE_FILTER_STOP
		cover.gui_input.connect(_on_cover_input.bind(i))
		_covers.append(cover)
		_revealed.append(false)
	_build_prizes()
	_set_idle()


func _build_prizes() -> void:
	var column := VBoxContainer.new()
	column.position = Vector2(770, 70)
	column.add_theme_constant_override("separation", 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	RestUI.label(column, 14, RestUI.COLOR_MUTED, "같은 그림 셋")
	for k in range(ScratchTicket.PRIZES.size() - 1, -1, -1):
		var prize: Dictionary = ScratchTicket.PRIZES[k]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(row)
		var icon := TextureRect.new()
		icon.texture = _symbols[prize["symbol"]]
		icon.custom_minimum_size = Vector2(48, 48)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
		var mult := RestUI.label(row, 20, RestUI.COLOR_GOLD, "×%d" % prize["mult"])
		mult.custom_minimum_size = Vector2(70, 48)
		mult.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


## No ticket in hand: a dim, covered ticket waits on the counter.
func _set_idle() -> void:
	for i in _covers.size():
		_covers[i].modulate = Color(1, 1, 1, 1)
		_covers[i].scale = Vector2.ONE
		_pictures[i].visible = false
		_revealed[i] = false
	_ticket_root.modulate = Color(0.62, 0.6, 0.64)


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
	for i in ScratchTicket.CELLS:
		_pictures[i].texture = _symbols[ticket["cells"][i]]
	sound.emit("deal")
	_ticket_root.position = TICKET_AT + Vector2(0, 40)
	_ticket_root.modulate = Color(1, 1, 1, 0)
	var tween := create_tween()
	tween.tween_property(_ticket_root, "position", TICKET_AT, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_ticket_root, "modulate", Color.WHITE, 0.2)
	actions_changed.emit()


func _on_cover_input(event: InputEvent, i: int) -> void:
	var tapped: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0)
	if tapped and not ticket.is_empty() and not _revealed[i]:
		_scratch(i, 0.0)


func scratch_cell(i: int) -> void:
	if not ticket.is_empty() and not _revealed[i]:
		_scratch(i, 0.0)


func _scratch(i: int, delay: float) -> void:
	_revealed[i] = true
	_pictures[i].visible = true
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(func() -> void: sound.emit("flip"))
	tween.tween_property(_covers[i], "scale", Vector2(1.06, 0.9), 0.08)
	tween.tween_property(_covers[i], "modulate:a", 0.0, 0.18)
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
				var pulse := create_tween().set_loops(3)
				pulse.tween_property(_pictures[k], "modulate", Color(1.6, 1.45, 1.0), 0.15)
				pulse.tween_property(_pictures[k], "modulate", Color.WHITE, 0.2)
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
