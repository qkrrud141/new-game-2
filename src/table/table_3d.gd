extends Node3D
## 3D gambling table: heads-up Texas hold'em against one floor monster.
##
## A hand: blinds (the button posts the small blind) -> 2 hole cards each -> preflop bet
## -> flop (3 board cards) -> bet -> turn -> bet -> river -> bet -> showdown.
## The button alternates every hand. A dealer deals, turns the board, calls every bet and
## pushes the pot. If someone is all in, the dealer runs out the rest of the board.
## The first time at this table the dealer explains the rules, and for the first
## GUIDED_HANDS hands it whispers advice. Habits (tells) seen in hands that reach a showdown
## are written into the player's notebook, so reading monsters becomes a visible skill.
## A monster that loses big gets tilted: it bluffs more and its face turns red.
## Placeholder art: everything is built from primitive meshes.

enum Phase { TUTORIAL, DEALING, BET, SHOWDOWN, RESULT }

const GAME_ID := "holdem"
const SMALL_BLIND := 1
const BIG_BLIND := 2
const EQUITY_SAMPLES := 250
const WEAK_HAND_EQUITY := 0.45
const OPPONENT_THINK_TIME := 0.9
const GUIDED_HANDS := 2
const TILT_POT := 8
const POT_HOME := Vector2(0.0, -0.36)
const PLAYER_PILE := Vector2(0.52, 0.4)
const OPP_PILE := Vector2(0.62, -0.8)
const BASE_FOV := 62.0

const COLOR_TEXT := Color("ede6d8")
const COLOR_MUTED := Color("a89f8e")
const COLOR_BRASS := Color("d4a24c")
const COLOR_GOLD := Color("f0c66e")
const COLOR_RED := Color("e2553a")
const COLOR_DEALER := Color("9fc4b0")
const COLOR_HINT := Color("9cc7ff")
const COLOR_PANEL := Color(0.08, 0.067, 0.06, 0.92)
## Bundled so Korean text and card suits also render on the web and on phones (no system fonts there).
const UI_FONT := preload("res://assets/fonts/NotoSansKR-Subset.otf")
const SFX := {
	"deal": preload("res://assets/sfx/deal.wav"),
	"flip": preload("res://assets/sfx/flip.wav"),
	"chip": preload("res://assets/sfx/chip.wav"),
	"knock": preload("res://assets/sfx/knock.wav"),
	"allin": preload("res://assets/sfx/allin.wav"),
	"win": preload("res://assets/sfx/win.wav"),
	"lose": preload("res://assets/sfx/lose.wav"),
	"tick": preload("res://assets/sfx/tick.wav"),
}

const HAND_RANKS_TEXT := "센 순서 (내 카드 2장 + 바닥 5장 중 가장 좋은 5장)\n1. 스트레이트 플러시   ♠5 ♠6 ♠7 ♠8 ♠9\n2. 포카드   ♠9 ♥9 ♦9 ♣9\n3. 풀하우스   ♠9 ♥9 ♦9 + ♣4 ♠4\n4. 플러시   같은 무늬 5장\n5. 스트레이트   ♠5 ♥6 ♦7 ♣8 ♠9\n6. 트리플   ♠9 ♥9 ♦9\n7. 투페어   ♠9 ♥9 + ♦4 ♣4\n8. 원페어   ♠K ♥K\n9. 하이카드   아무것도 없을 때 높은 카드"

const TUTORIAL_PAGES := [
	["어서 오세요, 도전자", "이 성에서는 칼 대신 칩으로 싸웁니다.\n오른쪽 위 '내 영혼 칩'이 당신의 목숨이에요. 0이 되면 끝입니다.\n상대의 칩을 모두 따면 그 몬스터는 당신 편이 됩니다."],
	["텍사스 홀덤", "각자 카드 2장을 받습니다. 이건 나만 봅니다.\n테이블 가운데에 제가 공용 카드 5장을 차례로 깝니다. 둘 다 같이 쓰는 카드예요.\n결판 때 내 2장과 공용 5장, 모두 7장 중 가장 좋은 5장으로 겨룹니다."],
	["족보", HAND_RANKS_TEXT],
	["한 판의 순서", "① 블라인드: 딜러 버튼(D)을 가진 쪽이 1칩, 상대가 2칩을 먼저 겁니다. 버튼은 매 판 넘어갑니다\n② 카드 2장 → 프리플랍 베팅 (버튼이 먼저)\n③ 플랍: 공용 카드 3장 → 베팅\n④ 턴: 1장 더 → 베팅\n⑤ 리버: 마지막 1장 → 베팅\n⑥ 결판. 중간에 누가 포기하면 거기서 끝"],
	["베팅 버튼", "체크: 칩을 더 걸지 않고 넘기기\n콜: 상대가 올린 만큼 따라가기\n레이즈: 판돈 올리기. 상대는 따라오거나 포기해야 합니다\n폴드: 이번 판 포기. 이미 건 칩만 잃습니다\n올인: 가진 칩 전부. 그러면 남은 공용 카드를 제가 한 번에 깝니다\n\n약한 패라도 크게 올리면 상대가 겁먹고 포기할 수 있어요. 그게 허세입니다."],
	["버릇을 읽으세요", "몬스터는 허세일 때나 패가 좋을 때 티를 냅니다. 왼쪽 아래 '버릇'을 보세요.\n결판이 나면 그 버릇이 진짜 무엇이었는지 오른쪽 위 '버릇 수첩'에 적어 드립니다.\n크게 진 몬스터는 열받아서 허세가 늘어요. 얼굴이 빨개지면 노려 보세요.\n첫 두 판은 제가 옆에서 귀띔해 드리죠. 행운을 빕니다."],
]

var opp: Dictionary
var ai: OpponentAI
var rng := RandomNumberGenerator.new()

var player_stack := 0
var opp_stack := 0
var betting: BettingRound
var player_hole: Array[int] = []
var opp_hole: Array[int] = []
var full_board: Array[int] = []
var board: Array[int] = []
var street: int = Holdem.Street.PREFLOP
## Seat with the dealer button (posts the small blind, acts first preflop). Alternates.
var button := 1
var opp_plan := 0
var opp_equity := 0.0
var player_equity := 0.0
var player_raised_weak := false
var hand_over := true
var phase := Phase.DEALING
## [tell_id, plan] for each habit shown this hand; written to the notebook at a showdown.
var tells_this_hand: Array = []
var _stack_at_hand_start := 0
var _tutorial_page := 0
var _rules_only := false

