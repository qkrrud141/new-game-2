extends SceneTree
## UI QA pass: opens every floor's rules / tutorial card, pages through it, checks that the
## card sits above the game buttons (clicks on them are swallowed) and that it closes, and
## checks that an angry monster shakes once, briefly, instead of trembling forever.
## Run: xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tests/ui_qa_screens.gd -- <out_dir>

var out_dir := "user://ui_qa"
var game: Node
var failures := 0

const TABLES := [
	[1, "goblin", []],
	[2, "mimic", ["goblin", "rat"]],
	[3, "armor", ["goblin", "rat", "mimic", "imp"]],
	[4, "arachne", ["goblin", "rat", "mimic", "imp", "armor", "cerberus"]],
]
const ALL_MONSTERS := [[1, "goblin"], [1, "rat"], [2, "mimic"], [2, "imp"], [3, "armor"], [3, "cerberus"], [4, "arachne"], [4, "gargoyle"]]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	game = root.get_node("Game")
	await _menus_pass()
	for entry in TABLES:
		await _table_pass(entry[0], entry[1], entry[2])
	for entry in ALL_MONSTERS:
		await _anger_pass(entry[0], entry[1])
	await _rich_pass()
	await _rest_pass()
	print("UIQA done, failures: %d" % failures)
	quit(1 if failures > 0 else 0)


func _setup(floor_number: int, beaten: Array) -> void:
	game.game_over()
	game.last_message = ""
	for id in beaten:
		game.mark_defeated(id)
	game.floor_number = floor_number
	game.soul_chips = 60 + 20 * floor_number
	game.player_floor_position = Vector2(96, 122)
	game.has_floor_position = true
	await _seconds(0.8)


func _table_pass(floor_number: int, id: String, beaten: Array) -> void:
	await _setup(floor_number, beaten)
	game.tutorial_done = {}
	game.enter_table(id, Vector2(96, 122))
	var table: Node = await _table()
	await _seconds(1.0)
	var tag := "f%d_%s" % [floor_number, id]
	_check(table._overlay.visible, "%s: tutorial opens" % tag)
	# Page through the tutorial, forward and back.
	var pages: int = table._tutorial_pages().size()
	for i in pages:
		_shot("%s_tutorial_%d.png" % [tag, i + 1])
		_check_card_fits(table, "%s tutorial %d" % [tag, i + 1])
		if i < pages - 1:
			table._overlay_next.pressed.emit()
			await _seconds(0.15)
	table._overlay_prev.pressed.emit()
	await _seconds(0.1)
	_check(table._overlay_title.text.contains("%d/" % (pages - 1)), "%s: tutorial 이전 goes back" % tag)
	table._overlay_skip.pressed.emit()
	await _seconds(2.5)
	_check(not table._overlay.visible, "%s: tutorial skip closes the card" % tag)
	_shot("%s_play.png" % tag)
	# Rules mid-hand: paged, above the buttons, closable.
	table._rules_button.pressed.emit()
	await _seconds(0.3)
	_check(table._overlay.visible, "%s: rules open mid-hand" % tag)
	var count: int = table._rules_pages.size()
	for i in count:
		_shot("%s_rules_%d.png" % [tag, i + 1])
		_check_card_fits(table, "%s rules %d" % [tag, i + 1])
		await _check_buttons_blocked(table, "%s rules %d" % [tag, i + 1])
		if i < count - 1:
			table._overlay_next.pressed.emit()
			await _seconds(0.15)
	_check(table._overlay_next.text == "닫기", "%s: last rules page offers 닫기" % tag)
	if count > 1:
		table._overlay_prev.pressed.emit()
		await _seconds(0.1)
		_check(table._rules_page == count - 2, "%s: rules 이전 goes back" % tag)
		table._overlay_close.pressed.emit()
	else:
		table._overlay_next.pressed.emit()
	await _seconds(0.2)
	_check(not table._overlay.visible, "%s: rules close" % tag)
	table._leave()
	await _seconds(1.2)


