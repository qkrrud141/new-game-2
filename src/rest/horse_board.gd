extends "res://src/rest/rest_board.gd"
## Horse race board: a small 3D track on a table, four nightmare steeds (placeholder models,
## flame manes) racing left to right. A slim lane list on the left picks the steed.

const TRACK_Z := -0.42
const LANE_GAP := 0.2
const GATE_X := -0.82
const FINISH_X := 0.78
## Seconds from the gate to the winner crossing the line.
const WINNER_TIME := 10.0
const STEED_COLORS := [
	[Color("2a2530"), Color("ff8a2a")],
	[Color("5b6474"), Color("3aa0ff")],
	[Color("7a2430"), Color("ffcf3a")],
	[Color("3d5a3a"), Color("a65cff")],
]

## Tripo steed models (assets/models/steed_<name>.glb, one per lane in HorseRace order). A lane
## without a model file keeps the shape-built stand-in below. The models gallop to the right
## (+X) after turning STEED_YAW degrees about Y, and are scaled to STEED_LENGTH metres long.
const STEED_NAMES := ["black", "blue", "red", "green"]
const STEED_YAW := 33.0
const STEED_LENGTH := 0.3

var selected := 0
var winner := -1
## Optional fixed finishing order for mock-ups and tests.
var stacked: Array[int] = []

var _lanes: Array[Button] = []
var _steeds: Array[Node3D] = []
var _legs: Array = []
var _rocks := {}
var _manes: Array = []
var _marker: MeshInstance3D
var _tracks: Array = []
var _race_time := -1.0
var _step_time := 0.1
var _cam_focus := 0.0
var _time := 0.0
var _bet := 0


func game_id() -> String:
	return "horse"


func camera_pose() -> Array:
	return [Vector3(0, 1.78, 1.12), Vector3(0, 0.74, -0.46)]


func lamp_at() -> Vector3:
	return Vector3(0, 2.2, -0.45)


func rules() -> Array:
	return [
		"말 한 마리를 골라 판돈을 건다.",
		"그 말이 1등이면 배당만큼 돌려받는다. (×2 ~ ×10)",
		"배당이 클수록 잘 이기지 못한다.",
	]


func actions() -> Array:
	return [{"id": "go", "text": "출발!", "variant": "brass"}]


func _ready() -> void:
	_build_track()
	for i in HorseRace.HORSES.size():
		var steed := _make_steed(i)
		world.view.add_child(steed)
		_steeds.append(steed)
	_marker = RestWorld.mesh(_ring(), Color(1.0, 0.8, 0.4), Vector3.ZERO, true)
	world.view.add_child(_marker)
	_build_lane_list()
	_place_at_gate()
	_select(0)


func _lane_z(i: int) -> float:
	return TRACK_Z - 0.3 + i * LANE_GAP


func _build_track() -> void:
	var v := world.view
	# Table: a long wooden box with legs.
	var body := BoxMesh.new()
	body.size = Vector3(2.1, 0.14, 1.02)
	v.add_child(RestWorld.textured(body, "wood", Vector3(6, 1, 3), Vector3(0, TABLE_Y - 0.07, TRACK_Z)))
	for x in [-0.95, 0.95]:
		for z in [TRACK_Z - 0.42, TRACK_Z + 0.42]:
			var leg := BoxMesh.new()
			leg.size = Vector3(0.08, TABLE_Y - 0.14, 0.08)
			v.add_child(RestWorld.textured(leg, "wood", Vector3(1, 2, 1), Vector3(x, (TABLE_Y - 0.14) * 0.5, z)))
	# Dirt lanes with white rails, wooden gate, chequered finish.
	for i in 4:
		var dirt := RestWorld.box(Vector3(1.94, 0.012, LANE_GAP - 0.012), Color("6a4a30") if i % 2 == 0 else Color("5f4329"), Vector3(0, TABLE_Y + 0.006, _lane_z(i)))
		v.add_child(dirt)
	for i in 5:
		var z := _lane_z(0) - LANE_GAP * 0.5 + i * LANE_GAP
		v.add_child(RestWorld.box(Vector3(1.94, 0.025, 0.012), Color("d8cfbf"), Vector3(0, TABLE_Y + 0.02, z)))
	for i in 5:
		var z := _lane_z(0) - LANE_GAP * 0.5 + i * LANE_GAP
		v.add_child(RestWorld.box(Vector3(0.025, 0.09, 0.025), Color("4a3220"), Vector3(GATE_X - 0.04, TABLE_Y + 0.045, z)))
	v.add_child(RestWorld.box(Vector3(0.02, 0.02, 4 * LANE_GAP), Color("9c7130"), Vector3(GATE_X - 0.04, TABLE_Y + 0.09, TRACK_Z)))
	var cells := 16
	for k in cells:
		for col in 2:
			var c := Color("efe6cf") if (k + col) % 2 == 0 else Color("1b1420")
			var z := _lane_z(0) - LANE_GAP * 0.5 + (k + 0.5) * (4 * LANE_GAP / cells)
			v.add_child(RestWorld.box(Vector3(0.025, 0.014, 4 * LANE_GAP / cells), c, Vector3(FINISH_X + col * 0.025, TABLE_Y + 0.008, z)))
	for side in [-1, 1]:
		var post := RestWorld.box(Vector3(0.025, 0.22, 0.025), Color("d8cfbf"), Vector3(FINISH_X + 0.012, TABLE_Y + 0.11, TRACK_Z + side * (2 * LANE_GAP + 0.02)))
		v.add_child(post)
	world.candles(Vector3(-0.95, TABLE_Y, TRACK_Z - 0.62))