# 3D
var _camera: Camera3D
var _opp_root: Node3D
var _opp_head: Node3D
var _opp_head_material: StandardMaterial3D
var _opp_right_hand: Node3D
var _emote: Label3D
var _card_nodes: Array[Node3D] = []
var _opp_card_nodes: Array[Node3D] = []
var _board_nodes: Array[Node3D] = []
var _button_disc: Node3D
var _pot_mesh: MeshInstance3D
var _pot_x := POT_HOME.x
var _pot_z := POT_HOME.y
var _player_pile: MeshInstance3D
var _opp_pile: MeshInstance3D
var _dealer_root: Node3D
var _dealer_hand: Node3D
var _face_material: StandardMaterial3D
var _back_material: StandardMaterial3D
var _sfx_players := {}

# UI
var _status_label: Label
var _speech_label: Label
var _tell_label: Label
var _dealer_label: Label
var _hint_label: Label
var _hand_label: Label
var _notebook_label: Label
var _bet_row: HBoxContainer
var _fold_button: Button
var _call_button: Button
var _raise_button: Button
var _all_in_button: Button
var _result_panel: PanelContainer
var _result_label: Label
var _next_button: Button
var _leave_button: Button
var _banner: Label
var _overlay: PanelContainer
var _overlay_title: Label
var _overlay_body: Label
var _overlay_next: Button
var _overlay_skip: Button
var _rules_button: Button


func _ready() -> void:
	rng.randomize()
	opp = Game.opponent(Game.current_opponent_id)
	ai = OpponentAI.new(opp["personality"], opp["name"])
	player_stack = Game.soul_chips
	opp_stack = opp["chips"]
	_build_world()
	_build_opponent()
	_build_dealer()
	_build_sfx()
	_build_ui()
	_say(ai.line_for("greet"))
	_update_notebook()
	_update_ui()
	if not Game.tutorial_done.get(GAME_ID, false):
		_show_tutorial()
	else:
		_start_hand()


# ---------------------------------------------------------------- hand flow

func _start_hand() -> void:
	_result_panel.visible = false
	if player_stack <= 0 or opp_stack <= 0:
		_end_match()
		return
	phase = Phase.DEALING
	hand_over = false
	player_raised_weak = false
	tells_this_hand.clear()
	_stack_at_hand_start = player_stack
	button = 1 - button
	var deck := Cards.new_deck(rng)
	player_hole = [deck[0], deck[1]]
	opp_hole = [deck[2], deck[3]]
	full_board = [deck[4], deck[5], deck[6], deck[7], deck[8]]
	board = []
	street = Holdem.Street.PREFLOP
	betting = BettingRound.new(player_stack, opp_stack, 0)
	betting.post_blinds(button, SMALL_BLIND, BIG_BLIND)
	_recompute_equity()
	opp_plan = ai.make_plan(opp_equity)

	_pot_x = POT_HOME.x
	_pot_z = POT_HOME.y
	_reset_pose()
	_camera_reset()
	_hint("")
	var small_name := _seat_name(button)
	var big_name := _seat_name(1 - button)
	_deal_say("버튼은 %s. 블라인드 %s %d, %s %d. 카드 나갑니다." % [small_name, small_name, SMALL_BLIND, big_name, BIG_BLIND])
	_move_button_disc()
	_toss_chip(0)
	_toss_chip(1)
	_deal_hole_cards()
	_update_ui()

	await get_tree().create_timer(0.9).timeout
	_show_tell()
	_begin_bet_round()


func _begin_bet_round() -> void:
	phase = Phase.BET
	_update_ui()
	if betting.finished:
		_after_betting()
		return
	if betting.actor == 1:
		await get_tree().create_timer(OPPONENT_THINK_TIME).timeout
		_opponent_turn()
	else:
		_guide_bet()


func _on_player_action(action: int) -> void:
	if phase != Phase.BET or betting.finished or betting.actor != 0:
		return
	_play("tick")
	var amount := 0
	if action == BettingRound.Action.RAISE:
		amount = _player_raise_size()
	if (action == BettingRound.Action.RAISE or action == BettingRound.Action.ALL_IN) and player_equity < WEAK_HAND_EQUITY:
		player_raised_weak = true
	betting.apply(action, amount)
	_hint("")
	_after_action(0)
	if betting.finished:
		_after_betting()
		return
	await get_tree().create_timer(OPPONENT_THINK_TIME).timeout
	_opponent_turn()


func _opponent_turn() -> void:
	if phase != Phase.BET or betting.finished or betting.actor != 1:
		return
	var to_call := betting.to_call(1)
	var decision := ai.decide(opp_plan, opp_equity, to_call, betting.pot(), betting.can_raise(1), betting.max_raise(1), Game.bluff_reputation())
	var action: int = decision["action"]
	match action:
		BettingRound.Action.FOLD:
			_say(ai.line_for("fold"))
			_emote_show("쳇", COLOR_MUTED)
		BettingRound.Action.RAISE, BettingRound.Action.ALL_IN:
			_say(ai.line_for("raise"))
			_emote_show("!", COLOR_RED)
		_:
			_say(ai.line_for("check" if to_call == 0 else "call"))
			_emote_show("…", COLOR_TEXT)
	_react(action)
	betting.apply(action, decision["amount"])
	_after_action(1)
	if betting.finished:
		_after_betting()
	else:
		_guide_bet()


## Shared feedback after either seat acts: dealer call, chip toss, all-in punch.
func _after_action(seat: int) -> void:
	_announce_last()
	var entry: Array = betting.history[betting.history.size() - 1]
	if int(entry[2]) > 0:
		_toss_chip(seat)
	if betting.stacks[seat] == 0 and int(entry[1]) != BettingRound.Action.FOLD:
		_play("allin")
		_camera_punch()
	_update_ui()


func _after_betting() -> void:
	if betting.folded >= 0 or street == Holdem.Street.RIVER:
		_resolve()
	else:
		_next_street()


func _next_street() -> void:
	phase = Phase.DEALING
	_update_ui()
	await get_tree().create_timer(0.6).timeout
	street += 1
	var all_in := betting.stacks[0] == 0 or betting.stacks[1] == 0
	_deal_say("%s입니다." % Holdem.STREET_NAMES[street] + (" 올인이라 끝까지 깝니다." if all_in and street == Holdem.Street.FLOP else ""))
	await _deal_board(Holdem.BOARD_SIZE[street])
	_recompute_equity()
	opp_plan = ai.replan(opp_plan, opp_equity)
	_update_ui()

	if all_in:
		if street == Holdem.Street.RIVER:
			_resolve()
		else:
			_next_street()
		return
	await get_tree().create_timer(0.5).timeout
	_show_tell()
	# After the flop the player without the button acts first.
	betting = BettingRound.new(betting.stacks[0], betting.stacks[1], 0, 1 - button, betting.pot())
	_begin_bet_round()


