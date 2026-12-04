extends Node3D
## 3D gambling table (prototype): heads-up three-card poker against one floor monster.
## Each player's first card is dealt face up, so both sides see part of the other's hand.
## The monster shows a habit (tell) at the deal. Learning what each habit means is the game.
## Every table has a dealer: it deals from its hand, calls out each bet and pushes the pot to the winner.
## Placeholder art: the monster, dealer and table are built from primitive meshes.

const ANTE := 2
const EQUITY_SAMPLES := 300
const WEAK_HAND_EQUITY := 0.45
const OPPONENT_THINK_TIME := 0.9

const COLOR_TEXT := Color("ede6d8")
const COLOR_MUTED := Color("a89f8e")
const COLOR_BRASS := Color("d4a24c")
const COLOR_GOLD := Color("f0c66e")
const COLOR_RED := Color("e2553a")
const COLOR_PANEL := Color(0.08, 0.067, 0.06, 0.92)
const COLOR_DEALER := Color("9fc4b0")
const POT_HOME_Z := -0.12
## Bundled so Korean text and card suits also render on the web and on phones (no system fonts there).
const UI_FONT := preload("res://assets/fonts/NotoSansKR-Subset.otf")

var opp: Dictionary
var ai: OpponentAI
var rng := RandomNumberGenerator.new()

var player_stack := 0
var opp_stack := 0
var betting: BettingRound
var player_cards: Array[int] = []
var opp_cards: Array[int] = []
var opp_plan := 0
var opp_equity := 0.0
var player_equity := 0.0
var player_raised_weak := false
var hand_over := true

# 3D
var _opp_root: Node3D
var _opp_head: Node3D
var _opp_right_hand: Node3D
var _card_nodes: Array[Node3D] = []
var _opp_card_nodes: Array[Node3D] = []
var _pot_mesh: MeshInstance3D
var _pot_z := POT_HOME_Z
var _pot_x := 0.0
var _dealer_root: Node3D
var _dealer_hand: Node3D
var _face_material: StandardMaterial3D
var _back_material: StandardMaterial3D

# UI
var _status_label: Label
var _speech_label: Label
var _tell_label: Label
var _dealer_label: Label
var _hand_label: Label
var _fold_button: Button
var _call_button: Button
var _raise_button: Button
var _all_in_button: Button
var _result_panel: PanelContainer
var _result_label: Label
var _next_button: Button
var _leave_button: Button


func _ready() -> void:
	rng.randomize()
	opp = Game.opponent(Game.current_opponent_id)
	ai = OpponentAI.new(opp["personality"], opp["name"])
	player_stack = Game.soul_chips
	opp_stack = opp["chips"]
	_build_world()
	_build_opponent()
	_build_dealer()
	_build_ui()
	_say(ai.line_for("greet"))
	_start_hand()


# ---------------------------------------------------------------- hand flow

func _start_hand() -> void:
	_result_panel.visible = false
	if player_stack <= 0 or opp_stack <= 0:
		_end_match()
		return
	hand_over = false
	player_raised_weak = false
	var deck := Poker3.new_deck(rng)
	player_cards = [deck[0], deck[1], deck[2]]
	opp_cards = [deck[3], deck[4], deck[5]]
	betting = BettingRound.new(player_stack, opp_stack, ANTE, 0)
	opp_equity = Poker3.estimate_equity(opp_cards, [player_cards[0]], EQUITY_SAMPLES, rng)
	player_equity = Poker3.estimate_equity(player_cards, [opp_cards[0]], EQUITY_SAMPLES, rng)
	opp_plan = ai.make_plan(opp_equity)

	_pot_z = POT_HOME_Z
	_pot_x = 0.0
	_reset_pose()
	_deal_say("카드 나갑니다. 참가비는 %d씩, 첫 장은 서로 보이게 놓습니다." % ANTE)
	_deal_cards()
	_update_ui()
	_set_buttons_enabled(false)

	var tell := ai.tell_for(opp_plan)
	await get_tree().create_timer(0.7).timeout
	_tell_label.text = "버릇: " + OpponentAI.tell_text(tell)
	_play_tell(tell)
	if betting.finished:
		_resolve()
		return
	_set_buttons_enabled(true)


