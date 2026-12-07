extends "res://src/rest/rest_board.gd"
## Big/small dice board: a round felt table with the 소 zone on the left and 대 on the right,
## a leather cup that shakes over three dice and is set aside to show them.

const TABLE_Z := -0.32
const DIE := 0.085
const DIE_SPOTS := [Vector2(-0.06, -0.035), Vector2(0.06, -0.04), Vector2(0.0, 0.06)]
const ZONE_X := 0.42
const ZONE_HALF := Vector2(0.17, 0.17)
const SHAKE_TIME := 0.9
## Pip layout per face value, in face units (-1..1).
const PIPS := {
	1: [Vector2(0, 0)],
	2: [Vector2(-1, -1), Vector2(1, 1)],
	3: [Vector2(-1, -1), Vector2(0, 0), Vector2(1, 1)],
	4: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)],
	5: [Vector2(-1, -1), Vector2(1, -1), Vector2(0, 0), Vector2(-1, 1), Vector2(1, 1)],
	6: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)],
}

var dice: Array[int] = [2, 3, 5]
var side := -1
## Optional fixed roll for mock-ups and tests.
var stacked: Array[int] = []

var _dice_nodes: Array[Node3D] = []
var _cup: Node3D
var _zone_frames: Array = []
var _zone_lights: Array[OmniLight3D] = []
var _total_label: Label
var _bet := 0


func game_id() -> String:
	return "dice"


func camera_pose() -> Array:
	return [Vector3(0, 1.42, 0.5), Vector3(0, 0.8, -0.36)]


func lamp_at() -> Vector3:
	return Vector3(0, 2.2, -0.3)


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
	world.round_table(TABLE_Z, 1.05)
	var v := world.view
	for i in 2:
		var x := -ZONE_X if i == 0 else ZONE_X
		var center := Vector3(x, TABLE_Y + 0.002, TABLE_Z)
		v.add_child(RestWorld.box(Vector3(ZONE_HALF.x * 2, 0.004, ZONE_HALF.y * 2), Color("0d2c1c"), center))
		var frame: Array[MeshInstance3D] = []
		for edge in [[Vector3(0, 0, -ZONE_HALF.y), Vector3(ZONE_HALF.x * 2, 0.006, 0.01)], [Vector3(0, 0, ZONE_HALF.y), Vector3(ZONE_HALF.x * 2, 0.006, 0.01)], [Vector3(-ZONE_HALF.x, 0, 0), Vector3(0.01, 0.006, ZONE_HALF.y * 2)], [Vector3(ZONE_HALF.x, 0, 0), Vector3(0.01, 0.006, ZONE_HALF.y * 2)]]:
			var bar := RestWorld.box(edge[1], Color("9c7130"), center + edge[0] + Vector3(0, 0.002, 0), true)
			v.add_child(bar)
			frame.append(bar)
		_zone_frames.append(frame)
		v.add_child(RestWorld.print_text(BigSmall.SIDE_NAMES[i], 64, Color("f0c66e"), center + Vector3(0, 0.004, 0), 0.0028))
		var light := OmniLight3D.new()
		light.position = center + Vector3(0, 0.25, 0)
		light.light_color = Color(1.0, 0.82, 0.45)
		light.light_energy = 0.0
		light.omni_range = 0.6
		v.add_child(light)
		_zone_lights.append(light)
	# a gold ring printed in the middle where the dice land
	var ring := TorusMesh.new()
	ring.inner_radius = 0.15
	ring.outer_radius = 0.16
	ring.rings = 32
	ring.ring_segments = 4
	var ring_node := RestWorld.mesh(ring, Color("9c7130"), Vector3(0, TABLE_Y + 0.002, TABLE_Z))
	ring_node.scale = Vector3(1, 0.1, 1)
	v.add_child(ring_node)
	for i in 3:
		var die := Node3D.new()
		die.position = Vector3(DIE_SPOTS[i].x, TABLE_Y + DIE * 0.5, TABLE_Z + DIE_SPOTS[i].y)
		die.rotation.y = [0.25, -0.4, 0.1][i]
		v.add_child(die)
		_dice_nodes.append(die)
		_build_die(die, dice[i])
		die.visible = false
	_cup = _make_cup()
	v.add_child(_cup)
	_cup.position = _cup_home()
	world.candles(Vector3(0.62, TABLE_Y, TABLE_Z - 0.42))
	_total_label = RestUI.outlined(RestUI.label(ui, 24, RestUI.COLOR_TEXT, ""), 6)
	_total_label.size = Vector2(300, 34)
	_total_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_zones()


func _cup_home() -> Vector3:
	return Vector3(0, TABLE_Y, TABLE_Z)


func _cup_aside() -> Vector3:
	return Vector3(0.0, TABLE_Y, TABLE_Z - 0.42)


