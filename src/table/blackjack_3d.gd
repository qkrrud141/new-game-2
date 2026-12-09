extends "res://src/table/table_3d.gd"
## Blackjack (블랙잭) table, floor 3 (and 8). Shares the room, monster, dealer and UI with the
## hold'em table and swaps the game. Rules and the monster's brain are in src/core/blackjack.gd.
##
## A hand: both ante -> two cards each, one face down -> the player hits / stands / doubles /
## surrenders -> the monster plays (it may double, then the player takes it or surrenders)
## -> the face-down cards turn over and the dealer pays the side closer to 21.
## The player's own face-down card sits lifted and tilted: the player sees it, the monster
## does not. A double card lies sideways and is face down to the other side.
## The monster's habit plays when it looks at its cards and when it doubles; habits seen
## in a hand that reaches the showdown go into the notebook.

enum Turn { NONE, PLAYER, MONSTER, ANSWER }

const PLAYER_CARD := Vector2(101, 138)
const OPP_CARD := Vector2(54, 74)
const HIDDEN_LIFT := 16.0
const HIDDEN_TILT := -5.0

var game: Blackjack
var ante := 3
## Index 0 is each side's face-down card. A double card is the last one.
var player_cards: Array[int] = []
var monster_cards: Array[int] = []
## Chips each side has in the middle this hand.
var stakes: Array[int] = [0, 0]
var turn := Turn.NONE
var hand_no := 0
var player_doubled := false
var monster_doubled := false
var player_hits := 0
## How much the monster's double asks the player to add (while turn == ANSWER).
var pending_extra := 0
var _showdown_seen := false
var _shield_armed := false
var _sniffed := false

var _parts := {}
var _paint: Array = []
var _hop_left := 0.0
var _wag_left := 0.0
var _perk_left := 0.0

var _action_bar: HBoxContainer
var _hit_button: Button
var _stand_button: Button
var _double_button: Button
var _surrender_button: Button
var _answer_bar: HBoxContainer
var _take_button: Button
var _give_up_button: Button
var _opp_total_label: Label
var _reveal_label: Label


# ---------------------------------------------------------------- hooks

## The player gave up half this hand (start or answering a double): a "fold" for reads.
var _surrendered := false

func _game_id() -> String:
	return "blackjack"


func _game_title() -> String:
	return "블랙잭 · 참가비 %d칩" % ante


func _tutorial_pages() -> Array:
	return [
		["어서 오세요, 블랙잭입니다", "카드 합이 21에 더 가까운 쪽이 이깁니다. 21을 넘으면 버스트, 그 판은 집니다.\n둘 다 넘으면 무승부. 상대의 칩을 모두 따면 이깁니다."],
		["카드 값", "2~10은 숫자 그대로, J·Q·K는 10입니다.\nA는 1이나 11, 유리한 쪽으로 셉니다.\n처음 두 장이 A와 10점 카드면 블랙잭. 다른 21보다 셉니다."],
		["한 판의 순서", "① 둘 다 참가비 %d칩을 겁니다\n② 카드를 두 장씩. 한 장은 엎어 둡니다. 살짝 들린 내 카드는 나만 봅니다\n③ 도전자가 먼저, 다음에 몬스터가 카드를 받습니다\n④ 엎은 카드를 열고 결판. 보이는 카드만으로 21을 넘으면 그 자리에서 집니다" % ante],
		["버튼", "히트: 한 장 더 받기\n스탠드: 여기서 멈추기\n더블: 처음 두 장일 때만. 판돈을 두 배로 올리고 딱 한 장을 엎어서 받습니다. 상대는 받거나 항복합니다\n항복: 처음 두 장일 때나 상대가 더블했을 때. 건 칩의 절반만 잃고 끝냅니다"],
		["심리전", "엎은 카드 때문에 서로 상대의 합을 모릅니다.\n몬스터는 당신이 몇에서 멈추는지, 더블이 허세였는지, 더블에 잘 물러서는지 기억하고 맞춰 옵니다.\n몬스터가 카드를 볼 때와 더블할 때 몸짓을 잘 보세요. 결판이 나면 버릇 수첩에 적어 드립니다."],
	]


func _rules_title() -> String:
	return "블랙잭 규칙"


