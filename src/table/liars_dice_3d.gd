extends "res://src/table/table_3d.gd"
## Liar's dice (라이어 다이스) table, floor 4 (and 9). Shares the room, monster, dealer and UI
## with the hold'em table and swaps the game. Rules and the monster's brain are in
## src/core/liars_dice.gd.
##
## A round: both ante -> the dealer hands out cups and both shake five dice -> turns
## alternate (the opener alternates every round): raise the bid or say "lie!" -> both cups
## open, the dice that count light up, and the loser pays its stake. Ones are wild.
## The player's dice sit face up at the bottom left (only the player sees them); the
## monster's stay under its leather cup. Its habit plays when it bids; habits seen in a
## round that ends with the cups open go into the notebook.

enum Turn { NONE, PLAYER, MONSTER }

const DIE_ART := "res://assets/table/dice/"
const NO_BID := Vector2i.ZERO
const CUP_HOME := Vector3(-0.34, TABLE_Y, -0.82)
const MY_DIE := Vector2(60, 60)
const OPP_DIE := Vector2(36, 36)
const MY_DICE_AT := Vector2(28, 574)
const IMP_BID_WHISPERS := {
	OpponentAI.Plan.STRONG: "킥킥… 방금 그 선언, 자기 주사위로 다 받쳐 놨어. 진짜야.",
	OpponentAI.Plan.MEDIUM: "킥킥… 반쯤 걸쳤어. 네 컵에 하나쯤 있길 바라는 중이야.",
	OpponentAI.Plan.BLUFF: "킥킥… 허세야! 자기 컵엔 그 눈이 거의 없어.",
}

var game: LiarsDice
var ante := 4
var player_dice: Array[int] = []
var monster_dice: Array[int] = []
## The bid on the table (quantity, face), NO_BID before the first one.
var bid := NO_BID
## 0 the player made the current bid, 1 the monster, -1 nobody yet.
var bidder := -1
var bids_made := 0
## Chips each side has at risk this round.
var stake := 0
var turn := Turn.NONE
var hand_no := 0
## The player's bids this round, and the faces they named (the monster studies both).
var player_bids: Array[Vector2i] = []
var player_faces: Array[int] = []
var _last_monster_plan := -1
var _cups_open := false
var _shield_armed := false
var _sniffed := false
var _starred := false
var _stone_face := false
var _stone_used := false
## Monster dice the rat saw (indices).
var _peek: Array[int] = []
var _sel_face := 6
var _sel_qty := 1

var _parts := {}
var _paint: Array = []
var _push_left := 0.0
var _flap_left := 0.0
var _cup: Node3D
var _cup_shake := 0.0

var _die_textures: Array[Texture2D] = []
var _my_die_rects: Array[TextureRect] = []
var _opp_die_rects: Array[TextureRect] = []
var _opp_dice_at := Vector2(420, 250)
var _face_buttons := {}
var _qty_less: Button
var _qty_more: Button
var _qty_label: Label
var _bid_button: Button
var _doubt_button: Button
var _bid_row: HBoxContainer
var _bid_box: VBoxContainer
var _bid_caption: Label
var _bid_qty_label: Label
var _bid_die: TextureRect
var _reveal_label: Label


# ---------------------------------------------------------------- hooks

## [tell, plan] shown with the monster's latest bid ([] = no habit), and the player's
## answer to it: [that tell, doubted?]. Used for the first-read +2.
var _last_bid_tell: Array = []
var _answered_tell: Array = []

func _game_id() -> String:
	return "liar"


func _game_title() -> String:
	return "라이어 다이스 · 참가비 %d칩" % ante


func _tutorial_pages() -> Array:
	return [
		["어서 오세요, 라이어 다이스입니다", "둘 다 컵 속에 주사위 다섯 개를 굴립니다.\n내 주사위는 나만, 상대 주사위는 상대만 봅니다.\n상대의 칩을 모두 따면 이깁니다."],
		["선언", "번갈아 '테이블 위 주사위 열 개 중에 ○가 □개 이상 있다'고 선언합니다.\n다음 선언은 개수를 늘리거나, 같은 개수에 더 큰 눈이어야 합니다.\n1은 별입니다. 어떤 눈으로도 칩니다. 그래서 1은 부를 수 없습니다."],
		["거짓말!", "상대 선언이 틀렸다고 보면 '거짓말!'. 두 컵을 열어 셉니다.\n선언이 맞으면 의심한 쪽이, 틀리면 선언한 쪽이 집니다.\n판돈은 참가비 %d칩에서 시작해, 선언이 하나 더 나올 때마다 1칩씩 커집니다." % ante],
		["버튼", "주사위 버튼: 부를 눈 고르기\n− / +: 개수 고르기\n선언: 고른 대로 부르기\n거짓말!: 상대 선언을 의심하고 컵 열기"],
		["심리전", "몬스터는 당신이 가진 눈을 부르는지, 부풀려 부르는지, 얼마나 자주 의심하는지 기억하고 맞춰 옵니다.\n몬스터가 선언할 때 몸짓을 잘 보세요. 컵을 열면 버릇 수첩에 적어 드립니다."],
	]


