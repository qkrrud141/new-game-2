extends Node2D
## A castle floor, seen from above in pixel art. Which monsters sit where, the colours and the
## background come from Game.floor_data().
## Walk with WASD / arrow keys or tap where to go; tap a table (or stand next to it and press E)
## to sit down, which switches to the 3D table. Beat both tables to open the stairs; tap the
## stairs (or press E on them) to climb.
## The world is drawn at 1 game pixel = 4 screen pixels (320x180 -> 1280x720).
## Art comes from tools/make_sprites.py; lighting is a dark CanvasModulate plus point lights.

const PX := 4.0
const ROOM := Rect2(16, 34, 288, 128)
const PLAYER_SPEED := 68.0
const PLAYER_RADIUS := 4.0
const SIT_DISTANCE := 34.0
const STAIRS := Rect2(264, 34, 32, 14)
const START_POSITION := Vector2(160, 150)
const TORCH_X := [72, 120, 200, 248]
const TABLE_SLOTS: Array[Vector2] = [Vector2(96, 92), Vector2(224, 92)]
const STAIRS_TOP := Vector2(280, 44)
## The infamy altar stands on floor 1 only, by the entrance.
const ALTAR := Vector2(34, 132)
const ALTAR_REACH := 22.0
## How many trail points separate each follower from the one in front.
const FOLLOW_GAP := 9

const COLOR_TEXT := Color("ede6d8")
const COLOR_MUTED := Color("a89f8e")
const COLOR_BRASS := Color("d4a24c")
const COLOR_GOLD := Color("f0c66e")
const COLOR_PANEL := Color(0.08, 0.067, 0.06, 0.88)
const UI_FONT := preload("res://assets/fonts/NotoSansKR-Subset.otf")
const SPRITES := "res://assets/sprites/"

var player: CharacterBody2D
## opponent id -> table centre, for this floor.
var tables := {}
var near_table := ""
var on_stairs := false
var near_altar := false

var _world: Node2D
var _player_sprite: Sprite2D
var _player_frames := {}
var _facing := "down"
var _anim_time := 0.0
var _torch_lights: Array[PointLight2D] = []
var _torch_flames: Array[Sprite2D] = []
var _stairs_light: PointLight2D
var _monsters := {}
var _flame_textures: Array[Texture2D] = []
var _time := 0.0

# Tap / click to move (phones have no keyboard).
var _has_target := false
var _target := Vector2.ZERO
var _sit_after_walk := ""
var _climb_after_walk := false
var _altar_after_walk := false
var _altar_sprite: Sprite2D
var _altar_panel: Control
var _altar_rows: VBoxContainer
var _altar_title: Label
var _followers: Array[Node2D] = []
var _follower_sprites: Array[Sprite2D] = []
var _trail: Array[Vector2] = []
var _stuck_time := 0.0

var _floor_label: Label
var _status_label: Label
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _hint_label: Label
var _message_label: Label
var _message_timer := 0.0
## Back from a table (not a fresh arrival on the floor).
var _arrived_from_table := false
var _entrance_root: Control
## Floor-1 entrance: the first monster's threat (first10min.md ①). Sly and dark, not cute.
const ENTRANCE_THREAT := {"goblin": "새 먹잇감이군. 칩이 몇 개나 되나, 영혼 칩이 말이야"}
const ENTRANCE_SECONDS := 2.0


func _ready() -> void:
	_arrived_from_table = Game.has_floor_position
	var ids: Array = Game.floor_opponents()
	for i in ids.size():
		tables[ids[i]] = TABLE_SLOTS[i]
	var cold: bool = Game.floor_data()["cold"]

	_world = Node2D.new()
	_world.scale = Vector2(PX, PX)
	_world.y_sort_enabled = true
	_world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_world)

	var background := Sprite2D.new()
	background.texture = _tex(Game.floor_data()["bg"])
	background.centered = false
	background.z_index = -10
	_world.add_child(background)

	var darkness := CanvasModulate.new()
	darkness.color = Color(0.24, 0.27, 0.38) if cold else Color(0.3, 0.27, 0.38)
	add_child(darkness)

	var flame := "flame_cold_" if cold else "flame_"
	_flame_textures = [_tex(flame + "0"), _tex(flame + "1")]
	_build_walls()
	_build_torches(cold)
	_build_tables()
	_build_props()
	_build_altar()
	_build_player()
	_build_followers()
	_build_dust()
	_build_hud()
	_update_stairs()
	if Game.last_message != "":
		_show_message(Game.last_message)
		Game.last_message = ""
	_show_floor_title()
	Game.play_music("floor")


