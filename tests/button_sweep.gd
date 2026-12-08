extends SceneTree
## Button sweep: walks every screen from the title through floor 5 (title, opening, floor-1
## map and altar, all 8 floor-1..4 tables from the tutorial card through hands to the match
## result, rules pages, notebook, companions, get-up, the rest floor and its 4 games) and
## clicks EVERY visible button it meets, by a real mouse click at the button's centre.
## At every step it checks the layout: buttons inside the 1280x720 canvas, no two buttons
## overlapping, no text under a button, no two texts overlapping, no text cut off or off
## screen, and that each clicked button really received the click (not covered).
## Headless it only checks; with a display and an out_dir it also saves evidence shots.
## Run (check only): godot --headless --path . --script res://tests/button_sweep.gd
## Run (evidence):   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tests/button_sweep.gd -- <out_dir>
## Exit code 1 when anything is wrong. Prints "SWEEP done, clicked N buttons on M screens, problems: P".

const SCREEN := Rect2(0, 0, 1280, 720)
## Floor, monster id, monsters beaten before it (gives companions). One table per monster.
const TABLES := [
	[1, "goblin", []],
	[1, "rat", ["goblin"]],
	[2, "mimic", ["goblin", "rat"]],
	[2, "imp", ["goblin", "rat", "mimic"]],
	[3, "armor", ["goblin", "rat", "mimic", "imp"]],
	[3, "cerberus", ["goblin", "rat", "mimic", "imp", "armor"]],
	[4, "arachne", ["goblin", "rat", "mimic", "imp", "armor", "cerberus"]],
	[4, "gargoyle", ["goblin", "rat", "mimic", "imp", "armor", "cerberus", "arachne"]],
]
const ALL_BEATEN := ["goblin", "rat", "mimic", "imp", "armor", "cerberus", "arachne", "gargoyle"]
## Buttons that move the hand along when nothing new is left to click.
const PROGRESS := ["체크", "콜", "스탠드", "받기", "거짓말!", "홀", "짝", "다음 판", "다음 ▶", "닫기", "× 닫기", "알겠어", "시작"]

var out_dir := ""
var prefix := ""
var game: Node
var problems := 0
var clicked := 0
var screens := 0
var _seen_problems := {}
var _clicked_keys := {}
var _shots := 0
var _can_shoot := false
var _pending := {}
## Phone audit (SWEEP_TOUCH=1): buttons smaller than MIN_TAP canvas px and text smaller than
## MIN_FONT px count as problems. At 1280x720 shown on a 1080 px tall phone, 1 canvas px is
## 1.5 screen px, so 56 px is about 5.3 mm (33 dp) and 16 px text is about 10 sp.
const MIN_TAP := 56.0
const MIN_FONT := 16
var _touch := OS.get_environment("SWEEP_TOUCH") == "1"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
		DirAccess.make_dir_recursive_absolute(out_dir)
	if args.size() > 1:
		prefix = args[1]
	_can_shoot = out_dir != "" and DisplayServer.get_name() != "headless"
	await process_frame
	game = root.get_node("Game")
	Engine.time_scale = 3.0
	await _title_and_opening()
	await _floor_map()
	for entry in TABLES:
		await _table(entry[0], entry[1], entry[2])
	await _rest_floor()
	Engine.time_scale = 1.0
	print("SWEEP done, clicked %d buttons on %d screens, problems: %d" % [clicked, screens, problems])
	quit(1 if problems > 0 else 0)


# ---------------------------------------------------------------- screens

