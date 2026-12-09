extends "res://src/table/table_3d.gd"
## Odd-even (홀짝) table, floor 2 (and 7). Shares the room, monster, dealer and UI with the
## hold'em table and swaps the game: a bowl, soul marbles and odd/even calls.
##
## Rounds alternate: the monster hides and the player guesses, then the player hides and the
## monster guesses. The guesser bets; a right call takes the bet from the hider.
## Read the monster's body while it hides; vary your own picks while you hide.

const BOWL_HOME := Vector3(0, TABLE_Y, -0.58)
const MARBLE_COLOR := Color(0.62, 0.38, 1.0)

var game: OddEven
var round_no := 0
## 1 while the monster hides, 0 while the player hides.
var hider := 1
var min_bet := 2
var max_bet := 10
var bet := 2
var hidden_count := 0
## Each side's chips in the middle while a call is being revealed.
var _staked := 0
## The monster's read of the player for this round (what the imp companion overhears).
var _monster_read := {}

var _guess_row: HBoxContainer
var _hide_row: HBoxContainer
var _odd_button: Button
var _even_button: Button
var _bet_less: Button
var _bet_more: Button
var _bet_label: Label
var _reveal_label: Label
var _bowl: Node3D
var _marbles: Node3D
## Rounds the player guessed, and how many were right (the every-10-rounds recap).
var _guesses := 0
var _guesses_right := 0
var _last_pick := -1


# ---------------------------------------------------------------- hooks

func _game_id() -> String:
	return "oddeven"


func _game_title() -> String:
	return "홀짝 · 한 판 %d~%d칩" % [min_bet, max_bet]


func _tutorial_pages() -> Array:
	return [
		["어서 오세요, 홀짝입니다", "사발 밑에 구슬을 몇 개 쥐었는지, 그 수가 홀(1·3·5)인지 짝(2·4)인지 맞히는 게임입니다.\n상대의 칩을 모두 따면 이깁니다."],
		["번갈아 쥡니다", "한 판은 몬스터가 쥐고 도전자가 맞힙니다.\n다음 판은 도전자가 쥐고 몬스터가 맞힙니다."],
		["거는 법", "맞히는 쪽이 칩을 겁니다. 한 판에 %d~%d칩.\n맞히면 건 만큼 받고, 틀리면 건 만큼 줍니다." % [min_bet, max_bet]],
		["심리전", "몬스터가 쥘 때는 몸짓을 잘 보세요. 버릇은 홀이나 짝 중 하나를 가리킵니다.\n도전자가 쥘 때는 몬스터가 당신을 읽습니다. 같은 것만 쥐거나 번갈아 쥐기만 하면 금방 들킵니다."],
	]


func _rules_title() -> String:
	return "홀짝 규칙"


func _rules_text() -> String:
	var lines: Array[String] = []
	for page in _tutorial_pages():
		lines.append("· %s\n%s" % [page[0], page[1]])
	return "\n\n".join(lines)


func _pot_amount() -> int:
	return _staked * 2


func _shown_stacks() -> Array[int]:
	return [player_stack - _staked, opp_stack - _staked]


func _stakes() -> float:
	if phase == Phase.RESULT or phase == Phase.TUTORIAL:
		return 0.0
	if phase == Phase.SHOWDOWN:
		return 1.0
	var at_risk := float(_staked if _staked > 0 else bet)
	return clampf(at_risk / float(maxi(mini(player_stack, opp_stack), 1)) * 1.4, 0.05, 0.8)


## While the player guesses: the bet on the stepper (or the one already down).
## The match card opens where the parity reveal sits: the card says it instead.
func _show_result(text: String, can_continue: bool) -> void:
	_reveal_label.visible = false
	super(text, can_continue)

func _at_stake() -> int:
	if phase == Phase.RESULT or phase == Phase.TUTORIAL:
		return 0
	if _staked > 0:
		return _staked
	return bet if hider == 1 and phase == Phase.BET else 0


