extends Node2D
## Castle floor 1 (prototype), seen from above in 2D.
## Walk with WASD or arrow keys, press E next to a table to sit down (switches to the 3D table).
## Placeholder art: everything is drawn with shapes until real sprites exist.

const ROOM := Rect2(80, 100, 1120, 560)
const WALL := 24.0
const PLAYER_SPEED := 260.0
const PLAYER_RADIUS := 14.0
const TABLE_SIZE := Vector2(150, 90)
const SIT_DISTANCE := 125.0
const STAIRS := Rect2(1080, 124, 96, 72)
const START_POSITION := Vector2(640, 600)

const COLOR_BG := Color("14110f")
const COLOR_FLOOR := Color("2b2420")
const COLOR_FLOOR_LINE := Color("332b26")
const COLOR_WALL := Color("4a4038")
const COLOR_FELT := Color("1f3a2e")
const COLOR_WOOD := Color("6b4a2f")
const COLOR_BRASS := Color("d4a24c")

var tables := {
	"goblin": Vector2(400, 330),
	"rat": Vector2(880, 330),
}

var player: CharacterBody2D
var near_table := ""
var on_stairs := false

# Tap / click to move (phones have no keyboard).
var _has_target := false
var _target := Vector2.ZERO
var _sit_after_walk := ""
var _stuck_time := 0.0

var _floor_label: Label
var _status_label: Label
var _prompt_label: Label
var _message_label: Label
var _message_timer := 0.0


func _ready() -> void:
	_build_walls()
	_build_tables()
	_build_player()
	_build_hud()
	if Game.last_message != "":
		_show_message(Game.last_message)
		Game.last_message = ""
	else:
		_show_message("마왕성 1층 · 지하 감옥. 테이블을 탭하거나, 다가가서 E를 눌러 앉으세요.")
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	var tapped: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if not tapped:
		return
	# Event position converted to this node's space (works with screen stretching and touch).
	var at: Vector2 = (make_input_local(event) as InputEventMouseButton).position
	_sit_after_walk = ""
	for id in tables:
		var center: Vector2 = tables[id]
		var hit := Rect2(center - TABLE_SIZE * 0.5, TABLE_SIZE).grow(40)
		if hit.has_point(at):
			# Walk to the near side of the table, then sit down.
			_target = center + Vector2(0, TABLE_SIZE.y * 0.5 + 40)
			_sit_after_walk = id
			_has_target = true
			_stuck_time = 0.0
			return
	_target = Vector2(clampf(at.x, ROOM.position.x + 20, ROOM.end.x - 20), clampf(at.y, ROOM.position.y + 20, ROOM.end.y - 20))
	_has_target = true
	_stuck_time = 0.0


func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction != Vector2.ZERO:
		_has_target = false
		_sit_after_walk = ""
	elif _has_target:
		var to_target := _target - player.position
		if to_target.length() < 8.0:
			_has_target = false
		else:
			direction = to_target.normalized()
	player.velocity = direction * PLAYER_SPEED
	var before := player.position
	player.move_and_slide()
	if _has_target and player.position.distance_to(before) < 0.5:
		_stuck_time += delta
		if _stuck_time > 0.4:
			_has_target = false
	if not _has_target and _sit_after_walk != "":
		var id := _sit_after_walk
		_sit_after_walk = ""
		if player.position.distance_to(tables[id]) < SIT_DISTANCE:
			near_table = id
			_interact()
			return

	near_table = ""
	for id in tables:
		if player.position.distance_to(tables[id]) < SIT_DISTANCE:
			near_table = id
	on_stairs = STAIRS.grow(20).has_point(player.position)
	_update_prompt()

	if Input.is_action_just_pressed("interact"):
		_interact()

	if _message_timer > 0.0:
		_message_timer -= delta
		if _message_timer <= 0.0:
			_message_label.text = ""


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), COLOR_BG)
	draw_rect(ROOM, COLOR_FLOOR)
	var tile := 56.0
	var x := ROOM.position.x
	while x < ROOM.end.x:
		draw_line(Vector2(x, ROOM.position.y), Vector2(x, ROOM.end.y), COLOR_FLOOR_LINE, 1.0)
		x += tile
	var y := ROOM.position.y
	while y < ROOM.end.y:
		draw_line(Vector2(ROOM.position.x, y), Vector2(ROOM.end.x, y), COLOR_FLOOR_LINE, 1.0)
		y += tile
	draw_rect(ROOM.grow(WALL * 0.5), COLOR_WALL, false, WALL)

	# Stairs to floor 2.
	var stairs_color := COLOR_BRASS if Game.all_defeated() else Color("5c5047")
	for i in 4:
		var step := Rect2(STAIRS.position + Vector2(0, i * 18), Vector2(STAIRS.size.x - i * 14, 14))
		draw_rect(step, stairs_color)

	for id in tables:
		var center: Vector2 = tables[id]
		var data := Game.opponent(id)
		var rect := Rect2(center - TABLE_SIZE * 0.5, TABLE_SIZE)
		draw_rect(rect.grow(6), COLOR_WOOD)
		draw_rect(rect, COLOR_FELT)
		var seat := center + Vector2(0, -TABLE_SIZE.y * 0.5 - 26)
		var monster_color: Color = data["color"]
		if Game.defeated.has(id):
			monster_color = monster_color.darkened(0.6)
		draw_circle(seat, 22, monster_color)
		draw_circle(seat + Vector2(-8, -4), 4, Color("f0c66e"))
		draw_circle(seat + Vector2(8, -4), 4, Color("f0c66e"))
		# Chip pile on the felt.
		draw_circle(center + Vector2(-20, 10), 9, Color("e2553a"))
		draw_circle(center + Vector2(4, 14), 9, COLOR_BRASS)
		# Every table has a dealer at its left side: skeleton in a black vest with a green visor.
		var dealer := _dealer_spot(center)
		draw_circle(dealer, 17, Color("1b1714"))
		draw_circle(dealer + Vector2(0, -2), 10, Color("e6dec7"))
		draw_rect(Rect2(dealer + Vector2(-12, -14), Vector2(24, 6)), Color("1f8c52"))
		draw_rect(Rect2(dealer + Vector2(-4, 10), Vector2(8, 5)), Color("e2553a"))