func _title_and_opening() -> void:
	game.story_seen = true
	change_scene_to_file("res://scenes/title.tscn")
	await _seconds(1.5)
	await _explore("title", ["오프닝", ""], [], func() -> bool: return false, 12)
	# The records panel toggles: close it again if the sweep left it open.
	if current_scene.get("_records") and current_scene._records.visible:
		current_scene._toggle_records()
	# START (texture button) -> the opening story.
	game.story_seen = false
	await _click_button(current_scene._start_button, "title START")
	await _seconds(2.5)
	_check(current_scene != null and current_scene.name == "Opening", "title START opens the opening (%s)" % _scene_name())
	if current_scene and current_scene.name == "Opening":
		await _layout("opening")
		_shot("opening")
		await _click_button(current_scene._skip_button, "opening 건너뛰기")
		await _seconds(2.5)
		_check(current_scene != null and current_scene.name != "Opening", "opening skip leaves the story (%s)" % _scene_name())
	# The title again, with the 오프닝 replay button now there.
	game.story_seen = true
	change_scene_to_file("res://scenes/title.tscn")
	await _seconds(1.2)
	var replay := _find_button(current_scene, "오프닝")
	_check(replay != null, "title shows 오프닝 once the story was seen")
	if replay:
		await _click_button(replay, "title 오프닝")
		await _seconds(2.0)
		_check(current_scene != null and current_scene.name == "Opening", "title 오프닝 replays the story (%s)" % _scene_name())


func _floor_map() -> void:
	await _setup(1, [])
	game.infamy = 40
	game.has_floor_position = false
	change_scene_to_file("res://scenes/floor_2d.tscn")
	await _seconds(1.2)
	await _layout("floor1 entrance")
	_shot("floor1_entrance")
	await _seconds(2.0)
	await _explore("floor1", [], [], func() -> bool: return false, 6)
	current_scene._open_altar()
	await _seconds(0.4)
	await _explore("altar", ["닫기"], [], func() -> bool: return false, 12)
	var close := _find_button(current_scene, "닫기")
	if close:
		await _click_button(close, "altar 닫기")
	await _seconds(0.3)
	_check(not current_scene._altar_panel.visible, "altar 닫기 closes the altar")
	game.infamy = 0


func _table(floor_number: int, id: String, beaten: Array) -> void:
	await _setup(floor_number, beaten)
	game.tutorial_done = {}
	game.enter_table(id, Vector2(96, 122))
	var table: Node = await _wait_table()
	if table == null:
		return
	await _seconds(1.2)
	var tag := "f%d_%s" % [floor_number, id]
	# Tutorial card: every page, back and forth; half the tables leave by 건너뛰기.
	var by_skip := TABLES.find([floor_number, id, beaten]) % 2 == 1
	var avoid := [] if by_skip else ["설명 건너뛰기"]
	var progress := ["설명 건너뛰기"] if by_skip else ["다음 ▶", "시작"]
	await _explore(tag + " tutorial", avoid, progress, func() -> bool: return not table._overlay.visible, 20)
	_check(not table._overlay.visible, "%s: tutorial card closes" % tag)
	# The match: short on chips so it ends inside the sweep and the result card shows up.
	table.opp_stack = mini(table.opp_stack, 3 * int(game.base_stake(floor_number)))
	table._update_ui()
	var ended := func() -> bool: return not is_instance_valid(table) or (table._result_panel.visible and (table.opp_stack <= 0 or table.player_stack <= 0))
	await _explore(tag + " play", ["일어나기", "테이블 떠나기"], PROGRESS, ended, 90)
	# Then the monster is down to its last chip, so the next hands finish the match.
	# Still going: let the hand in play finish, then the monster is out of chips and the
	# match ends the way it does in play (_end_match), so the result card is swept too.
	if not ended.call() and current_scene == table:
		for i in 80:
			if table.hand_over or table._result_panel.visible:
				break
			var step := _live_buttons(table).filter(func(b: BaseButton) -> bool: return PROGRESS.has(_text_of(b)))
			if not step.is_empty():
				await _click_button(step[0], tag + " to hand end '%s'" % _text_of(step[0]))
			await _seconds(0.3)
		if not table._result_panel.visible:
			table.player_stack += table.opp_stack
			table.opp_stack = 0
			table._end_match()
			await _seconds(1.5)
	_check(table._result_panel.visible, "%s: the match result card shows (opp %d, me %d)" % [tag, table.opp_stack, table.player_stack])
	await _layout(tag + " result")
	_shot(tag + "_result")
	await _explore(tag + " result", ["일어나기", "테이블 떠나기"], [], func() -> bool: return false, 6)
	var leave := _find_button(table._result_panel, "테이블 떠나기") if table._result_panel.visible else null
	if leave == null:
		leave = await _wait_button(table, "일어나기")
	await _click_button(leave, tag + " 일어나기")
	await _seconds(2.0)
	_check(current_scene != table, "%s: 일어나기 leaves the table (%s)" % [tag, _scene_name()])
	if current_scene and current_scene.name.begins_with("Floor"):
		await _layout(tag + " back on the floor")