func _hand_live() -> bool:
	return phase == Phase.BET


# ---------------------------------------------------------------- setup

func _ready() -> void:
	var range_now := Game.bets()
	min_bet = range_now[0]
	max_bet = range_now[1]
	bet = min_bet
	super()


func _build_world() -> void:
	super()
	_bowl = Node3D.new()
	_bowl.position = BOWL_HOME
	_view.add_child(_bowl)
	var dome := SphereMesh.new()
	dome.radius = 0.13
	dome.height = 0.13
	dome.is_hemisphere = true
	dome.radial_segments = 24
	dome.rings = 8
	var shell := MeshInstance3D.new()
	shell.mesh = dome
	shell.material_override = Props3D.solid(Color(0.5, 0.17, 0.12), 0.35)
	_bowl.add_child(shell)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.118
	rim.outer_radius = 0.138
	rim.rings = 24
	rim.ring_segments = 6
	var rim_node := MeshInstance3D.new()
	rim_node.mesh = rim
	rim_node.position.y = 0.006
	rim_node.material_override = Props3D.solid(Color(0.86, 0.66, 0.3), 0.3, 0.4)
	_bowl.add_child(rim_node)
	var knob := MeshInstance3D.new()
	var knob_mesh := SphereMesh.new()
	knob_mesh.radius = 0.022
	knob_mesh.height = 0.03
	knob.mesh = knob_mesh
	knob.position.y = 0.135
	knob.material_override = Props3D.solid(Color(0.86, 0.66, 0.3), 0.3, 0.4)
	_bowl.add_child(knob)
	_marbles = Node3D.new()
	_marbles.position = BOWL_HOME
	_view.add_child(_marbles)


func _build_ui() -> void:
	super()
	game = OddEven.new(ai)
	# The hold'em parts of the shared UI are not used here.
	_slots.visible = false
	_action_row.visible = false
	_hands_row.visible = false
	_raise_less.visible = false
	_raise_more.visible = false
	# The mimic's stash triggers on a loss of three minimum bets or more.
	big_blind = min_bet

	_reveal_label = _label(_ui, 44, COLOR_GOLD)
	_reveal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reveal_label.position = Vector2(390, 286)
	_reveal_label.size = Vector2(500, 60)
	_reveal_label.add_theme_constant_override("outline_size", 12)
	_reveal_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_reveal_label.visible = false

	_bet_less = _button(_ui, "−", "dark", _step_bet.bind(-1), Vector2(56, 44))
	_bet_less.position = Vector2(1000, 556)
	_bet_more = _button(_ui, "+", "dark", _step_bet.bind(1), Vector2(56, 44))
	_bet_more.position = Vector2(1062, 556)
	_bet_label = _label(_ui, 17, COLOR_TEXT)
	_bet_label.position = Vector2(1124, 564)
	_bet_label.add_theme_constant_override("outline_size", 8)
	_bet_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))

	_guess_row = HBoxContainer.new()
	_guess_row.add_theme_constant_override("separation", 10)
	_guess_row.position = Vector2(760, 606)
	_ui.add_child(_guess_row)
	_odd_button = _button(_guess_row, "홀", "red", _on_guess.bind(OddEven.ODD), Vector2(240, 92))
	_even_button = _button(_guess_row, "짝", "brass", _on_guess.bind(OddEven.EVEN), Vector2(240, 92))
	for big in [_odd_button, _even_button]:
		big.add_theme_font_size_override("font_size", 34)

	_hide_row = HBoxContainer.new()
	_hide_row.add_theme_constant_override("separation", 8)
	_hide_row.position = Vector2(660, 606)
	_ui.add_child(_hide_row)
	for count in range(1, OddEven.MAX_MARBLES + 1):
		var variant := "red" if count % 2 == 1 else "brass"
		var pick := _button(_hide_row, "%d개\n%s" % [count, OddEven.parity_name(OddEven.parity_of(count))], variant, _on_hide.bind(count), Vector2(110, 92))
		pick.add_theme_font_size_override("font_size", 22)

	_get_up_button.position = Vector2(16, 660)