func _on_player_action(action: int) -> void:
	if hand_over or betting.finished or betting.actor != 0:
		return
	var amount := 0
	if action == BettingRound.Action.RAISE:
		amount = _player_raise_size()
	if (action == BettingRound.Action.RAISE or action == BettingRound.Action.ALL_IN) and player_equity < WEAK_HAND_EQUITY:
		player_raised_weak = true
	betting.apply(action, amount)
	_announce_last()
	_update_ui()
	if betting.finished:
		_resolve()
		return
	_set_buttons_enabled(false)
	await get_tree().create_timer(OPPONENT_THINK_TIME).timeout
	_opponent_turn()


func _opponent_turn() -> void:
	var to_call := betting.to_call(1)
	var decision := ai.decide(opp_plan, opp_equity, to_call, betting.pot(), betting.can_raise(1), betting.max_raise(1), Game.bluff_reputation())
	var action: int = decision["action"]
	match action:
		BettingRound.Action.FOLD:
			_say(ai.line_for("fold"))
		BettingRound.Action.RAISE, BettingRound.Action.ALL_IN:
			_say(ai.line_for("raise"))
		_:
			_say(ai.line_for("check" if to_call == 0 else "call"))
	_react(action)
	betting.apply(action, decision["amount"])
	_announce_last()
	_update_ui()
	if betting.finished:
		_resolve()
	else:
		_set_buttons_enabled(true)


func _resolve() -> void:
	hand_over = true
	_set_buttons_enabled(false)
	var winner := -1
	var text := ""
	if betting.folded == 0:
		winner = 1
		text = "포기했다. 판돈 %d은(는) %s의 것." % [betting.pot(), opp["name"]]
	elif betting.folded == 1:
		winner = 0
		text = "%s이(가) 포기했다! 판돈 %d을(를) 가져왔다." % [opp["name"], betting.pot()]
		if player_raised_weak:
			Game.record_bluff(false)
			text += "\n허세가 통했다."
	else:
		_deal_say("결판입니다. 패를 엽니다.")
		await _reveal_opponent_cards()
		var result := Poker3.compare(player_cards, opp_cards)
		winner = 0 if result > 0 else (1 if result < 0 else -1)
		var mine := Poker3.hand_name(player_cards)
		var theirs := Poker3.hand_name(opp_cards)
		if winner == 0:
			text = "승리! 내 %s vs 상대 %s. 판돈 %d 획득." % [mine, theirs, betting.pot()]
		elif winner == 1:
			text = "패배… 내 %s vs 상대 %s. 판돈 %d을(를) 잃었다." % [mine, theirs, betting.pot()]
		else:
			text = "무승부. 둘 다 %s. 판돈을 나눴다." % mine
		var revealed := []
		for card in opp_cards:
			revealed.append(Poker3.card_label(card))
		text += "\n상대 패: " + " ".join(revealed)
		if player_raised_weak:
			Game.record_bluff(true)
			text += "\n허세가 들켰다. 소문이 퍼진다."
	if winner == 0:
		_deal_say("판돈 %d, 도전자에게." % betting.pot())
	elif winner == 1:
		_deal_say("판돈 %d, %s에게." % [betting.pot(), opp["name"]])
	else:
		_deal_say("무승부입니다. 판돈을 반씩 나눕니다.")
	await _push_pot(winner)
	var stacks := betting.payout(winner)
	player_stack = stacks[0]
	opp_stack = stacks[1]
	Game.soul_chips = player_stack
	_update_ui()

	if opp_stack <= 0 or player_stack <= 0:
		_end_match(text)
	else:
		_show_result(text, true)