func _rest_floor() -> void:
	await _setup(5, ALL_BEATEN)
	game.soul_chips = 200
	change_scene_to_file(game.floor_scene())
	await _seconds(2.5)
	await _layout("rest floor")
	_shot("rest_floor")
	await _explore("rest floor", [], [], func() -> bool: return false, 4)
	game.tutorial_done = {}
	for gid in ["horse", "slots", "dice", "scratch"]:
		game.enter_rest_game(gid, Vector2(84, 98))
		var screen: Node = await _wait_rest()
		if screen == null:
			continue
		await _seconds(0.6)
		await _explore("rest " + gid, ["일어나기"], ["알겠어"], func() -> bool: return false, 40)
		if not is_instance_valid(screen) or current_scene != screen:
			_problem("rest %s: the screen closed by itself (%s)" % [gid, _scene_name()])
			continue
		# A bought scratch ticket locks the screen until it is scratched (a drag): scratch it.
		if screen.board.has_method("scratch_cell") and screen.board.locked():
			for i in screen.board._covers.size():
				screen.board.scratch_cell(i)
			await _seconds(2.0)
		var leave := await _wait_button(screen, "일어나기")
		await _click_button(leave, "rest %s 일어나기" % gid)
		await _seconds(2.0)
		_check(current_scene != screen, "rest %s: 일어나기 leaves (%s)" % [gid, _scene_name()])


# ---------------------------------------------------------------- the explorer

## Clicks every new visible, enabled button on the current screen once (tree order), checking
## the layout before each click. When nothing new is left it presses a PROGRESS button to
## move on. Stops when `done` says so, after `max_steps`, or when the scene changes.
func _explore(tag: String, avoid: Array, progress: Array, done: Callable, max_steps: int) -> void:
	screens += 1
	var scene := current_scene
	var idle := 0
	for step in max_steps:
		if current_scene != scene or done.call():
			return
		await _layout(tag)
		var next: BaseButton = null
		var progress_button: BaseButton = null
		for b in _live_buttons(scene):
			var text := _text_of(b)
			if avoid.has(text):
				continue
			var key := "%s|%s|%s" % [tag.split(" ")[0], text, _short_path(b)]
			if not _clicked_keys.has(key):
				next = b
				_clicked_keys[key] = true
				break
			if progress_button == null and progress.has(text):
				progress_button = b
		if next == null:
			next = progress_button
		if next == null:
			idle += 1
			if idle > 24:
				return
			await _seconds(0.25)
			continue
		idle = 0
		if _shots < 400:
			_shot("%s_%02d" % [tag.replace(" ", "_"), step])
		await _click_button(next, "%s '%s'" % [tag, _text_of(next)])
		await _seconds(0.25)


func _live_buttons(scene: Node) -> Array[BaseButton]:
	var out: Array[BaseButton] = []
	if scene == null:
		return out
	var blocker := _modal_blocker(scene)
	for node in scene.find_children("*", "BaseButton", true, false):
		var b := node as BaseButton
		if b.disabled or not _shown(b):
			continue
		if blocker and not _above(b, blocker):
			continue
		out.append(b)
	return out