# ---------------------------------------------------------------- round flow

func _start_hand() -> void:
	_result_panel.visible = false
	if player_stack <= 0 or opp_stack <= 0:
		_end_match()
		return
	round_no += 1
	hider = 1 if round_no % 2 == 1 else 0
	hand_over = false
	_stack_at_hand_start = player_stack
	tells_this_hand.clear()
	_staked = 0
	_peeked = -1
	_whispered = false
	_stash_armed = false
	_guard_armed = false
	_smelled = false
	_pot_x = POT_HOME.x
	_pot_z = POT_HOME.y
	bet = clampi(bet, _min_now(), _max_now())
	_reveal_label.visible = false
	_clear_marbles()
	_bowl.position = BOWL_HOME
	_bowl.rotation = Vector3.ZERO
	_reset_pose()
	if hider == 1:
		_monster_hides()
	else:
		_ask_player_to_hide()


## Every 10 rounds (first10min.md ⑤): "10판 요약 · 맞힘 6/10 · 미믹 버릇: 뚜껑 덜컥 = 홀".
func _recap() -> String:
	var tell: String = ai.profile()["tell"]
	var odd := Game.notebook.count(opp["id"], tell, "odd")
	var even := Game.notebook.count(opp["id"], tell, "even")
	var habit := "아직 모름" if odd + even == 0 else "%s = %s" % [OpponentAI.tell_short(tell), "홀" if odd >= even else "짝"]
	var short_name := String(opp["name"]).split(" ")[0]
	return "%d판 요약 · 맞힘 %d/%d · %s 버릇: %s" % [round_no, _guesses_right, _guesses, short_name, habit]


func _min_now() -> int:
	return mini(min_bet, _max_now())


func _max_now() -> int:
	return maxi(1, mini(max_bet, mini(player_stack, opp_stack)))


func _monster_hides() -> void:
	phase = Phase.DEALING
	_update_ui()
	_deal_say("%s이(가) 사발 밑에 구슬을 쥡니다." % opp["name"])
	hidden_count = game.monster_hide()
	await _bowl_visit(Vector3(0, 0, -0.42))
	var parity := OddEven.parity_of(hidden_count)
	var tell := game.tell_for(parity)
	if tell != "":
		tells_this_hand.append([tell, parity])
	_play_tell(tell)
	await get_tree().create_timer(0.9).timeout
	phase = Phase.BET
	_deal_say("홀일까요, 짝일까요? 걸 칩을 정하고 고르세요.")
	_update_ui()


func _on_guess(pick: int) -> void:
	if phase != Phase.BET or hider != 1:
		return
	_play("tick")
	phase = Phase.SHOWDOWN
	_staked = bet
	_last_pick = pick
	if bet >= mini(player_stack, opp_stack):
		_hush(FearLines.pick(opp["id"], _fear_band, _fear_rng))
	_toss_chip(0)
	_toss_chip(1)
	_deal_say("도전자, %s에 %d칩." % [OddEven.parity_name(pick), bet])
	_update_ui()
	await get_tree().create_timer(0.8).timeout
	var parity := OddEven.parity_of(hidden_count)
	await _reveal(hidden_count)
	for seen in tells_this_hand:
		Game.notebook.record_parity(opp["id"], seen[0], seen[1])
	_settle(pick == parity)


func _ask_player_to_hide() -> void:
	phase = Phase.BET
	_monster_read = game.read_player()
	_deal_say("이번엔 도전자가 쥘 차례입니다. 구슬을 몇 개 쥐시겠습니까?")
	_update_ui()


