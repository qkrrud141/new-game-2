extends Node
## Title screen: the castle's card table in 3D with the whole cast gathered around it,
## the Soul Stakes logo, and buttons to start, see records and toggle music.

const TABLE_ART := "res://assets/table/"
const MODELS := {
	"dealer": "res://assets/models/dealer.glb",
	"goblin": "res://assets/models/goblin.glb",
	"rat": "res://assets/models/rat.glb",
	"mimic": "res://assets/models/mimic.glb",
	"imp": "res://assets/models/imp.glb",
}
## Where each character stands around the table: position, facing (degrees), height.
const CAST := {
	"dealer": [Vector3(0, 0.5, -1.4), 0.0, 1.4],
	"goblin": [Vector3(-1.6, 0.1, -0.75), 55.0, 1.15],
	"rat": [Vector3(1.6, 0.1, -0.75), -55.0, 1.15],
	"mimic": [Vector3(-1.05, 0.25, -1.65), 24.0, 1.15],
	"imp": [Vector3(1.05, 0.42, -1.65), -24.0, 1.15],
}
const ARMS_DOWN := {
	"arm_l": Vector3(0, -32, -34), "forearm_l": Vector3(0, -18, -8),
	"arm_r": Vector3(0, 32, 34), "forearm_r": Vector3(0, 18, 8),
}
const IMP_ARMS := {
	"arm_l": Vector3(0, -14, -58), "forearm_l": Vector3(0, -8, -18),
	"arm_r": Vector3(0, 14, 58), "forearm_r": Vector3(0, 8, 18),
}
const COLOR_TEXT := Color("ede6d8")
const COLOR_MUTED := Color("a89f8e")
const COLOR_GOLD := Color("f0c66e")

var _view: SubViewport
var _camera: Camera3D
var _lamp: OmniLight3D
var _candle_light: OmniLight3D
var _flames: Array = []
var _candle_flames: Array[Node3D] = []
var _skeletons := {}
var _time := 0.0
var _records: PanelContainer
var _music_button: Button
var _start_button: TextureButton
var _fade: ColorRect
var _starting := false


func _ready() -> void:
	_build_world()
	_build_ui()
	Game.play_music("lobby")


func _process(delta: float) -> void:
	_time += delta
	# A slow drift around the table.
	var angle := sin(_time * 0.12) * 0.2
	_camera.position = Vector3(sin(angle) * 3.6, 1.95 + sin(_time * 0.3) * 0.05, cos(angle) * 3.6 - 0.4)
	_camera.look_at(Vector3(0, 0.95, -0.55))
	var jitter := sin(_time * 11.0) * 0.5 + sin(_time * 17.3) * 0.5
	_lamp.light_energy = 2.3 + jitter * 0.05
	_candle_light.light_energy = 1.0 + jitter * 0.2
	Props3D.flicker(_candle_flames, _time)
	for flame in _flames:
		var frames: Array = flame[1]
		flame[0].texture = frames[int(_time * 6.0 + flame[2]) % frames.size()]
	for key in _skeletons:
		var skeleton: Skeleton3D = _skeletons[key]
		var phase := float(key.hash() % 100) * 0.1
		var arms: Dictionary = IMP_ARMS if key == "imp" else ARMS_DOWN
		var pose := arms.duplicate()
		pose["head"] = Vector3(sin(_time * 1.1 + phase) * 3.0, sin(_time * 0.45 + phase) * 9.0, 0)
		pose["spine"] = Vector3(sin(_time * 2.0 + phase) * 1.5, 0, 0)
		for bone in pose:
			var index := skeleton.find_bone(bone)
			if index >= 0:
				skeleton.set_bone_pose_rotation(index, Quaternion.from_euler((pose[bone] as Vector3) * (PI / 180.0)))


# ---------------------------------------------------------------- 3D