func _rules_text() -> String:
	var pages := _tutorial_pages()
	var lines: Array[String] = []
	for i in range(1, pages.size()):
		lines.append("· %s\n%s" % [pages[i][0], pages[i][1]])
	return "\n\n".join(lines)


func _pot_amount() -> int:
	return stakes[0] + stakes[1] if phase != Phase.RESULT else 0


func _shown_stacks() -> Array[int]:
	return [player_stack - stakes[0], opp_stack - stakes[1]]


func _stakes() -> float:
	if phase == Phase.RESULT or phase == Phase.TUTORIAL or game == null:
		return 0.0
	if phase == Phase.SHOWDOWN:
		return 1.0
	var pot := float(stakes[0] + stakes[1])
	var smaller := float(maxi(mini(player_stack, opp_stack), 1))
	return clampf(pot / smaller * 1.2 + (0.25 if turn == Turn.ANSWER else 0.0), 0.05, 0.85)


func _hand_live() -> bool:
	return (phase == Phase.BET or phase == Phase.DEALING) and not hand_over and not monster_cards.is_empty()


# ---------------------------------------------------------------- setup

func _ready() -> void:
	ante = Game.ante()
	super()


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
	game = Blackjack.new(ai)
	# The hold'em parts of the shared UI are not used here.
	_slots.visible = false
	_action_row.visible = false
	_raise_less.visible = false
	_raise_more.visible = false
	big_blind = ante

	_opp_total_label = _label(_ui, 17, COLOR_MUTED)
	_opp_total_label.position = Vector2(452, 324)
	_opp_total_label.add_theme_constant_override("outline_size", 8)
	_opp_total_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))

	_reveal_label = _label(_ui, 40, COLOR_GOLD)
	_reveal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reveal_label.position = Vector2(390, 372)
	_reveal_label.size = Vector2(500, 60)
	_reveal_label.add_theme_constant_override("outline_size", 12)
	_reveal_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_reveal_label.visible = false

	_action_bar = HBoxContainer.new()
	_action_bar.add_theme_constant_override("separation", 8)
	_action_bar.position = Vector2(660, 606)
	_ui.add_child(_action_bar)
	_hit_button = _button(_action_bar, "히트", "green", _on_hit, Vector2(150, 92))
	_stand_button = _button(_action_bar, "스탠드", "brass", _on_stand, Vector2(150, 92))
	_double_button = _button(_action_bar, "더블", "red", _on_double, Vector2(130, 92))
	_surrender_button = _button(_action_bar, "항복", "dark", _on_surrender, Vector2(118, 92))

	_answer_bar = HBoxContainer.new()
	_answer_bar.add_theme_constant_override("separation", 10)
	_answer_bar.position = Vector2(760, 606)
	_ui.add_child(_answer_bar)
	_take_button = _button(_answer_bar, "받기", "brass", _on_take, Vector2(240, 92))
	_give_up_button = _button(_answer_bar, "항복", "dark", _on_surrender, Vector2(240, 92))
	_answer_bar.visible = false

	# Rows of the result card get small when a hand has many cards.
	_result_panel.custom_minimum_size = Vector2(620, 0)
	# Inherited stand-up button; keep it off the hit/stand/double/surrender row.
	# Do not reuse _stand_button — that name is the 스탠드 action.
	_get_up_button.position = Vector2(248, 656)


# ---------------------------------------------------------------- hand flow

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
	player_doubled = false
	monster_doubled = false
	player_hits = 0
	pending_extra = 0
	_showdown_seen = false
	_peeked = -1
	_whispered = false
	_shield_armed = false
	_sniffed = false
	_surrendered = false
	_last_banner = ""
	_reveal_label.visible = false
	_pot_x = POT_HOME.x
	_pot_z = POT_HOME.y
	for rect in _player_card_rects + _opp_card_rects:
		rect.queue_free()
	_player_card_rects.clear()
	_opp_card_rects.clear()
	player_cards.clear()
	monster_cards.clear()
	var a := mini(ante, mini(player_stack, opp_stack))
	stakes = [a, a]
	game.shuffle()
	_reset_pose()
	_camera_reset()
	_deal_say("참가비 %d칩씩. 카드 나갑니다." % a)
	_toss_chip(0)
	_toss_chip(1)
	_update_ui()
	await get_tree().create_timer(0.3).timeout
	# Face-down cards first, then one face up each, like at a real table.
	await _give(0, true)
	await _give(1, true)
	await _give(0, false)
	await _give(1, false)
	await get_tree().create_timer(0.45).timeout
	# The monster lifts the corner of its face-down card: this is when the habit shows.
	opp_plan = ai.make_plan(Blackjack.strength(monster_cards))
	_show_tell()
	await get_tree().create_timer(0.9).timeout
	_player_turn()