func _on_hide(count: int) -> void:
	if phase != Phase.BET or hider != 0:
		return
	_play("tick")
	hidden_count = count
	phase = Phase.DEALING
	_update_ui()
	await _bowl_visit(Vector3(0, 0, 0.3))
	_deal_say("%s이(가) 도전자를 노려봅니다…" % opp["name"])
	await get_tree().create_timer(OPPONENT_THINK_TIME + 0.4).timeout
	var guess: int = _monster_read["parity"]
	var amount := game.monster_bet(_monster_read["confidence"], _min_now(), _max_now())
	_last_pick = -1
	if amount >= opp_stack:
		_monster_last_allin()
		await get_tree().create_timer(0.8).timeout
	_staked = amount
	_toss_chip(1)
	_toss_chip(0)
	var big := amount >= (_min_now() + _max_now()) / 2.0
	_say("%s! %d칩 건다." % [OddEven.parity_name(guess), amount] + ("  " + ai.line_for("raise") if big else ""))
	_express("smug" if big else "look", 1.2)
	_deal_say("%s, %s에 %d칩." % [opp["name"], OddEven.parity_name(guess), amount])
	phase = Phase.SHOWDOWN
	_update_ui()
	await get_tree().create_timer(1.3).timeout
	await _reveal(count)
	var parity := OddEven.parity_of(count)
	game.remember_player(parity)
	_settle(guess != parity)


## Pays out the round, updates moods and the notebook, then starts the next round.
func _settle(player_won: bool) -> void:
	var amount := _staked
	await _push_pot(0 if player_won else 1)
	if player_won:
		player_stack += amount
		opp_stack -= amount
	else:
		player_stack -= amount
		opp_stack += amount
	_staked = 0
	Game.soul_chips = player_stack
	Game.count_hand(_game_id())
	var line := ""
	if player_won:
		_show_banner("+%d" % amount, COLOR_GOLD)
		_say(ai.line_for("lose"))
		_express("worried", 1.4)
		_monster_hurt()
		_play("win")
		line = "이겼다! 칩 +%d" % amount
		if _stash_armed:
			_stash_armed = false
			line += " · 미믹의 비상금은 날아갔다"
		_guard_armed = false
		if amount >= (min_bet + max_bet) / 2.0:
			var before := ai.tilt
			ai.add_tilt(1)
			if ai.tilt > before:
				_say(ai.line_for("tilt"))
				_emote_show("열받음!", COLOR_RED)
				line += " · %s이(가) 열받았다" % opp["name"]
	else:
		_show_banner("-%d" % amount, COLOR_RED)
		_say(ai.line_for("win"))
		_express("smug", 1.4)
		line = "졌다… 칩 -%d" % amount
		ai.add_tilt(-1)
		if _guard_armed:
			# The armor's shield takes the whole loss.
			_guard_armed = false
			player_stack += amount
			opp_stack -= amount
			line += " · 갑옷 동료의 방패가 막아 줬다"
			_companion_say("armor", "철컹. 이번 건 내가 막았다.")
		else:
			var saved := _mimic_stash()
			if saved > 0:
				line += " · 미믹이 %d개를 꺼내 줬다" % saved
	if hider == 1 and _last_pick >= 0:
		_guesses += 1
		_guesses_right += 1 if player_won else 0
		var honest := not tells_this_hand.is_empty() and int(tells_this_hand[0][1]) == int(game.style()["tell_parity"])
		var read_line := _check_read(honest and player_won and _last_pick == int(tells_this_hand[0][1]))
		if read_line != "":
			line += " · " + read_line
	_update_tilt_visual()
	_update_notebook()
	_update_ui()
	_check_fear_band()
	if round_no % 10 == 0 and opp_stack > 0 and player_stack > 0:
		# Same dealer box as a milestone call from this round: both, one per line.
		_deal_say((_milestone_call + "\n" if _milestone_call != "" else "") + _recap())
	_turn_label.text = line
	_turn_label.add_theme_color_override("font_color", COLOR_GOLD if player_won else COLOR_RED)
	await get_tree().create_timer(1.8).timeout
	if player_stack <= 0 or opp_stack <= 0:
		_end_match()
	else:
		_start_hand()


# ---------------------------------------------------------------- bowl and marbles