func _build_world() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	var container := SubViewportContainer.new()
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	container.stretch = true
	container.stretch_shrink = 4
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(container)
	_view = SubViewport.new()
	_view.msaa_3d = Viewport.MSAA_DISABLED
	container.add_child(_view)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.02, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.38, 0.55)
	env.ambient_light_energy = 0.45
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.03, 0.08)
	env.fog_density = 0.1
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_hdr_threshold = 1.1
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_view.add_child(world_env)

	_camera = Camera3D.new()
	_camera.fov = 46.0
	_view.add_child(_camera)
	_camera.position = Vector3(0, 1.95, 3.2)
	_camera.current = true

	_lamp = OmniLight3D.new()
	_lamp.position = Vector3(0, 2.4, -0.4)
	_lamp.light_color = Color(1.0, 0.8, 0.55)
	_lamp.light_energy = 2.3
	_lamp.omni_range = 4.5
	_lamp.shadow_enabled = true
	_view.add_child(_lamp)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 1.8, 1.6)
	fill.light_color = Color(0.7, 0.8, 1.0)
	fill.light_energy = 0.7
	fill.omni_range = 4.0
	_view.add_child(fill)
	for side in [-1.0, 1.0]:
		var torch := OmniLight3D.new()
		torch.position = Vector3(side * 2.6, 2.0, -2.6)
		torch.light_color = Color(1.0, 0.45, 0.25)
		torch.light_energy = 1.6
		torch.omni_range = 3.2
		_view.add_child(torch)
		var torch_sprite := _sprite("torch_0", 0.02, Vector3(side * 2.6, 1.9, -2.95))
		_view.add_child(torch_sprite)
		_flames.append([torch_sprite, _frames("torch_", 3), randf() * 3.0])
		_view.add_child(_sprite("banner", 0.021, Vector3(side * 1.6, 2.15, -2.97)))

	var wall := PlaneMesh.new()
	wall.size = Vector2(10, 5)
	var wall_node := _textured(wall, "wall", Vector3(5, 5, 1), Vector3(0, 2.2, -3.0))
	wall_node.rotation.x = PI * 0.5
	_view.add_child(wall_node)
	var ground := PlaneMesh.new()
	ground.size = Vector2(12, 9)
	_view.add_child(_textured(ground, "stone", Vector3(7, 5, 1), Vector3(0, 0, -0.5)))
	var rug := PlaneMesh.new()
	rug.size = Vector2(4.2, 2.8)
	_view.add_child(_textured(rug, "rug", Vector3.ONE, Vector3(0, 0.01, -0.45)))

	# The table, as in the game: wooden skirt, leather rail, printed felt.
	var skirt := CylinderMesh.new()
	skirt.top_radius = 1.34
	skirt.bottom_radius = 1.24
	skirt.height = 0.16
	skirt.radial_segments = 48
	var skirt_node := _textured(skirt, "wood", Vector3(8, 1, 1), Vector3(0, 0.75, -0.35))
	skirt_node.scale = Vector3(1, 1, 0.68)
	_view.add_child(skirt_node)
	var felt := PlaneMesh.new()
	felt.size = Vector2(2.4, 1.632)
	var felt_node := _textured(felt, "felt_top", Vector3.ONE, Vector3(0, 0.835, -0.35))
	(felt_node.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_view.add_child(felt_node)
	var rail := TorusMesh.new()
	rail.inner_radius = 1.14
	rail.outer_radius = 1.34
	rail.rings = 48
	rail.ring_segments = 10
	var rail_node := MeshInstance3D.new()
	rail_node.mesh = rail
	rail_node.position = Vector3(0, 0.855, -0.35)
	rail_node.scale = Vector3(1, 0.5, 0.68)
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color(0.27, 0.075, 0.085)
	leather.roughness = 0.38
	rail_node.material_override = leather
	_view.add_child(rail_node)
	var leg := CylinderMesh.new()
	leg.top_radius = 0.16
	leg.bottom_radius = 0.34
	leg.height = 0.7
	_view.add_child(_textured(leg, "wood", Vector3(2, 1, 1), Vector3(0, 0.35, -0.35)))

	# A hand in progress: five board cards, chip stacks, a candle cluster.
	var board := [Cards.make(14, 0), Cards.make(14, 1), Cards.make(13, 3), Cards.make(7, 2), Cards.make(14, 2)]
	for i in board.size():
		var card := PlaneMesh.new()
		card.size = Vector2(0.15, 0.21)
		var card_node := _textured(card, "cards/card_%02d" % board[i], Vector3.ONE, Vector3(-0.36 + i * 0.18, 0.84, -0.45))
		_view.add_child(card_node)
	var stacks := [[Vector2(-0.15, 0.05), 6, Color("c23b3b")], [Vector2(-0.07, 0.07), 4, Color("e9dcc0")],
		[Vector2(0.06, 0.04), 7, Color("3a5ea8")], [Vector2(0.14, 0.08), 3, Color("d6a447")],
		[Vector2(-0.8, 0.15), 8, Color("c23b3b")], [Vector2(0.85, -0.6), 9, Color("3a5ea8")]]
	var chip := CylinderMesh.new()
	chip.top_radius = 0.033
	chip.bottom_radius = 0.033
	chip.height = 0.014
	chip.radial_segments = 12
	for stack in stacks:
		var at: Vector2 = stack[0]
		for k in int(stack[1]):
			var piece := MeshInstance3D.new()
			piece.mesh = chip
			var material := StandardMaterial3D.new()
			material.albedo_color = (stack[2] as Color).darkened(0.18 if k % 2 else 0.0)
			piece.material_override = material
			piece.position = Vector3(at.x, 0.842 + k * 0.014, at.y)
			_view.add_child(piece)
	_view.add_child(Props3D.candle_dish(Vector3(1.0, 0.835, -0.36), _candle_flames))
	_candle_light = OmniLight3D.new()
	_candle_light.position = Vector3(1.0, 1.15, -0.28)
	_candle_light.light_color = Color(1.0, 0.7, 0.4)
	_candle_light.omni_range = 1.6
	_view.add_child(_candle_light)

	for key in CAST:
		var spot: Array = CAST[key]
		var stand := Node3D.new()
		stand.position = spot[0]
		stand.rotation_degrees.y = spot[1]
		_view.add_child(stand)
		var model := _load_model(key, spot[2])
		stand.add_child(model)
		var found := model.find_children("*", "Skeleton3D", true, false)
		if not found.is_empty():
			_skeletons[key] = found[0]
		for mesh in model.find_children("*", "MeshInstance3D", true, false):
			var instance := mesh as MeshInstance3D
			for surface in instance.mesh.get_surface_count():
				var material := instance.mesh.surface_get_material(surface) as StandardMaterial3D
				if material:
					var own := material.duplicate() as StandardMaterial3D
					own.roughness = 0.95
					own.metallic_specular = 0.15
					if key == "imp":
						own.albedo_color = Color(0.78, 0.86, 0.86)
					instance.set_surface_override_material(surface, own)

	var dust := CPUParticles3D.new()
	dust.amount = 40
	dust.lifetime = 9.0
	dust.preprocess = 9.0
	dust.position = Vector3(0, 1.6, -0.4)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(1.6, 0.7, 0.8)
	dust.spread = 180.0
	dust.initial_velocity_min = 0.01
	dust.initial_velocity_max = 0.04
	dust.gravity = Vector3(0, -0.006, 0)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.016, 0.016)
	var dust_material := StandardMaterial3D.new()
	dust_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dust_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dust_material.albedo_color = Color(1, 0.9, 0.7, 0.5)
	quad.material = dust_material
	dust.mesh = quad
	_view.add_child(dust)


