extends "res://src/rest/rest_board.gd"
## Slot machine board: the cabinet with three reels on the left, the pay table on the right.

const CABINET_AT := Vector2(40, 20)
const PX := 4.0
const SYMBOL := 96.0
const ROW := 112.0
const REEL_SIZE := Vector2(144, 212)
const SPIN_TIME := 1.1
const STOP_GAP := 0.45

var reels: Array[int] = [0, 1, 2]
## Optional fixed result for mock-ups and tests.
var stacked: Array[int] = []

var _symbols: Array[Texture2D] = []
var _reel_views: Array[Control] = []
var _strips: Array = []
var _pos: Array[float] = []
var _bet := 0
var _stopped := 0


func game_id() -> String:
	return "slots"


func rules() -> Array:
	return [
		"판돈을 걸고 레버를 당긴다.",
		"가운데 줄에 같은 그림 셋이면 크게, 둘이면 조금 받는다.",
		"마왕의 눈 셋이면 ×20.",
	]


func actions() -> Array:
	return [{"id": "spin", "text": "돌리기", "variant": "brass"}]


func _ready() -> void:
	size = BOARD_SIZE
	for name in SlotMachine.SYMBOLS:
		_symbols.append(RestUI.tex("sym_" + name))
	RestUI.picture(self, RestUI.tex("slot_cabinet"), CABINET_AT, Vector2(160, 100) * PX)
	for i in 3:
		var view := Control.new()
		view.clip_contents = true
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.position = CABINET_AT + Vector2(18 + i * 40, 22) * PX
		view.size = REEL_SIZE
		add_child(view)
		view.draw.connect(_draw_reel.bind(i))
		_reel_views.append(view)
		_strips.append([(i + 4) % 5, reels[i], (i + 2) % 5])
		_pos.append(1.0)
	_build_paytable()


func _build_paytable() -> void:
	var column := VBoxContainer.new()
	column.position = Vector2(740, 34)
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(head)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(48, 0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(gap)
	for pair in [["같은 그림 셋", 90], ["둘", 80]]:
		var h := RestUI.label(head, 14, RestUI.COLOR_MUTED, pair[0])
		h.custom_minimum_size = Vector2(pair[1], 0)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for s in range(SlotMachine.SYMBOLS.size() - 1, -1, -1):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(row)
		var icon := TextureRect.new()
		icon.texture = _symbols[s]
		icon.custom_minimum_size = Vector2(48, 48)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
		var three := RestUI.label(row, 20, RestUI.COLOR_GOLD, "×%d" % SlotMachine.TRIPLE[s])
		three.custom_minimum_size = Vector2(90, 48)
		three.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		three.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var pair_text := "—" if SlotMachine.PAIR[s] == 0 else "×%d" % SlotMachine.PAIR[s]
		var two := RestUI.label(row, 18, RestUI.COLOR_TEXT, pair_text)
		two.custom_minimum_size = Vector2(80, 48)
		two.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		two.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _draw_reel(i: int) -> void:
	var view := _reel_views[i]
	var strip: Array = _strips[i]
	var c: float = _pos[i]
	var centre_y := REEL_SIZE.y * 0.5
	for k in range(int(floor(c)) - 1, int(floor(c)) + 3):
		if k < 0 or k >= strip.size():
			continue
		var y := centre_y + (k - c) * ROW
		var rect := Rect2(Vector2((REEL_SIZE.x - SYMBOL) * 0.5, y - SYMBOL * 0.5), Vector2(SYMBOL, SYMBOL))
		view.draw_texture_rect(_symbols[strip[k]], rect, false)
	# soft shading at the top and bottom of the window
	view.draw_rect(Rect2(0, 0, REEL_SIZE.x, 26), Color(0, 0, 0, 0.28))
	view.draw_rect(Rect2(0, REEL_SIZE.y - 26, REEL_SIZE.x, 26), Color(0, 0, 0, 0.28))


func act(bet: int, _action: String) -> void:
	busy = true
	_bet = bet
	_stopped = 0
	actions_changed.emit()
	var result: Array[int] = stacked.duplicate() if stacked.size() == 3 else SlotMachine.spin(rng)
	stacked.clear()
	sound.emit("deal")
	for i in 3:
		var old: Array = _strips[i]
		var centre: int = old[clampi(roundi(_pos[i]), 0, old.size() - 1)]
		var strip := [old[maxi(roundi(_pos[i]) - 1, 0)], centre]
		var length := 16 + i * 6
		for k in length:
			strip.append(SlotMachine.random_symbol(rng))
		strip.append(result[i])
		strip.append(SlotMachine.random_symbol(rng))
		_strips[i] = strip
		_pos[i] = 1.0
		_reel_views[i].modulate = Color.WHITE
		var tween := create_tween()
		tween.tween_method(_set_pos.bind(i), 1.0, float(strip.size() - 2), SPIN_TIME + i * STOP_GAP).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_callback(_reel_stopped.bind(result))
	reels = result


func _set_pos(value: float, i: int) -> void:
	_pos[i] = value
	_reel_views[i].queue_redraw()


func _reel_stopped(result: Array[int]) -> void:
	_stopped += 1
	sound.emit("tick")
	if _stopped < 3:
		return
	busy = false
	var mult := SlotMachine.multiplier(result)
	var line := "꽝"
	if mult > 0:
		var s := result[0] if result.count(result[0]) >= 2 else result[1]
		var count := result.count(s)
		line = "%s %s! ×%d" % [SlotMachine.NAMES[s], "셋" if count == 3 else "둘", mult]
		for i in 3:
			if result[i] == s:
				var pulse := create_tween().set_loops(3)
				pulse.tween_property(_reel_views[i], "modulate", Color(1.5, 1.4, 1.0), 0.15)
				pulse.tween_property(_reel_views[i], "modulate", Color.WHITE, 0.2)
	finished.emit(_bet * mult, line)
	actions_changed.emit()
