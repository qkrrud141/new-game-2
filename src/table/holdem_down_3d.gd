extends "res://src/table/table_3d.gd"
## Floor 6 (WIP, mock-up stage): hold'em with one flop card dealt face down.
##
## The shared hold'em table does the rest; this script changes only what docs/FLOORS_20.md 3-1
## asks for:
##   - one of the three flop cards (chosen at random) stays face down; neither side knows it
##   - flop and turn betting run without it; `board` holds only the cards everybody can see, so
##     the monster's equity, the player's hand label and the companions all treat it as unknown
##   - after the turn betting it flips, then the river comes (an all-in run-out flips it first)
##   - the showdown still uses all five cards (`full_board`)
## It also brings: the two floor 6 stand-in monsters (not cute), their habits (and the look-alike
## fake habits), and a rules / tutorial window that pages and scrolls so no text is ever
## hidden behind the game buttons.

const FAKE_SHIFT_POSE := Vector3(9, 0, 0)
const DOWN_DROP := Vector2(0, 12)
const DOWN_TILT := -4.0
const WINDOW_POS := Vector2(150, 52)
const WINDOW_BODY_SIZE := Vector2(700, 316)

const PAGE_TWIST := ["6층 · 엎은 플랍", "고문실의 규칙은 하나 더 있습니다.\n플랍 석 장 가운데 한 장은 엎은 채로 놓입니다. 도전자도 몬스터도 모릅니다.\n\n· 엎은 카드는 플랍·턴 베팅이 끝나면 열립니다. 그 뒤에 리버를 깝니다\n· 올인으로 카드를 한 번에 깔 때는 엎은 카드를 먼저 엽니다\n· 결판에서는 다섯 장 모두 씁니다. 족보도 그대로입니다"]
const PAGE_FLOW := ["한 판의 순서", "① 블라인드 → 카드 2장 → 프리플랍 베팅\n② 플랍: 두 장은 열고 한 장은 엎어서 놓음 → 베팅\n③ 턴: 1장 더 → 베팅\n④ 엎은 카드가 열림 → 리버 1장 → 베팅\n⑤ 결판. 중간에 누가 포기하면 거기서 끝\n\n체크 · 콜 · 레이즈 · 폴드 · 올인은 지금까지와 같습니다."]
const PAGE_READ := ["버릇을 읽으세요", "몬스터는 패가 좋을 때나 허세일 때 몸으로 티를 냅니다. 고문실의 몬스터는 노련해서, 같아 보이지만 아무 뜻 없는 몸짓도 섞습니다.\n\n또 이 방의 몬스터는 당신의 최근 판을 기억합니다. 같은 수만 쓰면 어느 순간 수를 바꿔 옵니다. 앉음새를 고치는 때를 놓치지 마세요.\n결판이 난 뒤에 본 버릇은 오른쪽 위 '버릇 수첩'에 적힙니다."]

var _down_index := 0
var _down_open := false
var _down_rect: TextureRect

var _parts := {}
var _paint: Array = []
var _apron_left := 0.0
var _crack_left := 0.0
var _lick_left := 0.0
var _ear_left := 0.0
var _shift_left := 0.0

var _companion_columns := false
var _win_dim: ColorRect
var _win: PanelContainer
var _win_title: Label
var _win_page_label: Label
var _win_scroll: ScrollContainer
var _win_body: Label
var _win_skip: Button
var _win_prev: Button
var _win_next: Button
var _win_pages: Array = []
var _win_index := 0
var _win_tutorial := false


# ---------------------------------------------------------------- hooks

func _game_id() -> String:
	return "holdem_down"


func _game_title() -> String:
	return "홀덤 · 엎은 플랍 · 블라인드 %d/%d" % [small_blind, big_blind]


func _tutorial_pages() -> Array:
	return [PAGE_TWIST, PAGE_FLOW, PAGE_READ]


func _rules_title() -> String:
	return "고문실의 규칙"


func _rules_pages() -> Array:
	return [PAGE_TWIST, PAGE_FLOW, ["족보", HAND_RANKS_TEXT], PAGE_READ]