func _load_model(key: String, height: float) -> Node3D:
	var model := (load(MODELS[key]) as PackedScene).instantiate() as Node3D
	var box := AABB()
	var first := true
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		var local := (mesh as MeshInstance3D).get_aabb()
		box = local if first else box.merge(local)
		first = false
	var size := height / maxf(box.size.y, 0.01)
	model.scale = Vector3.ONE * size
	model.position.y = -box.position.y * size
	return model


func _textured(mesh: Mesh, texture: String, uv_scale: Vector3, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_texture = load(TABLE_ART + texture + ".png")
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.uv1_scale = uv_scale
	material.roughness = 0.9
	node.material_override = material
	node.position = at
	return node


func _sprite(texture: String, pixel_size: float, at: Vector3) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = load(TABLE_ART + texture + ".png")
	sprite.pixel_size = pixel_size
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = false
	sprite.position = at
	return sprite


func _frames(prefix: String, count: int) -> Array[Texture2D]:
	var frames: Array[Texture2D] = []
	for i in count:
		frames.append(load(TABLE_ART + "%s%d.png" % [prefix, i]))
	return frames


# ---------------------------------------------------------------- UI

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.add_child(root)

	var shade := TextureRect.new()
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0, 0, 0, 0))
	gradient.set_color(1, Color(0.02, 0, 0.03, 0.9))
	gradient.add_point(0.5, Color(0, 0, 0, 0))
	var vignette := GradientTexture2D.new()
	vignette.gradient = gradient
	vignette.fill = GradientTexture2D.FILL_RADIAL
	vignette.fill_from = Vector2(0.5, 0.55)
	vignette.fill_to = Vector2(1.1, 1.1)
	shade.texture = vignette
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	var top_band := ColorRect.new()
	top_band.color = Color(0.02, 0.01, 0.03, 0.55)
	top_band.position = Vector2(0, 0)
	top_band.size = Vector2(1280, 200)
	top_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_band)

	var logo := TextureRect.new()
	logo.texture = load("res://assets/ui/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_SCALE
	logo.size = Vector2(90, 15) * 8.0
	logo.position = Vector2((1280 - logo.size.x) * 0.5, 54)
	logo.pivot_offset = logo.size * 0.5
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(logo)
	var bob := create_tween().set_loops()
	bob.tween_property(logo, "position:y", 60.0, 1.6).set_trans(Tween.TRANS_SINE)
	bob.tween_property(logo, "position:y", 54.0, 1.6).set_trans(Tween.TRANS_SINE)


	# The START sign: big pixel letters that bob, swell on hover and sink when pressed.
	var start := TextureButton.new()
	start.texture_normal = load("res://assets/ui/start.png")
	start.texture_pressed = load("res://assets/ui/start_pressed.png")
	start.ignore_texture_size = true
	start.stretch_mode = TextureButton.STRETCH_SCALE
	start.size = Vector2(49, 18) * 6.0
	start.position = Vector2((1280 - start.size.x) * 0.5, 478)
	start.pivot_offset = start.size * 0.5
	start.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	start.pressed.connect(_on_start)
	start.mouse_entered.connect(func() -> void: create_tween().tween_property(start, "scale", Vector2.ONE * 1.08, 0.12))
	start.mouse_exited.connect(func() -> void: create_tween().tween_property(start, "scale", Vector2.ONE, 0.12))
	root.add_child(start)
	_start_button = start
	var hop := create_tween().set_loops()
	hop.tween_property(start, "position:y", 466.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	hop.tween_property(start, "position:y", 478.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	var hint := _label(root, 16, Color(COLOR_TEXT, 0.85), "탭해서 시작")
	hint.position = Vector2(0, 600)
	hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	hint.add_theme_constant_override("outline_size", 6)
	var blink := create_tween().set_loops()
	blink.tween_property(hint, "modulate:a", 0.25, 0.8)
	blink.tween_property(hint, "modulate:a", 1.0, 0.8)

	var records_button := _button(root, "기록", "dark", _toggle_records, Vector2(110, 46), 17)
	records_button.position = Vector2(24, 640 if Game.touch_ui else 650)
	if Game.story_seen:
		var story_button := _button(root, "오프닝", "dark", Game.replay_opening, Vector2(110, 46), 17)
		story_button.position = Vector2(144, 640 if Game.touch_ui else 650)
	_music_button = _button(root, Game.music_button_text(), "dark", _on_music, Vector2(130, 46), 17)
	_music_button.position = Vector2(1126, 640 if Game.touch_ui else 650)

	var footer := _label(root, 15, COLOR_MUTED, "홀덤 · 홀짝 · 블랙잭 · 라이어 다이스")
	footer.position = Vector2(0, 676)
	footer.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	footer.add_theme_constant_override("outline_size", 5)

	_records = PanelContainer.new()
	var box := StyleBoxTexture.new()
	box.texture = load(TABLE_ART + "panel_dark.png")
	box.set_texture_margin_all(12)
	box.set_content_margin_all(22)
	_records.add_theme_stylebox_override("panel", box)
	_records.position = Vector2(24, 450)
	_records.visible = false
	root.add_child(_records)
	var records_label := Label.new()
	records_label.add_theme_font_size_override("font_size", 18)
	records_label.add_theme_color_override("font_color", COLOR_TEXT)
	records_label.text = _records_text()
	_records.add_child(records_label)

	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 1.0)


func _records_text() -> String:
	var bought := 0
	for id in Game.UPGRADE_ORDER:
		bought += Game.upgrade_level(id)
	return "최고 도달  %d층\n최고 영혼 칩  %d\n도전 횟수  %d번\n모은 악명  %d\n영구 강화  %d개" % [
		Game.best_floor, Game.best_chips, Game.runs, Game.infamy, bought]


func _label(parent: Control, font_size: int, color: Color, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", Game.font_px(font_size))
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(1280, 40)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _button(parent: Control, text: String, variant: String, on_press: Callable, min_size: Vector2, font_size: int) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Game.tap_size(min_size)
	button.add_theme_font_size_override("font_size", font_size)
	var fg := Color("231a24") if variant == "brass" else COLOR_TEXT
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, fg)
	for state in ["normal", "hover"]:
		button.add_theme_stylebox_override(state, _stylebox("btn_" + variant))
	button.add_theme_stylebox_override("pressed", _stylebox("btn_%s_pressed" % variant))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.pressed.connect(on_press)
	parent.add_child(button)
	return button


func _stylebox(name: String) -> StyleBoxTexture:
	return UIStyle.plaque_box(TABLE_ART + name + ".png")


func _on_start() -> void:
	if _starting:
		return
	_starting = true
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 1.0, 0.5)
	tween.tween_callback(Game.start_game)


func _toggle_records() -> void:
	_records.visible = not _records.visible


func _on_music() -> void:
	Game.toggle_music()
	_music_button.text = Game.music_button_text()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		_on_start()