## Placeholder nightmare steed (until a Tripo model): chunky body, big head, flame mane and tail.
func _make_steed(i: int) -> Node3D:
	var path := "res://assets/models/steed_%s.glb" % STEED_NAMES[i]
	if ResourceLoader.exists(path):
		return _make_steed_model(i, path)
	var body_color: Color = STEED_COLORS[i][0]
	var flame: Color = STEED_COLORS[i][1]
	var root := Node3D.new()
	var dark := body_color.darkened(0.35)
	root.add_child(RestWorld.box(Vector3(0.15, 0.075, 0.07), body_color, Vector3(0, 0.085, 0)))
	root.add_child(RestWorld.box(Vector3(0.04, 0.07, 0.05), body_color, Vector3(0.07, 0.14, 0)))
	var head := RestWorld.box(Vector3(0.085, 0.065, 0.06), body_color, Vector3(0.1, 0.18, 0))
	root.add_child(head)
	root.add_child(RestWorld.box(Vector3(0.03, 0.035, 0.045), dark, Vector3(0.15, 0.165, 0)))
	for side in [-1, 1]:
		root.add_child(RestWorld.box(Vector3(0.012, 0.012, 0.004), flame.lightened(0.5), Vector3(0.115, 0.19, side * 0.031), true))
		root.add_child(RestWorld.box(Vector3(0.015, 0.03, 0.012), dark, Vector3(0.085, 0.225, side * 0.018)))
	root.add_child(RestWorld.box(Vector3(0.04, 0.03, 0.074), Color("efe6cf"), Vector3(-0.01, 0.12, 0)))
	var legs: Array[Node3D] = []
	for spot in [Vector2(0.055, 0.025), Vector2(0.055, -0.025), Vector2(-0.055, 0.025), Vector2(-0.055, -0.025)]:
		var pivot := Node3D.new()
		pivot.position = Vector3(spot.x, 0.06, spot.y)
		pivot.add_child(RestWorld.box(Vector3(0.018, 0.06, 0.018), dark, Vector3(0, -0.03, 0)))
		root.add_child(pivot)
		legs.append(pivot)
	_legs.append(legs)
	var mane: Array[Node3D] = []
	for k in 4:
		var bit := RestWorld.mesh(RestWorld.sphere(0.022 - k * 0.003), flame, Vector3(0.06 - k * 0.022, 0.2 - k * 0.022 + 0.02, 0), true)
		bit.scale = Vector3(0.8, 1.4, 0.7)
		root.add_child(bit)
		mane.append(bit)
	var tail := RestWorld.mesh(RestWorld.sphere(0.026), flame, Vector3(-0.095, 0.11, 0), true)
	tail.scale = Vector3(1.6, 0.9, 0.7)
	root.add_child(tail)
	mane.append(tail)
	_manes.append(mane)
	var glow := OmniLight3D.new()
	glow.light_color = flame
	glow.light_energy = 0.5
	glow.omni_range = 0.25
	glow.position = Vector3(0.02, 0.2, 0)
	root.add_child(glow)
	return root


