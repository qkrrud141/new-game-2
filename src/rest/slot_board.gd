extends "res://src/rest/rest_board.gd"
## Slot machine board: a 3D cabinet with three spinning reels (cylinders wrapped in a symbol
## strip), a lever that pulls down, blinking lights. A compact pay table sits on the right.

const MACHINE_Z := -0.72
const REEL_Y := 1.2
const REEL_R := 0.16
const REEL_W := 0.17
## Fixed order of symbols around every reel (the result picks a matching slot).
const STRIP := [0, 1, 0, 2, 3, 0, 1, 4, 2, 1]
const SPIN_TIME := 1.1
const STOP_GAP := 0.45
## Reel angle that puts strip slot 0 on the payline (calibrated against the cylinder's UVs).

var reels: Array[int] = [0, 1, 2]
## Optional fixed result for mock-ups and tests.
var stacked: Array[int] = []

var _symbols: Array[Texture2D] = []
var _reel_nodes: Array[Node3D] = []
var _angles: Array[float] = [0.0, 0.0, 0.0]
var _lever: Node3D
var _lights: Array[MeshInstance3D] = []
var _bet := 0
var _stopped := 0
var _time := 0.0
var _win_flash := 0.0


func game_id() -> String:
	return "slots"


func camera_pose() -> Array:
	return [Vector3(0.12, 1.36, 0.5), Vector3(0.06, 1.12, -0.7)]


func lamp_at() -> Vector3:
	return Vector3(0, 2.3, -0.1)


func rules() -> Array:
	return [
		"판돈을 걸고 레버를 당긴다.",
		"가운데 줄에 같은 그림 셋이면 크게, 둘이면 조금 받는다.",
		"마왕의 눈 셋이면 ×20.",
	]


func actions() -> Array:
	return [{"id": "spin", "text": "돌리기", "variant": "brass"}]


func _ready() -> void:
	for name in SlotMachine.SYMBOLS:
		_symbols.append(RestUI.tex("sym_" + name))
	_build_machine()
	for i in 3:
		_set_angle(i, _angle_for_slot(STRIP.find(reels[i])))
	_build_paytable()


func _build_machine() -> void:
	var v := world.view
	var purple := Color("3a2346")
	var trim := Color("c8963c")
	var root := Node3D.new()
	root.position = Vector3(0, 0, MACHINE_Z)
	v.add_child(root)
	root.add_child(RestWorld.box(Vector3(0.86, 0.78, 0.6), purple, Vector3(0, 0.39, 0)))
	root.add_child(RestWorld.box(Vector3(0.82, 0.72, 0.36), purple.lightened(0.08), Vector3(0, 1.14, -0.12)))
	root.add_child(RestWorld.box(Vector3(0.9, 0.14, 0.44), purple.darkened(0.2), Vector3(0, 1.56, -0.1)))
	# brass trim
	for y in [0.79, 1.5]:
		var bar := RestWorld.box(Vector3(0.9, 0.025, 0.04), trim, Vector3(0, y, 0.06 if y < 1.0 else 0.08))
		(bar.material_override as StandardMaterial3D).metallic = 0.7
		(bar.material_override as StandardMaterial3D).roughness = 0.3
		root.add_child(bar)
	# reel window frame: dark backing, brass bars around and between the reels
	root.add_child(RestWorld.box(Vector3(0.62, 0.34, 0.02), Color("120d14"), Vector3(0, REEL_Y, 0.04)))
	for y in [REEL_Y + 0.135, REEL_Y - 0.135]:
		root.add_child(_brass(Vector3(0.64, 0.05, 0.07), Vector3(0, y, 0.2)))
	for x in [-0.3, -0.093, 0.093, 0.3]:
		root.add_child(_brass(Vector3(0.022, 0.32, 0.07), Vector3(x, REEL_Y, 0.2)))
	# reels
	var strip_tex := _strip_texture()
	for i in 3:
		var node := MeshInstance3D.new()
		node.mesh = _drum_mesh()
		var material := StandardMaterial3D.new()
		material.albedo_texture = strip_tex
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		material.roughness = 0.7
		node.material_override = material
		node.position = Vector3((i - 1) * 0.186, REEL_Y, 0.06)
		root.add_child(node)
		_reel_nodes.append(node)
	# payline marks
	for side in [-1, 1]:
		root.add_child(RestWorld.box(Vector3(0.03, 0.02, 0.02), Color("e2553a"), Vector3(side * 0.33, REEL_Y, 0.24), true))
	# lights along the top
	for k in 9:
		var light := RestWorld.mesh(RestWorld.sphere(0.018), Color("f0c66e") if k % 2 == 0 else Color("e2553a"), Vector3(-0.36 + k * 0.09, 1.56, 0.13), true)
		root.add_child(light)
		_lights.append(light)
	# coin tray
	root.add_child(RestWorld.box(Vector3(0.4, 0.06, 0.1), Color("1b1420"), Vector3(0, 0.62, 0.33)))
	root.add_child(_brass(Vector3(0.42, 0.015, 0.11), Vector3(0, 0.655, 0.33)))
	# lever on the right side
	_lever = Node3D.new()
	_lever.position = Vector3(0.47, 1.0, 0.02)
	root.add_child(_lever)
	_lever.add_child(_brass(Vector3(0.05, 0.1, 0.08), Vector3(0, 0, 0)))
	var stick := CylinderMesh.new()
	stick.top_radius = 0.012
	stick.bottom_radius = 0.012
	stick.height = 0.34
	_lever.add_child(RestWorld.mesh(stick, Color("8a8a96"), Vector3(0.03, 0.17, 0)))
	_lever.add_child(RestWorld.mesh(RestWorld.sphere(0.04), Color("c23b3b"), Vector3(0.03, 0.36, 0)))
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.7, 0.9)
	glow.light_energy = 0.8
	glow.omni_range = 1.2
	glow.position = Vector3(0, REEL_Y, 0.5)
	root.add_child(glow)