func _resolve() -> void:
	phase = Phase.SHOWDOWN
	hand_over = true
	_update_ui()
	_hint("")
	var winner := -1
	var lines: Array[String] = []
	var showdown := betting.folded < 0
	if betting.folded == 0:
		winner = 1
		lines.append("포기했다. 판돈 %d은(는) %s의 것." % [betting.pot(), opp["name"]])
	elif betting.folded == 1:
		winner = 0
		lines.append("%s이(가) 포기했다! 판돈 %d 획득." % [opp["name"], betting.pot()])
		if player_raised_weak:
			Game.record_bluff(false)
			lines.append("허세가 통했다.")
	else:
		_deal_say("결판입니다. 패를 엽니다.")
		_camera_punch()
		await _reveal_opponent_cards()
		var result := Holdem.compare(player_hole, opp_hole, full_board)
		winner = 0 if result > 0 else (1 if result < 0 else -1)
		var mine := Holdem.hand_name(player_hole, full_board)
		var theirs := Holdem.hand_name(opp_hole, full_board)
		if winner == 0:
			lines.append("승리! 내 %s vs 상대 %s." % [mine, theirs])
		elif winner == 1:
			lines.append("패배… 내 %s vs 상대 %s." % [mine, theirs])
		else:
			lines.append("무승부. 둘 다 %s." % mine)
		lines.append("상대 카드: " + Cards.labels(opp_hole))
		if player_raised_weak:
			Game.record_bluff(true)
			lines.append("허세가 들켰다. 소문이 퍼진다.")

	var pot := betting.pot()
	if winner == 0:
		_deal_say("판돈 %d, 도전자에게." % pot)
	elif winner == 1:
		_deal_say("판돈 %d, %s에게." % [pot, opp["name"]])
	else:
		_deal_say("무승부입니다. 판돈을 반씩 나눕니다.")
	await _push_pot(winner)
	var stacks := betting.payout(winner)
	player_stack = stacks[0]
	opp_stack = stacks[1]
	Game.soul_chips = player_stack
	Game.count_hand(GAME_ID)
	phase = Phase.RESULT
	_update_ui()

	var net := player_stack - _stack_at_hand_start
	if winner == 0:
		_play("win")
		_show_banner(("상대 포기! +%d" if not showdown else "승리 +%d") % net, COLOR_GOLD)
		_say(ai.line_for("lose"))
		_emote_show("으윽", COLOR_RED)
	elif winner == 1:
		_play("lose")
		_camera_shake()
		_show_banner(("포기 %d" if not showdown else "패배 %d") % net, COLOR_RED if showdown else COLOR_MUTED)
		_say(ai.line_for("win"))
		_emote_show("크크", COLOR_GOLD)
	else:
		_show_banner("무승부", COLOR_TEXT)

	if showdown and not tells_this_hand.is_empty():
		for t in tells_this_hand:
			Game.notebook.record(opp["id"], t[0], t[1])
		_update_notebook()
		lines.append("본 버릇을 수첩에 적었다.")

	var tilt_line := _update_tilt(winner, pot)
	if tilt_line != "":
		lines.append(tilt_line)

	var text := "\n".join(lines)
	if opp_stack <= 0 or player_stack <= 0:
		_end_match(text)
	else:
		_show_result(text, true)


func _end_match(prefix: String = "") -> void:
	hand_over = true
	phase = Phase.RESULT
	_update_ui()
	var text := prefix
	if text != "":
		text += "\n\n"
	if opp_stack <= 0:
		Game.mark_defeated(opp["id"])
		_say(ai.line_for("lose"))
		_deal_say("%s의 칩이 바닥났습니다. 이 테이블은 도전자의 승리!" % opp["name"])
		_show_banner("완승!", COLOR_GOLD)
		text += "%s의 칩을 모두 땄다!\n%s이(가) 동료가 되었다: %s" % [opp["name"], opp["name"], opp["companion"]]
		_show_result(text, false)
	else:
		_deal_say("영혼 칩이 바닥났습니다…")
		text += "영혼 칩을 모두 잃었다…"
		_show_result(text, false)
		_leave_button.text = "처음부터 다시"


func _leave() -> void:
	_play("tick")
	if player_stack <= 0:
		Game.game_over()
		return
	var message := "자리에서 일어났다. 영혼 칩 %d." % player_stack
	if Game.defeated.has(opp["id"]):
		message = "%s을(를) 이겼다! 이제 내 동료다." % opp["name"]
	Game.leave_table(message, opp_stack)


func _seat_name(seat: int) -> String:
	return "도전자" if seat == 0 else opp["name"]


func _recompute_equity() -> void:
	opp_equity = Holdem.estimate_equity(opp_hole, board, EQUITY_SAMPLES, rng)
	player_equity = Holdem.estimate_equity(player_hole, board, EQUITY_SAMPLES, rng)


func _player_raise_size() -> int:
	return clampi(maxi(BIG_BLIND, floori(betting.pot() * 0.6)), 1, maxi(betting.max_raise(0), 1))


func _show_tell() -> void:
	var tell := ai.tell_for(opp_plan)
	_tell_label.text = "버릇 (%s): %s" % [Holdem.STREET_NAMES[street], OpponentAI.tell_text(tell)]
	_tell_label.visible = true
	if tell != "":
		tells_this_hand.append([tell, opp_plan])
	_play_tell(tell)


## Returns a line for the result text when the monster's mood changed.
func _update_tilt(winner: int, pot: int) -> String:
	var before := ai.tilt
	if winner == 0 and (pot >= TILT_POT or betting.folded == 1):
		ai.add_tilt(1)
	elif winner == 1:
		ai.add_tilt(-1)
	_update_tilt_visual()
	if ai.tilt > before:
		_say(ai.line_for("tilt"))
		_emote_show("열받음!", COLOR_RED)
		_deal_say("%s, 열이 올랐네요. 허세가 늘 겁니다." % opp["name"])
		return "%s이(가) 열받았다! (분노 %d/%d)" % [opp["name"], ai.tilt, OpponentAI.MAX_TILT]
	if ai.tilt < before:
		return "%s이(가) 조금 진정했다." % opp["name"]
	return ""


# ---------------------------------------------------------------- dealer guidance

func _guided() -> bool:
	return int(Game.hands_played.get(GAME_ID, 0)) < GUIDED_HANDS