func _player_turn() -> void:
	phase = Phase.BET
	turn = Turn.PLAYER
	_update_ui()


## Deals one card to `seat` (0 player, 1 monster). `face_down`: the other side cannot see it.
func _give(seat: int, face_down: bool) -> void:
	var card := game.draw()
	var cards := player_cards if seat == 0 else monster_cards
	cards.append(card)
	_dealer_deal_motion(1)
	var shown: Texture2D = _card_textures[card] if seat == 0 or not face_down else _card_back
	var size := PLAYER_CARD if seat == 0 else OPP_CARD
	var rect := _fly_card(shown, _card_spot(seat, cards.size() - 1, cards.size()), size, 0.0)
	rect.set_meta("face_down", face_down)
	(_player_card_rects if seat == 0 else _opp_card_rects).append(rect)
	await get_tree().create_timer(0.3).timeout
	_layout_cards(seat)
	_update_ui()
	await get_tree().create_timer(0.12).timeout


func _card_spot(seat: int, index: int, count: int) -> Vector2:
	if seat == 0:
		var gap := 110.0 if count <= 4 else floorf(440.0 / (count - 1))
		var spot := Vector2(28 + index * gap, 548)
		if index == 0:
			spot.y -= HIDDEN_LIFT
		if player_doubled and index == count - 1:
			spot.x += 22
		return spot
	var spot := Vector2(452 + index * 60, 246)
	if monster_doubled and index == count - 1:
		spot.x += 12
	return spot


## Slides a hand's cards into place: the own face-down card tilted, double cards sideways.
func _layout_cards(seat: int) -> void:
	var rects := _player_card_rects if seat == 0 else _opp_card_rects
	var doubled := player_doubled if seat == 0 else monster_doubled
	var tween := create_tween().set_parallel(true)
	for i in rects.size():
		var rect := rects[i]
		var degrees := 0.0
		if doubled and i == rects.size() - 1:
			degrees = 90.0
		elif seat == 0 and i == 0 and not _showdown_seen:
			degrees = HIDDEN_TILT
		var spot := _card_spot(seat, i, rects.size())
		if seat == 0 and i == 0 and _showdown_seen:
			spot.y += HIDDEN_LIFT
		tween.tween_property(rect, "position", spot, 0.18).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(rect, "rotation_degrees", degrees, 0.18)


## Cards each side can see of the other: everything except face-down ones.
func _visible(cards: Array[int], doubled: bool) -> Array[int]:
	var shown: Array[int] = []
	for i in range(1, cards.size()):
		if doubled and i == cards.size() - 1:
			continue
		shown.append(cards[i])
	return shown


func _double_extra() -> int:
	var mine := player_stack - stakes[0]
	var theirs := opp_stack - stakes[1]
	return maxi(0, mini(stakes[0], mini(mine, theirs)))


func _on_hit() -> void:
	if not _player_can_act() or player_doubled or Blackjack.total(player_cards) >= 21:
		return
	_play("tick")
	phase = Phase.DEALING
	player_hits += 1
	_deal_say("도전자, 한 장 더.")
	_update_ui()
	await _give(0, false)
	if Blackjack.total(_visible(player_cards, player_doubled)) > Blackjack.BUST_OVER:
		await _open_bust(0)
		return
	_player_turn()


func _on_stand() -> void:
	if not _player_can_act():
		return
	_play("tick")
	_deal_say("도전자, 멈춥니다.")
	_monster_turn()