# ---------------------------------------------------------------- hand flow

func _start_hand() -> void:
	_down_index = rng.randi_range(0, 2)
	_down_open = false
	_down_rect = null
	super()


## The flop puts one card face down; the turn is normal; before the river the down card turns.
func _deal_board(target_size: int) -> void:
	if target_size == 3:
		_dealer_deal_motion(3)
		for i in 3:
			var card := full_board[i]
			var spot := _board_spot(i)
			var rect := _fly_card(_card_back, spot + (DOWN_DROP if i == _down_index else Vector2.ZERO), Vector2(88, 120), 0.0)
			_board_rects.append(rect)
			if i == _down_index:
				_down_rect = rect
				rect.rotation_degrees = DOWN_TILT
				await get_tree().create_timer(0.34).timeout
				continue
			board.append(card)
			await get_tree().create_timer(0.34).timeout
			await _flip_rect(rect, _card_textures[card])
		_deal_say("엎은 카드가 한 장 있습니다. 턴 베팅이 끝나면 엽니다.")
		return
	var run_out := betting.stacks[0] == 0 or betting.stacks[1] == 0
	if target_size == 4:
		if run_out:
			await _reveal_down_card()
		await _deal_street_card(3)
		return
	# River: the down card turns first.
	await _reveal_down_card()
	await _deal_street_card(4)


func _deal_street_card(index: int) -> void:
	var card := full_board[index]
	board.append(card)
	_dealer_deal_motion(1)
	var rect := _fly_card(_card_back, _board_spot(index), Vector2(88, 120), 0.0)
	_board_rects.append(rect)
	await get_tree().create_timer(0.34).timeout
	await _flip_rect(rect, _card_textures[card])
	await get_tree().create_timer(0.35).timeout


func _reveal_down_card() -> void:
	if _down_open or _down_rect == null:
		return
	_down_open = true
	_deal_say("엎은 카드를 엽니다.")
	await get_tree().create_timer(0.45).timeout
	var settle := create_tween().set_parallel(true)
	settle.tween_property(_down_rect, "position", _board_spot(_down_index), 0.18)
	settle.tween_property(_down_rect, "rotation_degrees", 0.0, 0.18)
	await settle.finished
	var card := full_board[_down_index]
	board.append(card)
	await _flip_rect(_down_rect, _card_textures[card])
	_flash(_down_rect)
	_recompute_equity()
	_update_ui()
	await get_tree().create_timer(0.5).timeout


func _update_ui() -> void:
	super()
	if player_hole.size() == 2 and _hand_label:
		_hand_label.text = "지금: %s" % _visible_hand_name() + ("" if _down_open or street == Holdem.Street.PREFLOP else "  (엎은 카드 빼고)")


## The best made hand with only the cards on show. Fewer than 5 cards: pairs and better by count.
func _visible_hand_name() -> String:
	var cards: Array = player_hole + board
	if cards.size() >= 5:
		return Holdem.hand_name(player_hole, board)
	var counts := {}
	for card in cards:
		var rank := Cards.rank_of(card)
		counts[rank] = int(counts.get(rank, 0)) + 1
	var pairs := 0
	var best := 1
	for rank in counts:
		best = maxi(best, int(counts[rank]))
		if int(counts[rank]) == 2:
			pairs += 1
	if best >= 4:
		return Holdem.CATEGORY_NAMES[Holdem.Category.QUADS]
	if best == 3:
		return Holdem.CATEGORY_NAMES[Holdem.Category.TRIPS]
	if pairs >= 2:
		return Holdem.CATEGORY_NAMES[Holdem.Category.TWO_PAIR]
	if pairs == 1:
		return "포켓 페어" if cards.size() == 2 else Holdem.CATEGORY_NAMES[Holdem.Category.PAIR]
	return Holdem.CATEGORY_NAMES[Holdem.Category.HIGH_CARD]


# ---------------------------------------------------------------- monsters