func _unhandled_input(event: InputEvent) -> void:
	var tapped: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if not tapped:
		return
	# Event position converted to world pixels (works with screen stretching and touch).
	var at: Vector2 = (_world.make_input_local(event) as InputEventMouseButton).position
	_sit_after_walk = ""
	_climb_after_walk = false
	_altar_after_walk = false
	if _altar_panel and _altar_panel.visible:
		return
	if _has_altar() and Rect2(ALTAR - Vector2(12, 26), Vector2(24, 30)).has_point(at):
		_target = ALTAR + Vector2(14, 6)
		_altar_after_walk = true
		_has_target = true
		_stuck_time = 0.0
		return
	if STAIRS.grow(12).has_point(at):
		_target = STAIRS_TOP
		_climb_after_walk = true
		_has_target = true
		_stuck_time = 0.0
		return
	for id in tables:
		if _table_hit_rect(id).has_point(at):
			# Walk to the near side of the table, then sit down.
			_target = _sit_spot(id)
			_sit_after_walk = id
			_has_target = true
			_stuck_time = 0.0
			return
	_target = Vector2(clampf(at.x, ROOM.position.x + 6, ROOM.end.x - 6), clampf(at.y, ROOM.position.y + 4, ROOM.end.y - 4))
	_has_target = true
	_stuck_time = 0.0


func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction != Vector2.ZERO:
		_has_target = false
		_sit_after_walk = ""
		_climb_after_walk = false
		_altar_after_walk = false
	elif _has_target:
		var to_target := _target - player.position
		if to_target.length() < 2.0:
			_has_target = false
		else:
			direction = to_target.normalized()
	# Velocity is in screen space, and the world is drawn PX times larger.
	player.velocity = direction * PLAYER_SPEED * PX
	var before := player.position
	player.move_and_slide()
	_animate_player(direction, delta)
	_move_followers(delta)
	if _has_target and player.position.distance_to(before) < 0.1:
		_stuck_time += delta
		if _stuck_time > 0.4:
			_has_target = false
	if not _has_target and _sit_after_walk != "":
		var id := _sit_after_walk
		_sit_after_walk = ""
		if player.position.distance_to(_sit_spot(id)) < SIT_DISTANCE:
			near_table = id
			_interact()
			return

	near_table = ""
	for id in tables:
		if player.position.distance_to(_sit_spot(id)) < SIT_DISTANCE:
			near_table = id
	on_stairs = STAIRS.grow(6).has_point(player.position)
	near_altar = _has_altar() and player.position.distance_to(ALTAR) < ALTAR_REACH
	_update_prompt()
	if not _has_target and _altar_after_walk:
		_altar_after_walk = false
		if near_altar:
			_open_altar()
	if not _has_target and _climb_after_walk:
		_climb_after_walk = false
		if on_stairs:
			_interact()

	if Input.is_action_just_pressed("interact") and not (_altar_panel and _altar_panel.visible):
		_interact()

	if _message_timer > 0.0:
		_message_timer -= delta
		if _message_timer <= 0.0:
			var fade := create_tween()
			fade.tween_property(_message_label, "modulate:a", 0.0, 0.4)


func _process(delta: float) -> void:
	_time += delta
	# Torches flicker: light energy wobbles and the flame swaps frames.
	for i in _torch_lights.size():
		var wobble := sin(_time * 9.0 + i * 1.7) * 0.08 + sin(_time * 23.0 + i) * 0.05
		_torch_lights[i].energy = 1.15 + wobble
		_torch_flames[i].texture = _flame_textures[int(_time * 6.0 + i) % 2]
	if _altar_sprite:
		_altar_sprite.texture = _tex("altar_%d" % (int(_time * 5.0) % 2))
	if _stairs_light and _stairs_light.visible:
		_stairs_light.energy = 0.9 + sin(_time * 3.0) * 0.25
	if _prompt_panel.visible:
		_prompt_panel.position.y += sin(_time * 4.0) * 0.15


# ---------------------------------------------------------------- world