func _build_walls() -> void:
	var body := StaticBody2D.new()
	add_child(body)
	var pieces := [
		Rect2(ROOM.position.x - WALL, ROOM.position.y - WALL, ROOM.size.x + WALL * 2, WALL),
		Rect2(ROOM.position.x - WALL, ROOM.end.y, ROOM.size.x + WALL * 2, WALL),
		Rect2(ROOM.position.x - WALL, ROOM.position.y, WALL, ROOM.size.y),
		Rect2(ROOM.end.x, ROOM.position.y, WALL, ROOM.size.y),
	]
	for piece: Rect2 in pieces:
		_add_box(body, piece.get_center(), piece.size)


func _build_tables() -> void:
	var body := StaticBody2D.new()
	add_child(body)
	for id in tables:
		var center: Vector2 = tables[id]
		_add_box(body, center, TABLE_SIZE + Vector2(12, 12))
		_add_box(body, _dealer_spot(center), Vector2(34, 34))
		var data := Game.opponent(id)
		var label := Label.new()
		label.text = data["name"] + ("  (이김)" if Game.defeated.has(id) else "")
		label.add_theme_font_size_override("font_size", 16)
		label.add_theme_color_override("font_color", Color("ede6d8"))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size = Vector2(220, 24)
		label.position = center + Vector2(-110, TABLE_SIZE.y * 0.5 + 12)
		add_child(label)


func _build_player() -> void:
	player = CharacterBody2D.new()
	player.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = PLAYER_RADIUS
	shape.shape = circle
	player.add_child(shape)
	var body := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 20:
		points.append(Vector2.from_angle(TAU * i / 20.0) * PLAYER_RADIUS)
	body.polygon = points
	body.color = Color("ede6d8")
	player.add_child(body)
	var chip := Polygon2D.new()
	chip.polygon = PackedVector2Array([Vector2(-5, -5), Vector2(5, -5), Vector2(5, 5), Vector2(-5, 5)])
	chip.color = Color("e2553a")
	player.add_child(chip)
	player.position = Game.player_floor_position if Game.has_floor_position else START_POSITION
	add_child(player)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_floor_label = _make_label(layer, Vector2(28, 24), 22, Color("d4a24c"))
	_floor_label.text = "마왕성 %d층 · 지하 감옥" % Game.floor_number
	_status_label = _make_label(layer, Vector2(520, 28), 16, Color("ede6d8"))
	_status_label.size = Vector2(732, 24)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var companions := "없음" if Game.companions.is_empty() else ", ".join(Game.companions)
	_status_label.text = "영혼 칩 %d   ·   %s   ·   동료: %s" % [Game.soul_chips, Game.reputation_text(), companions]
	_prompt_label = _make_label(layer, Vector2(0, 672), 18, Color("f0c66e"))
	_prompt_label.size = Vector2(1280, 28)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label = _make_label(layer, Vector2(0, 64), 17, Color("ede6d8"))
	_message_label.size = Vector2(1280, 28)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _update_prompt() -> void:
	if near_table != "":
		var data := Game.opponent(near_table)
		if Game.defeated.has(near_table):
			_prompt_label.text = "%s · 이미 이긴 상대 (동료가 되었다)" % data["name"]
		else:
			_prompt_label.text = "E: %s의 홀덤 테이블에 앉기 · 상대 칩 %d · 딜러 있음" % [data["name"], data["chips"]]
	elif on_stairs:
		_prompt_label.text = "E: 2층으로 올라가기" if Game.all_defeated() else "계단이 잠겨 있다. 이 층의 두 테이블을 모두 이겨야 한다."
	else:
		_prompt_label.text = "화면을 탭하거나 WASD·방향키로 이동 · 테이블을 탭하면 앉기"


func _interact() -> void:
	if near_table != "":
		if Game.defeated.has(near_table):
			_show_message("이미 이긴 상대다. 이제 내 편이다.")
			return
		Game.enter_table(near_table, player.position)
	elif on_stairs and Game.all_defeated():
		_show_message("프로토타입은 여기까지! 2층은 아직 만드는 중이에요.")


func _dealer_spot(table_center: Vector2) -> Vector2:
	return table_center + Vector2(-TABLE_SIZE.x * 0.5 - 30, 0)


func _show_message(text: String) -> void:
	_message_label.text = text
	_message_timer = 5.0


func _make_label(parent: Node, at: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = at
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _add_box(body: StaticBody2D, center: Vector2, size: Vector2) -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = center
	body.add_child(shape)