func _make_cup() -> Node3D:
	var root := Node3D.new()
	var leather := Color("5a2a1a")
	var body := CylinderMesh.new()
	body.top_radius = 0.1
	body.bottom_radius = 0.13
	body.height = 0.22
	body.radial_segments = 20
	root.add_child(RestWorld.mesh(body, leather, Vector3(0, 0.11, 0)))
	for y in [0.012, 0.2]:
		var band := TorusMesh.new()
		band.inner_radius = 0.118 if y < 0.1 else 0.092
		band.outer_radius = 0.135 if y < 0.1 else 0.106
		band.rings = 20
		band.ring_segments = 6
		var node := RestWorld.mesh(band, Color("c8963c"), Vector3(0, y, 0))
		(node.material_override as StandardMaterial3D).metallic = 0.7
		(node.material_override as StandardMaterial3D).roughness = 0.3
		root.add_child(node)
	root.add_child(RestWorld.mesh(RestWorld.sphere(0.03), Color("c8963c"), Vector3(0, 0.235, 0)))
	return root


## A bone-white die with `top` facing up (pips on every face, opposite faces add to 7).
func _build_die(die: Node3D, top: int) -> void:
	for child in die.get_children():
		child.queue_free()
	die.add_child(RestWorld.box(Vector3(DIE, DIE, DIE), Color("efe6cf"), Vector3.ZERO))
	var front := 2 if top != 2 and top != 5 else 3
	var right := 0
	for value in range(1, 7):
		if value != top and value != 7 - top and value != front and value != 7 - front:
			right = value
			break
	var faces := [
		[top, Vector3.UP], [7 - top, Vector3.DOWN],
		[front, Vector3.BACK], [7 - front, Vector3.FORWARD],
		[right, Vector3.RIGHT], [7 - right, Vector3.LEFT],
	]
	var h := DIE * 0.5
	var step := DIE * 0.27
	for face in faces:
		var value: int = face[0]
		var normal: Vector3 = face[1]
		var u := Vector3.RIGHT if absf(normal.x) < 0.5 else Vector3.BACK
		var w := normal.cross(u)
		var color := Color("c23b3b") if value == 1 or value == 4 else Color("2a1f24")
		for spot in PIPS[value]:
			var pip := RestWorld.box(Vector3(0.016, 0.016, 0.016), color, normal * (h - 0.006) + u * spot.x * step + w * spot.y * step)
			die.add_child(pip)


func _style_zones(winner: int = -2) -> void:
	for i in 2:
		var lit := i == side or i == winner
		for bar in _zone_frames[i]:
			var m := bar.material_override as StandardMaterial3D
			m.albedo_color = Color("f0c66e") if lit else Color("9c7130")
			m.emission = m.albedo_color
			m.emission_energy_multiplier = 2.0 if lit else 0.2
		_zone_lights[i].light_energy = 1.2 if i == winner else (0.5 if i == side else 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if not _tapped(event) or busy:
		return
	for i in 2:
		var center := Vector3(-ZONE_X if i == 0 else ZONE_X, TABLE_Y, TABLE_Z)
		if screen_rect(center, ZONE_HALF).has_point(event.position):
			request_action.emit("small" if i == 0 else "big")
			return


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
	# Cup comes down over the dice, shakes, then is set aside.
	var tween := create_tween()
	tween.tween_property(_cup, "position", _cup_home() + Vector3(0, 0.12, 0), 0.18)
	tween.tween_property(_cup, "position", _cup_home(), 0.12)
	tween.tween_callback(func() -> void:
		for i in 3:
			_build_die(_dice_nodes[i], roll[i])
			_dice_nodes[i].rotation.y = rng.randf_range(-0.5, 0.5)
			_dice_nodes[i].visible = false
		sound.emit("knock"))
	for k in 6:
		var lean := 0.14 if k % 2 == 0 else -0.14
		tween.tween_property(_cup, "rotation:z", lean, SHAKE_TIME / 6.0)
		tween.parallel().tween_property(_cup, "position:x", lean * 0.15, SHAKE_TIME / 6.0)
	tween.tween_property(_cup, "rotation:z", 0.0, 0.08)
	tween.parallel().tween_property(_cup, "position:x", 0.0, 0.08)
	tween.tween_interval(0.25)
	tween.tween_callback(func() -> void:
		for die in _dice_nodes:
			die.visible = true)
	tween.tween_property(_cup, "position", _cup_home() + Vector3(0, 0.3, -0.1), 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_cup, "position", _cup_aside(), 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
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
	var at := world.screen_of(Vector3(0, TABLE_Y, TABLE_Z + 0.17))
	_total_label.position = at - Vector2(150, 0)
	_style_zones(out)
	sound.emit("flip")
	finished.emit(BigSmall.payout(side, dice, _bet), line)
	actions_changed.emit()