func _build_walls() -> void:
	var body := StaticBody2D.new()
	_world.add_child(body)
	_add_box(body, Rect2(0, 0, 320, 36))
	_add_box(body, Rect2(0, 162, 320, 18))
	_add_box(body, Rect2(0, 0, 18, 180))
	_add_box(body, Rect2(302, 0, 18, 180))


func _build_torches(cold: bool) -> void:
	var glow := _light_texture()
	for x in TORCH_X:
		var torch := Node2D.new()
		torch.position = Vector2(x, 20)
		torch.z_index = 1
		_world.add_child(torch)
		var bracket := Sprite2D.new()
		bracket.texture = _tex("torch")
		bracket.position = Vector2(0, 0)
		torch.add_child(bracket)
		var flame := Sprite2D.new()
		flame.texture = _flame_textures[0]
		flame.position = Vector2(0, -7)
		torch.add_child(flame)
		_torch_flames.append(flame)
		var light := PointLight2D.new()
		light.texture = glow
		light.texture_scale = 0.75
		light.color = Color(0.45, 0.72, 1.0) if cold else Color(1.0, 0.7, 0.42)
		light.energy = 1.05
		light.position = Vector2(0, -4)
		torch.add_child(light)
		_torch_lights.append(light)

	_stairs_light = PointLight2D.new()
	_stairs_light.texture = glow
	_stairs_light.texture_scale = 0.6
	_stairs_light.color = Color(1.0, 0.82, 0.45)
	_stairs_light.position = Vector2(280, 24)
	_world.add_child(_stairs_light)