func _on_double() -> void:
	if not _player_can_act() or player_cards.size() != 2 or _double_extra() <= 0:
		return
	_play("tick")
	var extra := _double_extra()
	phase = Phase.DEALING
	player_doubled = true
	stakes[0] += extra
	_toss_chip(0)
	_play("allin")
	_camera_punch()
	_deal_say("도전자, 더블! 한 장을 엎어서 드립니다.")
	_update_ui()
	await _give(0, true)
	await get_tree().create_timer(OPPONENT_THINK_TIME).timeout
	_camera_reset()
	var take := game.answer_double(monster_cards, Game.bluff_reputation())
	if take:
		stakes[1] += extra
		_toss_chip(1)
		var read := game.read_kind("answer")
		_say(ai.line_for(read if read != "" else "call"))
		_express("smug", 1.2)
		_deal_say("%s, 받습니다. 판돈 %d." % [opp["name"], stakes[0] + stakes[1]])
		_update_ui()
		await get_tree().create_timer(0.7).timeout
		_monster_turn()
	else:
		_say(ai.line_for("fold"))
		_express("worried", 1.4)
		var cost := Blackjack.surrender_cost(stakes[1])
		_deal_say("%s, 항복. %d칩을 내놓습니다." % [opp["name"], cost])
		var lines: Array[String] = ["%s이(가) 더블에 항복했다. 칩 +%d." % [opp["name"], cost]]
		if Blackjack.total(player_cards) < 17 or Blackjack.is_bust(player_cards):
			Game.record_bluff(false)
			lines.append("허세가 통했다.")
		_finish(cost, lines, false, true)


## The first action of a hand, or the answer to the monster's double: lose half the stake.
func _on_surrender() -> void:
	var first := _player_can_act() and player_cards.size() == 2 and player_hits == 0 and not player_doubled
	var answering := phase == Phase.BET and turn == Turn.ANSWER
	if not first and not answering:
		return
	_play("tick")
	if answering:
		game.learn_answer(true)
	_surrendered = true
	var cost := Blackjack.surrender_cost(stakes[0])
	_deal_say("도전자, 항복. %d칩을 내놓습니다." % cost)
	_finish(-cost, ["항복했다. 건 칩의 절반, %d칩만 잃었다." % cost], false)


func _on_take() -> void:
	if phase != Phase.BET or turn != Turn.ANSWER:
		return
	_play("tick")
	game.learn_answer(false)
	stakes[0] += pending_extra
	pending_extra = 0
	_toss_chip(0)
	_deal_say("도전자, 받습니다. 판돈 %d." % (stakes[0] + stakes[1]))
	turn = Turn.NONE
	phase = Phase.DEALING
	_update_ui()
	await get_tree().create_timer(0.6).timeout
	_showdown()


func _player_can_act() -> bool:
	return phase == Phase.BET and turn == Turn.PLAYER


func _monster_turn() -> void:
	phase = Phase.DEALING
	turn = Turn.MONSTER
	_update_ui()
	await get_tree().create_timer(OPPONENT_THINK_TIME).timeout
	var hidden := 2 if player_doubled else 1
	var guess := game.estimate_player(_visible(player_cards, player_doubled), hidden, true)
	if not player_doubled and _double_extra_for_monster() > 0 and game.wants_double(monster_cards, opp_plan):
		await _monster_double()
		return
	var hits := 0
	while game.should_hit(monster_cards, guess):
		hits += 1
		if hits == 1:
			_say(ai.line_for("hit"))
		_deal_say("%s, 한 장 더." % opp["name"])
		_bump(_opp_actor(), 0.03)
		await _give(1, false)
		await get_tree().create_timer(0.45).timeout
		if Blackjack.total(_visible(monster_cards, false)) > Blackjack.BUST_OVER:
			await _open_bust(1)
			return
	var read := game.read_kind("stand")
	_say(ai.line_for(read if read != "" else "check"))
	_deal_say("%s, 멈춥니다." % opp["name"])
	await get_tree().create_timer(0.7).timeout
	_showdown()


func _double_extra_for_monster() -> int:
	return maxi(0, mini(stakes[1], mini(opp_stack - stakes[1], player_stack - stakes[0])))


## The monster doubles: one card face down, a look at it (habit), then the player answers.
func _monster_double() -> void:
	var extra := _double_extra_for_monster()
	monster_doubled = true
	stakes[1] += extra
	pending_extra = extra
	_toss_chip(1)
	_play("allin")
	_react(BettingRound.Action.RAISE)
	var read := game.read_kind("double")
	_say(ai.line_for(read if read != "" else "raise"))
	_deal_say("%s, 더블! 한 장을 엎어서 줍니다." % opp["name"])
	_update_ui()
	await _give(1, true)
	await get_tree().create_timer(0.35).timeout
	var plan := Blackjack.plan_for_final(monster_cards)
	var tell := ai.tell_for(plan)
	if tell != "":
		tells_this_hand.append([tell, plan])
	_play_tell(tell)
	await get_tree().create_timer(0.9).timeout
	phase = Phase.BET
	turn = Turn.ANSWER
	_deal_say("받으시겠습니까, 항복하시겠습니까?")
	_update_ui()