## A Tripo steed: feet on the lane at y = 0, centred on x/z, rocking in the gallop (see _apply_race_pose).
func _make_steed_model(i: int, path: String) -> Node3D:
	var flame: Color = STEED_COLORS[i][1]
	var root := Node3D.new()
	var rock := Node3D.new()
	root.add_child(rock)
	var model := (load(path) as PackedScene).instantiate() as Node3D
	model.rotation.y = deg_to_rad(STEED_YAW)
	var turn := Transform3D(model.basis, Vector3.ZERO)
	var box := AABB()
	var first := true
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		var local := turn * (mesh as MeshInstance3D).get_aabb()
		box = local if first else box.merge(local)
		first = false
	var size := STEED_LENGTH / maxf(box.size.x, 0.01)
	model.scale = Vector3.ONE * size
	model.position = Vector3(-box.get_center().x * size, -box.position.y * size, -box.get_center().z * size)
	rock.add_child(model)
	_legs.append([])
	_manes.append([])
	_rocks[i] = rock
	var glow := OmniLight3D.new()
	glow.light_color = flame
	glow.light_energy = 0.5
	glow.omni_range = 0.25
	glow.position = Vector3(0.02, 0.2, 0)
	root.add_child(glow)
	return root


func _ring() -> TorusMesh:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.07
	ring.outer_radius = 0.085
	ring.rings = 20
	ring.ring_segments = 4
	return ring


func _build_lane_list() -> void:
	var column := VBoxContainer.new()
	column.position = Vector2(16, 196)
	column.add_theme_constant_override("separation", 6)
	ui.add_child(column)
	for i in HorseRace.HORSES.size():
		var lane := Button.new()
		lane.custom_minimum_size = Vector2(176, 62)
		lane.focus_mode = Control.FOCUS_NONE
		lane.pressed.connect(_select.bind(i))
		column.add_child(lane)
		_lanes.append(lane)
		RestUI.picture(lane, RestUI.tex("steed_%d_0" % i), Vector2(8, 14), Vector2(48, 32))
		var horse: Dictionary = HorseRace.HORSES[i]
		var name_label := RestUI.label(lane, 18, RestUI.COLOR_TEXT, "%d  %s" % [i + 1, horse["name"]])
		name_label.position = Vector2(64, 6)
		var odds := RestUI.label(lane, 17, RestUI.COLOR_GOLD, "×%d" % horse["pays"])
		odds.position = Vector2(64, 31)


func _select(i: int) -> void:
	if busy:
		return
	selected = i
	for k in _lanes.size():
		var on := k == i
		var box := RestUI.flat(Color(0.16, 0.1, 0.08, 0.92) if on else Color(0.06, 0.045, 0.05, 0.75), RestUI.COLOR_GOLD if on else Color(0, 0, 0, 0), 2, 8)
		for key in ["normal", "hover", "pressed", "disabled", "focus"]:
			_lanes[k].add_theme_stylebox_override(key, box)
		_lanes[k].modulate = Color.WHITE if on else Color(1, 1, 1, 0.8)
	_place_marker()
	sound.emit("tick")


func _place_marker() -> void:
	if _marker and selected < _steeds.size():
		var at := _steeds[selected].position
		_marker.position = Vector3(at.x, TABLE_Y + 0.014, at.z)
		_marker.scale = Vector3(1, 0.2, 0.75)


func _place_at_gate() -> void:
	for i in _steeds.size():
		_steeds[i].position = Vector3(GATE_X + 0.08, TABLE_Y + 0.012, _lane_z(i))
		_steeds[i].rotation = Vector3.ZERO
	_place_marker()


func act(bet: int, _action: String) -> void:
	busy = true
	_bet = bet
	actions_changed.emit()
	var order: Array[int] = stacked.duplicate() if stacked.size() == HorseRace.HORSES.size() else HorseRace.finishing_order(rng)
	stacked.clear()
	winner = order[0]
	_tracks = HorseRace.tracks(order, rng)
	_place_at_gate()
	var win_step := HorseRace.crossing_step(_tracks[winner])
	_step_time = WINNER_TIME / float(maxi(1, win_step))
	_cam_focus = GATE_X + 0.25
	_camera_follow(1.0)
	sound.emit("deal")
	_race_time = 0.0