func _build_tables() -> void:
	var glow := _light_texture()
	var body := StaticBody2D.new()
	_world.add_child(body)
	for id in tables:
		var center: Vector2 = tables[id]
		var art: String = Game.opponent(id)["art"]
		var beaten := Game.defeated.has(id)

		# A beaten monster leaves its seat and follows the player instead.
		if not beaten:
			var monster := Node2D.new()
			monster.position = center + Vector2(0, -16)
			_world.add_child(monster)
			var monster_sprite := _sprite(_tex(art + "_0"))
			monster.add_child(monster_sprite)
			_monsters[id] = monster_sprite
			var bob := create_tween().set_loops()
			bob.tween_property(monster_sprite, "position:y", -1.0, 0.8).set_trans(Tween.TRANS_SINE)
			bob.tween_property(monster_sprite, "position:y", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
			_start_blinking(art, monster_sprite)

		var table := Node2D.new()
		table.position = center + Vector2(0, 18)
		_world.add_child(table)
		table.add_child(_sprite(_tex("table")))

		var dealer := Node2D.new()
		dealer.position = center + Vector2(-37, 4)
		_world.add_child(dealer)
		dealer.add_child(_sprite(_tex("dealer")))

		var lamp := PointLight2D.new()
		lamp.texture = glow
		lamp.texture_scale = 0.8
		lamp.color = Color(1.0, 0.86, 0.6)
		lamp.energy = 1.0
		lamp.position = center + Vector2(0, -4)
		_world.add_child(lamp)

		_add_box(body, Rect2(center.x - 30, center.y - 30, 60, 46))
		_add_box(body, Rect2(center.x - 43, center.y - 2, 12, 7))



func _build_props() -> void:
	var body := StaticBody2D.new()
	_world.add_child(body)
	for spot in [Vector2(28, 52), Vector2(42, 50), Vector2(30, 66)]:
		_prop("barrel", spot)
		_add_box(body, Rect2(spot.x - 7, spot.y - 6, 14, 6))
	for spot in [Vector2(290, 152), Vector2(290, 136), Vector2(274, 152)]:
		_prop("crate", spot)
		_add_box(body, Rect2(spot.x - 8, spot.y - 7, 16, 7))
	_prop("bones", Vector2(56, 152))
	_prop("skull", Vector2(66, 150))
	_prop("bones", Vector2(250, 60))
	_prop("skull", Vector2(36, 148))


func _build_player() -> void:
	for dir in ["down", "up", "side"]:
		_player_frames[dir] = [_tex("player_%s_0" % dir), _tex("player_%s_1" % dir)]
	player = CharacterBody2D.new()
	player.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = PLAYER_RADIUS
	shape.shape = circle
	shape.position = Vector2(0, -2)
	player.add_child(shape)
	var shadow := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 12:
		points.append(Vector2.from_angle(TAU * i / 12.0) * Vector2(5, 2))
	shadow.polygon = points
	shadow.color = Color(0, 0, 0, 0.35)
	player.add_child(shadow)
	_player_sprite = _sprite(_player_frames["down"][0])
	player.add_child(_player_sprite)
	var lantern := PointLight2D.new()
	lantern.texture = _light_texture()
	lantern.texture_scale = 0.45
	lantern.energy = 0.8
	lantern.color = Color(1.0, 0.9, 0.75)
	lantern.position = Vector2(0, -8)
	player.add_child(lantern)
	player.position = Game.player_floor_position if Game.has_floor_position else START_POSITION
	_world.add_child(player)


func _has_altar() -> bool:
	return Game.floor_number == 1


func _build_altar() -> void:
	if not _has_altar():
		return
	var node := Node2D.new()
	node.position = ALTAR
	_world.add_child(node)
	_altar_sprite = _sprite(_tex("altar_0"))
	node.add_child(_altar_sprite)
	var glow := PointLight2D.new()
	glow.texture = _light_texture()
	glow.texture_scale = 0.5
	glow.color = Color(0.7, 0.4, 1.0)
	glow.energy = 1.1
	glow.position = Vector2(0, -18)
	node.add_child(glow)
	var body := StaticBody2D.new()
	_world.add_child(body)
	_add_box(body, Rect2(ALTAR.x - 8, ALTAR.y - 6, 16, 6))


## Beaten monsters walk behind the player, each one a few steps further back.
func _build_followers() -> void:
	for i in Game.companions.size():
		var art: String = Game.opponents[Game.companions[i]]["art"]
		var node := Node2D.new()
		node.position = player.position + Vector2(0, 4 + i * 6)
		_world.add_child(node)
		var shadow := Polygon2D.new()
		var points := PackedVector2Array()
		for k in 12:
			points.append(Vector2.from_angle(TAU * k / 12.0) * Vector2(6, 2))
		shadow.polygon = points
		shadow.color = Color(0, 0, 0, 0.3)
		node.add_child(shadow)
		var sprite := _sprite(_tex(art + "_0"))
		sprite.scale = Vector2(0.85, 0.85)
		sprite.offset *= 1.0
		node.add_child(sprite)
		_start_blinking(art, sprite)
		_followers.append(node)
		_follower_sprites.append(sprite)
	for k in (Game.companions.size() + 1) * FOLLOW_GAP:
		_trail.append(player.position + Vector2(0, k * 0.6))


func _move_followers(delta: float) -> void:
	if _followers.is_empty():
		return
	if _trail.is_empty() or player.position.distance_to(_trail[0]) > 1.5:
		_trail.push_front(player.position)
		if _trail.size() > (_followers.size() + 1) * FOLLOW_GAP:
			_trail.pop_back()
	for i in _followers.size():
		var node := _followers[i]
		var target: Vector2 = _trail[mini((i + 1) * FOLLOW_GAP, _trail.size() - 1)]
		var before := node.position
		node.position = node.position.lerp(target, minf(1.0, delta * 10.0))
		var step := node.position - before
		var sprite := _follower_sprites[i]
		if absf(step.x) > 0.05:
			sprite.flip_h = step.x < 0.0
		# A little hop while walking.
		sprite.position.y = -absf(sin(_time * 12.0 + i)) * 1.5 if step.length() > 0.05 else 0.0


func _build_dust() -> void:
	var dust := CPUParticles2D.new()
	dust.amount = 36
	dust.lifetime = 7.0
	dust.preprocess = 7.0
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(140, 64)
	dust.position = Vector2(160, 98)
	dust.direction = Vector2(0.3, -1)
	dust.spread = 40.0
	dust.gravity = Vector2.ZERO
	dust.initial_velocity_min = 1.5
	dust.initial_velocity_max = 4.0
	dust.scale_amount_min = 0.6
	dust.scale_amount_max = 1.2
	dust.color = Color(1.0, 0.85, 0.6, 0.35)
	dust.z_index = 5
	_world.add_child(dust)


func _animate_player(direction: Vector2, delta: float) -> void:
	if direction != Vector2.ZERO:
		if absf(direction.x) > absf(direction.y):
			_facing = "side"
			_player_sprite.flip_h = direction.x < 0.0
		else:
			_facing = "up" if direction.y < 0.0 else "down"
			_player_sprite.flip_h = false
		_anim_time += delta
	else:
		_anim_time = 0.0
	var frame := int(_anim_time * 7.0) % 2 if direction != Vector2.ZERO else 0
	_player_sprite.texture = _player_frames[_facing][frame]


func _start_blinking(art: String, sprite: Sprite2D) -> void:
	var open := _tex(art + "_0")
	var shut := _tex(art + "_1")
	var blink := create_tween().set_loops()
	blink.tween_interval(randf_range(2.0, 3.5))
	blink.tween_callback(func() -> void: sprite.texture = shut)
	blink.tween_interval(0.14)
	blink.tween_callback(func() -> void: sprite.texture = open)


func _update_stairs() -> void:
	_stairs_light.visible = Game.all_defeated()


func _sit_spot(id: String) -> Vector2:
	return tables[id] + Vector2(0, 26)


func _table_hit_rect(id: String) -> Rect2:
	var center: Vector2 = tables[id]
	return Rect2(center.x - 34, center.y - 34, 68, 56)


# ---------------------------------------------------------------- HUD

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.default_font = UI_FONT
	root.theme = theme
	layer.add_child(root)

	var title_panel := _panel(root, Vector2(20, 16))
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 0)
	title_panel.add_child(title_box)
	_floor_label = _label(title_box, 24, COLOR_BRASS)
	_floor_label.text = "마왕성 %d층" % Game.floor_number
	var area := _label(title_box, 15, COLOR_MUTED)
	area.text = "%s · %s" % [Game.floor_data()["area"], Game.floor_data()["subtitle"]]

	# Bottom right, so the stairs in the top-right corner stay visible.
	var status_panel := _panel(root, Vector2(0, 0))
	status_panel.anchor_left = 1.0
	status_panel.anchor_right = 1.0
	status_panel.anchor_top = 1.0
	status_panel.anchor_bottom = 1.0
	status_panel.offset_left = -520
	status_panel.offset_right = -20
	status_panel.offset_top = -94
	status_panel.offset_bottom = -44
	status_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 10)
	status_row.alignment = BoxContainer.ALIGNMENT_END
	status_panel.add_child(status_row)
	var chip := TextureRect.new()
	chip.texture = _tex("chip_icon")
	chip.custom_minimum_size = Vector2(24, 24)
	chip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	chip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	status_row.add_child(chip)
	_status_label = _label(status_row, 17, COLOR_TEXT)
	var shorts: Array[String] = []
	for id in Game.companions:
		var short := String(Game.opponents[id]["name"]).split(" ")[0]
		shorts.append(short if Game.charges_left(id) > 0 else short + "(씀)")
	var companions := "없음" if shorts.is_empty() else ", ".join(shorts)
	_status_label.text = "영혼 칩 %d   ·   동료: %s   ·   악명 %d" % [Game.soul_chips, companions, Game.infamy]

	# Name plates under the tables (in the HUD layer so they stay crisp and unlit).
	for id in tables:
		var data := Game.opponent(id)
		var beaten := Game.defeated.has(id)
		var plate := _label(root, 16, COLOR_MUTED if beaten else COLOR_TEXT)
		plate.text = "빈 테이블 · 이김" if beaten else "%s · 칩 %d · 현상금 %d" % [data["name"], int(data["chips"]), int(data.get("bounty", 0))]
		plate.add_theme_constant_override("outline_size", 6)
		plate.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plate.size = Vector2(300, 24)
		plate.position = (tables[id] + Vector2(0, 21)) * PX - Vector2(150, 0)

	var music := Button.new()
	music.text = Game.music_button_text()
	music.add_theme_font_size_override("font_size", 16)
	_plaque(music, "dark")
	music.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	music.add_theme_color_override("font_color", COLOR_TEXT)
	# Bottom left, clear of the stairs in the top-right corner.
	music.anchor_top = 1.0
	music.anchor_bottom = 1.0
	music.offset_left = 20
	music.offset_right = 150
	music.offset_top = -106 if Game.touch_ui else -94
	music.offset_bottom = -50
	music.pressed.connect(func() -> void:
		Game.toggle_music()
		music.text = Game.music_button_text())
	root.add_child(music)

	_message_label = _label(root, 18, COLOR_TEXT)
	_message_label.position = Vector2(0, 92)
	_message_label.size = Vector2(1280, 56)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.add_theme_constant_override("outline_size", 8)
	_message_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))

	_prompt_panel = _panel(root, Vector2.ZERO)
	_prompt_panel.add_theme_stylebox_override("panel", _box(Color(0.1, 0.08, 0.06, 0.94), COLOR_GOLD, 10, 10))
	_prompt_label = _label(_prompt_panel, 17, COLOR_GOLD)
	_prompt_panel.visible = false

	_hint_label = _label(root, 16, COLOR_MUTED)
	_hint_label.position = Vector2(0, 686)
	_hint_label.size = Vector2(1280, 24)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_constant_override("outline_size", 6)
	_hint_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_hint_label.text = "바닥을 탭하면 걸어가고, 테이블을 탭하면 앉아요" + ("" if Game.touch_ui else "  ·  키보드: WASD·방향키, E")
	_build_altar_panel(root)