## The card must stay inside the 1280x720 canvas and its text must fit or scroll.
func _check_card_fits(table: Node, what: String) -> void:
	var card: Control = table._overlay_card
	var rect := Rect2(card.global_position, card.size)
	_check(Rect2(0, 0, 1280, 720).encloses(rect), "%s: card inside the screen %s" % [what, rect])
	var body_h: float = table._overlay_body.size.y
	var scroll_h: float = table._overlay_scroll.size.y
	if body_h > scroll_h + 1.0:
		print("UIQA note: %s scrolls (%d > %d px)" % [what, body_h, scroll_h])


## Clicking any game button while the card is open must not press it.
func _check_buttons_blocked(table: Node, what: String) -> void:
	var pressed := []
	var buttons: Array = []
	for node in table._ui.find_children("*", "Button", true, false):
		var b := node as Button
		if b.is_visible_in_tree() and not b.disabled:
			buttons.append(b)
			b.pressed.connect(func() -> void: pressed.append(b.text), CONNECT_ONE_SHOT)
	for b in buttons:
		var at: Vector2 = (b as Button).get_global_rect().get_center()
		_click(at)
	await _seconds(0.1)
	_check(pressed.is_empty(), "%s: game buttons blocked under the card (%d tried, pressed %s)" % [what, buttons.size(), pressed])
	for b in buttons:
		for c in (b as Button).pressed.get_connections():
			if c["flags"] & CONNECT_ONE_SHOT:
				(b as Button).pressed.disconnect(c["callable"])