func _nose_x(p: float) -> float:
	return GATE_X + 0.08 + p * (FINISH_X - 0.16 - GATE_X)


func _process(delta: float) -> void:
	_time += delta
	for i in _manes.size():
		for k in _manes[i].size():
			var bit: Node3D = _manes[i][k]
			bit.scale.y = 1.4 + sin(_time * 14.0 + k * 1.3 + i) * 0.25
	if _race_time < 0.0:
		return
	_race_time += delta
	_apply_race_pose()
	_camera_follow(delta)
	if _tracks.is_empty():
		return
	var at := _race_time / _step_time
	var win_step := HorseRace.crossing_step(_tracks[winner])
	if at >= win_step:
		_race_time = -1.0
		_finish()


func _apply_race_pose() -> void:
	var at := _race_time / _step_time
	var k := int(at)
	var last := HorseRace.STEPS
	for i in _steeds.size():
		var line: PackedFloat32Array = _tracks[i]
		var p: float = line[last] if k >= last else lerpf(line[k], line[mini(k + 1, last)], at - k)
		_steeds[i].position.x = _nose_x(p)
		var gallop := _race_time * 22.0 + i * 1.7
		_steeds[i].position.y = TABLE_Y + 0.012 + absf(sin(gallop)) * 0.012
		for j in _legs[i].size():
			_legs[i][j].rotation.z = sin(gallop + (0.0 if j % 2 == 0 else PI)) * 0.6
		if _rocks.has(i):
			(_rocks[i] as Node3D).rotation.z = sin(gallop) * 0.07
	_place_marker()


## Follows the pack, biased toward the leader, and settles on the finish as they arrive.
func _camera_follow(delta: float) -> void:
	if _steeds.is_empty():
		return
	var pack := 0.0
	var lead := GATE_X
	for steed in _steeds:
		pack += steed.position.x
		lead = maxf(lead, steed.position.x)
	pack /= float(_steeds.size())
	var target := lerpf(pack, lead, 0.55)
	var t := 1.0 if delta >= 1.0 else (1.0 - exp(-delta * 2.6))
	_cam_focus = lerpf(_cam_focus, target, t)
	var at := Vector3(_cam_focus - 0.05, 1.58, 0.98)
	var look := Vector3(_cam_focus + 0.2, 0.78, TRACK_Z)
	world.set_camera(at, look)


func _finish() -> void:
	for i in _steeds.size():
		for j in _legs[i].size():
			_legs[i][j].rotation.z = 0.0
		if _rocks.has(i):
			(_rocks[i] as Node3D).rotation.z = 0.0
	var hop := create_tween().set_loops(2)
	var base_y := _steeds[winner].position.y
	hop.tween_property(_steeds[winner], "position:y", base_y + 0.06, 0.14).set_trans(Tween.TRANS_SINE)
	hop.tween_property(_steeds[winner], "position:y", base_y, 0.14).set_trans(Tween.TRANS_SINE)
	var pulse := create_tween().set_loops(3)
	pulse.tween_property(_lanes[winner], "modulate", Color(1.5, 1.35, 1.0), 0.15)
	pulse.tween_property(_lanes[winner], "modulate", Color.WHITE, 0.2)
	busy = false
	var won := HorseRace.payout(selected, winner, _bet)
	var horse_name: String = HorseRace.HORSES[winner]["name"]
	finished.emit(won, "%d번 %s 1등!" % [winner + 1, horse_name])
	actions_changed.emit()


## Mock-up helper: freeze the race part-way (0..1 of the run to the winner) so a screenshot shows it running.
func freeze_at(fraction: float) -> void:
	if _race_time < 0.0 or _tracks.is_empty():
		return
	var win_step := HorseRace.crossing_step(_tracks[winner])
	_race_time = fraction * win_step * _step_time
	_apply_race_pose()
	_camera_follow(1.0)
	set_process(false)


func unfreeze() -> void:
	set_process(true)


## Smoke-test helper: jump to the winner crossing so the wait is not 10 s per round.
func skip_to_finish() -> void:
	if _race_time < 0.0 or _tracks.is_empty():
		return
	var win_step := HorseRace.crossing_step(_tracks[winner])
	_race_time = win_step * _step_time
	_apply_race_pose()
	_camera_follow(1.0)
	_race_time = -1.0
	_finish()