func _guide_bet() -> void:
	if not _guided() or phase != Phase.BET or betting.finished or betting.actor != 0:
		return
	var to_call := betting.to_call(0)
	var made := Holdem.hand_name(player_hole, board)
	var text := ""
	if street == Holdem.Street.PREFLOP:
		if player_equity >= 0.62:
			text = "좋은 시작 카드예요(%s). 레이즈로 판돈을 키우세요." % Cards.labels(player_hole)
		elif player_equity >= 0.48:
			text = ("무난한 카드예요. 체크로 플랍을 공짜로 보거나 작게 레이즈.") if to_call == 0 else ("무난한 카드예요. %d칩 내고 플랍을 보는 것도 괜찮아요." % to_call)
		elif to_call == 0:
			text = "약한 카드예요. 체크로 공짜 플랍을 보세요."
		elif to_call <= SMALL_BLIND:
			text = "약하지만 1칩이면 플랍을 볼 수 있어요. 싸니까 콜도 괜찮아요."
		else:
			text = "약한 카드에 상대가 올렸어요. 폴드하면 블라인드만 잃어요."
	else:
		if player_equity >= 0.7:
			text = "지금 %s. 강해요! 레이즈로 키우세요." % made
		elif player_equity >= 0.45:
			text = ("지금 %s. 체크로 다음 카드를 보세요." % made) if to_call == 0 else ("지금 %s. 콜로 따라가 볼 만해요." % made)
		elif to_call == 0:
			text = "아직 맞은 게 없어요(%s). 체크로 넘기거나, 허세 레이즈로 상대를 떠볼 수도 있어요." % made
		else:
			text = "맞은 게 없는데 상대가 올렸어요. 버릇이 허세를 가리키면 콜, 아니면 폴드."
	if not tells_this_hand.is_empty():
		text += " 방금 본 버릇은 결판까지 가면 수첩에 뜻이 쌓여요."
	_hint(text)


func _hint(text: String) -> void:
	_hint_label.text = "" if text == "" else "딜러 귀띔: " + text
	_hint_label.visible = text != ""


func _show_tutorial() -> void:
	phase = Phase.TUTORIAL
	_tutorial_page = 0
	_rules_only = false
	_update_ui()
	_deal_say("처음이시군요. 규칙부터 알려 드리죠.")
	_render_tutorial_page()
	_overlay.visible = true


func _render_tutorial_page() -> void:
	var page: Array = TUTORIAL_PAGES[_tutorial_page]
	_overlay_title.text = "딜러의 설명 %d/%d · %s" % [_tutorial_page + 1, TUTORIAL_PAGES.size(), page[0]]
	_overlay_body.text = page[1]
	_overlay_next.text = "시작하기" if _tutorial_page == TUTORIAL_PAGES.size() - 1 else "다음"
	_overlay_skip.visible = _tutorial_page < TUTORIAL_PAGES.size() - 1


func _on_overlay_next() -> void:
	_play("tick")
	if _rules_only:
		_overlay.visible = false
		return
	if _tutorial_page < TUTORIAL_PAGES.size() - 1:
		_tutorial_page += 1
		_render_tutorial_page()
	else:
		_finish_tutorial()


func _finish_tutorial() -> void:
	_overlay.visible = false
	Game.tutorial_done[GAME_ID] = true
	_start_hand()


func _on_rules_pressed() -> void:
	_play("tick")
	if phase == Phase.TUTORIAL:
		return
	_rules_only = true
	_overlay_title.text = "족보와 규칙"
	_overlay_body.text = HAND_RANKS_TEXT + "\n\n" + TUTORIAL_PAGES[3][1]
	_overlay_next.text = "닫기"
	_overlay_skip.visible = false
	_overlay.visible = true


# ---------------------------------------------------------------- 3D scene

func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.04, 0.035)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.42, 0.35)
	env.ambient_light_energy = 0.5
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 2.3, -0.35)
	lamp.light_color = Color(1.0, 0.82, 0.6)
	lamp.light_energy = 2.2
	lamp.omni_range = 5.0
	lamp.shadow_enabled = true
	add_child(lamp)
	add_child(_mesh(_sphere(0.06), Color(1.0, 0.85, 0.55), lamp.position, true))

	_camera = Camera3D.new()
	_camera.position = Vector3(0, 1.5, 1.4)
	_camera.fov = BASE_FOV
	add_child(_camera)
	_camera.look_at(Vector3(0, 1.0, -0.6))
	_camera.current = true

	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(10, 10)
	add_child(_mesh(floor_mesh, Color(0.16, 0.12, 0.1), Vector3.ZERO))

	var rim := CylinderMesh.new()
	rim.top_radius = 1.08
	rim.bottom_radius = 1.08
	rim.height = 0.06
	add_child(_mesh(rim, Color(0.38, 0.24, 0.14), Vector3(0, 0.76, -0.25)))
	var felt := CylinderMesh.new()
	felt.top_radius = 1.0
	felt.bottom_radius = 1.0
	felt.height = 0.03
	add_child(_mesh(felt, Color(0.12, 0.27, 0.19), Vector3(0, 0.79, -0.25)))
	var leg := CylinderMesh.new()
	leg.top_radius = 0.12
	leg.bottom_radius = 0.3
	leg.height = 0.76
	add_child(_mesh(leg, Color(0.25, 0.16, 0.1), Vector3(0, 0.38, -0.25)))

	_pot_mesh = _mesh(_chip_cylinder(0.08), COLOR_RED, Vector3(POT_HOME.x, 0.815, POT_HOME.y))
	add_child(_pot_mesh)
	_player_pile = _mesh(_chip_cylinder(0.07), COLOR_BRASS, Vector3(PLAYER_PILE.x, 0.815, PLAYER_PILE.y))
	add_child(_player_pile)
	_opp_pile = _mesh(_chip_cylinder(0.07), COLOR_BRASS.darkened(0.2), Vector3(OPP_PILE.x, 0.815, OPP_PILE.y))
	add_child(_opp_pile)

	# Dealer button: a white disc marked D that sits in front of the small blind.
	_button_disc = Node3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.045
	disc.bottom_radius = 0.045
	disc.height = 0.012
	_button_disc.add_child(_mesh(disc, Color(0.95, 0.94, 0.9), Vector3.ZERO))
	var d_label := Label3D.new()
	d_label.text = "D"
	d_label.font = UI_FONT
	d_label.font_size = 64
	d_label.pixel_size = 0.0011
	d_label.modulate = Color(0.1, 0.1, 0.1)
	d_label.outline_size = 0
	d_label.rotation.x = -PI * 0.5
	d_label.position = Vector3(0, 0.008, 0)
	_button_disc.add_child(d_label)
	_button_disc.position = Vector3(-0.36, 0.812, 0.42)
	add_child(_button_disc)

	_face_material = _material(Color(0.95, 0.92, 0.85))
	_back_material = _material(Color(0.45, 0.13, 0.1))


