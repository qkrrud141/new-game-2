extends "res://src/rest/rest_board.gd"
## Big/small dice board: the 소 zone on the left, 대 on the right, the cup and dice in the middle.

const CENTRE := Vector2(500, 214)
const DIE := Vector2(78, 78)
const CUP := Vector2(208, 224)
const DIE_SPOTS := [Vector2(-92, -74), Vector2(14, -74), Vector2(-39, 12)]
const SHAKE_TIME := 0.9

var dice: Array[int] = [2, 3, 5]
var side := -1
## Optional fixed roll for mock-ups and tests.
var stacked: Array[int] = []

var _zones: Array[Button] = []
var _dice_rects: Array[TextureRect] = []
var _cup: TextureRect
var _total_label: Label
var _faces: Array[Texture2D] = []
var _bet := 0


func game_id() -> String:
	return "dice"


func rules() -> Array:
	return [
		"주사위 셋의 합이 4~10이면 소, 11~17이면 대.",
		"맞히면 판돈의 두 배를 돌려받는다.",
		"같은 눈 셋이 나오면 어느 쪽이든 진다.",
	]


func actions() -> Array:
	return [
		{"id": "small", "text": "소에 걸기", "variant": "green"},
		{"id": "big", "text": "대에 걸기", "variant": "red"},
	]


func _ready() -> void:
	size = BOARD_SIZE
	for face in range(1, 7):
		_faces.append(RestUI.tex("die_%d" % face))
	var felt := Panel.new()
	felt.position = Vector2(0, 10)
	felt.size = Vector2(1000, 420)
	felt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	felt.add_theme_stylebox_override("panel", RestUI.flat(Color("17432d"), Color("9c7130"), 3, 26))
	add_child(felt)
	var plate := Panel.new()
	plate.position = CENTRE - Vector2(170, 150)
	plate.size = Vector2(340, 300)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", RestUI.flat(Color("1f5a3c"), Color("d6a447"), 2, 150))
	add_child(plate)
	for i in 2:
		var zone := Button.new()
		zone.focus_mode = Control.FOCUS_NONE
		zone.position = Vector2(36 if i == 0 else 684, 70)
		zone.size = Vector2(280, 300)
		zone.pressed.connect(func() -> void: request_action.emit("small" if i == 0 else "big"))
		add_child(zone)
		_zones.append(zone)
		var big := RestUI.label(zone, 64, RestUI.COLOR_GOLD, BigSmall.SIDE_NAMES[i])
		big.position = Vector2(0, 70)
		big.size = Vector2(280, 90)
		big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var span := RestUI.label(zone, 22, RestUI.COLOR_TEXT, "4 ~ 10" if i == 0 else "11 ~ 17")
		span.position = Vector2(0, 166)
		span.size = Vector2(280, 30)
		span.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var pays := RestUI.label(zone, 17, RestUI.COLOR_MUTED, "×%d" % BigSmall.PAYS)
		pays.position = Vector2(0, 200)
		pays.size = Vector2(280, 26)
		pays.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in 3:
		var rect := RestUI.picture(self, _faces[dice[i] - 1], CENTRE + DIE_SPOTS[i], DIE)
		rect.visible = false
		_dice_rects.append(rect)
	_total_label = RestUI.outlined(RestUI.label(self, 24, RestUI.COLOR_TEXT, ""), 6)
	_total_label.position = CENTRE + Vector2(-150, 98)
	_total_label.size = Vector2(300, 34)
	_total_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cup = RestUI.picture(self, RestUI.tex("dice_cup"), _cup_home(), CUP)
	_cup.pivot_offset = Vector2(CUP.x * 0.5, CUP.y)
	_style_zones()


func _cup_home() -> Vector2:
	return CENTRE - Vector2(CUP.x * 0.5, CUP.y * 0.5 - 8)


func _style_zones(winner: int = -2) -> void:
	for i in _zones.size():
		var chosen := i == side
		var won := i == winner
		var border := RestUI.COLOR_GOLD if (chosen or won) else Color("9c7130", 0.55)
		var bg := Color(0.12, 0.3, 0.2, 0.9) if won else Color(0.07, 0.2, 0.13, 0.85)
		var box := RestUI.flat(bg, border, 3 if chosen else 2, 18)
		for key in ["normal", "hover", "pressed", "disabled", "focus"]:
			_zones[i].add_theme_stylebox_override(key, box)


func act(bet: int, action: String) -> void:
	busy = true
	_bet = bet
	side = BigSmall.Side.SMALL if action == "small" else BigSmall.Side.BIG
	_style_zones()
	_total_label.text = ""
	actions_changed.emit()
	var roll: Array[int] = stacked.duplicate() if stacked.size() == 3 else BigSmall.roll(rng)
	stacked.clear()
	dice = roll
	# Cup comes down over the dice, shakes, then lifts.
	var tween := create_tween()
	tween.tween_property(_cup, "position", _cup_home(), 0.2)
	tween.parallel().tween_property(_cup, "modulate:a", 1.0, 0.2)
	tween.tween_callback(func() -> void:
		for i in 3:
			_dice_rects[i].texture = _faces[roll[i] - 1]
			_dice_rects[i].visible = false
		sound.emit("knock"))
	for k in 6:
		tween.tween_property(_cup, "rotation", 0.12 if k % 2 == 0 else -0.12, SHAKE_TIME / 6.0)
	tween.tween_property(_cup, "rotation", 0.0, 0.08)
	tween.tween_interval(0.25)
	tween.tween_callback(func() -> void:
		for rect in _dice_rects:
			rect.visible = true)
	tween.tween_property(_cup, "position", _cup_home() + Vector2(0, -150), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_cup, "modulate:a", 0.0, 0.35)
	tween.tween_callback(_reveal)


func _reveal() -> void:
	busy = false
	var out := BigSmall.outcome(dice)
	var total := BigSmall.total(dice)
	var line: String
	if out < 0:
		line = "같은 눈 셋! 집이 가져간다"
		_total_label.text = "합 %d · 같은 눈 셋" % total
	else:
		_total_label.text = "합 %d · %s" % [total, BigSmall.SIDE_NAMES[out]]
		line = "%s 적중!" % BigSmall.SIDE_NAMES[out] if out == side else "빗나감"
	_style_zones(out)
	sound.emit("flip")
	finished.emit(BigSmall.payout(side, dice, _bet), line)
	actions_changed.emit()