## The bowl slides to the hider, lifts while the marbles go in, and comes back.
func _bowl_visit(offset: Vector3) -> void:
	_play("chip")
	var out := create_tween()
	out.tween_property(_bowl, "position", BOWL_HOME + offset + Vector3(0, 0.08, 0), 0.35).set_trans(Tween.TRANS_QUAD)
	out.tween_interval(0.35)
	out.tween_property(_bowl, "position", BOWL_HOME + offset, 0.12)
	out.tween_callback(_play.bind("knock"))
	out.tween_property(_bowl, "position", BOWL_HOME, 0.4).set_trans(Tween.TRANS_QUAD)
	await out.finished


## Lifts the bowl and shows the marbles, then announces the count and parity.
func _reveal(count: int) -> void:
	_clear_marbles()
	for i in count:
		var marble := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.034
		ball.height = 0.068
		marble.mesh = ball
		var material := Props3D.solid(MARBLE_COLOR, 0.2)
		material.emission_enabled = true
		material.emission = MARBLE_COLOR * 0.9
		marble.material_override = material
		var angle := TAU * i / float(maxi(count, 1)) + 0.4
		var radius := 0.0 if count == 1 else 0.075
		marble.position = Vector3(cos(angle) * radius, 0.034, sin(angle) * radius)
		_marbles.add_child(marble)
	var lift := create_tween().set_parallel(true)
	# Lift and tip the bowl off to the side, so the marbles and the monster stay in view.
	lift.tween_property(_bowl, "position", BOWL_HOME + Vector3(0.36, 0.1, 0.02), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	lift.tween_property(_bowl, "rotation:z", -1.0, 0.35)
	_play("flip")
	await lift.finished
	var parity := OddEven.parity_of(count)
	_reveal_label.text = "%d개 · %s!" % [count, OddEven.parity_name(parity)]
	_reveal_label.add_theme_color_override("font_color", Color("e8574a") if parity == OddEven.ODD else COLOR_GOLD)
	_reveal_label.visible = true
	_reveal_label.pivot_offset = _reveal_label.size * 0.5
	_reveal_label.scale = Vector2.ONE * 0.5
	var pop := create_tween()
	pop.tween_property(_reveal_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_camera_punch()
	await get_tree().create_timer(0.8).timeout
	_camera_reset()


func _clear_marbles() -> void:
	for child in _marbles.get_children():
		child.queue_free()


# ---------------------------------------------------------------- UI

func _step_bet(direction: int) -> void:
	_play("tick")
	bet = clampi(bet + direction, _min_now(), _max_now())
	_update_ui()


func _update_ui() -> void:
	if not _bet_label:
		return
	var shown := _shown_stacks()
	_pot_label.text = "판돈 %d" % (_staked * 2) if _staked > 0 else ""
	_my_chips_label.text = "내 영혼 칩 %d" % shown[0]
	_opp_plate_label.text = "%s · 칩 %d" % [ai.profile()["label"], shown[1]]
	if hider == 1:
		_hand_label.text = "%s이(가) 쥔다 · 맞혀라" % opp["name"]
	else:
		_hand_label.text = "내가 쥔다 · 들키지 마라"
	_update_pot_visual()
	_update_actions()
	_update_companions()
	_update_stake_label()
	Game.set_tension_layer(_tension_wanted())


func _update_actions() -> void:
	if not _guess_row:
		return
	var choosing := phase == Phase.BET
	var guessing := choosing and hider == 1
	var hiding := choosing and hider == 0
	_guess_row.visible = hider == 1 and phase != Phase.RESULT and phase != Phase.TUTORIAL
	_hide_row.visible = hider == 0 and phase != Phase.RESULT and phase != Phase.TUTORIAL
	for b in _guess_row.get_children():
		(b as Button).disabled = not guessing
	for b in _hide_row.get_children():
		(b as Button).disabled = not hiding
	_bet_less.visible = _guess_row.visible
	_bet_more.visible = _guess_row.visible
	_bet_label.visible = _guess_row.visible
	_bet_less.disabled = not guessing or bet <= _min_now()
	_bet_more.disabled = not guessing or bet >= _max_now()
	_bet_label.text = "걸 칩 %d" % bet
	_get_up_button.visible = phase != Phase.RESULT
	_get_up_button.disabled = not choosing
	if guessing:
		_turn_label.text = "▶ 홀일까, 짝일까? (%d~%d칩)" % [_min_now(), _max_now()]
		_turn_label.add_theme_color_override("font_color", COLOR_GOLD)
	elif hiding:
		_turn_label.text = "▶ 구슬을 몇 개 쥘까? 홀 = 1·3·5, 짝 = 2·4"
		_turn_label.add_theme_color_override("font_color", COLOR_GOLD)
	elif phase == Phase.DEALING:
		_turn_label.text = "%s이(가) 구슬을 쥐는 중…" % opp["name"] if hider == 1 else "사발을 덮는 중…"
		_turn_label.add_theme_color_override("font_color", COLOR_MUTED)
	elif phase == Phase.SHOWDOWN:
		_turn_label.text = "사발을 연다…"
		_turn_label.add_theme_color_override("font_color", COLOR_MUTED)


func _update_notebook() -> void:
	var lines := Game.notebook.summary(opp["id"])
	var header := "버릇 수첩 · %s" % opp["name"]
	if lines.is_empty():
		_notebook_label.text = header + "\n아직 적힌 게 없다. 몬스터가 쥘 때 본 몸짓과 실제 홀짝이 여기 적힌다."
		_notebook_button.text = "버릇 수첩"
	else:
		_notebook_label.text = header + "\n" + "\n".join(lines)
		_notebook_button.text = "버릇 수첩 %d" % lines.size()
		_flash(_notebook_button)


# ---------------------------------------------------------------- companions at the odd-even table

func _can_use_companion(id: String) -> bool:
	if Game.charges_left(id) <= 0 or phase != Phase.BET:
		return false
	match id:
		"goblin":
			return true
		"mimic":
			return not _stash_armed
		"rat":
			return hider == 1 and _peeked < 0
		"imp":
			return hider == 0 and not _whispered
		"armor":
			return not _guard_armed
		"cerberus":
			return hider == 1 and not _smelled
	return false


func _apply_companion(id: String) -> void:
	match id:
		"goblin":
			_companion_say(id, _goblin_tally())
		"rat":
			_peeked = 1
			_companion_say(id, "찍찍… 사발 밑을 봤어. %s야!" % OddEven.parity_name(OddEven.parity_of(hidden_count)))
		"imp":
			_whispered = true
			_companion_say(id, "킥킥… 저 녀석은 네가 %s을 쥘 거라고 보고 있어." % OddEven.parity_name(_monster_read.get("parity", 0)))
		"armor":
			_guard_armed = true
			_companion_say(id, "철컹. 이번 판은 틀려도 내가 막아 주지.")
		"cerberus":
			_smelled = true
			_companion_say(id, "킁킁… 구슬 냄새가 %s." % ("많아. 4개나 5개야" if hidden_count >= 4 else "적어. 1개에서 3개 사이야"))
		_:
			super(id)


## The goblin keeps score of what the monster hid and what the player hid.
func _goblin_tally() -> String:
	if hider == 1:
		# The current round is already in the history; the goblin only counts finished ones.
		var past := game.monster_history.slice(0, game.monster_history.size() - 1)
		if past.size() < 2:
			return "아직 기록이 부족해. 몇 판 더 보자."
		var odd := 0
		for p in past:
			odd += p
		return "저 녀석은 지금까지 홀 %d번, 짝 %d번 쥐었어. 지난번엔 %s." % [odd, past.size() - odd, OddEven.parity_name(past.back())]
	var mine_odd := 0
	for p in game.player_history:
		mine_odd += p
	return "네가 쥔 건 홀 %d번, 짝 %d번. 저 녀석이 그걸 다 세고 있어." % [mine_odd, game.player_history.size() - mine_odd]
