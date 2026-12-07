extends "res://src/rest/rest_board.gd"
## Horse race board: four lanes on the left to pick a steed, the track on the right.

const TRACK_AT := Vector2(210, 20)
const PX := 4.0
const LANE_TOP := 28.0
const LANE_STEP := 96.0
const LANE_H := 88.0
const HORSE_SIZE := Vector2(96, 64)
## Nose x (screen, board-local) at the gate and on the finish line.
const NOSE_START := 266.0
const NOSE_FINISH := 922.0
const STEP_TIME := 0.07

var selected := 0
var winner := -1
## Optional fixed finishing order for mock-ups and tests.
var stacked: Array[int] = []

var _lanes: Array[Button] = []
var _horses: Array[TextureRect] = []
var _frames: Array = []
var _tracks: Array = []
var _race_time := -1.0
var _bet := 0


func game_id() -> String:
	return "horse"


func rules() -> Array:
	return [
		"말 한 마리를 골라 판돈을 건다.",
		"그 말이 1등이면 배당만큼 돌려받는다. (×2 ~ ×10)",
		"배당이 클수록 잘 이기지 못한다.",
	]


func actions() -> Array:
	return [{"id": "go", "text": "출발!", "variant": "brass"}]


func _ready() -> void:
	size = BOARD_SIZE
	RestUI.picture(self, RestUI.tex("track"), TRACK_AT, Vector2(195, 100) * PX)
	for i in HorseRace.HORSES.size():
		_frames.append([RestUI.tex("steed_%d_0" % i), RestUI.tex("steed_%d_1" % i)])
		var lane := Button.new()
		lane.position = Vector2(0, LANE_TOP + i * LANE_STEP)
		lane.size = Vector2(196, LANE_H)
		lane.focus_mode = Control.FOCUS_NONE
		lane.pressed.connect(_select.bind(i))
		add_child(lane)
		_lanes.append(lane)
		var icon := RestUI.picture(lane, _frames[i][0], Vector2(8, 22), Vector2(72, 48))
		icon.name = "Icon"
		var horse: Dictionary = HorseRace.HORSES[i]
		var name_label := RestUI.label(lane, 20, RestUI.COLOR_TEXT, "%d  %s" % [i + 1, horse["name"]])
		name_label.position = Vector2(88, 14)
		var odds := RestUI.label(lane, 18, RestUI.COLOR_GOLD, "×%d" % horse["pays"])
		odds.position = Vector2(88, 44)
		var steed := RestUI.picture(self, _frames[i][0], Vector2.ZERO, HORSE_SIZE)
		_horses.append(steed)
	_place_at_gate()
	_select(0)


func _select(i: int) -> void:
	if busy:
		return
	selected = i
	for k in _lanes.size():
		var on := k == i
		var box := RestUI.flat(Color(0.16, 0.1, 0.08, 0.92) if on else Color(0.06, 0.045, 0.05, 0.78), RestUI.COLOR_GOLD if on else Color(0, 0, 0, 0), 2, 8)
		for key in ["normal", "hover", "pressed", "disabled", "focus"]:
			_lanes[k].add_theme_stylebox_override(key, box)
		_lanes[k].modulate = Color.WHITE if on else Color(1, 1, 1, 0.8)
	sound.emit("tick")


func _place_at_gate() -> void:
	for i in _horses.size():
		_horses[i].position = Vector2(NOSE_START - HORSE_SIZE.x + 4, _lane_y(i))
		_horses[i].modulate = Color.WHITE


func _lane_y(i: int) -> float:
	return TRACK_AT.y + (2 + i * 24) * PX + (LANE_H - HORSE_SIZE.y) * 0.5 - 6


func act(bet: int, _action: String) -> void:
	busy = true
	_bet = bet
	actions_changed.emit()
	var order: Array[int] = stacked.duplicate() if stacked.size() == HorseRace.HORSES.size() else HorseRace.finishing_order(rng)
	stacked.clear()
	winner = order[0]
	_tracks = HorseRace.tracks(order, rng)
	_place_at_gate()
	sound.emit("deal")
	_race_time = 0.0


func _process(delta: float) -> void:
	if _race_time < 0.0:
		return
	_race_time += delta
	var at := _race_time / STEP_TIME
	var k := int(at)
	var last := HorseRace.STEPS
	for i in _horses.size():
		var line: PackedFloat32Array = _tracks[i]
		var p: float = line[last] if k >= last else lerpf(line[k], line[k + 1], at - k)
		_horses[i].position.x = NOSE_START + p * (NOSE_FINISH - NOSE_START) - HORSE_SIZE.x + 4
		_horses[i].texture = _frames[i][(int(_race_time * 12.0) + i) % 2]
	if k >= last:
		_race_time = -1.0
		_finish()


func _finish() -> void:
	for i in _horses.size():
		_horses[i].texture = _frames[i][0]
		if i != winner:
			_horses[i].modulate = Color(0.6, 0.6, 0.65)
	var pulse := create_tween().set_loops(3)
	pulse.tween_property(_lanes[winner], "modulate", Color(1.5, 1.35, 1.0), 0.15)
	pulse.tween_property(_lanes[winner], "modulate", Color.WHITE, 0.2)
	busy = false
	var won := HorseRace.payout(selected, winner, _bet)
	var name: String = HorseRace.HORSES[winner]["name"]
	finished.emit(won, "%d번 %s 1등!" % [winner + 1, name])
	actions_changed.emit()


## Mock-up helper: freeze the race part-way (0..1 of its length) so a screenshot shows it running.
func freeze_at(fraction: float) -> void:
	if _race_time < 0.0:
		return
	_race_time = fraction * HorseRace.STEPS * STEP_TIME
	_process(0.0)
	set_process(false)


func unfreeze() -> void:
	set_process(true)