## "고블린·쥐의 칩을 모두 따라" with the names of the monsters still at their tables.
func _stairs_goal() -> String:
	var names: Array[String] = []
	for id in Game.floor_opponents():
		if not Game.defeated.has(id):
			names.append(String(Game.opponent(id)["name"]).split(" ")[0])
	return "%s의 칩을 모두 따라" % "·".join(names)


## The first arrival of a run on floor 1 (the opening's "let's take the demon king" leads
## straight into a first opponent and a number).
func _entrance_hook_due() -> bool:
	return Game.floor_number == 1 and Game.defeated.is_empty() and not _arrived_from_table


## After the floor title: the first monster's threat line over its head, and one goal line.
## Two seconds, then both fade. No box behind the goal line (first10min.md ①).
func _show_entrance_hook() -> void:
	var first_id: String = Game.floor_opponents()[0]
	var data := Game.opponent(first_id)
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.modulate.a = 0.0
	layer.add_child(root)
	_entrance_root = root

	var bubble := PanelContainer.new()
	bubble.add_theme_stylebox_override("panel", _box(Color(0.08, 0.06, 0.07, 0.94), Color(COLOR_BRASS, 0.6), 8, 10))
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bubble)
	var bubble_box := VBoxContainer.new()
	bubble_box.add_theme_constant_override("separation", 2)
	bubble.add_child(bubble_box)
	var who := _label(bubble_box, 15, COLOR_BRASS)
	who.text = data["name"]
	var line := _label(bubble_box, 18, COLOR_TEXT)
	line.text = "“%s”" % ENTRANCE_THREAT.get(first_id, "새 먹잇감이군.")
	bubble.reset_size()
	var head: Vector2 = (tables[first_id] + Vector2(0, -36)) * PX
	bubble.position = Vector2(clampf(head.x - 40.0, 16.0, 1264.0 - bubble.size.x), head.y - bubble.size.y)

	var goal := _label(root, 30, COLOR_GOLD)
	goal.text = "마왕까지 %d층  ·  첫 상대 %s %d칩" % [Game.TOP_FLOOR, String(data["name"]).split(" ")[0], int(data["chips"])]
	goal.add_theme_constant_override("outline_size", 12)
	goal.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Between the table name plates (y 452-476) and the player standing at the door.
	goal.position = Vector2(0, 484)
	goal.size = Vector2(1280, 44)

	var tween := create_tween()
	tween.tween_property(root, "modulate:a", 1.0, 0.3)
	tween.tween_interval(ENTRANCE_SECONDS)
	tween.tween_property(root, "modulate:a", 0.0, 0.5)
	tween.tween_callback(layer.queue_free)