func _end_match(prefix: String = "") -> void:
	hand_over = true
	_set_buttons_enabled(false)
	var text := prefix
	if text != "":
		text += "\n\n"
	if opp_stack <= 0:
		Game.mark_defeated(opp["id"])
		_say(ai.line_for("fold"))
		text += "%s의 칩을 모두 땄다!\n%s이(가) 동료가 되었다: %s" % [opp["name"], opp["name"], opp["companion"]]
		_show_result(text, false)
	else:
		text += "영혼 칩을 모두 잃었다…"
		_show_result(text, false)
		_leave_button.text = "처음부터 다시"


func _leave() -> void:
	if player_stack <= 0:
		Game.game_over()
		return
	var message := "자리에서 일어났다. 영혼 칩 %d." % player_stack
	if Game.defeated.has(opp["id"]):
		message = "%s을(를) 이겼다! 이제 내 동료다." % opp["name"]
	Game.leave_table(message, opp_stack)


func _player_raise_size() -> int:
	return clampi(maxi(2, floori(betting.pot() * 0.5)), 1, maxi(betting.max_raise(0), 1))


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
	var bulb := _mesh(_sphere(0.06), Color(1.0, 0.85, 0.55), lamp.position, true)
	add_child(bulb)

	var camera := Camera3D.new()
	camera.position = Vector3(0, 1.5, 1.4)
	camera.fov = 62.0
	add_child(camera)
	camera.look_at(Vector3(0, 1.0, -0.6))
	camera.current = true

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

	var pot := CylinderMesh.new()
	pot.top_radius = 0.08
	pot.bottom_radius = 0.08
	pot.height = 0.02
	_pot_mesh = _mesh(pot, COLOR_RED, Vector3(0, 0.815, -0.12))
	add_child(_pot_mesh)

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
	_opp_head.add_child(_mesh(_sphere(0.25), color, Vector3(0, 0.17, 0)))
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
		var snout := _mesh(_sphere(0.08), color.lightened(0.2), Vector3(0, 0.1, 0.24))
		_opp_head.add_child(snout)

	for side in [-1, 1]:
		var hand := Node3D.new()
		hand.position = Vector3(0.32 * side, 0.86, 0.45)
		hand.add_child(_mesh(_sphere(0.075), color.lightened(0.1), Vector3.ZERO))
		_opp_root.add_child(hand)
		if side == 1:
			_opp_right_hand = hand


func _deal_cards() -> void:
	for node in _card_nodes:
		node.queue_free()
	for node in _opp_card_nodes:
		node.queue_free()
	_card_nodes.clear()
	_opp_card_nodes.clear()
	_dealer_deal_motion()
	for i in 3:
		var mine := _make_card(player_cards[i], true, i == 0)
		_card_nodes.append(mine)
		_slide_in(mine, Vector3(-0.2 + i * 0.2, 0.812, 0.4), i * 0.08)
		var theirs := _make_card(opp_cards[i], i == 0, i == 0)
		_opp_card_nodes.append(theirs)
		_slide_in(theirs, Vector3(-0.2 + i * 0.2, 0.812, -0.55), 0.04 + i * 0.08)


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
	label.text = Poker3.card_label(card)
	label.font = UI_FONT
	# "♥10" is one character longer than the rest; shrink it to stay on the card.
	label.font_size = 64 if label.text.length() > 2 else 80
	label.pixel_size = 0.0012
	label.outline_size = 0
	label.modulate = Color(0.75, 0.1, 0.08) if Poker3.is_red(card) else Color(0.08, 0.07, 0.06)
	label.rotation.x = -PI * 0.5
	label.position = Vector3(0, 0.0045, 0)
	label.visible = face_up
	root.add_child(label)
	add_child(root)
	root.position = _dealer_hand.global_position if _dealer_hand else Vector3(0, 0.82, POT_HOME_Z)
	return root