func _build_opponent() -> void:
	super()
	if _opp_model != null or not PlaceholderMonstersF6.has(opp["art"]):
		return
	# No Tripo model yet: a stand-in body from src/table/placeholder_monsters_f6.gd.
	_opp_sprite.visible = false
	var fill := OmniLight3D.new()
	fill.position = Vector3(-0.5, 1.7, 0.4)
	fill.light_color = Color(0.72, 0.82, 1.0)
	fill.light_energy = 0.8
	fill.omni_range = 3.6
	_view.add_child(fill)
	_opp_body = Node3D.new()
	_opp_body.position = Vector3(0, 0.38, -1.5)
	_view.add_child(_opp_body)
	_opp_model = PlaceholderMonstersF6.build(opp["art"])
	_opp_body.add_child(_opp_model)
	_opp_height = MODEL_HEIGHT + _opp_body.position.y
	_parts = _opp_model.get_meta("parts")
	_paint = _opp_model.get_meta("paint")
	_set_pose("idle")


func _play_tell(tell: String) -> void:
	match tell:
		"apron":
			if _parts.has("arm_r"):
				_apron_left = 1.2
				var knock := create_tween()
				knock.tween_interval(0.5)
				knock.tween_callback(_play.bind("tick"))
			else:
				super("tap")
		"neck_crack":
			if _parts.has("head"):
				_crack_left = 0.9
				var crack := create_tween()
				crack.tween_interval(0.25)
				crack.tween_callback(_play.bind("knock"))
				crack.tween_interval(0.3)
				crack.tween_callback(_play.bind("knock"))
			else:
				super("look_away")
		"fang":
			if _parts.has("tongue"):
				_lick_left = 1.1
				var lick := create_tween()
				lick.tween_interval(0.3)
				lick.tween_callback(_play.bind("flip"))
			else:
				super("giggle")
		"ear":
			if _parts.has("ear_l"):
				_ear_left = 0.9
				var twitch := create_tween()
				twitch.tween_callback(_play.bind("tick"))
				twitch.tween_interval(0.25)
				twitch.tween_callback(_play.bind("tick"))
			else:
				super("look_away")
		_:
			super(tell)


## The monster read the player's recent hands and changes its approach: it sits back,
## bends over a ledger and rewrites a line (FLOORS_20.md 2-1, a 1.5 second cue to notice).
func show_strategy_shift() -> void:
	_shift_left = 1.5
	_pose_target = FAKE_SHIFT_POSE
	_play("flip")
	_say("…자네 습관, 한 줄 고쳐 적어야겠군.")
	var done := create_tween()
	done.tween_interval(1.5)
	done.tween_callback(func() -> void: _set_pose(_base_expression))


func _process(delta: float) -> void:
	super(delta)
	if _parts.is_empty():
		return
	_apron_left = maxf(0.0, _apron_left - delta)
	_crack_left = maxf(0.0, _crack_left - delta)
	_lick_left = maxf(0.0, _lick_left - delta)
	_ear_left = maxf(0.0, _ear_left - delta)
	_shift_left = maxf(0.0, _shift_left - delta)
	if _parts.has("arm_r"):
		# The right fist comes in to the apron knot, fiddles, goes back to the table.
		var reach := sin(clampf(_apron_left / 1.2, 0.0, 1.0) * PI)
		reach = minf(1.0, reach * 1.6)
		if _shift_left > 0.0:
			reach = maxf(reach, 0.6)
		var fiddle := sin(_time * 22.0) * 4.0 * reach
		var scribble := sin(_time * 30.0) * 5.0 if _shift_left > 0.0 else 0.0
		var arm: Node3D = _parts["arm_r"]
		arm.rotation_degrees = Vector3(-62.0 - 28.0 * reach + fiddle, 0.0, 10.0 - 69.0 * reach + scribble)
		if _parts.has("ledger"):
			(_parts["ledger"] as Node3D).visible = _shift_left > 0.0
		var head: Node3D = _parts["head"]
		var snap := 0.0
		if _crack_left > 0.0:
			var t := 1.0 - _crack_left / 0.9
			snap = (22.0 if t < 0.45 else -18.0) * sin(minf(1.0, t * 2.2) * PI * 0.5 + 0.2) if t < 0.85 else 0.0
		var bow := 26.0 if _shift_left > 0.0 else 0.0
		head.rotation_degrees = Vector3(bow, 0.0, snap)
	if _parts.has("tongue"):
		var tongue: Node3D = _parts["tongue"]
		var out := _lick_left > 0.0
		tongue.visible = out
		tongue.scale = Vector3.ONE * (1.0 + sin(_time * 18.0) * 0.12)
		tongue.position.x = sin(_time * 14.0) * 0.03
		var perk := 0.0
		for key in ["ear_l", "ear_r"]:
			var ear: Node3D = _parts[key]
			var side := -1.0 if key == "ear_l" else 1.0
			var twitch := 0.0
			if _ear_left > 0.0:
				twitch = 1.0 if sin(_time * 24.0) > -0.3 else 0.35
			ear.rotation_degrees = Vector3(-12.0 * twitch, 0.0, -side * (26.0 - 20.0 * twitch))
			ear.scale = Vector3(1.0, 1.0 + 0.3 * twitch, 1.0)
			perk += twitch
		var head: Node3D = _parts["head"]
		head.rotation_degrees = Vector3(8.0 + (22.0 if _shift_left > 0.0 else 0.0), 0.0, 0.0)