func _rules_title() -> String:
	return "라이어 다이스 규칙"


func _rules_text() -> String:
	var pages := _tutorial_pages()
	var lines: Array[String] = []
	for i in range(1, pages.size()):
		lines.append("· %s\n%s" % [pages[i][0], pages[i][1]])
	return "\n\n".join(lines)


func _pot_amount() -> int:
	return stake * 2 if phase != Phase.RESULT else 0


func _shown_stacks() -> Array[int]:
	return [player_stack - stake, opp_stack - stake]


func _stakes() -> float:
	if phase == Phase.RESULT or phase == Phase.TUTORIAL or game == null:
		return 0.0
	if phase == Phase.SHOWDOWN:
		return 1.0
	var smaller := float(maxi(mini(player_stack, opp_stack), 1))
	return clampf(stake * 2.0 / smaller * 1.1 + bids_made * 0.03, 0.05, 0.85)


func _hand_live() -> bool:
	return (phase == Phase.BET or phase == Phase.DEALING) and not hand_over and player_dice.size() == LiarsDice.DICE


# ---------------------------------------------------------------- setup

func _ready() -> void:
	ante = Game.ante()
	super()


func _build_world() -> void:
	super()
	# The monster's leather dice cup, upside down on the felt by its hand.
	_cup = Node3D.new()
	_cup.position = CUP_HOME
	_view.add_child(_cup)
	var body := CylinderMesh.new()
	body.top_radius = 0.075
	body.bottom_radius = 0.1
	body.height = 0.19
	body.radial_segments = 20
	body.rings = 1
	var leather := MeshInstance3D.new()
	leather.mesh = body
	leather.position.y = 0.095
	leather.material_override = Props3D.solid(Color(0.36, 0.16, 0.12), 0.7)
	_cup.add_child(leather)
	for y in [0.012, 0.178]:
		var band := TorusMesh.new()
		band.inner_radius = 0.07 if y > 0.1 else 0.092
		band.outer_radius = 0.084 if y > 0.1 else 0.106
		band.rings = 20
		band.ring_segments = 6
		var ring := MeshInstance3D.new()
		ring.mesh = band
		ring.position.y = y
		ring.material_override = Props3D.solid(Color(0.86, 0.66, 0.3), 0.3, 0.4)
		_cup.add_child(ring)


func _build_opponent() -> void:
	super()
	if _opp_model != null or not PlaceholderMonsters.has(opp["art"]):
		return
	# No Tripo model yet: a stand-in body built from shapes (src/table/placeholder_monsters.gd).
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
	_opp_model = PlaceholderMonsters.build(opp["art"])
	_opp_body.add_child(_opp_model)
	_opp_height = MODEL_HEIGHT + _opp_body.position.y
	_parts = _opp_model.get_meta("parts")
	_paint = _opp_model.get_meta("paint")
	_set_pose("idle")