## Face-up cards alone went over 21: that side loses at once, nothing is turned over.
func _open_bust(seat: int) -> void:
	phase = Phase.DEALING
	turn = Turn.NONE
	_update_ui()
	_play("lose" if seat == 0 else "win")
	_camera_shake()
	var who: String = "도전자" if seat == 0 else opp["name"]
	_deal_say("%s, 보이는 카드만 %d. 버스트!" % [who, Blackjack.total(_visible(player_cards if seat == 0 else monster_cards, false))])
	await get_tree().create_timer(0.8).timeout
	if seat == 0:
		_finish(-stakes[0], ["보이는 카드만으로 21을 넘었다. 칩 -%d." % stakes[0]], false)
	else:
		_finish(stakes[1], ["%s이(가) 보이는 카드만으로 21을 넘었다. 칩 +%d." % [opp["name"], stakes[1]]], false)


func _showdown() -> void:
	phase = Phase.SHOWDOWN
	turn = Turn.NONE
	_showdown_seen = true
	_update_ui()
	_deal_say("결판입니다. 엎은 카드를 엽니다.")
	_camera_punch()
	_layout_cards(0)
	for i in _opp_card_rects.size():
		var rect := _opp_card_rects[i]
		if rect.texture == _card_back:
			await _flip_rect(rect, _card_textures[monster_cards[i]])
			await get_tree().create_timer(0.25).timeout
	var result := Blackjack.compare(player_cards, monster_cards)
	_reveal_label.text = "%s  대  %s" % [Blackjack.hand_text(player_cards), Blackjack.hand_text(monster_cards)]
	_reveal_label.add_theme_color_override("font_color", COLOR_GOLD if result >= 0 else COLOR_RED)
	_reveal_label.visible = true
	_reveal_label.pivot_offset = _reveal_label.size * 0.5
	_reveal_label.scale = Vector2.ONE * 0.5
	create_tween().tween_property(_reveal_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.9).timeout
	_camera_reset()

	var lines: Array[String] = []
	var mine := Blackjack.hand_text(player_cards)
	var theirs := Blackjack.hand_text(monster_cards)
	var delta := 0
	if result > 0:
		delta = stakes[1]
		lines.append("승리! 내 %s vs 상대 %s." % [mine, theirs])
	elif result < 0:
		delta = -stakes[0]
		lines.append("패배… 내 %s vs 상대 %s." % [mine, theirs])
		if _shield_armed and Blackjack.is_bust(player_cards):
			delta = 0
			lines.append("갑옷 동료의 방패가 버스트를 막아 무승부가 됐다.")
	else:
		lines.append("무승부. 내 %s vs 상대 %s." % [mine, theirs])
	if player_doubled and (Blackjack.is_bust(player_cards) or Blackjack.total(player_cards) < 17):
		Game.record_bluff(true)
		lines.append("허세 더블이 들켰다. 소문이 퍼진다.")
	game.learn_showdown(player_cards, player_doubled)
	if not tells_this_hand.is_empty():
		for t in tells_this_hand:
			Game.notebook.record(opp["id"], t[0], t[1])
		_update_notebook()
		lines.append("본 버릇을 수첩에 적었다.")
	_finish(delta, lines, true)