## Floor 6 stacks run to hundreds of chips (docs/FLOORS_20.md 5-4). Drawn one for one they become
## towers that bury the board, so a pile shows at most about 70 chips (growing with the square root).
func _set_pile(node: Node3D, chips: int, at: Vector2, colors: Array) -> void:
	var shown := chips
	if chips > 48:
		shown = 48 + roundi(sqrt(float(chips - 48)) * 0.9)
	super(node, shown, at, colors)


func _update_tilt_visual() -> void:
	super()
	var amount := float(ai.tilt) / float(OpponentAI.MAX_TILT)
	for pair in _paint:
		(pair[0] as StandardMaterial3D).albedo_color = (pair[1] as Color).lerp(Color(0.95, 0.35, 0.3), amount * 0.45)


# ---------------------------------------------------------------- rules / tutorial window

func _build_ui() -> void:
	super()
	_compact_companions()
	_build_window()


## By floor 6 the player has up to eight companions. In one column they run down over the
## dealer's box and the player's corner, so from the sixth one on they sit in two columns.
func _compact_companions() -> void:
	if _companion_buttons.size() <= 5:
		return
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.position = Vector2(16, 70)
	_ui.add_child(grid)
	for id in Game.companions:
		if not _companion_buttons.has(id):
			continue
		var button: Button = _companion_buttons[id]
		button.get_parent().remove_child(button)
		grid.add_child(button)
		button.custom_minimum_size = Vector2(114, 46)
		button.add_theme_font_size_override("font_size", 14)
		button.clip_text = true
	_companion_columns = true
	_update_companions()


## Two-column layout: the button shows just the skill (the monster's face is the icon).
func _update_companions() -> void:
	super()
	if not _companion_columns:
		return
	for id in _companion_buttons:
		var button: Button = _companion_buttons[id]
		if button.disabled and id == "mimic" and _stash_armed:
			button.text = "비상금 걸림"
			continue
		var skill: Dictionary = Game.companion_skill(id, _game_id())
		var left := Game.charges_left(id)
		button.text = "%s%s" % [skill["skill"], " ×%d" % left if left > 1 else ""]


func _companion_say(id: String, text: String) -> void:
	super(id, text)
	if not _companion_columns or _companion_bubble == null:
		return
	var index := 0
	for other in Game.companions:
		if other == id:
			break
		if _companion_buttons.has(other) and (_companion_buttons[other] as Button).visible:
			index += 1
	_companion_bubble.position = Vector2(256, 70 + (index / 2) * 52)