func _build_opponent() -> void:
	var color: Color = opp["color"]
	_opp_root = Node3D.new()
	_opp_root.position = Vector3(0, 0, -1.5)
	add_child(_opp_root)

	var body := CapsuleMesh.new()
	body.radius = 0.34
	body.height = 1.1
	_opp_root.add_child(_mesh(body, color.darkened(0.2), Vector3(0, 1.0, 0)))

	_opp_head = Node3D.new()
	_opp_head.position = Vector3(0, 1.55, 0)
	_opp_root.add_child(_opp_head)
	var head_mesh := _mesh(_sphere(0.25), color, Vector3(0, 0.17, 0))
	_opp_head_material = head_mesh.material_override as StandardMaterial3D
	_opp_head.add_child(head_mesh)
	_opp_head.add_child(_mesh(_sphere(0.045), COLOR_GOLD, Vector3(-0.09, 0.2, 0.22), true))
	_opp_head.add_child(_mesh(_sphere(0.045), COLOR_GOLD, Vector3(0.09, 0.2, 0.22), true))

	if opp["personality"] == OpponentAI.Personality.CALCULATOR:
		for side in [-1, 1]:
			var ear := CylinderMesh.new()
			ear.top_radius = 0.0
			ear.bottom_radius = 0.06
			ear.height = 0.24
			var ear_node := _mesh(ear, color, Vector3(0.27 * side, 0.22, 0))
			ear_node.rotation.z = -1.2 * side
			_opp_head.add_child(ear_node)
		# Monocle: the calculator counts everything.
		var monocle := TorusMesh.new()
		monocle.inner_radius = 0.05
		monocle.outer_radius = 0.065
		var monocle_node := _mesh(monocle, COLOR_BRASS, Vector3(0.09, 0.2, 0.24))
		monocle_node.rotation.x = PI * 0.5
		_opp_head.add_child(monocle_node)
	else:
		for side in [-1, 1]:
			var ear_node := _mesh(_sphere(0.11), color.lightened(0.15), Vector3(0.2 * side, 0.4, 0))
			ear_node.scale = Vector3(1, 1, 0.35)
			_opp_head.add_child(ear_node)
		_opp_head.add_child(_mesh(_sphere(0.08), color.lightened(0.2), Vector3(0, 0.1, 0.24)))

	for side in [-1, 1]:
		var hand := Node3D.new()
		hand.position = Vector3(0.32 * side, 0.86, 0.45)
		hand.add_child(_mesh(_sphere(0.075), color.lightened(0.1), Vector3.ZERO))
		_opp_root.add_child(hand)
		if side == 1:
			_opp_right_hand = hand

	_emote = Label3D.new()
	_emote.font = UI_FONT
	_emote.font_size = 72
	_emote.pixel_size = 0.0035
	_emote.outline_size = 18
	_emote.outline_modulate = Color(0, 0, 0, 0.85)
	_emote.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_emote.no_depth_test = true
	_emote.position = Vector3(0.32, 1.85, 0.15)
	_emote.visible = false
	_opp_root.add_child(_emote)


func _build_dealer() -> void:
	# A skeleton croupier in a black vest and green visor, at the table's far left, facing the felt.
	_dealer_root = Node3D.new()
	_dealer_root.position = Vector3(-1.35, 0, -0.65)
	_dealer_root.rotation.y = -2.1
	add_child(_dealer_root)
	var bone := Color(0.9, 0.87, 0.78)
	var body := CapsuleMesh.new()
	body.radius = 0.27
	body.height = 1.0
	_dealer_root.add_child(_mesh(body, Color(0.09, 0.08, 0.08), Vector3(0, 0.98, 0)))
	var shirt := BoxMesh.new()
	shirt.size = Vector3(0.2, 0.34, 0.05)
	_dealer_root.add_child(_mesh(shirt, Color(0.93, 0.92, 0.88), Vector3(0, 1.22, -0.24)))
	var bow := BoxMesh.new()
	bow.size = Vector3(0.14, 0.05, 0.04)
	_dealer_root.add_child(_mesh(bow, COLOR_RED, Vector3(0, 1.38, -0.27)))
	var head := Node3D.new()
	head.position = Vector3(0, 1.62, 0)
	_dealer_root.add_child(head)
	head.add_child(_mesh(_sphere(0.21), bone, Vector3.ZERO))
	head.add_child(_mesh(_sphere(0.05), Color(0.05, 0.04, 0.04), Vector3(-0.075, 0.02, -0.18)))
	head.add_child(_mesh(_sphere(0.05), Color(0.05, 0.04, 0.04), Vector3(0.075, 0.02, -0.18)))
	var visor := CylinderMesh.new()
	visor.top_radius = 0.2
	visor.bottom_radius = 0.2
	visor.height = 0.02
	var visor_node := _mesh(visor, Color(0.12, 0.55, 0.32), Vector3(0, 0.12, -0.14))
	visor_node.rotation.x = -0.35
	visor_node.scale = Vector3(1.0, 1.0, 0.7)
	head.add_child(visor_node)
	var band := TorusMesh.new()
	band.inner_radius = 0.19
	band.outer_radius = 0.215
	head.add_child(_mesh(band, Color(0.12, 0.55, 0.32), Vector3(0, 0.1, 0)))
	for side in [-1, 1]:
		var hand := Node3D.new()
		hand.position = Vector3(0.22 * side, 0.86, -0.42)
		hand.add_child(_mesh(_sphere(0.06), bone, Vector3.ZERO))
		_dealer_root.add_child(hand)
		if side == 1:
			_dealer_hand = hand


func _build_sfx() -> void:
	for key in SFX:
		var player := AudioStreamPlayer.new()
		player.stream = SFX[key]
		player.volume_db = -4.0
		add_child(player)
		_sfx_players[key] = player


func _play(key: String) -> void:
	var player: AudioStreamPlayer = _sfx_players.get(key)
	if player:
		player.play()


func _deal_hole_cards() -> void:
	for node in _card_nodes + _opp_card_nodes + _board_nodes:
		node.queue_free()
	_card_nodes.clear()
	_opp_card_nodes.clear()
	_board_nodes.clear()
	_dealer_deal_motion(2)
	for i in 2:
		var mine := _make_card(player_hole[i], true, false)
		_card_nodes.append(mine)
		_slide_in(mine, _hole_spot(true, i), i * 0.2)
		var theirs := _make_card(opp_hole[i], false, false)
		_opp_card_nodes.append(theirs)
		_slide_in(theirs, _hole_spot(false, i), 0.1 + i * 0.2)
	for i in 4:
		get_tree().create_timer(i * 0.1).timeout.connect(_play.bind("deal"))