## Pays out the hand. `delta` > 0 means the player won that many chips.
func _finish(delta: int, lines: Array[String], showdown: bool, monster_folded: bool = false) -> void:
	hand_over = true
	turn = Turn.NONE
	_reveal_label.visible = false
	await _push_pot(0 if delta > 0 else (1 if delta < 0 else -1))
	player_stack += delta
	opp_stack -= delta
	stakes = [0, 0]
	Game.soul_chips = player_stack
	Game.count_hand(_game_id())
	# After this hand's own lines: the fear band line (and 50% / 25% milestone).
	get_tree().create_timer(0.05).timeout.connect(_check_fear_band)
	phase = Phase.RESULT
	if delta > 0:
		_play("win")
		_show_banner("승리 +%d" % delta, COLOR_GOLD)
		_say(ai.line_for("lose"))
		_emote_show("으윽", COLOR_RED)
		_monster_hurt()
		if showdown:
			Game.add_infamy(1)
			lines.append("악명 +1")
	elif delta < 0:
		_play("lose")
		_camera_shake()
		_show_banner("패배 %d" % delta, COLOR_RED)
		_say(ai.line_for("win"))
		_emote_show("크크", COLOR_GOLD)
	else:
		_show_banner("무승부", COLOR_TEXT)
	var before := ai.tilt
	if delta >= ante * 2 or monster_folded:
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
	var read_line := _check_read(_blackjack_read_right(delta))
	if read_line != "":
		lines.append(read_line)
	_update_ui()
	var text := "\n".join(lines)
	await _after_hand(text)


## Blackjack read (first10min.md ⑤ +2): a habit this hand told the truth and the player
## acted on it. Bluff habit (weak cards under that corner) -> the player came out ahead.
## Strength habit -> the player surrendered (at the start, or to the monster's double).
func _blackjack_read_right(delta: int) -> bool:
	var means: int = ai.profile()["tell_means"]
	var honest := false
	for t in tells_this_hand:
		if int(t[1]) == means:
			honest = true
	if not honest:
		return false
	if means == OpponentAI.Plan.BLUFF:
		return delta > 0
	return _surrendered


func _show_result(text: String, can_continue: bool) -> void:
	super(text, can_continue)
	var size := Vector2(66, 90) if maxi(player_cards.size(), monster_cards.size()) <= 3 else Vector2(48, 66)
	_fill_hand(_result_mine, player_cards, [], size)
	var hidden: Array = []
	if not _showdown_seen:
		hidden.append(0)
		if monster_doubled:
			hidden.append(monster_cards.size() - 1)
	_fill_hand(_result_theirs, monster_cards, hidden, size)
	_fit_result_panel()


func _fill_hand(row: HBoxContainer, cards: Array[int], face_down: Array, size: Vector2) -> void:
	for child in row.get_children():
		row.remove_child(child)
		child.queue_free()
	for i in cards.size():
		var rect := _make_card_rect(size)
		rect.texture = _card_back if i in face_down else _card_textures[cards[i]]
		row.add_child(rect)


# ---------------------------------------------------------------- monster acting

## Habits with stand-in bodies move one part; real rigged models fall back to bone poses.
func _play_tell(tell: String) -> void:
	match tell:
		"helmet":
			if _parts.has("helmet"):
				_hop_left = 0.9
				var clank := create_tween()
				for i in 3:
					clank.tween_interval(0.3)
					clank.tween_callback(_tell_sound.bind("knock"))
			else:
				super("lid")
		"wag":
			if _parts.has("tail"):
				_wag_left = 1.4
				_perk_left = 1.4
			else:
				super("giggle")
		_:
			super(tell)


func _process(delta: float) -> void:
	super(delta)
	if _parts.is_empty():
		return
	_hop_left = maxf(0.0, _hop_left - delta)
	_wag_left = maxf(0.0, _wag_left - delta)
	_perk_left = maxf(0.0, _perk_left - delta)
	if _parts.has("helmet"):
		var helmet: Node3D = _parts["helmet"]
		var hop := absf(sin(_hop_left * PI / 0.3)) * 0.17 if _hop_left > 0.0 else 0.0
		helmet.position.y = 0.8 + hop + sin(_time * 2.1) * 0.004
		helmet.rotation_degrees.z = sin(_hop_left * 21.0) * 4.0 if _hop_left > 0.0 else 0.0
	if _parts.has("tail"):
		var tail: Node3D = _parts["tail"]
		tail.rotation_degrees.z = sin(_time * 30.0) * 30.0 if _wag_left > 0.0 else sin(_time * 1.4) * 4.0
	for key in ["head_l", "head_c", "head_r"]:
		if not _parts.has(key):
			continue
		var head: Node3D = _parts[key]
		var phase_shift := {"head_l": 0.0, "head_c": 1.7, "head_r": 3.1}[key] as float
		var perk := -12.0 if _perk_left > 0.0 else 0.0
		head.rotation_degrees.x = sin(_time * 1.1 + phase_shift) * 4.0 + perk
		head.rotation_degrees.z = sin(_time * 0.8 + phase_shift) * 5.0