## Click in canvas coordinates (in_local_coords), right at any window size or aspect
## (a 20:9 phone window letterboxes the 16:9 canvas, so a plain size ratio would miss).
func _click(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		root.push_input(e, true)


## Anger: one shake burst (~0.5 s) then still, while the angry face stays.
func _anger_pass(floor_number: int, id: String) -> void:
	await _setup(floor_number, [])
	game.tutorial_done = {"holdem": true, "oddeven": true, "blackjack": true, "liar": true}
	game.enter_table(id, Vector2(96, 122))
	var table: Node = await _table()
	await _seconds(1.5)
	table.ai.add_tilt(2)
	table._update_tilt_visual()
	table._emote_show("열받음!", Color.RED)
	var t := 0.0
	var samples := []
	var marks := [0.1, 0.3, 0.7, 1.5, 3.0]
	while t < 3.05:
		await process_frame
		t += 1.0 / 60.0
		var amp: float = table._pose_shake * minf(1.0, table._shake_left / (table.SHAKE_BURST * 0.4))
		samples.append([t, amp])
		for m in marks:
			if absf(t - m) < 0.5 / 60.0 + 0.001:
				_shot("anger_%s_%.1fs.png" % [id, m])
	var early := 0.0
	var late := 0.0
	for s in samples:
		if s[0] < 0.3:
			early = maxf(early, s[1])
		if s[0] > 0.7:
			late = maxf(late, s[1])
	print("UIQA anger %s: shake early %.2f, after 0.7 s %.2f, face '%s'" % [id, early, late, table._base_expression])
	_check(early > 0.5, "%s: anger starts with a shake" % id)
	_check(late == 0.0, "%s: shake stops after the burst" % id)
	_check(table._base_expression == "angry", "%s: angry face stays" % id)
	table._leave()
	await _seconds(1.2)


## Title (records panel), opening (next / skip) and the floor-1 altar shop.
func _menus_pass() -> void:
	change_scene_to_file("res://scenes/title.tscn")
	await _seconds(1.5)
	_shot("m_title.png")
	current_scene._toggle_records()
	await _seconds(0.3)
	_shot("m_title_records.png")
	current_scene._toggle_records()
	change_scene_to_file("res://scenes/opening.tscn")
	await _seconds(1.2)
	_shot("m_opening_1.png")
	current_scene.advance()
	current_scene.advance()
	await _seconds(1.2)
	_shot("m_opening_2.png")
	current_scene._skip_button.pressed.emit()
	await _seconds(2.5)
	_check(current_scene != null and current_scene.name != "Opening", "opening skip leaves the story (%s)" % [current_scene.name if current_scene else "none"])
	await _setup(1, [])
	game.infamy = 20
	change_scene_to_file("res://scenes/floor_2d.tscn")
	await _seconds(2.6)
	_shot("m_floor1.png")
	current_scene._open_altar()
	await _seconds(0.4)
	_shot("m_altar.png")
	var card: Control = current_scene._altar_panel.get_child(1)
	_check(Rect2(0, 0, 1280, 720).encloses(Rect2(card.global_position, card.size)), "altar card inside the screen %s" % Rect2(card.global_position, card.size))
	current_scene._close_altar()
	await _seconds(0.2)
	_check(not current_scene._altar_panel.visible, "altar closes")
	game.infamy = 0


## 8 companions and 800 chips: the companion bar must not overlap, the chip pile must stay
## low, and the angry emote over the between-hands banner must stay clear of the top bar.
func _rich_pass() -> void:
	await _setup(4, ["goblin", "rat", "mimic", "imp", "armor", "cerberus", "arachne", "gargoyle"])
	game.soul_chips = 800
	game.tutorial_done = {"liar": true}
	game.enter_table("arachne", Vector2(96, 122))
	var table: Node = await _table()
	await _seconds(2.0)
	var rects: Array[Rect2] = []
	for id in table._companion_buttons:
		var b: Button = table._companion_buttons[id]
		if b.visible:
			rects.append(b.get_global_rect())
	var overlap := false
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			if rects[i].grow(-1).intersects(rects[j].grow(-1)):
				overlap = true
	var bottom := 0.0
	for r in rects:
		bottom = maxf(bottom, r.end.y)
	_check(rects.size() == 8 and not overlap, "8 companion buttons, none overlapping (%d shown)" % rects.size())
	_check(bottom < 300.0, "companion bar ends above the dealer line (bottom %d)" % bottom)
	var pile_chips: int = table._player_pile.get_child_count()
	_check(pile_chips <= table.PILE_MAX, "800-chip pile draws at most %d chips (%d)" % [table.PILE_MAX, pile_chips])
	_shot("rich_800_chips_8_companions.png")
	table._show_banner("패배 -10", Color.RED)
	table._emote_show("열받음!", Color.RED)
	await _seconds(0.3)
	var emote: Rect2 = table._emote.get_global_rect()
	var hit := []
	for node in table._ui.find_children("*", "Button", true, false):
		var b := node as Button
		if b.is_visible_in_tree() and b.get_global_rect().end.y < 80.0 and b.get_global_rect().intersects(emote):
			hit.append(b.text)
	_check(hit.is_empty() and emote.position.y >= table.EMOTE_MIN_Y, "angry emote clear of the top buttons %s (hits %s)" % [emote, hit])
	_shot("rich_banner_emote.png")
	table._leave()
	await _seconds(1.2)


func _rest_pass() -> void:
	await _setup(5, ["goblin", "rat", "mimic", "imp", "armor", "cerberus", "arachne", "gargoyle"])
	game.tutorial_done = {}
	for gid in ["horse", "slots", "dice", "scratch"]:
		game.enter_rest_game(gid, Vector2(84, 98))
		var screen: Node = await _screen()
		await _seconds(0.4)
		_check(screen._overlay.visible, "rest %s: rules shown the first time" % gid)
		_shot("f5_%s_rules.png" % gid)
		screen._close_rules()
		await _seconds(0.3)
		_shot("f5_%s_play.png" % gid)
		screen._leave()
		await _seconds(1.2)


func _table() -> Node:
	for i in 150:
		await _seconds(0.1)
		if current_scene != null and current_scene.get("_overlay") != null and current_scene.get("_rules_button") != null:
			return current_scene
	push_error("UIQA: table did not open")
	quit(1)
	return null


func _screen() -> Node:
	for i in 150:
		await _seconds(0.1)
		if current_scene != null and current_scene.name == "RestGames" and current_scene.get("board") != null:
			return current_scene
	push_error("UIQA: rest game did not open")
	quit(1)
	return null


func _seconds(s: float) -> void:
	await create_timer(s).timeout


func _check(ok: bool, what: String) -> void:
	if ok:
		print("UIQA ok: ", what)
	else:
		failures += 1
		print("UIQA FAIL: ", what)


func _shot(file_name: String) -> void:
	var image := root.get_viewport().get_texture().get_image()
	image.save_png(out_dir.path_join(file_name))