func _hole_spot(mine: bool, index: int) -> Vector3:
	return Vector3(-0.1 + index * 0.2, 0.812, 0.42 if mine else -0.62)


func _board_spot(index: int) -> Vector3:
	return Vector3(-0.3 + index * 0.2, 0.812, -0.08)


## The dealer slides board cards out face down and turns them over one by one.
func _deal_board(target_size: int) -> void:
	while board.size() < target_size:
		var index := board.size()
		var card := full_board[index]
		board.append(card)
		var node := _make_card(card, false, false)
		_board_nodes.append(node)
		_dealer_deal_motion(1)
		_play("deal")
		_slide_in(node, _board_spot(index), 0.0)
		await get_tree().create_timer(0.28).timeout
		await _flip_up(node)
		await get_tree().create_timer(0.12 if target_size == 3 else 0.35).timeout


func _flip_up(node: Node3D) -> void:
	var tween := create_tween()
	tween.tween_property(node, "scale:x", 0.0, 0.12)
	await tween.finished
	(node.get_node("Body") as MeshInstance3D).material_override = _face_material
	(node.get_node("Face") as Label3D).visible = true
	_play("flip")
	var back := create_tween()
	back.tween_property(node, "scale:x", 1.0, 0.12)
	await back.finished


func _move_button_disc() -> void:
	var target := Vector3(-0.36, 0.812, 0.42 if button == 0 else -0.62)
	var tween := create_tween()
	tween.tween_property(_button_disc, "position", target, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _make_card(card: int, face_up: bool, shown_to_both: bool) -> Node3D:
	var root := Node3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.16, 0.006, 0.23)
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.material_override = _face_material if face_up else _back_material
	mesh.name = "Body"
	root.add_child(mesh)
	if shown_to_both:
		var frame := BoxMesh.new()
		frame.size = Vector3(0.18, 0.004, 0.25)
		root.add_child(_mesh(frame, COLOR_BRASS, Vector3(0, -0.002, 0)))
	var label := Label3D.new()
	label.name = "Face"
	label.text = Cards.label(card)
	label.font = UI_FONT
	# "♥10" is one character longer than the rest; shrink it to stay on the card.
	label.font_size = 64 if label.text.length() > 2 else 80
	label.pixel_size = 0.0012
	label.outline_size = 0
	label.modulate = Color(0.75, 0.1, 0.08) if Cards.is_red(card) else Color(0.08, 0.07, 0.06)
	label.rotation.x = -PI * 0.5
	label.position = Vector3(0, 0.0045, 0)
	label.visible = face_up
	root.add_child(label)
	add_child(root)
	root.position = _dealer_hand.global_position if _dealer_hand else Vector3(0, 0.82, POT_HOME.y)
	return root