func _build_ui() -> void:
	super()
	game = LiarsDice.new(ai)
	_die_textures.append(load(DIE_ART + "die_hidden.png"))
	for face in range(1, 7):
		_die_textures.append(load(DIE_ART + "die_%d.png" % face))
	# The hold'em parts of the shared UI are not used here.
	_slots.visible = false
	_action_row.visible = false
	_raise_less.visible = false
	_raise_more.visible = false
	big_blind = ante
	_opp_dice_at = _screen_of(CUP_HOME + Vector3(0, 0.3, 0)) - Vector2(OPP_DIE.x * 2.5 + 8, OPP_DIE.y)

	# The bid on the table, in the middle of the felt: "N개" and the die face.
	_bid_box = _vbox(_ui, 0)
	_bid_box.position = Vector2(490, 300)
	_bid_box.custom_minimum_size = Vector2(300, 0)
	_bid_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bid_caption = _label(_bid_box, 16, COLOR_MUTED)
	_bid_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bid_row = HBoxContainer.new()
	_bid_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_bid_row.add_theme_constant_override("separation", 10)
	_bid_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bid_box.add_child(_bid_row)
	_bid_qty_label = _label(_bid_row, 40, COLOR_GOLD)
	_bid_die = _make_card_rect(Vector2(52, 52))
	_bid_row.add_child(_bid_die)
	for floating in [_bid_caption, _bid_qty_label]:
		floating.add_theme_constant_override("outline_size", 10)
		floating.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_bid_box.visible = false

	_reveal_label = _label(_ui, 34, COLOR_GOLD)
	_reveal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reveal_label.position = Vector2(340, 384)
	_reveal_label.size = Vector2(600, 50)
	_reveal_label.add_theme_constant_override("outline_size", 12)
	_reveal_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_reveal_label.visible = false

	# Bottom right: the count stepper, then five face buttons, bid and "lie!".
	_qty_less = _button(_ui, "−", "dark", _step_qty.bind(-1), Vector2(56, 44))
	_qty_less.position = Vector2(1000, _stepper_y())
	_qty_label = _label(_ui, 20, COLOR_TEXT)
	_qty_label.position = Vector2(1058, _stepper_y() + 8.0 + (4.0 if Game.touch_ui else 0.0))
	_qty_label.size = Vector2(72, 30)
	_qty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_qty_label.add_theme_constant_override("outline_size", 8)
	_qty_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_qty_more = _button(_ui, "+", "dark", _step_qty.bind(1), Vector2(56, 44))
	_qty_more.position = Vector2(1132, _stepper_y())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.position = Vector2(660, 606)
	_ui.add_child(row)
	for face in range(LiarsDice.LOW_FACE, LiarsDice.HIGH_FACE + 1):
		var pick := _button(row, "", "dark", _on_face.bind(face), Vector2(60, 92))
		pick.icon = _die_textures[face]
		pick.expand_icon = true
		pick.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pick.add_theme_constant_override("icon_max_width", 40)
		_face_buttons[face] = pick
	_bid_button = _button(row, "선언", "brass", _on_bid, Vector2(132, 92))
	_doubt_button = _button(row, "거짓말!", "red", _on_doubt, Vector2(118, 92))

	_result_panel.custom_minimum_size = Vector2(620, 0)
	# Inherited stand-up button, under my dice and clear of the bid row.
	_get_up_button.position = Vector2(16, 656)


# ---------------------------------------------------------------- round flow

func _start_hand() -> void:
	_result_panel.visible = false
	if player_stack <= 0 or opp_stack <= 0:
		_end_match()
		return
	hand_no += 1
	hand_over = false
	turn = Turn.NONE
	phase = Phase.DEALING
	_stack_at_hand_start = player_stack
	tells_this_hand.clear()
	_last_bid_tell = []
	_answered_tell = []
	player_bids.clear()
	player_faces.clear()
	bid = NO_BID
	bidder = -1
	bids_made = 0
	_last_monster_plan = -1
	_cups_open = false
	_peeked = -1
	_whispered = false
	_shield_armed = false
	_sniffed = false
	_starred = false
	_stone_face = false
	_stone_used = false
	_peek.clear()
	_last_banner = ""
	_reveal_label.visible = false
	_bid_box.visible = false
	_pot_x = POT_HOME.x
	_pot_z = POT_HOME.y
	_cup.position = CUP_HOME
	_cup.rotation = Vector3.ZERO
	player_dice.clear()
	monster_dice.clear()
	_clear_dice()
	stake = mini(ante, mini(player_stack, opp_stack))
	_reset_pose()
	_camera_reset()
	_deal_say("참가비 %d칩씩. 컵을 흔드세요." % stake)
	_dealer_deal_motion(1)
	_toss_chip(0)
	_toss_chip(1)
	_update_ui()
	await get_tree().create_timer(0.35).timeout
	player_dice = game.roll()
	monster_dice = game.roll()
	await _shake_cups()
	# The player opens odd rounds, the monster even ones.
	if hand_no % 2 == 1:
		_deal_say("도전자부터 선언하세요.")
		_player_turn()
	else:
		_deal_say("%s부터 선언합니다." % opp["name"])
		_monster_turn()


func _player_turn() -> void:
	phase = Phase.BET
	turn = Turn.PLAYER
	_default_selection()
	_update_ui()


func _player_can_act() -> bool:
	return phase == Phase.BET and turn == Turn.PLAYER


## Starts the pickers on the player's best face at the lowest legal count.
func _default_selection() -> void:
	var face := LiarsDice.best_face(player_dice) if not player_dice.is_empty() else LiarsDice.HIGH_FACE
	if LiarsDice.min_quantity(face, bid) == 0:
		face = LiarsDice.HIGH_FACE
	_sel_face = face
	_sel_qty = maxi(LiarsDice.min_quantity(face, bid), 1)


func _on_face(face: int) -> void:
	if not _player_can_act() or LiarsDice.min_quantity(face, bid) == 0:
		return
	_play("tick")
	_sel_face = face
	_sel_qty = maxi(_sel_qty, LiarsDice.min_quantity(face, bid))
	_update_ui()


func _step_qty(direction: int) -> void:
	if not _player_can_act():
		return
	_play("tick")
	_sel_qty = clampi(_sel_qty + direction, maxi(1, LiarsDice.min_quantity(_sel_face, bid)), LiarsDice.TOTAL)
	_update_ui()