func _update_tilt_visual() -> void:
	super()
	var amount := float(ai.tilt) / float(OpponentAI.MAX_TILT)
	for pair in _paint:
		(pair[0] as StandardMaterial3D).albedo_color = (pair[1] as Color).lerp(Color(0.95, 0.35, 0.3), amount * 0.45)


# ---------------------------------------------------------------- UI

func _update_ui() -> void:
	if not _hit_button:
		return
	var shown := _shown_stacks()
	var pot := _pot_amount()
	_pot_label.text = "판돈 %d" % pot if pot > 0 else ""
	_my_chips_label.text = "내 영혼 칩 %d   ·   %s" % [shown[0], Game.reputation_text()]
	_opp_plate_label.text = "%s · 칩 %d" % [ai.profile()["label"], shown[1]]
	if player_cards.is_empty():
		_hand_label.text = "카드를 기다리는 중…"
	else:
		_hand_label.text = "내 합계 %s" % Blackjack.hand_text(player_cards)
	var seen := _visible(monster_cards, monster_doubled)
	if monster_cards.size() >= 2 and not _showdown_seen and phase != Phase.RESULT:
		_opp_total_label.text = "%d + ?%s" % [Blackjack.total(seen), " + ?" if monster_doubled else ""]
		_opp_total_label.visible = true
	else:
		_opp_total_label.visible = false
	_update_pot_visual()
	_update_actions()
	_update_companions()
	_update_stake_label()
	Game.set_tension_layer(_tension_wanted())


func _update_actions() -> void:
	if not _hit_button:
		return
	if _result_panel.visible:
		_action_bar.visible = false
		_answer_bar.visible = false
		if _get_up_button:
			_get_up_button.visible = false
		return
	var acting := _player_can_act()
	var answering := phase == Phase.BET and turn == Turn.ANSWER
	var total := Blackjack.total(player_cards)
	var bust := total > Blackjack.BUST_OVER
	var live := phase == Phase.BET or phase == Phase.DEALING or phase == Phase.SHOWDOWN
	_action_bar.visible = live and not answering
	_answer_bar.visible = answering
	_hit_button.disabled = not acting or player_doubled or total >= 21
	_stand_button.disabled = not acting
	var extra := _double_extra()
	_double_button.disabled = not (acting and player_cards.size() == 2 and not bust and extra > 0)
	_double_button.text = "더블\n+%d" % extra if extra > 0 else "더블"
	var first := acting and player_cards.size() == 2 and player_hits == 0 and not player_doubled
	_surrender_button.disabled = not first
	_surrender_button.text = "항복\n-%d" % Blackjack.surrender_cost(stakes[0]) if stakes[0] > 0 else "항복"
	_take_button.text = "받기\n+%d칩" % pending_extra
	_give_up_button.text = "항복\n-%d칩" % Blackjack.surrender_cost(stakes[0])
	if acting:
		if bust:
			_turn_label.text = "▶ 21을 넘었다 · 스탠드로 넘기기"
			_turn_label.add_theme_color_override("font_color", COLOR_RED)
		else:
			_turn_label.text = "▶ 내 차례 · 한 장 더, 아니면 멈춤?"
			_turn_label.add_theme_color_override("font_color", COLOR_GOLD)
	elif answering:
		_turn_label.text = "▶ %s의 더블 · 받을까, 항복할까?" % opp["name"]
		_turn_label.add_theme_color_override("font_color", COLOR_GOLD)
	elif turn == Turn.MONSTER:
		_turn_label.text = "%s의 차례…" % opp["name"]
		_turn_label.add_theme_color_override("font_color", COLOR_MUTED)
	elif phase == Phase.DEALING:
		_turn_label.text = "딜러가 카드를 돌리는 중…"
		_turn_label.add_theme_color_override("font_color", COLOR_MUTED)
	elif phase == Phase.SHOWDOWN:
		_turn_label.text = "엎은 카드를 연다…"
		_turn_label.add_theme_color_override("font_color", COLOR_MUTED)
	else:
		_turn_label.text = ""
	if _get_up_button:
		# On your turn, or in the brief pause after a hand. Hidden under the match-end card.
		var can_leave := acting or (phase == Phase.RESULT and not _result_panel.visible)
		_get_up_button.visible = can_leave
		_get_up_button.disabled = not can_leave