func _brass(size: Vector3, at: Vector3) -> MeshInstance3D:
	var node := RestWorld.box(size, Color("c8963c"), at)
	(node.material_override as StandardMaterial3D).metallic = 0.7
	(node.material_override as StandardMaterial3D).roughness = 0.3
	return node


## Symbols stacked top to bottom on cream; v runs around the drum, u across it.
func _strip_texture() -> Texture2D:
	var cell := Vector2i(34, 20)
	var image := Image.create(cell.x, cell.y * STRIP.size(), false, Image.FORMAT_RGBA8)
	image.fill(Color("e8dfcc"))
	for k in STRIP.size():
		var sym: Image = _symbols[STRIP[k]].get_image()
		sym.convert(Image.FORMAT_RGBA8)
		image.blend_rect(sym, Rect2i(0, 0, 16, 16), Vector2i(9, k * cell.y + 2))
		for x in cell.x:
			image.set_pixel(x, k * cell.y, Color("bdb3a0"))
	return ImageTexture.create_from_image(image)


## Open drum along the x axis. A point at angle t sits at (x, R sin t, R cos t); texture v
## grows as t falls, so the strip reads top-to-bottom on the front face.
func _drum_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments := 40
	for k in segments:
		var v0 := float(k) / segments
		var v1 := float(k + 1) / segments
		var t0 := -v0 * TAU
		var t1 := -v1 * TAU
		var quad := [
			[Vector3(-REEL_W * 0.5, REEL_R * sin(t0), REEL_R * cos(t0)), Vector2(0, v0), t0],
			[Vector3(REEL_W * 0.5, REEL_R * sin(t0), REEL_R * cos(t0)), Vector2(1, v0), t0],
			[Vector3(REEL_W * 0.5, REEL_R * sin(t1), REEL_R * cos(t1)), Vector2(1, v1), t1],
			[Vector3(-REEL_W * 0.5, REEL_R * sin(t1), REEL_R * cos(t1)), Vector2(0, v1), t1],
		]
		for index in [0, 1, 2, 0, 2, 3]:
			var vert: Array = quad[index]
			st.set_normal(Vector3(0, sin(vert[2]), cos(vert[2])))
			st.set_uv(vert[1])
			st.add_vertex(vert[0])
	return st.commit()


func _angle_for_slot(slot: int) -> float:
	return -TAU * (slot + 0.5) / STRIP.size()


func _set_angle(i: int, angle: float) -> void:
	_angles[i] = angle
	_reel_nodes[i].rotation.x = angle


func _spin_to(angle: float, i: int) -> void:
	_set_angle(i, angle)


func _build_paytable() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", RestUI.skin("panel_dark", 12))
	panel.position = Vector2(1010, 150)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	column.add_child(head)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(40, 0)
	head.add_child(gap)
	for pair in [["셋", 70], ["둘", 60]]:
		var h := RestUI.label(head, 14, RestUI.COLOR_MUTED, pair[0])
		h.custom_minimum_size = Vector2(pair[1], 0)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for s in range(SlotMachine.SYMBOLS.size() - 1, -1, -1):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		column.add_child(row)
		var icon := TextureRect.new()
		icon.texture = _symbols[s]
		icon.custom_minimum_size = Vector2(40, 40)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(icon)
		var three := RestUI.label(row, 19, RestUI.COLOR_GOLD, "×%d" % SlotMachine.TRIPLE[s])
		three.custom_minimum_size = Vector2(70, 40)
		three.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		three.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var two := RestUI.label(row, 17, RestUI.COLOR_TEXT, "—" if SlotMachine.PAIR[s] == 0 else "×%d" % SlotMachine.PAIR[s])
		two.custom_minimum_size = Vector2(60, 40)
		two.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		two.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _process(delta: float) -> void:
	_time += delta
	var speed := 9.0 if busy else 2.0
	for k in _lights.size():
		var on := (int(_time * speed) + k) % 2 == 0
		if _win_flash > 0.0:
			on = int(_time * 10.0) % 2 == 0
		(_lights[k].material_override as StandardMaterial3D).emission_energy_multiplier = 2.2 if on else 0.3
	_win_flash = maxf(0.0, _win_flash - delta)


func act(bet: int, _action: String) -> void:
	busy = true
	_bet = bet
	_stopped = 0
	actions_changed.emit()
	var result: Array[int] = stacked.duplicate() if stacked.size() == 3 else SlotMachine.spin(rng)
	stacked.clear()
	sound.emit("deal")
	var pull := create_tween()
	pull.tween_property(_lever, "rotation:x", 1.0, 0.12)
	pull.tween_property(_lever, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 3:
		var slots: Array[int] = []
		for k in STRIP.size():
			if STRIP[k] == result[i]:
				slots.append(k)
		var slot: int = slots[rng.randi_range(0, slots.size() - 1)]
		var target := _angle_for_slot(slot)
		# Always spin forward a few whole turns, landing on the chosen slot.
		var start := fposmod(_angles[i], TAU)
		var end := target + TAU * (3 + i)
		while end < start + TAU * (3 + i):
			end += TAU
		_set_angle(i, start)
		var tween := create_tween()
		tween.tween_method(_spin_to.bind(i), start, end, SPIN_TIME + i * STOP_GAP).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_callback(_reel_stopped.bind(result))
	reels = result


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
		line = "%s %s! ×%d" % [SlotMachine.NAMES[s], "셋" if result.count(s) == 3 else "둘", mult]
		_win_flash = 1.6
	finished.emit(_bet * mult, line)
	actions_changed.emit()