func _show_floor_title() -> void:
	var title := Label.new()
	title.text = "마왕성 %d층\n%s" % [Game.floor_number, Game.floor_data()["area"]]
	title.add_theme_font_override("font", UI_FONT)
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title.add_theme_constant_override("outline_size", 16)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 250)
	title.size = Vector2(1280, 160)
	title.modulate.a = 0.0
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	layer.add_child(title)
	var tween := create_tween()
	tween.tween_property(title, "modulate:a", 1.0, 0.5)
	tween.tween_interval(1.0)
	tween.tween_property(title, "modulate:a", 0.0, 0.6)
	tween.tween_callback(layer.queue_free)
	if _entrance_hook_due():
		tween.tween_callback(_show_entrance_hook)


func _update_prompt() -> void:
	var text := ""
	var anchor := Vector2.ZERO
	if near_table != "":
		var data := Game.opponent(near_table)
		anchor = tables[near_table] + Vector2(0, -40)
		if Game.defeated.has(near_table):
			text = "빈 테이블 · %s은(는) 이제 내 뒤를 따라다닌다" % data["name"]
		else:
			text = "탭 또는 E: %s · %s · 상대 칩 %d · %s" % [Game.GAME_NAMES.get(Game.floor_game(), "홀덤"), data["name"], data["chips"], _stake_text()]
	elif near_altar:
		anchor = ALTAR + Vector2(0, -28)
		text = "탭 또는 E: 악명 제단 · 모은 악명 %d" % Game.infamy
	elif on_stairs:
		anchor = Vector2(280, 20)
		if Game.can_go_up():
			text = "탭 또는 E: %d층으로 올라가기" % (Game.floor_number + 1)
		elif Game.all_defeated():
			text = "%d층부터는 아직 만드는 중이에요" % (Game.floor_number + 1)
		else:
			text = "계단이 잠겨 있다 · %s" % _stairs_goal()
	if text == "":
		_prompt_panel.visible = false
		return
	_prompt_label.text = text
	_prompt_panel.visible = true
	_prompt_panel.reset_size()
	var screen := anchor * PX
	_prompt_panel.position = Vector2(clampf(screen.x - _prompt_panel.size.x * 0.5, 12, 1268 - _prompt_panel.size.x), clampf(screen.y - _prompt_panel.size.y, 90, 640))