# ---------------------------------------------------------------- companions at the blackjack table

func _can_use_companion(id: String) -> bool:
	if Game.charges_left(id) <= 0 or game == null:
		return false
	var acting := _player_can_act()
	var bust := Blackjack.is_bust(player_cards)
	match id:
		"goblin":
			return acting and not bust and not player_doubled
		"rat":
			return _hand_live() and _peeked < 0 and phase != Phase.SHOWDOWN
		"mimic":
			return acting and player_hits > 0 and not player_doubled and player_cards.size() > 2
		"imp":
			return acting and not bust and not player_doubled
		"armor":
			return acting and not _shield_armed
		"cerberus":
			return _hand_live() and not _sniffed and _peeked < 0 and phase != Phase.SHOWDOWN
	return false


func _apply_companion(id: String) -> void:
	match id:
		"goblin":
			_companion_say(id, _goblin_odds())
		"rat":
			_peeked = 0
			var rect := _opp_card_rects[0]
			rect.texture = _card_textures[monster_cards[0]]
			_flash(rect)
			_play("flip")
			_companion_say(id, "찍찍… 엎은 카드는 %s야." % Cards.label(monster_cards[0]))
		"mimic":
			player_cards.pop_back()
			var gone: TextureRect = _player_card_rects.pop_back()
			var gulp := create_tween()
			gulp.tween_property(gone, "scale", Vector2.ZERO, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			gulp.tween_callback(gone.queue_free)
			_play("chip")
			_layout_cards(0)
			_companion_say(id, "꿀꺽. 방금 그 카드는 없던 걸로 하자.")
			_update_ui()
		"imp":
			_whispered = true
			_play("flip")
			_companion_say(id, "킥킥… 다음에 나올 카드는 %s야." % Cards.label(game.peek_next()))
		"armor":
			_shield_armed = true
			_companion_say(id, "철컹. 이번 판은 21을 넘겨도 한 번 막아 주지.")
		"cerberus":
			_sniffed = true
			var p := Blackjack.points(monster_cards[0])
			var smell := "큰 카드 냄새야. 10 아니면 A." if p >= 10 else ("중간 냄새. 7에서 9 사이." if p >= 7 else "작은 냄새. 2에서 6 사이.")
			_companion_say(id, "킁킁… " + smell)
		_:
			super(id)


## The goblin counts the cards the player cannot see: the chance the next one busts, and
## how often standing now would win if the monster plays it straight (stops at 17).
func _goblin_odds() -> String:
	var unseen: Array[int] = []
	var known := {}
	for card in player_cards:
		known[card] = true
	for card in _visible(monster_cards, monster_doubled):
		known[card] = true
	for card in 52:
		if not known.has(card):
			unseen.append(card)
	var bust := 0
	for card in unseen:
		var next := player_cards.duplicate()
		next.append(card)
		if Blackjack.is_bust(next):
			bust += 1
	var bust_pct := roundi(100.0 * bust / maxf(unseen.size(), 1.0))
	var sim := RandomNumberGenerator.new()
	sim.seed = hand_no * 7919 + player_cards.size()
	var wins := 0.0
	var samples := 300
	for s in samples:
		var pool := unseen.duplicate()
		var theirs: Array[int] = [pool.pop_at(sim.randi_range(0, pool.size() - 1))]
		theirs.append_array(_visible(monster_cards, monster_doubled))
		while Blackjack.total(theirs) < 17 and not pool.is_empty():
			theirs.append(pool.pop_at(sim.randi_range(0, pool.size() - 1)))
		var r := Blackjack.compare(player_cards, theirs)
		wins += 1.0 if r > 0 else (0.5 if r == 0 else 0.0)
	var win_pct := roundi(100.0 * wins / samples)
	return "한 장 더 받으면 터질 확률 %d%%. 지금 멈추면 이길 확률은 대략 %d%%야." % [bust_pct, win_pct]


## Chips this hand puts at stake for the player: half of what is in the middle.
func _at_stake() -> int:
	if phase == Phase.RESULT or phase == Phase.TUTORIAL:
		return 0
	return ceili(_pot_amount() / 2.0)