func _on_bid() -> void:
	var wanted := Vector2i(_sel_qty, _sel_face)
	if not _player_can_act() or not LiarsDice.is_raise(wanted, bid):
		return
	_play("tick")
	game.note_player_turn(false)
	bid = wanted
	if bidder == 1:
		_answered_tell = [_last_bid_tell, false]
	bidder = 0
	player_bids.append(wanted)
	if not player_faces.has(wanted.y):
		player_faces.append(wanted.y)
	_raise_stake()
	_deal_say("도전자, %s 이상." % LiarsDice.bid_text(bid))
	_show_bid()
	_monster_turn()


func _on_doubt() -> void:
	if not _player_can_act() or bidder != 1:
		return
	_play("tick")
	game.note_player_turn(true)
	_answered_tell = [_last_bid_tell, true]
	_deal_say("도전자, 거짓말! 컵을 엽니다.")
	_showdown(0)


## Every bid after the first adds a chip to each side's stake (up to what both can pay).
func _raise_stake() -> void:
	bids_made += 1
	if bids_made <= 1:
		return
	var grown := mini(stake + 1, mini(player_stack, opp_stack))
	if grown > stake:
		stake = grown
		_toss_chip(0)
		_toss_chip(1)


func _monster_turn() -> void:
	phase = Phase.DEALING
	turn = Turn.MONSTER
	_update_ui()
	await get_tree().create_timer(OPPONENT_THINK_TIME).timeout
	if bid != NO_BID and game.should_doubt(bid, monster_dice, player_faces, Game.bluff_reputation()):
		if _stone_face and LiarsDice.can_raise(bid):
			# The gargoyle companion's stone face: the doubt sticks in its throat.
			_stone_face = false
			_stone_used = true
			_companion_say("gargoyle", "크하! 돌 얼굴이다. 의심은 삼키고 더 불러야지!")
			_express("worried", 1.0)
			await get_tree().create_timer(0.6).timeout
		else:
			var read := game.read_kind("doubt")
			_say(ai.line_for(read if read != "" else "call"))
			_emote_show("!", COLOR_RED)
			_deal_say("%s, 거짓말! 컵을 엽니다." % opp["name"])
			await get_tree().create_timer(0.6).timeout
			_showdown(1)
			return
	var pick := game.choose_bid(bid, monster_dice, player_faces)
	bid = pick["bid"]
	bidder = 1
	_last_monster_plan = pick["plan"]
	_raise_stake()
	var tell := ai.tell_for(_last_monster_plan)
	_last_bid_tell = []
	if tell != "":
		tells_this_hand.append([tell, _last_monster_plan])
		_last_bid_tell = [tell, _last_monster_plan]
	var read := game.read_kind("bluff" if pick["bluff"] else "bid", bid, player_faces)
	if read != "":
		_say(ai.line_for(read))
	elif rng.randf() < 0.4:
		_say(ai.line_for("raise"))
	_deal_say("%s, %s 이상!" % [opp["name"], LiarsDice.bid_text(bid)])
	_show_bid()
	_bump(_opp_actor(), 0.03)
	_play_tell(tell)
	await get_tree().create_timer(1.0).timeout
	_player_turn()