func _slide_in(node: Node3D, target: Vector3, delay: float) -> void:
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_property(node, "position", target, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _reveal_opponent_cards() -> void:
	for i in range(1, 3):
		var node := _opp_card_nodes[i]
		var tween := create_tween()
		tween.tween_property(node, "scale:x", 0.0, 0.12)
		await tween.finished
		(node.get_node("Body") as MeshInstance3D).material_override = _face_material
		(node.get_node("Face") as Label3D).visible = true
		var back := create_tween()
		back.tween_property(node, "scale:x", 1.0, 0.12)
		await back.finished
	await get_tree().create_timer(0.4).timeout


func _play_tell(tell: String) -> void:
	if tell == "tap" and _opp_right_hand:
		var base := _opp_right_hand.position
		var tween := create_tween()
		for i in 5:
			tween.tween_property(_opp_right_hand, "position:y", base.y + 0.06, 0.09)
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


func _update_pot_visual() -> void:
	var cylinder := _pot_mesh.mesh as CylinderMesh
	var pot := betting.pot() if betting else 0
	cylinder.height = clampf(0.01 * pot, 0.01, 0.35)
	_pot_mesh.position = Vector3(_pot_x, 0.805 + cylinder.height * 0.5, _pot_z)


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


# ---------------------------------------------------------------- dealer

func _build_dealer() -> void:
	# A skeleton croupier in a black vest and green visor, at the table's left side, facing the felt.
	_dealer_root = Node3D.new()
	_dealer_root.position = Vector3(-1.35, 0, -0.65)
	# Faces the felt and turns a little toward the player.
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


func _dealer_deal_motion() -> void:
	if not _dealer_hand:
		return
	var base := _dealer_hand.position
	var tween := create_tween()
	for i in 3:
		tween.tween_property(_dealer_hand, "position:z", base.z - 0.12, 0.08)
		tween.tween_property(_dealer_hand, "position:z", base.z, 0.08)


## Slides the pot toward the winner (seat 0 player, 1 opponent, -1 split stays put).
func _push_pot(winner: int) -> void:
	if winner < 0:
		await get_tree().create_timer(0.5).timeout
		return
	# To the winner's side of the felt, beside (not on) their cards.
	_pot_x = 0.5
	_pot_z = 0.2 if winner == 0 else -0.7
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_pot_mesh, "position:x", _pot_x, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_pot_mesh, "position:z", _pot_z, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await tween.finished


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
	bar.position = Vector2.ZERO
	bar.size = Vector2(1280, 52)
	root.add_child(bar)
	var title := _label(root, Vector2(24, 12), 22, COLOR_BRASS)
	title.text = "마왕성 %d층 · 포커 · %s (%s)" % [Game.floor_number, opp["name"], ai.profile()["label"]]
	_status_label = _label(root, Vector2(560, 15), 17, COLOR_TEXT)
	_status_label.size = Vector2(696, 24)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	# Bottom-left stack (speech, then hand info) that grows upward, clear of the monster's
	# and the dealer's faces however many lines the dealer says.
	var left_stack := VBoxContainer.new()
	left_stack.add_theme_constant_override("separation", 10)
	left_stack.anchor_left = 0.0
	left_stack.anchor_right = 0.0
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
	speech_column.add_theme_constant_override("separation", 8)
	speech_panel.add_child(speech_column)
	_speech_label = Label.new()
	_speech_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech_label.custom_minimum_size = Vector2(392, 0)
	_speech_label.add_theme_font_size_override("font_size", 19)
	speech_column.add_child(_speech_label)
	_tell_label = Label.new()
	_tell_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tell_label.custom_minimum_size = Vector2(392, 0)
	_tell_label.add_theme_font_size_override("font_size", 17)
	_tell_label.add_theme_color_override("font_color", COLOR_GOLD)
	speech_column.add_child(_tell_label)
	_dealer_label = Label.new()
	_dealer_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dealer_label.custom_minimum_size = Vector2(392, 0)
	_dealer_label.add_theme_font_size_override("font_size", 17)
	_dealer_label.add_theme_color_override("font_color", COLOR_DEALER)
	speech_column.add_child(_dealer_label)

	var info := PanelContainer.new()
	info.add_theme_stylebox_override("panel", _box(COLOR_PANEL, Color(0, 0, 0, 0), 10, 12))
	left_stack.add_child(info)
	_hand_label = Label.new()
	_hand_label.add_theme_font_size_override("font_size", 16)
	info.add_child(_hand_label)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	buttons.position = Vector2(400, 640)
	root.add_child(buttons)
	_fold_button = _button(buttons, "폴드", Color("2b2420"), COLOR_TEXT, func() -> void: _on_player_action(BettingRound.Action.FOLD))
	_call_button = _button(buttons, "체크", Color("2b4a3c"), COLOR_TEXT, func() -> void: _on_player_action(BettingRound.Action.CALL))
	_raise_button = _button(buttons, "레이즈", COLOR_BRASS, Color("1b1714"), func() -> void: _on_player_action(BettingRound.Action.RAISE))
	_all_in_button = _button(buttons, "올인", COLOR_RED, Color("1b1714"), func() -> void: _on_player_action(BettingRound.Action.ALL_IN))

	var tip := _label(root, Vector2(900, 572), 14, COLOR_MUTED)
	tip.size = Vector2(356, 60)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.text = "금테 두른 첫 장은 서로 공개된다.\n상대의 버릇이 무엇을 뜻하는지 기억해 두자."

	_result_panel = PanelContainer.new()
	_result_panel.add_theme_stylebox_override("panel", _box(COLOR_PANEL, COLOR_BRASS, 14, 22))
	# Right side, so the opponent's revealed cards stay visible.
	_result_panel.position = Vector2(892, 180)
	_result_panel.custom_minimum_size = Vector2(364, 0)
	_result_panel.visible = false
	root.add_child(_result_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	_result_panel.add_child(column)
	_result_label = Label.new()
	_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_result_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	_next_button = _button(row, "다음 판", COLOR_BRASS, Color("1b1714"), _start_hand)
	_leave_button = _button(row, "일어나기", Color("2b2420"), COLOR_TEXT, _leave)


func _update_ui() -> void:
	var pot := betting.pot() if betting else 0
	var shown_player := player_stack
	var shown_opp := opp_stack
	if betting and not hand_over:
		shown_player = betting.stacks[0]
		shown_opp = betting.stacks[1]
	_status_label.text = "내 영혼 칩 %d   ·   상대 칩 %d   ·   판돈 %d   ·   %s" % [shown_player, shown_opp, pot, Game.reputation_text()]
	if player_cards.size() == 3:
		var names := []
		for card in player_cards:
			names.append(Poker3.card_label(card))
		_hand_label.text = "내 패: %s  →  %s\n상대가 보여 준 패: %s" % [" ".join(names), Poker3.hand_name(player_cards), Poker3.card_label(opp_cards[0])]
	_update_pot_visual()
	if betting and not betting.finished:
		var to_call := betting.to_call(0)
		_call_button.text = "체크" if to_call == 0 else "콜 %d" % mini(to_call, betting.stacks[0])
		_raise_button.text = "레이즈 +%d" % _player_raise_size()
		_all_in_button.text = "올인 %d" % betting.stacks[0]


func _set_buttons_enabled(enabled: bool) -> void:
	var can_act := enabled and betting != null and not betting.finished and betting.actor == 0
	_fold_button.disabled = not can_act
	_call_button.disabled = not can_act
	_raise_button.disabled = not (can_act and betting.can_raise(0))
	_all_in_button.disabled = not (can_act and betting.stacks[0] > 0)


func _show_result(text: String, can_continue: bool) -> void:
	_result_label.text = text
	_next_button.visible = can_continue
	_leave_button.text = "일어나기" if can_continue else "테이블 떠나기"
	_result_panel.visible = true


func _say(text: String) -> void:
	_speech_label.text = "%s: “%s”" % [opp["name"], text]


func _label(parent: Control, at: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = at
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