## Real click at the button's centre; the button must get it.
func _click_button(b: BaseButton, what: String) -> void:
	if b == null or not is_instance_valid(b):
		_problem("%s: button missing" % what)
		return
	var rect := b.get_global_rect()
	var at := rect.get_center()
	var got := [false]
	var mark := func() -> void: got[0] = true
	b.pressed.connect(mark, CONNECT_ONE_SHOT)
	# Canvas coordinates (in_local_coords), the same at 1280x720 and 1024x576 windows.
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move, true)
	await process_frame
	var hovered: Control = root.gui_get_hovered_control()
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		root.push_input(e, true)
		await process_frame
	clicked += 1
	if not got[0] and (not is_instance_valid(b) or b.disabled or not _shown(b) or not b.get_global_rect().has_point(at)):
		print("SWEEP note: %s changed before the click landed (turn passed), skipped" % what)
		if is_instance_valid(b) and b.pressed.is_connected(mark):
			b.pressed.disconnect(mark)
		return
	if not got[0]:
		var cover := "nothing"
		if hovered and hovered != b and not b.is_ancestor_of(hovered):
			cover = "%s '%s'" % [hovered.get_class(), _text_of(hovered) if hovered is BaseButton else String(hovered.name)]
		_problem("%s: click at %s did not press it (covered by %s)" % [what, at, cover])
		if is_instance_valid(b) and b.pressed.is_connected(mark):
			b.pressed.disconnect(mark)
	else:
		print("SWEEP click: ", what)


# ---------------------------------------------------------------- layout checks

## Checks twice, a few frames apart, and reports what is wrong both times (containers
## re-sort a frame after a row appears; that in-between frame is not a problem).
func _layout(tag: String) -> void:
	_pending = {}
	_layout_pass(tag)
	var first := _pending
	for i in 3:
		await process_frame
	_pending = {}
	_layout_pass(tag)
	for text in _pending:
		if first.has(text):
			_problem(text)
	_pending = {}


func _note(text: String) -> void:
	_pending[text] = true