func _build_window() -> void:
	_win_dim = ColorRect.new()
	_win_dim.color = Color(0, 0, 0, 0.55)
	_win_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_win_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_win_dim.visible = false
	_ui.add_child(_win_dim)

	_win = _panel(_ui, "panel", WINDOW_POS)
	_win.mouse_filter = Control.MOUSE_FILTER_STOP
	_win.visible = false
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	_win.add_child(row)
	var portrait := TextureRect.new()
	portrait.texture = load(TABLE_ART + "dealer_idle.png")
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size = Vector2(132, 192)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(portrait)
	var column := _vbox(row, 8)
	_win_title = _label(column, 26, COLOR_DEALER)
	_win_page_label = _label(column, 15, COLOR_MUTED)
	# The text lives in a scroll area of fixed size: a long text scrolls, it never grows the
	# window over the game buttons, and the footer buttons below it never move.
	_win_scroll = ScrollContainer.new()
	_win_scroll.custom_minimum_size = WINDOW_BODY_SIZE
	_win_scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_win_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_win_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	column.add_child(_win_scroll)
	_style_scrollbar(_win_scroll.get_v_scroll_bar())
	_win_body = _label(_win_scroll, 19, COLOR_TEXT)
	_win_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_win_body.custom_minimum_size = Vector2(WINDOW_BODY_SIZE.x - 40.0, 0)
	_win_body.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	column.add_child(footer)
	_win_skip = _button(footer, "닫기", "dark", _win_skip_pressed, Vector2(180, 56))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(spacer)
	_win_prev = _button(footer, "이전", "dark", _win_step.bind(-1), Vector2(130, 56))
	_win_next = _button(footer, "다음", "brass", _win_step.bind(1), Vector2(150, 56))


func _style_scrollbar(bar: VScrollBar) -> void:
	bar.custom_minimum_size.x = 14
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.03, 0.025, 0.03, 0.9)
	var grab := StyleBoxFlat.new()
	grab.bg_color = COLOR_BRASS
	for name in ["scroll"]:
		bar.add_theme_stylebox_override(name, track)
	for name in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(name, grab)


## Opens the window on `pages` ([title, text] each). Keep it above everything else.
func open_window(pages: Array, tutorial: bool) -> void:
	_win_pages = pages
	_win_index = 0
	_win_tutorial = tutorial
	_win_dim.visible = true
	_win.visible = true
	_win_dim.move_to_front()
	_win.move_to_front()
	_win_render()


func close_window() -> void:
	_win.visible = false
	_win_dim.visible = false


func _win_render() -> void:
	var page: Array = _win_pages[_win_index]
	_win_title.text = page[0]
	_win_page_label.text = "%d / %d쪽" % [_win_index + 1, _win_pages.size()]
	_win_body.text = page[1]
	_win_scroll.scroll_vertical = 0
	var last := _win_index == _win_pages.size() - 1
	_win_prev.visible = _win_pages.size() > 1
	_win_prev.disabled = _win_index == 0
	_win_next.text = ("시작하기" if _win_tutorial else "닫기") if last else "다음"
	_win_skip.text = "설명 건너뛰기" if _win_tutorial else "닫기"
	_win_skip.visible = not (_win_tutorial and last)
	_win.reset_size()


func _win_step(direction: int) -> void:
	_play("tick")
	var target := _win_index + direction
	if target >= _win_pages.size():
		_win_skip_or_finish()
		return
	_win_index = clampi(target, 0, _win_pages.size() - 1)
	_win_render()


func _win_skip_or_finish() -> void:
	if _win_tutorial:
		_finish_tutorial()
	else:
		close_window()


func _win_skip_pressed() -> void:
	_play("tick")
	_win_skip_or_finish()


func _show_tutorial() -> void:
	phase = Phase.TUTORIAL
	_update_ui()
	_deal_say("6층은 처음이시군요. 달라진 규칙부터 알려 드리죠.")
	open_window(_tutorial_pages(), true)


func _finish_tutorial() -> void:
	close_window()
	super()


func _on_rules_pressed() -> void:
	_play("tick")
	if phase == Phase.TUTORIAL or _win.visible:
		return
	open_window(_rules_pages(), false)