func _slide_in(node: Node3D, target: Vector3, delay: float) -> void:
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_property(node, "position", target, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _reveal_opponent_cards() -> void:
	for node in _opp_card_nodes:
		await _flip_up(node)
		await get_tree().create_timer(0.4).timeout


func _play_tell(tell: String) -> void:
	if tell == "tap" and _opp_right_hand:
		var base := _opp_right_hand.position
		var tween := create_tween()
		for i in 5:
			tween.tween_property(_opp_right_hand, "position:y", base.y + 0.06, 0.09)
			tween.tween_callback(_play.bind("knock"))
			tween.tween_property(_opp_right_hand, "position:y", base.y, 0.09)
	elif tell == "look_away" and _opp_head:
		var tween := create_tween()
		tween.tween_property(_opp_head, "rotation:y", 0.75, 0.25)
		tween.tween_interval(1.1)
		tween.tween_property(_opp_head, "rotation:y", 0.0, 0.35)


func _react(action: int) -> void:
	var tween := create_tween()
	if action == BettingRound.Action.RAISE or action == BettingRound.Action.ALL_IN:
		tween.tween_property(_opp_root, "position:z", -1.36, 0.15)
		tween.tween_property(_opp_root, "position:z", -1.5, 0.3)
	elif action == BettingRound.Action.FOLD:
		tween.tween_property(_opp_head, "rotation:x", 0.45, 0.3)
	else:
		tween.tween_property(_opp_head, "rotation:x", 0.2, 0.12)
		tween.tween_property(_opp_head, "rotation:x", 0.0, 0.18)


func _reset_pose() -> void:
	_opp_root.position = Vector3(0, 0, -1.5)
	_opp_head.rotation = Vector3.ZERO


func _emote_show(text: String, color: Color) -> void:
	_emote.text = text
	_emote.modulate = color
	_emote.visible = true
	_emote.scale = Vector3.ONE * 0.4
	var tween := create_tween()
	tween.tween_property(_emote, "scale", Vector3.ONE * 1.15, 0.12)
	tween.tween_property(_emote, "scale", Vector3.ONE, 0.08)
	tween.tween_interval(1.2)
	tween.tween_callback(func() -> void: _emote.visible = false)


func _update_tilt_visual() -> void:
	var calm: Color = opp["color"]
	var amount := float(ai.tilt) / float(OpponentAI.MAX_TILT)
	_opp_head_material.albedo_color = calm.lerp(Color(0.92, 0.25, 0.18), amount * 0.75)


func _dealer_deal_motion(times: int) -> void:
	if not _dealer_hand:
		return
	var base := _dealer_hand.position
	var tween := create_tween()
	for i in times:
		tween.tween_property(_dealer_hand, "position:z", base.z - 0.12, 0.08)
		tween.tween_property(_dealer_hand, "position:z", base.z, 0.08)


## A chip flies from the bettor's pile into the pot.
func _toss_chip(seat: int) -> void:
	var from := PLAYER_PILE if seat == 0 else OPP_PILE
	var chip := _mesh(_chip_cylinder(0.035), COLOR_BRASS, Vector3(from.x, 0.86, from.y))
	add_child(chip)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(chip, "position:x", _pot_x, 0.3)
	tween.tween_property(chip, "position:z", _pot_z, 0.3)
	var arc := create_tween()
	arc.tween_property(chip, "position:y", 1.0, 0.15).set_ease(Tween.EASE_OUT)
	arc.tween_property(chip, "position:y", 0.83, 0.15).set_ease(Tween.EASE_IN)
	arc.tween_callback(_play.bind("chip"))
	arc.tween_callback(chip.queue_free)


## Slides the pot to the winner's pile (seat 0 player, 1 opponent, -1 split stays put).
func _push_pot(winner: int) -> void:
	if winner < 0:
		await get_tree().create_timer(0.5).timeout
		return
	var target := PLAYER_PILE if winner == 0 else OPP_PILE
	_pot_x = target.x
	_pot_z = target.y
	_play("chip")
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_pot_mesh, "position:x", _pot_x, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_pot_mesh, "position:z", _pot_z, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await tween.finished


func _camera_punch() -> void:
	var tween := create_tween()
	tween.tween_property(_camera, "fov", BASE_FOV - 8.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _camera_reset() -> void:
	var tween := create_tween()
	tween.tween_property(_camera, "fov", BASE_FOV, 0.3)


func _camera_shake() -> void:
	var tween := create_tween()
	for offset in [0.04, -0.035, 0.025, -0.015, 0.0]:
		tween.tween_property(_camera, "h_offset", offset, 0.05)


func _update_pot_visual() -> void:
	var pot := betting.pot() if betting and phase != Phase.RESULT else 0
	_set_pile(_pot_mesh, pot, Vector2(_pot_x, _pot_z))
	_pot_mesh.visible = pot > 0
	var shown := _shown_stacks()
	_set_pile(_player_pile, shown[0], PLAYER_PILE)
	_set_pile(_opp_pile, shown[1], OPP_PILE)


func _set_pile(node: MeshInstance3D, chips: int, at: Vector2) -> void:
	var cylinder := node.mesh as CylinderMesh
	cylinder.height = clampf(0.004 * chips, 0.008, 0.22)
	node.position = Vector3(at.x, 0.805 + cylinder.height * 0.5, at.y)


func _shown_stacks() -> Array[int]:
	if betting and phase != Phase.RESULT:
		return [betting.stacks[0], betting.stacks[1]]
	return [player_stack, opp_stack]


func _chip_cylinder(radius: float) -> CylinderMesh:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = 0.02
	return cylinder


func _mesh(mesh: Mesh, color: Color, at: Vector3, glow: bool = false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _material(color, glow)
	node.position = at
	return node


func _material(color: Color, glow: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	if glow:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 1.5
	return material


func _sphere(radius: float) -> SphereMesh:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	return sphere


func _announce_last() -> void:
	if betting.history.is_empty():
		return
	var entry: Array = betting.history[betting.history.size() - 1]
	var who: String = "도전자" if entry[0] == 0 else opp["name"]
	var paid: int = entry[2]
	var text := ""
	match int(entry[1]):
		BettingRound.Action.FOLD:
			text = "%s, 폴드." % who
		BettingRound.Action.CALL:
			text = ("%s, 체크." % who) if paid == 0 else ("%s, 콜 %d." % [who, paid])
		BettingRound.Action.RAISE:
			text = "%s, 레이즈! 판돈 %d." % [who, betting.pot()]
		BettingRound.Action.ALL_IN:
			text = "%s, 올인! 판돈 %d." % [who, betting.pot()]
	_deal_say(text)


func _deal_say(text: String) -> void:
	if _dealer_label:
		_dealer_label.text = "딜러: " + text


# ---------------------------------------------------------------- UI

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.default_font = UI_FONT
	theme.default_font_size = 18
	root.theme = theme
	layer.add_child(root)

	var bar := ColorRect.new()
	bar.color = COLOR_PANEL
	bar.size = Vector2(1280, 52)
	root.add_child(bar)
	var title := _label(root, Vector2(24, 12), 22, COLOR_BRASS)
	title.text = "마왕성 %d층 · 텍사스 홀덤 · %s (%s)" % [Game.floor_number, opp["name"], ai.profile()["label"]]
	_status_label = _label(root, Vector2(560, 15), 17, COLOR_TEXT)
	_status_label.size = Vector2(696, 24)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	# Top right: the habit notebook.
	var notebook := PanelContainer.new()
	notebook.add_theme_stylebox_override("panel", _box(COLOR_PANEL, Color(0, 0, 0, 0), 10, 12))
	notebook.position = Vector2(892, 62)
	notebook.custom_minimum_size = Vector2(364, 0)
	root.add_child(notebook)
	_notebook_label = Label.new()
	_notebook_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notebook_label.custom_minimum_size = Vector2(340, 0)
	_notebook_label.add_theme_font_size_override("font_size", 15)
	notebook.add_child(_notebook_label)

	# Bottom-left stack (speech, hint, hand info) that grows upward, clear of the faces.
	var left_stack := VBoxContainer.new()
	left_stack.add_theme_constant_override("separation", 10)
	left_stack.anchor_top = 1.0
	left_stack.anchor_bottom = 1.0
	left_stack.offset_left = 24
	left_stack.offset_right = 444
	left_stack.offset_bottom = -86
	left_stack.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(left_stack)
	var speech_panel := PanelContainer.new()
	speech_panel.add_theme_stylebox_override("panel", _box(COLOR_PANEL, Color(0, 0, 0, 0), 12, 14))
	left_stack.add_child(speech_panel)
	var speech_column := VBoxContainer.new()
	speech_column.add_theme_constant_override("separation", 6)
	speech_panel.add_child(speech_column)
	_speech_label = _wrapped(speech_column, 18, COLOR_TEXT)
	_tell_label = _wrapped(speech_column, 17, COLOR_GOLD)
	_tell_label.visible = false
	_dealer_label = _wrapped(speech_column, 17, COLOR_DEALER)
	_hint_label = _wrapped(speech_column, 16, COLOR_HINT)
	_hint_label.visible = false
	var info := PanelContainer.new()
	info.add_theme_stylebox_override("panel", _box(COLOR_PANEL, Color(0, 0, 0, 0), 10, 12))
	left_stack.add_child(info)
	_hand_label = Label.new()
	_hand_label.add_theme_font_size_override("font_size", 16)
	info.add_child(_hand_label)

	# Bottom centre: the betting buttons.
	_bet_row = _row(root)
	_fold_button = _button(_bet_row, "폴드", Color("2b2420"), COLOR_TEXT, _on_player_action.bind(BettingRound.Action.FOLD))
	_call_button = _button(_bet_row, "체크", Color("2b4a3c"), COLOR_TEXT, _on_player_action.bind(BettingRound.Action.CALL))
	_raise_button = _button(_bet_row, "레이즈", COLOR_BRASS, Color("1b1714"), _on_player_action.bind(BettingRound.Action.RAISE))
	_all_in_button = _button(_bet_row, "올인", COLOR_RED, Color("1b1714"), _on_player_action.bind(BettingRound.Action.ALL_IN))

	_rules_button = _button(root, "족보·규칙", Color("2b2420"), COLOR_TEXT, _on_rules_pressed)
	_rules_button.position = Vector2(1136, 640)
	_rules_button.custom_minimum_size = Vector2(120, 56)

	_result_panel = PanelContainer.new()
	_result_panel.add_theme_stylebox_override("panel", _box(COLOR_PANEL, COLOR_BRASS, 14, 20))
	_result_panel.position = Vector2(892, 250)
	_result_panel.custom_minimum_size = Vector2(364, 0)
	_result_panel.visible = false
	root.add_child(_result_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	_result_panel.add_child(column)
	_result_label = Label.new()
	_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_label.custom_minimum_size = Vector2(320, 0)
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_result_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	_next_button = _button(row, "다음 판", COLOR_BRASS, Color("1b1714"), _start_hand)
	_leave_button = _button(row, "일어나기", Color("2b2420"), COLOR_TEXT, _leave)

	_banner = Label.new()
	_banner.add_theme_font_size_override("font_size", 64)
	_banner.add_theme_constant_override("outline_size", 14)
	_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.position = Vector2(340, 170)
	_banner.size = Vector2(600, 90)
	_banner.pivot_offset = _banner.size * 0.5
	_banner.visible = false
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_banner)

	# Tutorial / rules overlay.
	_overlay = PanelContainer.new()
	_overlay.add_theme_stylebox_override("panel", _box(Color(0.07, 0.06, 0.05, 0.97), COLOR_DEALER, 16, 26))
	_overlay.position = Vector2(270, 70)
	_overlay.custom_minimum_size = Vector2(740, 0)
	_overlay.visible = false
	root.add_child(_overlay)
	var overlay_column := VBoxContainer.new()
	overlay_column.add_theme_constant_override("separation", 16)
	_overlay.add_child(overlay_column)
	_overlay_title = Label.new()
	_overlay_title.add_theme_font_size_override("font_size", 24)
	_overlay_title.add_theme_color_override("font_color", COLOR_DEALER)
	overlay_column.add_child(_overlay_title)
	_overlay_body = Label.new()
	_overlay_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_body.custom_minimum_size = Vector2(688, 0)
	_overlay_body.add_theme_font_size_override("font_size", 19)
	overlay_column.add_child(_overlay_body)
	var overlay_row := HBoxContainer.new()
	overlay_row.alignment = BoxContainer.ALIGNMENT_END
	overlay_row.add_theme_constant_override("separation", 12)
	overlay_column.add_child(overlay_row)
	_overlay_skip = _button(overlay_row, "설명 건너뛰기", Color("2b2420"), COLOR_TEXT, _finish_tutorial)
	_overlay_next = _button(overlay_row, "다음", COLOR_BRASS, Color("1b1714"), _on_overlay_next)

	_show_rows()


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.position = Vector2(460, 640)
	parent.add_child(row)
	return row


func _show_rows() -> void:
	if not _bet_row:
		return
	var my_turn := phase == Phase.BET and betting != null and not betting.finished and betting.actor == 0
	_bet_row.visible = phase == Phase.BET or phase == Phase.DEALING
	_fold_button.disabled = not my_turn
	_call_button.disabled = not my_turn
	_raise_button.disabled = not (my_turn and betting.can_raise(0))
	_all_in_button.disabled = not (my_turn and betting.stacks[0] > 0)


func _update_ui() -> void:
	var pot := betting.pot() if betting and phase != Phase.RESULT else 0
	var shown := _shown_stacks()
	_status_label.text = "내 영혼 칩 %d   ·   상대 칩 %d   ·   판돈 %d   ·   %s" % [shown[0], shown[1], pot, Game.reputation_text()]
	if player_hole.size() == 2:
		var board_text := Cards.labels(board) if not board.is_empty() else "아직 없음"
		_hand_label.text = "내 카드: %s  →  %s\n바닥 (%s): %s" % [Cards.labels(player_hole), Holdem.hand_name(player_hole, board), Holdem.STREET_NAMES[street], board_text]
	else:
		_hand_label.text = "카드를 기다리는 중…"
	_update_pot_visual()
	if betting and not betting.finished:
		var to_call := betting.to_call(0)
		_call_button.text = "체크" if to_call == 0 else "콜 %d" % mini(to_call, betting.stacks[0])
		_raise_button.text = "레이즈 +%d" % _player_raise_size()
		_all_in_button.text = "올인 %d" % betting.stacks[0]
	_show_rows()


func _update_notebook() -> void:
	var lines := Game.notebook.summary(opp["id"])
	var header := "버릇 수첩 · %s" % opp["name"]
	if lines.is_empty():
		_notebook_label.text = header + "\n아직 확인한 버릇이 없다. 결판까지 가면 적힌다."
	else:
		_notebook_label.text = header + "\n" + "\n".join(lines)


func _show_result(text: String, can_continue: bool) -> void:
	_result_label.text = text
	_next_button.visible = can_continue
	_leave_button.text = "일어나기" if can_continue else "테이블 떠나기"
	_result_panel.visible = true


func _show_banner(text: String, color: Color) -> void:
	_banner.text = text
	_banner.add_theme_color_override("font_color", color)
	_banner.visible = true
	_banner.modulate.a = 1.0
	_banner.scale = Vector2.ONE * 0.5
	var tween := create_tween()
	tween.tween_property(_banner, "scale", Vector2.ONE * 1.12, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_banner, "scale", Vector2.ONE, 0.1)
	tween.tween_interval(1.1)
	tween.tween_property(_banner, "modulate:a", 0.0, 0.4)
	tween.tween_callback(func() -> void: _banner.visible = false)


func _say(text: String) -> void:
	_speech_label.text = "%s: “%s”" % [opp["name"], text]


func _label(parent: Control, at: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = at
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _wrapped(parent: Control, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(392, 0)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _button(parent: Control, text: String, bg: Color, fg: Color, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	# Big enough for a thumb on a phone screen.
	button.custom_minimum_size = Vector2(120, 56)
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_color_override("font_color", fg)
	button.add_theme_color_override("font_hover_color", fg)
	button.add_theme_color_override("font_pressed_color", fg)
	button.add_theme_color_override("font_disabled_color", fg.darkened(0.5))
	button.add_theme_stylebox_override("normal", _box(bg, bg.lightened(0.2), 8, 14))
	button.add_theme_stylebox_override("hover", _box(bg.lightened(0.12), bg.lightened(0.35), 8, 14))
	button.add_theme_stylebox_override("pressed", _box(bg.darkened(0.15), bg.lightened(0.2), 8, 14))
	button.add_theme_stylebox_override("disabled", _box(bg.darkened(0.55), bg.darkened(0.3), 8, 14))
	button.pressed.connect(on_press)
	parent.add_child(button)
	return button


func _box(bg: Color, border: Color, radius: int, padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(1 if border.a > 0.0 else 0)
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(padding)
	return box