## Both cups open: count the bid face plus the wild ones, and the loser pays.
func _showdown(doubter: int) -> void:
	phase = Phase.SHOWDOWN
	turn = Turn.NONE
	_update_ui()
	_camera_punch()
	await _lift_cup()
	_cups_open = true
	for i in _opp_die_rects.size():
		var rect := _opp_die_rects[i]
		rect.visible = true
		if rect.texture == _die_textures[0]:
			await _flip_rect(rect, _die_textures[monster_dice[i]])
	var actual := LiarsDice.count(player_dice, bid.y) + LiarsDice.count(monster_dice, bid.y)
	var truth := actual >= bid.x
	_light_counting(bid.y)
	_reveal_label.text = "%s · 실제 %d개 · %s" % [LiarsDice.bid_text(bid), actual, "진짜!" if truth else "거짓!"]
	_reveal_label.add_theme_color_override("font_color", COLOR_GOLD if truth else COLOR_RED)
	_reveal_label.visible = true
	_reveal_label.pivot_offset = _reveal_label.size * 0.5
	_reveal_label.scale = Vector2.ONE * 0.5
	create_tween().tween_property(_reveal_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(1.1).timeout
	_camera_reset()

	var loser := doubter if truth else bidder
	var lines: Array[String] = []
	if doubter == 0:
		lines.append("선언이 진짜였다. 의심한 내가 졌다." if truth else "거짓 선언을 잡아냈다!")
	else:
		lines.append("내 선언이 진짜였다! 의심한 쪽이 졌다." if truth else "내 선언이 들통났다.")
	var delta := stake if loser == 1 else -stake
	if delta < 0 and _shield_armed:
		var cut := mini(stake, ante)
		if cut < stake:
			lines.append("갑옷 동료의 방패가 막아서 %d칩만 잃었다." % cut)
		delta = -cut
	if bidder == 0 and doubter == 1 and LiarsDice.plan_for(bid, player_dice) == OpponentAI.Plan.BLUFF:
		Game.record_bluff(not truth)
		lines.append("허세 선언이 들켰다. 소문이 퍼진다." if not truth else "부풀린 선언이 맞아떨어졌다.")
	game.learn_showdown(player_dice, player_bids)
	if not tells_this_hand.is_empty():
		for t in tells_this_hand:
			Game.notebook.record(opp["id"], t[0], t[1])
		_update_notebook()
		lines.append("본 버릇을 수첩에 적었다.")
	_finish(delta, lines)


## Pays out the round. `delta` > 0 means the player won that many chips.
func _finish(delta: int, lines: Array[String]) -> void:
	hand_over = true
	turn = Turn.NONE
	# The reveal and the open cups stay up through the pause before the next deal.
	await _push_pot(0 if delta > 0 else 1)
	player_stack += delta
	opp_stack -= delta
	stake = 0
	Game.soul_chips = player_stack
	Game.count_hand(_game_id())
	# After this hand's own lines: the fear band line (and 50% / 25% milestone).
	get_tree().create_timer(0.05).timeout.connect(_check_fear_band)
	phase = Phase.RESULT
	lines[0] += " 칩 %+d." % delta
	if delta > 0:
		_play("win")
		_show_banner("승리 +%d" % delta, COLOR_GOLD)
		_say(ai.line_for("lose"))
		_emote_show("으윽", COLOR_RED)
		Game.add_infamy(1)
		lines.append("악명 +1")
	else:
		_play("lose")
		_camera_shake()
		_show_banner("패배 %d" % delta, COLOR_RED)
		_say(ai.line_for("win"))
		_emote_show("크크", COLOR_GOLD)
	var before := ai.tilt
	if delta >= ante + 2:
		ai.add_tilt(1)
	elif delta < 0:
		ai.add_tilt(-1)
	_update_tilt_visual()
	if ai.tilt > before:
		_say(ai.line_for("tilt"))
		_emote_show("열받음!", COLOR_RED)
		lines.append("%s이(가) 열받았다! (분노 %d/%d)" % [opp["name"], ai.tilt, OpponentAI.MAX_TILT])
	elif ai.tilt < before:
		lines.append("%s이(가) 조금 진정했다." % opp["name"])
	var read_line := _check_read(_dice_read_right(delta))
	if read_line != "":
		lines.append(read_line)
	_update_ui()
	var text := "\n".join(lines)
	# Between hands only the banner shows; the result card waits for the match to end.
	await _after_hand(text)


func _show_result(text: String, can_continue: bool) -> void:
	super(text, can_continue)
	# The bid box sits where the result panel opens; the panel shows the dice instead.
	_bid_box.visible = false
	_reveal_label.visible = false
	_fill_dice(_result_mine, player_dice, false)
	_fill_dice(_result_theirs, monster_dice, not _cups_open)
	_fit_result_panel()


func _fill_dice(row: HBoxContainer, dice: Array[int], hidden: bool) -> void:
	for child in row.get_children():
		row.remove_child(child)
		child.queue_free()
	for d in dice:
		var rect := _make_card_rect(Vector2(40, 40))
		rect.texture = _die_textures[0 if hidden else d]
		if _cups_open and bid != NO_BID and not (d == bid.y or d == LiarsDice.WILD):
			rect.modulate = Color(1, 1, 1, 0.35)
		row.add_child(rect)


# ---------------------------------------------------------------- dice and cups (UI + 3D)

func _clear_dice() -> void:
	for rect in _my_die_rects + _opp_die_rects:
		rect.queue_free()
	_my_die_rects.clear()
	_opp_die_rects.clear()


## Shakes the monster's cup while the player's dice tumble, then lays the player's dice out.
func _shake_cups() -> void:
	_clear_dice()
	for i in LiarsDice.DICE:
		var mine := _make_card_rect(MY_DIE)
		mine.position = MY_DICE_AT + Vector2(i * (MY_DIE.x + 8), 0)
		mine.texture = _die_textures[rng.randi_range(1, 6)]
		_cards_layer().add_child(mine)
		_my_die_rects.append(mine)
		var theirs := _make_card_rect(OPP_DIE)
		theirs.position = _opp_dice_at + Vector2(i * (OPP_DIE.x + 4), 0)
		theirs.texture = _die_textures[0]
		theirs.visible = false
		_cards_layer().add_child(theirs)
		_opp_die_rects.append(theirs)
	_cup_shake = 0.9
	for step in 7:
		_play("knock" if step % 2 == 0 else "chip")
		for rect in _my_die_rects:
			rect.texture = _die_textures[rng.randi_range(1, 6)]
			rect.rotation_degrees = rng.randf_range(-14.0, 14.0)
		await get_tree().create_timer(0.1).timeout
	for i in _my_die_rects.size():
		_my_die_rects[i].texture = _die_textures[player_dice[i]]
		_my_die_rects[i].rotation_degrees = 0.0
	_play("flip")
	_update_ui()
	await get_tree().create_timer(0.35).timeout


func _lift_cup() -> void:
	_play("flip")
	var lift := create_tween().set_parallel(true)
	lift.tween_property(_cup, "position", CUP_HOME + Vector3(-0.16, 0.2, 0.04), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	lift.tween_property(_cup, "rotation:z", 1.1, 0.3)
	await lift.finished


## Lights up the dice that count for `face` (and the wild ones); the rest dim.
func _light_counting(face: int) -> void:
	var dice := [player_dice, monster_dice]
	var rows := [_my_die_rects, _opp_die_rects]
	for side in 2:
		for i in rows[side].size():
			var d: int = dice[side][i]
			var counts := d == face or d == LiarsDice.WILD
			var rect: TextureRect = rows[side][i]
			rect.modulate = Color.WHITE if counts else Color(1, 1, 1, 0.3)
			if counts:
				_flash(rect)


func _show_bid() -> void:
	if bid == NO_BID:
		_bid_box.visible = false
		return
	_bid_caption.text = "내 선언" if bidder == 0 else "%s의 선언" % opp["name"]
	_bid_qty_label.text = "%d개" % bid.x
	_bid_die.texture = _die_textures[bid.y]
	_bid_box.visible = true
	_bid_row.pivot_offset = _bid_row.size * 0.5
	_bid_row.scale = Vector2.ONE * 0.6
	create_tween().tween_property(_bid_row, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- monster acting

## Habits with stand-in bodies move one part; real rigged models fall back to bone poses.
func _play_tell(tell: String) -> void:
	match tell:
		"glasses":
			if _parts.has("glasses"):
				_push_left = 1.1
				var clink := create_tween()
				clink.tween_interval(0.35)
				clink.tween_callback(_tell_sound.bind("tick"))
			else:
				super("tap")
		"wings":
			if _parts.has("wing_l"):
				_flap_left = 1.3
				var flutter := create_tween()
				for i in 4:
					flutter.tween_callback(_tell_sound.bind("flip"))
					flutter.tween_interval(0.25)
			else:
				super("giggle")
		_:
			super(tell)


func _process(delta: float) -> void:
	super(delta)
	if _cup and _cup_shake > 0.0:
		_cup_shake = maxf(0.0, _cup_shake - delta)
		_cup.rotation.z = sin(_time * 40.0) * 0.18 * minf(1.0, _cup_shake * 3.0)
		_cup.position.y = CUP_HOME.y + absf(sin(_time * 20.0)) * 0.03 * minf(1.0, _cup_shake * 3.0)
	if _parts.is_empty():
		return
	_push_left = maxf(0.0, _push_left - delta)
	_flap_left = maxf(0.0, _flap_left - delta)
	if _parts.has("glasses"):
		# The right hand comes up to the bridge and slides the glasses up.
		var reach := sin(clampf(_push_left / 1.1, 0.0, 1.0) * PI)
		var arm: Node3D = _parts["arm_r"]
		arm.rotation_degrees = Vector3(-95.0 * reach, 0, 28.0 * reach)
		var glasses: Node3D = _parts["glasses"]
		glasses.position.y = -0.02 + 0.05 * reach
	if _parts.has("wing_l"):
		var flap := sin(_time * 34.0) * 38.0 if _flap_left > 0.0 else sin(_time * 1.6) * 3.0
		var spread := 22.0 if _flap_left > 0.0 else 0.0
		(_parts["wing_l"] as Node3D).rotation_degrees = Vector3(0, -spread, flap - spread)
		(_parts["wing_r"] as Node3D).rotation_degrees = Vector3(0, spread, -flap + spread)


func _update_tilt_visual() -> void:
	super()
	var amount := float(ai.tilt) / float(OpponentAI.MAX_TILT)
	for pair in _paint:
		(pair[0] as StandardMaterial3D).albedo_color = (pair[1] as Color).lerp(Color(0.95, 0.35, 0.3), amount * 0.45)


# ---------------------------------------------------------------- UI

func _update_ui() -> void:
	if not _bid_button:
		return
	var shown := _shown_stacks()
	var pot := _pot_amount()
	_pot_label.text = "판돈 %d" % pot if pot > 0 else ""
	_my_chips_label.text = "내 영혼 칩 %d   ·   %s" % [shown[0], Game.reputation_text()]
	_opp_plate_label.text = "%s · 칩 %d" % [ai.profile()["label"], shown[1]]
	if player_dice.is_empty():
		_hand_label.text = "주사위를 기다리는 중…"
	else:
		_hand_label.text = "내 컵: %s %d개 (별 포함)" % [LiarsDice.face_subject(_sel_face), LiarsDice.count(player_dice, _sel_face)]
	_update_pot_visual()
	_update_actions()
	_update_companions()
	_update_stake_label()
	Game.set_tension_layer(_tension_wanted())


func _update_actions() -> void:
	if not _bid_button:
		return
	if _result_panel.visible:
		for b in [_bid_button, _doubt_button, _qty_less, _qty_more, _qty_label]:
			b.visible = false
		for face in _face_buttons:
			_face_buttons[face].visible = false
		_get_up_button.visible = false
		_turn_label.text = ""
		return
	var acting := _player_can_act()
	var live := phase == Phase.BET or phase == Phase.DEALING or phase == Phase.SHOWDOWN
	for b in [_bid_button, _doubt_button, _qty_less, _qty_more, _qty_label]:
		b.visible = live
	for face in _face_buttons:
		var pick: Button = _face_buttons[face]
		pick.visible = live
		pick.disabled = not acting or LiarsDice.min_quantity(face, bid) == 0
		_set_variant(pick, "brass" if face == _sel_face and acting else "dark")
	var lowest := maxi(1, LiarsDice.min_quantity(_sel_face, bid))
	_qty_less.disabled = not acting or _sel_qty <= lowest
	_qty_more.disabled = not acting or _sel_qty >= LiarsDice.TOTAL
	_qty_label.text = "%d개" % _sel_qty
	var wanted := Vector2i(_sel_qty, _sel_face)
	_bid_button.text = "선언\n%s" % LiarsDice.bid_text(wanted)
	_bid_button.disabled = not acting or not LiarsDice.is_raise(wanted, bid)
	_doubt_button.disabled = not acting or bidder != 1
	if acting:
		if bid == NO_BID:
			_turn_label.text = "▶ 내가 먼저 · 눈과 개수를 골라 선언"
		elif not LiarsDice.can_raise(bid):
			_turn_label.text = "▶ 더 부를 수 없다 · 거짓말?"
		else:
			_turn_label.text = "▶ 더 높게 부를까, 거짓말이라 할까?"
		_turn_label.add_theme_color_override("font_color", COLOR_GOLD)
	elif turn == Turn.MONSTER:
		_turn_label.text = "%s 생각 중…" % opp["name"]
		_turn_label.add_theme_color_override("font_color", COLOR_MUTED)
	elif phase == Phase.DEALING:
		_turn_label.text = "컵을 흔드는 중…"
		_turn_label.add_theme_color_override("font_color", COLOR_MUTED)
	elif phase == Phase.SHOWDOWN:
		_turn_label.text = "컵을 연다…"
		_turn_label.add_theme_color_override("font_color", COLOR_MUTED)
	else:
		_turn_label.text = ""
	# On your turn, or in the brief pause after a hand. Hidden under the match-end card.
	var can_leave := acting or (phase == Phase.RESULT and not _result_panel.visible)
	_get_up_button.visible = can_leave
	_get_up_button.disabled = not can_leave


func _set_variant(button: Button, variant: String) -> void:
	if button.get_meta("variant", "") == variant:
		return
	button.set_meta("variant", variant)
	button.add_theme_stylebox_override("normal", _stylebox("btn_" + variant, 10))
	button.add_theme_stylebox_override("hover", _stylebox("btn_" + variant, 10))
	button.add_theme_stylebox_override("pressed", _stylebox("btn_%s_pressed" % variant, 10))
	button.add_theme_stylebox_override("disabled", _stylebox("btn_%s_disabled" % variant, 10))


# ---------------------------------------------------------------- companions at the dice table

func _can_use_companion(id: String) -> bool:
	if Game.charges_left(id) <= 0 or game == null:
		return false
	var acting := _player_can_act()
	var live := _hand_live() and phase != Phase.SHOWDOWN
	match id:
		"goblin":
			return acting
		"rat":
			return live and _peek.is_empty()
		"mimic":
			return acting and player_bids.is_empty() and _useless_dice().size() > 0
		"imp":
			return acting and bidder == 1 and not _whispered
		"armor":
			return live and not _shield_armed
		"cerberus":
			return live and not _sniffed
		"arachne":
			return live and not _starred
		"gargoyle":
			return live and not _stone_face and not _stone_used
	return false


func _apply_companion(id: String) -> void:
	match id:
		"goblin":
			_companion_say(id, _goblin_odds())
		"rat":
			var order := [0, 1, 2, 3, 4]
			order.shuffle()
			_peek.assign([order[0], order[1]])
			_peek.sort()
			for i in _peek:
				var rect := _opp_die_rects[i]
				rect.visible = true
				rect.texture = _die_textures[monster_dice[i]]
				_flash(rect)
			for rect in _opp_die_rects:
				rect.visible = true
			_play("flip")
			_companion_say(id, "찍찍… 컵 밑으로 두 개 봤어. %d, %d 눈이야." % [monster_dice[_peek[0]], monster_dice[_peek[1]]])
		"mimic":
			var useless := _useless_dice()
			for i in useless:
				player_dice[i] = game.rng.randi_range(1, 6)
			var gulp := create_tween()
			for i in useless:
				var rect := _my_die_rects[i]
				gulp.tween_property(rect, "scale", Vector2.ZERO, 0.1)
				gulp.tween_callback(func() -> void: rect.texture = _die_textures[player_dice[i]])
				gulp.tween_property(rect, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_play("chip")
			_companion_say(id, "꿀꺽… 퉤! 쓸모없던 %d개, 다시 굴려 줬어." % useless.size())
			_default_selection()
			_update_ui()
		"imp":
			_whispered = true
			_play("flip")
			_companion_say(id, IMP_BID_WHISPERS.get(_last_monster_plan, IMP_BID_WHISPERS[OpponentAI.Plan.MEDIUM]))
		"armor":
			_shield_armed = true
			_companion_say(id, "철컹. 이번 판은 져도 참가비만큼만 내주지.")
		"cerberus":
			_sniffed = true
			var face := bid.y if bid != NO_BID else _sel_face
			var n := LiarsDice.count(monster_dice, face)
			var smell := "%d 냄새가 하나도 안 나." % face if n == 0 else ("%d 냄새가 조금 나. 한두 개야." % face if n <= 2 else "%d 냄새가 진해! 세 개는 넘어." % face)
			_companion_say(id, "킁킁… 저 컵 속, 별까지 쳐서 " + smell)
		"arachne":
			_starred = true
			_companion_say(id, "별 세기… 저 컵 속 별(1)은 %d개예요." % monster_dice.count(LiarsDice.WILD))
		"gargoyle":
			_stone_face = true
			_companion_say(id, "크하! 돌 얼굴. 이번 판 한 번은 저 녀석이 의심 못 하고 더 불러야 해.")
		_:
			super(id)


## The player's dice that help no bid: not wild and not the face they hold most of.
func _useless_dice() -> Array[int]:
	var keep := LiarsDice.best_face(player_dice) if not player_dice.is_empty() else 0
	var out: Array[int] = []
	for i in player_dice.size():
		if player_dice[i] != keep and player_dice[i] != LiarsDice.WILD:
			out.append(i)
	return out


## The goblin counts: the chance the bid on the table holds, from the player's own dice.
func _goblin_odds() -> String:
	if bid != NO_BID:
		var mine := LiarsDice.count(player_dice, bid.y)
		var pct := roundi(100.0 * LiarsDice.chance_at_least(bid.x - mine, LiarsDice.DICE, LiarsDice.BASE_P))
		return "지금 선언(%s)이 맞을 확률은 대략 %d%%. 네 컵엔 %s 별까지 %d개 있어." % [LiarsDice.bid_text(bid), pct, LiarsDice.face_subject(bid.y), mine]
	var face := LiarsDice.best_face(player_dice)
	var have := LiarsDice.count(player_dice, face)
	var pct := roundi(100.0 * LiarsDice.chance_at_least(1, LiarsDice.DICE, LiarsDice.BASE_P))
	return "네 컵엔 %s 별까지 %d개. %d개라고 부르면 맞을 확률은 대략 %d%%야." % [LiarsDice.face_subject(face), have, have + 1, pct]


## Chips this hand puts at stake for the player: half of what is in the middle.
func _at_stake() -> int:
	if phase == Phase.RESULT or phase == Phase.TUTORIAL:
		return 0
	return ceili(_pot_amount() / 2.0)


## Liar's dice read (first10min.md ⑤ +2): judged on the last monster bid the player answered.
## Its habit told the truth and the player won the round by acting on it: a bluff habit
## the player called "거짓말!" on, or a strength habit the player believed (bid over it).
func _dice_read_right(delta: int) -> bool:
	if delta <= 0 or _answered_tell.size() < 2:
		return false
	var tell: Array = _answered_tell[0]
	if tell.size() < 2:
		return false
	var means: int = ai.profile()["tell_means"]
	if int(tell[1]) != means:
		return false
	var doubted: bool = _answered_tell[1]
	return doubted if means == OpponentAI.Plan.BLUFF else not doubted