## The stake line for this floor's game, for the table prompt.
func _stake_text() -> String:
	match Game.floor_game():
		"oddeven":
			var r := Game.bets()
			return "한 판 %d~%d칩" % [r[0], r[1]]
		"blackjack", "liar":
			return "참가비 %d칩" % Game.ante()
	var b := Game.blinds()
	return "블라인드 %d/%d" % [b[0], b[1]]


func _interact() -> void:
	if _altar_panel and _altar_panel.visible:
		return
	if near_altar and near_table == "":
		_open_altar()
		return
	if near_table != "":
		if Game.defeated.has(near_table):
			_show_message("빈 테이블이다. %s은(는) 이제 내 동료다." % Game.opponent(near_table)["name"])
			return
		Game.enter_table(near_table, player.position)
	elif on_stairs:
		if Game.can_go_up():
			_play_climb()
		elif Game.all_defeated():
			_show_message("%d층부터는 %s 테이블이에요. 아직 만드는 중!" % [Game.floor_number + 1, Game.GAME_NAMES.get(Game.floor_game(Game.floor_number + 1), "새 게임")])
		else:
			_show_message("계단이 잠겨 있다. %s." % _stairs_goal())


func _play_climb() -> void:
	set_physics_process(false)
	_player_sprite.texture = _player_frames["up"][0]
	var tween := create_tween()
	tween.tween_property(player, "position", STAIRS_TOP + Vector2(0, -16), 0.5)
	tween.tween_callback(Game.go_up)


# ---------------------------------------------------------------- infamy altar

func _build_altar_panel(root: Control) -> void:
	_altar_panel = Control.new()
	_altar_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_altar_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_altar_panel.visible = false
	root.add_child(_altar_panel)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_altar_panel.add_child(dim)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(Color(0.09, 0.06, 0.11, 0.97), Color(0.7, 0.45, 1.0), 12, 22))
	card.position = Vector2(250, 70)
	card.custom_minimum_size = Vector2(780, 0)
	_altar_panel.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	card.add_child(column)
	_altar_title = _label(column, 28, Color(0.82, 0.66, 1.0))
	var about := _label(column, 15, COLOR_MUTED)
	about.text = "악명은 죽어도 사라지지 않는다. 결판에서 이기면 +1, 몬스터를 이기면 +3×층, 층을 돌파하면 +5×층."
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size = Vector2(736, 0)
	_altar_rows = VBoxContainer.new()
	_altar_rows.add_theme_constant_override("separation", 8)
	column.add_child(_altar_rows)
	var close := _altar_button("닫기", "dark")
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.pressed.connect(_close_altar)
	column.add_child(close)