func _layout_pass(tag: String) -> void:
	var scene := current_scene
	if scene == null:
		return
	var blocker := _modal_blocker(scene)
	var buttons: Array[Control] = []
	var texts: Array[Label] = []
	for node in scene.find_children("*", "Control", true, false):
		var c := node as Control
		if not _shown(c):
			continue
		if blocker and not _above(c, blocker):
			continue
		if c is BaseButton:
			buttons.append(c)
		elif c is Label and (c as Label).text.strip_edges() != "" and not _inside_button(c) and not _in_scroll(c):
			texts.append(c)
	if _touch:
		for b in buttons:
			var br := b.get_global_rect()
			if minf(br.size.x, br.size.y) < MIN_TAP - 0.5:
				_note("%s: button '%s' %s is too small to tap (min %d)" % [tag.split(" ")[0], _text_of(b), br.size, MIN_TAP])
		for node in scene.find_children("*", "Label", true, false):
			var lb := node as Label
			if _shown(lb) and lb.text.strip_edges() != "" and (blocker == null or _above(lb, blocker)):
				var fs := lb.get_theme_font_size("font_size")
				if fs < MIN_FONT:
					_note("%s: text '%s' font %d too small" % [tag.split(" ")[0], lb.text.left(16).replace("\n", " "), fs])
	for i in buttons.size():
		var r := buttons[i].get_global_rect()
		if not SCREEN.grow(1).encloses(r):
			_note("%s: button '%s' %s off screen" % [tag, _text_of(buttons[i]), r])
		for j in range(i + 1, buttons.size()):
			if buttons[i].is_ancestor_of(buttons[j]) or buttons[j].is_ancestor_of(buttons[i]):
				continue
			if r.grow(-2).intersects(buttons[j].get_global_rect().grow(-2)):
				_note("%s: buttons '%s' %s and '%s' %s overlap" % [tag, _text_of(buttons[i]), r, _text_of(buttons[j]), buttons[j].get_global_rect()])
	# Labels hidden under a panel drawn on top of them (the notebook over a speech bubble)
	# are covered on purpose, not overlapping: leave them out.
	var panels: Array[Control] = []
	for node in scene.find_children("*", "Control", true, false):
		if (node is PanelContainer or node is Panel) and _shown(node) and (blocker == null or _above(node, blocker)):
			panels.append(node)
	var kept: Array[Label] = []
	for t in texts:
		var hidden := false
		for pnl in panels:
			if not pnl.is_ancestor_of(t) and pnl.is_greater_than(t) and not t.is_ancestor_of(pnl) and pnl.get_global_rect().encloses(_ink(t)):
				hidden = true
		if not hidden:
			kept.append(t)
	texts = kept
	var inks: Array[Rect2] = []
	for t in texts:
		inks.append(_ink(t))
	for i in texts.size():
		var ink := inks[i]
		var name := texts[i].text.left(22).replace("\n", " ")
		if not SCREEN.grow(1).encloses(ink):
			_note("%s: text '%s' %s off screen" % [tag, name, ink])
		if _cut_off(texts[i]):
			_note("%s: text '%s' is cut off" % [tag, name])
		for b in buttons:
			if ink.grow(-2).intersects(b.get_global_rect()):
				_note("%s: text '%s' %s under button '%s' %s" % [tag, name, ink, _text_of(b), b.get_global_rect()])
		for k in range(i + 1, texts.size()):
			if texts[i].is_ancestor_of(texts[k]) or texts[k].is_ancestor_of(texts[i]):
				continue
			# A text drawn twice for a shadow/outline is one text.
			if texts[i].text == texts[k].text and ink.position.distance_to(inks[k].position) < 8.0:
				continue
			if ink.grow(-2).intersects(inks[k].grow(-2)):
				_note("%s: text '%s' overlaps '%s'" % [tag, name, texts[k].text.left(22).replace("\n", " ")])


## A visible full-screen control that eats clicks (rules card dim, result card dim, records
## panel...). Only what is drawn above it counts as on screen then.
func _modal_blocker(scene: Node) -> Control:
	var best: Control = null
	for node in scene.find_children("*", "Control", true, false):
		var c := node as Control
		if c is BaseButton or c is Label or c is ScrollContainer:
			continue
		if c.mouse_filter != Control.MOUSE_FILTER_STOP or not _shown(c):
			continue
		var r := c.get_global_rect()
		if r.size.x >= 1200 and r.size.y >= 660:
			if best == null or c.is_greater_than(best):
				best = c
	return best


func _above(c: Control, blocker: Control) -> bool:
	return blocker.is_ancestor_of(c) or c.is_greater_than(blocker)


func _shown(c: Control) -> bool:
	if not c.is_visible_in_tree():
		return false
	var p: Node = c
	while p != null and p is CanvasItem:
		if (p as CanvasItem).modulate.a < 0.05 or (p as CanvasItem).self_modulate.a < 0.05 and p == c:
			return false
		p = p.get_parent()
	var r := c.get_global_rect()
	return r.size.x > 1 and r.size.y > 1


func _inside_button(c: Control) -> bool:
	var p := c.get_parent()
	while p != null:
		if p is BaseButton:
			return true
		p = p.get_parent()
	return false


## Text in a scroll box may run past the box on purpose (it scrolls).
func _in_scroll(c: Control) -> bool:
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


## Clipped one-line text wider than its label, or wrapped text taller than a clipped label.
func _cut_off(label: Label) -> bool:
	var font := label.get_theme_font("font")
	var size := label.get_theme_font_size("font_size")
	if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
		if not label.clip_text and label.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING:
			return false
		for line in label.text.split("\n"):
			if font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > label.size.x + 2.0:
				return true
		return false
	if label.clip_text or label.max_lines_visible > 0:
		return label.get_line_count() > label.get_visible_line_count()
	return false


## The box the text really covers (labels are often wider than their text).
func _ink(label: Label) -> Rect2:
	var rect := label.get_global_rect()
	if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
		return rect
	var font := label.get_theme_font("font")
	var size := label.get_theme_font_size("font_size")
	var lines := label.text.split("\n")
	var width := 0.0
	for line in lines:
		width = maxf(width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	if label.clip_text:
		width = minf(width, rect.size.x)
	var height := minf(rect.size.y, font.get_height(size) * lines.size()) if label.clip_text else font.get_height(size) * lines.size()
	var x := rect.position.x
	if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
		x += (rect.size.x - width) * 0.5
	elif label.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		x += rect.size.x - width
	var y := rect.position.y
	if label.vertical_alignment == VERTICAL_ALIGNMENT_CENTER:
		y += (rect.size.y - height) * 0.5
	elif label.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM:
		y += rect.size.y - height
	return Rect2(x, y, width, height)


# ---------------------------------------------------------------- helpers

func _setup(floor_number: int, beaten: Array) -> void:
	game.game_over()
	await _seconds(1.3)
	game.last_message = ""
	for id in beaten:
		game.mark_defeated(id)
	game.floor_number = floor_number
	game.soul_chips = 60 + 30 * floor_number
	game.player_floor_position = Vector2(96, 122)
	game.has_floor_position = true


func _wait_table() -> Node:
	for i in 150:
		await _seconds(0.1)
		if current_scene != null and current_scene.get("_overlay") != null and current_scene.get("_rules_button") != null:
			return current_scene
	_problem("table did not open")
	return null


func _wait_rest() -> Node:
	for i in 150:
		await _seconds(0.1)
		if current_scene != null and current_scene.name == "RestGames" and current_scene.get("board") != null:
			return current_scene
	_problem("rest game did not open")
	return null


## The first shown, enabled button with that text, once it is there (up to 15 s).
func _wait_button(under: Node, text: String) -> BaseButton:
	for i in 150:
		if not is_instance_valid(under):
			return null
		for b in _live_buttons(under):
			if _text_of(b) == text:
				return b
		await _seconds(0.1)
	_problem("no clickable '%s' on %s" % [text, _scene_name()])
	return null


func _find_button(under: Node, text: String) -> BaseButton:
	if under == null:
		return null
	for node in under.find_children("*", "BaseButton", true, false):
		if _text_of(node) == text and _shown(node):
			return node
	return null


## Button text without numbers ("콜 6" -> "콜"), so one key per button across hands.
func _text_of(b: Control) -> String:
	if not b is Button:
		return ""
	var t := (b as Button).text.replace("\n", " ").strip_edges()
	var out := ""
	for ch in t:
		if not ch in "0123456789+-%":
			out += ch
	return out.strip_edges()


func _short_path(n: Node) -> String:
	var parts: Array[String] = []
	var p: Node = n
	for i in 3:
		if p == null:
			break
		parts.push_front(str(p.get_index()))
		p = p.get_parent()
	return "/".join(parts)


func _scene_name() -> String:
	return String(current_scene.name) if current_scene else "none"


func _check(ok: bool, what: String) -> void:
	if ok:
		print("SWEEP ok: ", what)
	else:
		_problem(what)


func _problem(text: String) -> void:
	if _seen_problems.has(text):
		return
	_seen_problems[text] = true
	problems += 1
	print("SWEEP PROBLEM: ", text)
	_shot("PROBLEM_%02d" % problems)


func _seconds(s: float) -> void:
	await create_timer(s).timeout


func _shot(file_name: String) -> void:
	if not _can_shoot:
		return
	_shots += 1
	var image := root.get_viewport().get_texture().get_image()
	image.save_png(out_dir.path_join("%s%03d_%s.png" % [prefix, _shots, file_name.replace("/", "_").replace("'", "")]))