func _altar_button(text: String, variant: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Game.tap_size(Vector2(150, 54))
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", COLOR_TEXT)
	button.add_theme_color_override("font_disabled_color", Color(COLOR_TEXT, 0.4))
	_plaque(button, variant)
	return button


## Gives a button the demon-castle plaque look shared with the table and title screens.
func _plaque(button: Button, variant: String) -> void:
	var art := "res://assets/table/btn_%s" % variant
	button.add_theme_stylebox_override("normal", UIStyle.plaque_box(art + ".png"))
	button.add_theme_stylebox_override("hover", UIStyle.plaque_box(art + ".png"))
	button.add_theme_stylebox_override("pressed", UIStyle.plaque_box(art + "_pressed.png"))
	button.add_theme_stylebox_override("disabled", UIStyle.plaque_box(art + "_disabled.png"))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _open_altar() -> void:
	if not _altar_panel:
		return
	_has_target = false
	_refresh_altar()
	_altar_panel.visible = true
	_altar_panel.modulate.a = 0.0
	create_tween().tween_property(_altar_panel, "modulate:a", 1.0, 0.2)


func _close_altar() -> void:
	_altar_panel.visible = false
	_refresh_status()


func _refresh_altar() -> void:
	_altar_title.text = "악명 제단  ·  모은 악명 %d" % Game.infamy
	for child in _altar_rows.get_children():
		child.queue_free()
	for id in Game.UPGRADE_ORDER:
		var data: Dictionary = Game.UPGRADES[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		_altar_rows.add_child(row)
		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 0)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var levels: int = data["costs"].size()
		var pips := "●".repeat(Game.upgrade_level(id)) + "○".repeat(levels - Game.upgrade_level(id))
		var name_label := _label(info, 20, COLOR_GOLD)
		name_label.text = "%s  %s" % [data["name"], pips]
		var desc := _label(info, 15, COLOR_TEXT)
		desc.text = data["desc"]
		var buy: Button
		if Game.upgrade_maxed(id):
			buy = _altar_button("완료", "dark")
			buy.disabled = true
		else:
			buy = _altar_button("악명 %d" % Game.upgrade_cost(id), "soul")
			buy.disabled = Game.infamy < Game.upgrade_cost(id)
			buy.pressed.connect(_buy_upgrade.bind(id))
		row.add_child(buy)


func _buy_upgrade(id: String) -> void:
	if Game.buy_upgrade(id):
		_show_message("%s! 영원히 강해졌다." % Game.UPGRADES[id]["name"])
		_refresh_altar()
		_refresh_status()


func _refresh_status() -> void:
	var shorts: Array[String] = []
	for id in Game.companions:
		var short := String(Game.opponents[id]["name"]).split(" ")[0]
		shorts.append(short if Game.charges_left(id) > 0 else short + "(씀)")
	var companions := "없음" if shorts.is_empty() else ", ".join(shorts)
	_status_label.text = "영혼 칩 %d   ·   동료: %s   ·   악명 %d" % [Game.soul_chips, companions, Game.infamy]


func _show_message(text: String) -> void:
	_message_label.text = text
	_message_label.modulate.a = 1.0
	_message_timer = 5.0


# ---------------------------------------------------------------- helpers

func _tex(name: String) -> Texture2D:
	return load(SPRITES + name + ".png")


## A sprite whose origin is at its feet (bottom centre), for y-sorting.
func _sprite(texture: Texture2D) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.offset = Vector2(-floorf(texture.get_width() * 0.5), -texture.get_height())
	return sprite


func _prop(name: String, at: Vector2) -> void:
	var node := Node2D.new()
	node.position = at
	_world.add_child(node)
	node.add_child(_sprite(_tex(name)))


func _light_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.add_point(0.45, Color(1, 1, 1, 0.45))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 128
	texture.height = 128
	return texture


func _add_box(body: StaticBody2D, rect: Rect2) -> void:
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.get_center()
	body.add_child(shape)


func _panel(parent: Control, at: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(COLOR_PANEL, Color(COLOR_BRASS, 0.6), 10, 12))
	panel.position = at
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	return panel


func _label(parent: Control, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", Game.font_px(font_size))
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _box(bg: Color, border: Color, radius: int, padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(1 if border.a > 0.0 else 0)
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(padding)
	return box
