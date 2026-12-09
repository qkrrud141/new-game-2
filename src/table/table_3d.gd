extends Node3D
## 3D gambling table: heads-up Texas hold'em against one floor monster.
##
## A hand: blinds (the button posts the small blind) -> 2 hole cards each -> preflop bet
## -> flop (3 board cards) -> bet -> turn -> bet -> river -> bet -> showdown.
## The button alternates every hand. A dealer deals, turns the board, calls every bet and
## pushes the pot. If someone is all in, the dealer runs out the rest of the board.
## The first time at this table the dealer explains the rules. Habits (tells) are never
## spelled out on screen: the player reads them from how the monster moves. Habits seen in
## hands that reach a showdown are written into the player's notebook.
## A monster that loses big gets tilted: it bluffs more and its face turns red.
## Look: the 3D scene renders at 320x180 and is scaled up 4x for pixel art; cards and UI are crisp
## pixel-art pieces on top (art from tools/make_table_art.py).

enum Phase { TUTORIAL, DEALING, BET, SHOWDOWN, RESULT }

const GAME_ID := "holdem"
const SPEECH_SECONDS := 3.0
const IMP_WHISPERS := {
	OpponentAI.Plan.STRONG: "킥킥… 저 녀석 패가 진짜 강해. 조심해.",
	OpponentAI.Plan.MEDIUM: "킥킥… 그럭저럭인 패야. 크게 걸 정도는 아니래.",
	OpponentAI.Plan.BLUFF: "킥킥… 허세야! 패는 별로인데 센 척하는 중이야.",
	OpponentAI.Plan.WEAK: "킥킥… 패가 약해. 밀어붙이면 접을걸.",
}
## Which pose acts out each habit with a 3D model.
const TELL_POSES := {"tap": "tap", "lid": "lid", "giggle": "giggle"}
const EQUITY_SAMPLES := 250
const WEAK_HAND_EQUITY := 0.45
const OPPONENT_THINK_TIME := 0.9
const TILT_POT := 8
const POT_HOME := Vector2(0.0, -0.02)
const PLAYER_PILE := Vector2(-0.3, 0.3)
const OPP_PILE := Vector2(0.98, -0.72)
const BASE_FOV := 48.0
const TABLE_Y := 0.835
const CHIP_H := 0.014
const CHIPS_PER_STACK := 6
## Piles show one chip per soul chip up to PILE_EXACT; past that they grow slower and stop
## at PILE_MAX chips (12 to a stack) so a rich stack never towers over the board.
const PILE_EXACT := 90
const PILE_MAX := 180
## More companions than this switch the companion bar to two compact columns.
const COMPANION_ONE_COLUMN := 4
## The monster's emote never rises into the top bar.
const EMOTE_MIN_Y := 100.0
const COMPANION_BUBBLE_MIN_Y := 90.0
const CHIP_PLAYER := [Color("c23b3b"), Color("e9dcc0")]
const CHIP_OPP := [Color("3a5ea8"), Color("2e2836")]
const CHIP_POT := [Color("c23b3b"), Color("3a5ea8"), Color("e9dcc0"), Color("d6a447")]
const STACK_SPOTS := [Vector2(0, 0), Vector2(0.074, 0), Vector2(-0.074, 0), Vector2(0.037, -0.062), Vector2(-0.037, -0.062), Vector2(0.037, 0.062), Vector2(-0.037, 0.062), Vector2(0.111, -0.062), Vector2(-0.111, -0.062), Vector2(0.111, 0.062), Vector2(-0.111, 0.062), Vector2(0.148, 0), Vector2(-0.148, 0), Vector2(0, -0.124), Vector2(0, 0.124)]
const MODEL_HEIGHT := 1.45
## Per-model fixes: lift raises a short-necked model above the rail, tint tames a colour
## that burns out under the warm lamp.
const MODEL_TUNING := {
	"imp": {"lift": 0.2, "tint": Color(0.78, 0.86, 0.86)},
	"armor": {"lift": 0.14, "tint": Color(0.86, 0.88, 0.98)},
	"cerberus": {"lift": 0.12, "tint": Color(1.3, 1.25, 1.2)},
	"spider": {"lift": 0.0, "tint": Color(1.05, 1.0, 1.02)},
}
## Hit reactions for models rigged with soft bones (see tools/model_shrink/rig.gd "soft"):
## the chest swings on a damped spring and the face winces for GRIMACE_TIME seconds.
const SOFT_BONES := ["breast_l", "breast_r", "eye_l", "eye_r", "brow", "mouth", "lip_l", "lip_r"]
const GRIMACE_TIME := 1.4
const JIGGLE_KICK := 250.0
const JIGGLE_FREQ := [19.0, 21.5]
const JIGGLE_DAMP := 0.13
const MODELS := {
	"goblin": "res://assets/models/goblin.glb",
	"rat": "res://assets/models/rat.glb",
	"mimic": "res://assets/models/mimic.glb",
	"imp": "res://assets/models/imp.glb",
	"armor": "res://assets/models/armor.glb",
	"cerberus": "res://assets/models/cerberus.glb",
	"arachne": "res://assets/models/arachne.glb",
	"spider": "res://assets/models/spider.glb",
	"gargoyle": "res://assets/models/gargoyle.glb",
	"dealer": "res://assets/models/dealer.glb",
}
## Body language for 3D models, which have no faces to swap:
## [pitch (lean forward), yaw (turn away), roll] in degrees, then shake strength.
const POSES := {
	"idle": [Vector3.ZERO, 0.0],
	"look": [Vector3(3, 40, 0), 0.0],
	"tap": [Vector3(9, 0, 0), 0.0],
	"smug": [Vector3(-7, -10, 4), 0.0],
	"angry": [Vector3(5, 0, 0), 1.0],
	"worried": [Vector3(-6, 6, -5), 0.35],
}
## Bone poses in degrees (pitch, yaw, roll) on top of REST_POSE. Bones face the model's
## axes: +X is the character's left, so raising the left arm is +Z roll, the right arm -Z.
const REST_POSE := {
	"arm_l": Vector3(0, -32, -34), "forearm_l": Vector3(0, -18, -8),
	"arm_r": Vector3(0, 32, 34), "forearm_r": Vector3(0, 18, 8),
}
const BONE_POSES := {
	"idle": {},
	"look": {"head": Vector3(8, 34, 10), "spine": Vector3(0, 8, 0)},
	"tap": {"arm_r": Vector3(0, 42, 8), "forearm_r": Vector3(0, 12, -42), "head": Vector3(14, -12, 0)},
	"smug": {"head": Vector3(-14, -12, 10), "spine": Vector3(-7, 0, 0),
		"arm_l": Vector3(0, -40, 48), "forearm_l": Vector3(0, -60, 40)},
	"angry": {"head": Vector3(3, 0, 0), "spine": Vector3(6, 0, 0),
		"arm_l": Vector3(0, -25, 38), "forearm_l": Vector3(0, 0, 42),
		"arm_r": Vector3(0, 25, -38), "forearm_r": Vector3(0, 0, -42)},
	"worried": {"head": Vector3(8, 0, -14), "spine": Vector3(-6, 0, 0),
		"arm_l": Vector3(0, -62, -18), "arm_r": Vector3(0, 62, 18)},
	"lid": {"head": Vector3(-20, 0, 0), "spine": Vector3(-3, 0, 0)},
	"giggle": {"spine": Vector3(12, 0, 4), "head": Vector3(-10, 0, 8),
		"arm_l": Vector3(0, -55, -24), "arm_r": Vector3(0, 55, 24)},
}
## Rest arms per model when the shared REST_POSE does not suit its proportions.
## The imp's hands are flat fans: turned forward they show edge-on as thin lines,
## so its arms hang down at its sides with the palms still facing the player.
const ART_REST := {
	"imp": {"arm_l": Vector3(0, -14, -58), "forearm_l": Vector3(0, -8, -18),
		"arm_r": Vector3(0, 14, 58), "forearm_r": Vector3(0, 8, 18)},
}
## Per-model overrides. The mimic's "head" is its lid, so it turns and sulks with its whole box.
const ART_POSES := {
	"mimic": {
		"look": {"spine": Vector3(0, 32, 0)},
		"smug": {"head": Vector3(-10, 0, 0), "spine": Vector3(-6, 0, 0), "arm_l": Vector3(0, -40, 40)},
		"angry": {"head": Vector3(-10, 0, 0), "spine": Vector3(5, 0, 0),
			"arm_l": Vector3(0, -20, 40), "arm_r": Vector3(0, 20, -40)},
		"worried": {"spine": Vector3(-8, 0, -6), "arm_l": Vector3(0, -62, -18), "arm_r": Vector3(0, 62, 18)},
		"tap": {"head": Vector3(-20, 0, 0)},
	},
}
const DEALER_REACH := {"arm_l": Vector3(0, -70, 6), "forearm_l": Vector3(0, -25, 0), "head": Vector3(10, 14, 0)}
const LAMP_WARM := Color(1.0, 0.8, 0.55)
const LAMP_HOT := Color(1.0, 0.42, 0.3)
const TABLE_ART := "res://assets/table/"

const COLOR_TEXT := Color("ede6d8")
const COLOR_MUTED := Color("a89f8e")
const COLOR_BRASS := Color("d4a24c")
const COLOR_GOLD := Color("f0c66e")
const COLOR_RED := Color("e2553a")
const COLOR_DEALER := Color("9fc4b0")
const COLOR_PANEL := Color(0.08, 0.067, 0.06, 0.92)
## Bundled so Korean text and card suits also render on the web and on phones (no system fonts there).
const UI_FONT := preload("res://assets/fonts/NotoSansKR-Subset.otf")
## Sound designer cues (assets/sfx/<name>.ogg, HANDOFF.md "SFX drop-in"). Name-based: replacing
## a file with the same name needs no code change. volume: dB on top of the usual -4 dB
## (sound designer's README). fallback: the temp SFX key played when the file is missing
## ("" = silence, the old behaviour). Each cue gets 2 voices so a quick repeat keeps its tail.
const SFX_CUES := {
	"tell_caught": {"volume": 0.0, "fallback": "knock"},
	"milestone_50": {"volume": 0.0, "fallback": "knock"},
	"milestone_25": {"volume": -2.0, "fallback": "knock"},
	"allin_hush": {"volume": -2.0, "fallback": ""},
	"read_success": {"volume": -2.0, "fallback": ""},
	"notebook_open": {"volume": -3.0, "fallback": "tick"},
}
const SFX_CUE_DIR := "res://assets/sfx/"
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

## Rules / tutorial card text area (it scrolls when a page is taller than this).
const OVERLAY_BODY_SIZE := Vector2(700, 330)
const OVERLAY_BODY_FONT := 19

## First visit: just two cards (first10min.md ②). The rest comes as one-line tips right
## before each action, and the full rules sit behind the ? button next to the bets.
const TUTORIAL_PAGES := [
	["칩이 목숨입니다", "왼쪽 아래 '내 영혼 칩'이 당신의 목숨이에요. 0이 되면 끝입니다.\n상대의 칩을 모두 따면 그 몬스터는 당신 편이 됩니다."],
	["카드 2장 + 바닥 5장", "내 카드 2장은 나만 봅니다. 가운데 바닥에 5장이 차례로 깔리고, 둘이 같이 씁니다.\n결판 때 내 2장과 바닥 5장 중 가장 좋은 5장으로 겨룹니다. 족보는 베팅 버튼 옆 ? 에 있어요."],
]
## Full rules (the ? button and the top-right rules button).
const RULES_PAGES := [
	["어서 오세요, 도전자", "이 성에서는 칼 대신 칩으로 싸웁니다.\n왼쪽 아래 '내 영혼 칩'이 당신의 목숨이에요. 0이 되면 끝입니다.\n상대의 칩을 모두 따면 그 몬스터는 당신 편이 됩니다."],
	["텍사스 홀덤", "각자 카드 2장을 받습니다. 이건 나만 봅니다.\n테이블 가운데에 제가 공용 카드 5장을 차례로 깝니다. 둘 다 같이 쓰는 카드예요.\n결판 때 내 2장과 공용 5장, 모두 7장 중 가장 좋은 5장으로 겨룹니다."],
	["족보", HAND_RANKS_TEXT],
	["한 판의 순서", "① 블라인드: 한쪽이 %d칩, 다른 쪽이 %d칩을 먼저 겁니다. 매 판 서로 바뀝니다\n② 카드 2장 → 프리플랍 베팅 (%d칩 낸 쪽이 먼저)\n③ 플랍: 공용 카드 3장 → 베팅\n④ 턴: 1장 더 → 베팅\n⑤ 리버: 마지막 1장 → 베팅\n⑥ 결판. 중간에 누가 포기하면 거기서 끝"],
	["베팅 버튼", "체크: 칩을 더 걸지 않고 넘기기\n콜: 상대가 올린 만큼 따라가기\n레이즈: 판돈 올리기. 상대는 따라오거나 포기해야 합니다\n폴드: 이번 판 포기. 이미 건 칩만 잃습니다\n올인: 가진 칩 전부. 그러면 남은 공용 카드를 제가 한 번에 깝니다\n\n약한 패라도 크게 올리면 상대가 겁먹고 포기할 수 있어요. 그게 허세입니다."],
	["버릇을 읽으세요", "몬스터는 허세일 때나 패가 좋을 때 몸으로 티를 냅니다. 손, 고개, 어깨를 잘 지켜보세요.\n결판이 나면 그 행동이 진짜 무엇이었는지 오른쪽 위 '버릇 수첩'에 적어 드립니다.\n크게 진 몬스터는 열받아서 허세가 늘어요. 얼굴이 빨개지면 노려 보세요. 행운을 빕니다."],
]

## A raise this big (share of the smaller stack) gets the all-in hush too.
const HUSH_RAISE_SHARE := 0.4
## Seconds after the showdown before the notebook drops open with the confirmed habit.
const NOTEBOOK_CONFIRM_DELAY := 1.3

## Result card placement: its usual top edge, and the gap it keeps from the screen edges.
const RESULT_TOP := 262.0
const RESULT_MARGIN := 12.0
## The result text never gets less room than this (it scrolls inside).
const RESULT_MIN_TEXT := 60.0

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

# 3D (rendered at 320x180 and scaled up 4x for a pixel-art look)
var _view: SubViewport
var _camera: Camera3D
var _opp_sprite: Sprite3D
var _dealer_root: Sprite3D
## 3D models replace the portraits where one exists (see MODELS). Null otherwise.
var _opp_body: Node3D
var _opp_model: Node3D
var _opp_height := 1.9
var _opp_tint := Color.WHITE
var _opp_materials: Array[StandardMaterial3D] = []
var _pose_target := Vector3.ZERO
var _pose_now := Vector3.ZERO
var _pose_shake := 0.0
## Shaking is a single short burst when an angry or scared pose starts, never a loop.
const SHAKE_BURST := 0.5
var _shake_left := 0.0
var _pose_expr := ""
var _dealer_model: Node3D
## Rigged models (tools/model_shrink/rig.gd): expressions move bones instead of the whole body.
var _opp_skeleton: Skeleton3D
var _bone_target := {}
var _bone_now := {}
var _soft_bones := {}
var _jiggle := [0.0, 0.0]
var _jiggle_vel := [0.0, 0.0]
var _grimace_left := 0.0
var _flinch := 0.0
var _bone_speed := 10.0
var _dealer_skeleton: Skeleton3D
var _dealer_reach := 0.0
var _pot_mesh: Node3D
var _pot_x := POT_HOME.x
var _pot_z := POT_HOME.y
var _player_pile: Node3D
var _opp_pile: Node3D
var _env: Environment
var _lamp: OmniLight3D
var _lamp_parts: Array[Node3D] = []
var _candle_light: OmniLight3D
var _flames3d: Array[Node3D] = []
var _torch_lights: Array[OmniLight3D] = []
var _flickers: Array = []  # [Sprite3D, frames: Array[Texture2D], fps, phase]
var _eyes: Array = []  # [Sprite3D, blink timer, appears at mood]
var _vignette: TextureRect
var _mood := 0.0
var _time := 0.0
var _chip_mesh: CylinderMesh
var _chip_materials := {}
var _sfx_players := {}
var _portraits := {}
var _base_expression := "idle"
var _expression_lock := 0.0
var _blink_timer := 3.0

# Cards are drawn as crisp UI pieces over the 3D scene.
var _card_textures: Array[Texture2D] = []
var _card_back: Texture2D
var _board_rects: Array[TextureRect] = []
var _player_card_rects: Array[TextureRect] = []
var _opp_card_rects: Array[TextureRect] = []

# UI
var _ui: Control
var _skin := {}
var _opp_plate_label: Label
var _mood_label: Label
var _speech_label: Label
var _dealer_label: Label
var _hand_label: Label
## Hold'em-only UI that other games hide.
var _slots: Control
var _action_row: HBoxContainer
var _hands_row: HBoxContainer
## Speech boxes show only while someone talks, then fade after SPEECH_SECONDS.
var _dealer_box: PanelContainer
var _speech_box: PanelContainer
var _speech_fades := {}
var _my_chips_label: Label
var _pot_label: Label
var _turn_label: Label
var _notebook_panel: PanelContainer
var _notebook_label: Label
var _notebook_button: Button
var _fold_button: Button
var _call_button: Button
var _raise_button: Button
var _all_in_button: Button
var _raise_less: Button
var _raise_more: Button
var _raise_steps := 0
## Blinds for this floor (Game.blinds()).
var small_blind := 1
var big_blind := 2
## Companion skill buttons, by companion id, and what was used this hand.
var _companion_buttons := {}
var _companion_column: GridContainer
var _companion_bubble: PanelContainer
var _companion_bubble_label: Label
var _companion_bubble_tween: Tween
var _peeked := -1
var _whispered := false
## The mimic's stash, armed for this hand only.
var _stash_armed := false
## Armor companion at the hold'em table: a fold this hand gives back what was put in.
var _guard_armed := false
## Cerberus companion: already sniffed this hand.
var _smelled := false
var _result_panel: PanelContainer
var _result_title: Label
## Holds the result text so a long text scrolls instead of pushing the buttons off screen.
var _result_scroll: ScrollContainer
var _result_label: Label
var _result_mine: HBoxContainer
var _result_theirs: HBoxContainer
var _next_button: Button
var _leave_button: Button
## Stands up mid-match; hidden while the match-end result card is up.
var _get_up_button: Button
var _banner: Label
var _emote: Label
var _overlay: PanelContainer
var _overlay_title: Label
var _overlay_body: Label
var _overlay_next: Button
var _overlay_skip: Button
## Rules / tutorial card internals: the scrolling body, page buttons and the close button.
var _overlay_card: PanelContainer
var _overlay_scroll: ScrollContainer
var _overlay_prev: Button
var _overlay_close: Button
var _overlay_page_label: Label
## The rules text split into pages that fit the card (rules mode only).
var _rules_pages: Array[String] = []
var _rules_page := 0
var _rules_button: Button
var _last_banner := ""
# First-10-minutes pass (first10min.md ①-⑤).
## The monster's chips when the run began (Game.opponents[id].chips): 100% for the fear bands.
var _full_chips := 1
var _fear_band := "calm"
var _fear_rng := RandomNumberGenerator.new()
## The scripted first hold'em hand of a save: set deck, the monster bluffs one big raise.
var _scripted := false
var _scripted_raise_done := false
## Line just under the turn prompt: a one-time tip right before the player acts.
var _tip_label: Label
## Under the pot: what this hand puts at stake, as a share of the monster's chips.
var _stake_label: Label
## Hold'em only: the hand ranks card, next to the bet buttons.
var _ranks_button: Button
var _notebook_auto: Tween
var _tip_now := ""
## The dealer's 50% / 25% call from the last band check ("" when there was none).
var _milestone_call := ""
var _last_tell_cue_ms := -100000
## The first-read dealer line and when it was said, so a milestone call right after
## (same settle) keeps it instead of wiping it.
var _read_call := ""
var _read_call_ms := -100000
var _last_banner_color := Color.WHITE


func _ready() -> void:
	rng.randomize()
	opp = Game.opponent(Game.current_opponent_id)
	ai = OpponentAI.new(opp["personality"], opp["name"])
	player_stack = Game.soul_chips
	opp_stack = opp["chips"]
	_full_chips = maxi(int(Game.opponents.get(opp["id"], opp)["chips"]), 1)
	_fear_band = FearLines.band_for(opp_stack, _full_chips)
	_fear_rng.randomize()
	_apply_tell_clarity()
	var floor_blinds := Game.blinds()
	small_blind = floor_blinds[0]
	big_blind = floor_blinds[1]
	_build_world()
	_build_opponent()
	_build_dealer()
	_build_sfx()
	_build_ui()
	_say(ai.line_for("greet"))
	Game.play_music("table")
	Game.set_tension_layer(_tension_wanted())
	_update_notebook()
	_update_ui()
	if not Game.tutorial_done.get(_game_id(), false):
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
	_last_banner = ""
	_peeked = -1
	_whispered = false
	_stash_armed = false
	_guard_armed = false
	_smelled = false
	button = 1 - button
	_apply_tell_clarity()
	_scripted = Game.first_hand_scripted()
	_scripted_raise_done = false
	var deck := Holdem.FIRST_HAND_DECK.duplicate() if _scripted else Cards.new_deck(rng)
	if _scripted:
		# The player posts the big blind, so the monster acts first and gets its bluff in.
		button = 1
	player_hole = [deck[0], deck[1]]
	opp_hole = [deck[2], deck[3]]
	full_board = [deck[4], deck[5], deck[6], deck[7], deck[8]]
	board = []
	street = Holdem.Street.PREFLOP
	betting = BettingRound.new(player_stack, opp_stack, 0)
	betting.post_blinds(button, small_blind, big_blind)
	_recompute_equity()
	opp_plan = OpponentAI.Plan.BLUFF if _scripted else ai.make_plan(opp_equity)

	_pot_x = POT_HOME.x
	_pot_z = POT_HOME.y
	_reset_pose()
	_camera_reset()
	var small_name := _seat_name(button)
	var big_name := _seat_name(1 - button)
	_deal_say("블라인드 %s %d, %s %d. 카드 나갑니다." % [small_name, small_blind, big_name, big_blind])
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


func _on_player_action(action: int) -> void:
	if phase != Phase.BET or betting.finished or betting.actor != 0:
		return
	_play("tick")
	var amount := 0
	if action == BettingRound.Action.RAISE:
		amount = _player_raise_size()
	if (action == BettingRound.Action.RAISE or action == BettingRound.Action.ALL_IN) and player_equity < WEAK_HAND_EQUITY:
		player_raised_weak = true
	if action == BettingRound.Action.ALL_IN or (action == BettingRound.Action.RAISE and _is_big_raise(amount)):
		_hush(FearLines.pick(opp["id"], _fear_band, _fear_rng))
	_tip_now = ""
	betting.apply(action, amount)
	_raise_steps = 0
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
	if _scripted and not _scripted_raise_done and betting.can_raise(1):
		# The set first hand: one big bluff raise, about the size of the pot.
		_scripted_raise_done = true
		decision = {"action": BettingRound.Action.RAISE, "amount": clampi(betting.pot(), big_blind, betting.max_raise(1))}
	elif _scripted and _scripted_raise_done and opp_plan == OpponentAI.Plan.BLUFF:
		# Called or re-raised after the bluff: it stops putting chips in.
		opp_plan = OpponentAI.Plan.WEAK
		decision = ai.decide(opp_plan, opp_equity, to_call, betting.pot(), betting.can_raise(1), betting.max_raise(1), Game.bluff_reputation())
	var action: int = decision["action"]
	var pushes_all: bool = action == BettingRound.Action.ALL_IN or (action != BettingRound.Action.FOLD and _monster_pays(action, int(decision["amount"])) >= betting.stacks[1])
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
	if pushes_all and betting.stacks[1] > 0:
		_monster_last_allin()
	elif action == BettingRound.Action.RAISE and _is_big_raise(int(decision["amount"])):
		_hush()
	betting.apply(action, decision["amount"])
	_after_action(1)
	if betting.finished:
		_after_betting()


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
	# The set first hand: after its one big bluff the monster gives up (checks, folds to a bet).
	if _scripted:
		opp_plan = OpponentAI.Plan.BLUFF if not _scripted_raise_done else OpponentAI.Plan.WEAK
	else:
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
	if winner == 1:
		var saved := _mimic_stash()
		if saved > 0:
			lines.append("미믹 동료가 상자 속 비상금 칩 %d개를 꺼내 줬다!" % saved)
	elif winner == 0 and showdown:
		Game.add_infamy(1)
		lines.append("악명 +1")
	if winner != 1 and _stash_armed:
		_stash_armed = false
		lines.append("이겨서 미믹의 비상금은 그냥 날아갔다.")
	if _guard_armed:
		_guard_armed = false
		var back := mini(_stack_at_hand_start - player_stack, opp_stack) if betting.folded == 0 else 0
		if back > 0:
			player_stack += back
			opp_stack -= back
			_companion_say("armor", "철컹. 물러서는 길은 내가 막았다. %d개 돌려받아라." % back)
			lines.append("갑옷 동료가 엄호해서 건 칩 %d개를 돌려받았다." % back)
		else:
			lines.append("갑옷 동료의 엄호는 쓸 일이 없었다.")
	Game.soul_chips = player_stack
	Game.count_hand(_game_id())
	phase = Phase.RESULT
	_update_ui()

	var net := player_stack - _stack_at_hand_start
	if winner == 0:
		_play("win")
		_show_banner(("상대 포기! +%d" if not showdown else "승리 +%d") % net, COLOR_GOLD)
		_say(ai.line_for("lose"))
		_emote_show("으윽", COLOR_RED)
		_monster_hurt()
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
		_notebook_confirm(tells_this_hand[0][0], int(tells_this_hand[0][1]))

	var tilt_line := _update_tilt(winner, pot)
	if tilt_line != "":
		lines.append(tilt_line)
	# After the tilt call, so the dealer's first-read line is the one left showing.
	var read_line := _check_read(_holdem_read_right(winner))
	if read_line != "":
		lines.append(read_line)
	_check_fear_band()

	var text := "\n".join(lines)
	await _after_hand(text)


## After a hand that did not end the match: keep the banner, then deal the next hand.
## The result card is reserved for a win (the opponent is broke) or a loss (the player is).
func _after_hand(text: String) -> void:
	if opp_stack <= 0 or player_stack <= 0:
		_end_match(text)
		return
	_update_ui()
	await get_tree().create_timer(1.6).timeout
	if not is_inside_tree() or _result_panel.visible:
		return
	if player_stack <= 0 or opp_stack <= 0:
		_end_match(text)
		return
	_start_hand()


func _end_match(prefix: String = "") -> void:
	hand_over = true
	phase = Phase.RESULT
	_update_ui()
	var text := prefix
	if text != "":
		text += "\n\n"
	if opp_stack <= 0:
		Game.mark_defeated(opp["id"])
		var before := player_stack
		var bounty := Game.claim_bounty(opp["id"])
		player_stack = Game.soul_chips
		_say(ai.line_for("lose"))
		_deal_say("%s의 칩이 바닥났습니다. 현상금 %d을(를) 드립니다." % [opp["name"], bounty])
		_show_banner("완승!", COLOR_GOLD)
		Game.set_tension_layer(false)
		Game.play_sting(true)
		_count_up_chips(before, player_stack)
		var skill: Dictionary = Game.companion_skill(opp["id"], _game_id())
		text += "%s의 칩을 모두 땄다!  현상금 +%d  ·  악명 +%d\n%s이(가) 동료가 되었다 · %s: %s" % [
			opp["name"], bounty, 3 * Game.floor_number, opp["name"], skill["skill"], skill["desc"]]
		_show_result(text, false)
	elif Game.try_revive():
		player_stack = Game.soul_chips
		_show_banner("질긴 영혼!", COLOR_GOLD)
		_deal_say("…버티시는군요. 계속하시죠.")
		text += "영혼 칩이 바닥났지만 질긴 영혼이 버텼다! 칩 %d개로 다시 일어선다." % player_stack
		_update_ui()
		_show_result(text, true)
	else:
		_deal_say("영혼 칩이 바닥났습니다…")
		Game.set_tension_layer(false)
		Game.play_sting(false)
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
	return _current_raise()


func _show_tell() -> void:
	var tell := ai.tell_for(opp_plan)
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


# ---------------------------------------------------------------- first ten minutes

## Floor 1: the monster's habit is unmistakable for its first 3 hands, then eases back to
## its usual odds over the next 5 (first10min.md ③a). Other floors: the usual odds.
func _apply_tell_clarity() -> void:
	if Game.floor_number != 1:
		ai.tell_clarity = 0.0
		return
	var seen := int(Game.hands_vs.get(opp["id"], 0))
	ai.tell_clarity = 1.0 if seen < 3 else clampf(1.0 - float(seen - 2) / 5.0, 0.0, 1.0)


## Chips the monster would put in with this action (hold'em).
func _monster_pays(action: int, amount: int) -> int:
	if action == BettingRound.Action.CALL:
		return betting.to_call(1)
	if action == BettingRound.Action.RAISE:
		return betting.to_call(1) + clampi(amount, 1, betting.max_raise(1))
	return 0


func _is_big_raise(amount: int) -> bool:
	if betting == null:
		return false
	var smaller := maxi(mini(betting.stacks[0], betting.stacks[1]), 1)
	return float(amount) / float(smaller) >= HUSH_RAISE_SHARE


## Tension music (floors 1-4 overlay, see Game.set_tension_layer): the monster is under 25%
## of the chips it sat down with.
func _tension_wanted() -> bool:
	return opp_stack > 0 and _full_chips > 0 and FearLines.band_for(opp_stack, _full_chips) == "terrified"


## Right before the monster pushes in its last chips: one last_allin line and the hush.
func _monster_last_allin() -> void:
	_hush(FearLines.last_allin_line(opp["id"], _fear_rng))


## The all-in moment (first10min.md ④): music drops away for a beat, the camera leans in,
## and the monster says one line. No overlay, no extra text.
func _hush(line: String = "") -> void:
	Game.hush_music(0.8)
	_play_cue("allin_hush")
	var tween := create_tween()
	tween.tween_property(_camera, "fov", BASE_FOV - 5.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.45)
	tween.tween_property(_camera, "fov", BASE_FOV, 0.4)
	if line != "":
		_say(line)


## After the pot is settled: when the monster's chips cross into a new band (calm / shaken /
## terrified), it says one line from monster_fear_lines.json. Going down a band is also the
## 50% / 25% milestone (first10min.md ⑤): the dealer calls it and the monster flinches.
func _check_fear_band() -> void:
	Game.set_tension_layer(_tension_wanted())
	if opp_stack <= 0:
		return
	var band := FearLines.band_for(opp_stack, _full_chips)
	if band == _fear_band:
		return
	_milestone_call = ""
	var down := FearLines.rank_of(band) > FearLines.rank_of(_fear_band)
	_fear_band = band
	var line := FearLines.pick(opp["id"], band, _fear_rng)
	if line != "":
		_say(line)
	if down:
		_play_cue("milestone_50" if band == "shaken" else "milestone_25")
		# Owner decision: each milestone (50%, 25%) also pushes its anger up one step.
		var before := ai.tilt
		ai.add_tilt(1)
		_update_tilt_visual()
		_express("worried", 1.8)
		_monster_hurt(1.3)
		_milestone_call = "%s의 칩, %s 아래로 내려갔습니다." % [opp["name"], "절반" if band == "shaken" else "4분의 1"]
		if ai.tilt > before:
			_emote_show("열받음!", COLOR_RED)
			_milestone_call += " 분노 %d/%d." % [ai.tilt, OpponentAI.MAX_TILT]
		if _read_call != "" and Time.get_ticks_msec() - _read_call_ms < 1500:
			_deal_say(_read_call + "\n" + _milestone_call)
		else:
			_deal_say(_milestone_call)


## The first right read of the run: +2 infamy at once, and (once per save) the altar hint.
## Returns a line for the result text, or "".
func _check_read(read_right: bool) -> String:
	if not read_right:
		return ""
	var paid := Game.reward_first_read()
	if paid <= 0:
		return ""
	var hint := Game.take_altar_hint()
	_read_call = "버릇을 읽으셨군요. 악명 +%d." % paid + (" 악명은 1층 입구 제단에서 영구 강화로 바꿉니다." if hint else "")
	_read_call_ms = Time.get_ticks_msec()
	_deal_say(_read_call)
	_play_cue("read_success")
	return "버릇을 읽었다! 악명 +%d" % paid


## Hold'em read: its habit showed, the habit told the truth, and the player acted on it:
## won against a bluff tell, or folded to a strength tell.
func _holdem_read_right(winner: int) -> bool:
	if tells_this_hand.is_empty():
		return false
	var means: int = ai.profile()["tell_means"]
	if int(tells_this_hand[0][1]) != means:
		return false
	if means == OpponentAI.Plan.BLUFF:
		return winner == 0
	return betting.folded == 0


## Right after a showdown with a habit seen: the notebook drops open for a few seconds with
## the habit and what it turned out to mean, as one plain line on top.
func _notebook_confirm(tell: String, truth: int) -> void:
	var meaning := "허세" if truth == OpponentAI.Plan.BLUFF else ("센 패" if truth == OpponentAI.Plan.STRONG else "보통 패")
	var short_name := String(opp["name"]).split(" ")[0]
	var confirm := "방금 확인 · %s: %s = %s" % [short_name, OpponentAI.tell_short(tell), meaning]
	_update_notebook()
	_notebook_label.text = confirm + "\n\n" + _notebook_label.text
	if _notebook_auto and _notebook_auto.is_valid():
		_notebook_auto.kill()
	# Opens once the result banner and the monster's emote are gone, so nothing stacks up.
	_notebook_auto = create_tween()
	_notebook_auto.tween_interval(NOTEBOOK_CONFIRM_DELAY)
	_notebook_auto.tween_callback(func() -> void:
		if _result_panel.visible:
			return
		_notebook_panel.visible = true
		_emote.visible = false
		_play_cue("notebook_open")
		_notebook_panel.move_to_front())
	_notebook_auto.tween_interval(3.5)
	_notebook_auto.tween_callback(func() -> void:
		_notebook_panel.visible = false
		_update_notebook())


## Chips this hand can cost (or win) the player if it goes to the end: hold'em, what the
## player has in once they call.
func _at_stake() -> int:
	if betting == null or phase == Phase.RESULT or phase == Phase.TUTORIAL:
		return 0
	return ceili((betting.pot() + betting.to_call(0)) / 2.0)


## "걸린 칩 4 · 고블린 칩의 17%" under the pot while a hand is live.
func _update_stake_label() -> void:
	if not _stake_label:
		return
	var at := _at_stake()
	var live := phase == Phase.BET or phase == Phase.DEALING or phase == Phase.SHOWDOWN
	if at <= 0 or not live or opp_stack <= 0:
		_stake_label.text = ""
		return
	var short_name := String(opp["name"]).split(" ")[0]
	_stake_label.text = "걸린 칩 %d · %s 칩의 %d%%" % [at, short_name, roundi(100.0 * at / float(opp_stack))]
	_place_stake_label()


## Owner decision: the stake line sits up on the pot label's line (to its right), clear of
## the 3D pot chips below it. With no pot text yet it takes the pot label's spot.
func _place_stake_label() -> void:
	var pot_mid := _pot_label.position.y + _pot_label.size.y * 0.5
	var font := _stake_label.get_theme_font("font")
	var font_size := _stake_label.get_theme_font_size("font_size")
	var width := ceilf(font.get_string_size(_stake_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x) + 16.0
	_stake_label.size = Vector2(width, 24)
	if _pot_label.text == "":
		_stake_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_stake_label.position = Vector2(640.0 - width * 0.5, pot_mid - 12.0)
		return
	var pot_font := _pot_label.get_theme_font("font")
	var pot_w := pot_font.get_string_size(_pot_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _pot_label.get_theme_font_size("font_size")).x
	_stake_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_stake_label.position = Vector2(640.0 + pot_w * 0.5 + 10.0, pot_mid - 10.0)


## One-line tip right before an action, each shown once per save (first10min.md ②).
## Hold'em on floor 1; other games return "".
func _tip_for_turn() -> String:
	if Game.floor_number != 1 or _game_id() != "holdem":
		return ""
	var to_call := betting.to_call(0)
	var candidates := []
	if street == Holdem.Street.PREFLOP:
		candidates.append(["preflop", "팁 · 블라인드 %d/%d는 카드를 받기 전에 먼저 내는 칩이에요" % [small_blind, big_blind]])
	if street == Holdem.Street.FLOP:
		candidates.append(["flop", "팁 · 바닥에 3장. 내 2장과 합쳐 가장 좋은 5장이 내 패예요"])
	if not tells_this_hand.is_empty():
		candidates.append(["tell", "팁 · 방금 그 몸짓, 결판까지 가면 뜻이 수첩에 적혀요"])
	if to_call > 0:
		candidates.append(["facing", "팁 · 상대가 올렸어요. 따라가면 콜, 이번 판을 버리면 폴드"])
	if player_equity >= 0.65 and betting.can_raise(0):
		candidates.append(["raise", "팁 · 패가 크면 레이즈로 판을 키우세요"])
	for c in candidates:
		if Game.take_tip(c[0]):
			return c[1]
	return ""


func _update_tip(my_turn: bool) -> void:
	if not _tip_label:
		return
	if not my_turn:
		_tip_now = ""
	elif _tip_now == "":
		_tip_now = _tip_for_turn()
	_tip_label.text = _tip_now


## A habit gets a short lean-in of the camera (0.3 s) on top of its sound (first10min.md ③b).
func _tell_focus() -> void:
	var tween := create_tween()
	tween.tween_property(_camera, "fov", BASE_FOV - 4.0, 0.15).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_camera, "fov", BASE_FOV, 0.15).set_trans(Tween.TRANS_SINE)


# ---------------------------------------------------------------- hooks for other games
# Games that share this table (odd-even, blackjack, ...) extend this script and override these.

func _game_id() -> String:
	return GAME_ID


func _game_title() -> String:
	return "텍사스 홀덤 · 블라인드 %d/%d" % [small_blind, big_blind]


func _tutorial_pages() -> Array:
	return TUTORIAL_PAGES.duplicate(true)


func _rules_pages_full() -> Array:
	var pages := RULES_PAGES.duplicate(true)
	pages[3][1] = String(pages[3][1]) % [small_blind, big_blind, small_blind]
	return pages


func _rules_title() -> String:
	return "족보와 규칙"


func _rules_text() -> String:
	var full := _rules_pages_full()
	return HAND_RANKS_TEXT + "\n\n" + String(full[3][1]) + "\n\n" + String(full[4][1]) + "\n\n" + String(full[5][1])


## Chips in the middle of the table right now.
func _pot_amount() -> int:
	return betting.pot() if betting and phase != Phase.RESULT else 0


func _show_tutorial() -> void:
	phase = Phase.TUTORIAL
	_tutorial_page = 0
	_rules_only = false
	_update_ui()
	_deal_say("처음이시군요. 규칙부터 알려 드리죠.")
	_render_tutorial_page()
	_overlay.visible = true


func _render_tutorial_page() -> void:
	var pages := _tutorial_pages()
	var page: Array = pages[_tutorial_page]
	_overlay_title.text = "딜러의 설명 %d/%d · %s" % [_tutorial_page + 1, pages.size(), page[0]]
	_set_overlay_body(page[1])
	_overlay_next.text = "시작하기" if _tutorial_page == pages.size() - 1 else "다음 ▶"
	_overlay_skip.visible = _tutorial_page < pages.size() - 1
	_overlay_prev.visible = _tutorial_page > 0
	_overlay_close.visible = false
	_overlay_page_label.visible = false


func _on_overlay_next() -> void:
	_play("tick")
	if _rules_only:
		if _rules_page < _rules_pages.size() - 1:
			_rules_page += 1
			_render_rules_page()
		else:
			_close_overlay()
		return
	if _tutorial_page < _tutorial_pages().size() - 1:
		_tutorial_page += 1
		_render_tutorial_page()
	else:
		_finish_tutorial()


func _on_overlay_prev() -> void:
	_play("tick")
	if _rules_only:
		_rules_page = maxi(_rules_page - 1, 0)
		_render_rules_page()
	else:
		_tutorial_page = maxi(_tutorial_page - 1, 0)
		_render_tutorial_page()


func _finish_tutorial() -> void:
	_overlay.visible = false
	Game.tutorial_done[_game_id()] = true
	_start_hand()


func _close_overlay() -> void:
	if not _rules_only:
		return
	_overlay.visible = false


func _on_rules_pressed() -> void:
	_play("tick")
	if phase == Phase.TUTORIAL:
		return
	_rules_only = true
	_rules_pages = _paginate(_rules_text())
	_rules_page = 0
	_render_rules_page()
	_overlay.visible = true


func _render_rules_page() -> void:
	var count := _rules_pages.size()
	_overlay_title.text = _rules_title()
	_set_overlay_body(_rules_pages[_rules_page])
	_overlay_page_label.text = "%d / %d" % [_rules_page + 1, count]
	_overlay_page_label.visible = count > 1
	_overlay_prev.visible = _rules_page > 0
	_overlay_next.visible = true
	_overlay_next.text = "다음 ▶" if _rules_page < count - 1 else "닫기"
	_overlay_skip.visible = false
	_overlay_close.visible = _rules_page < count - 1


func _set_overlay_body(text: String) -> void:
	_overlay_body.text = text
	_overlay_scroll.scroll_vertical = 0


## Splits long rules text into pages at blank lines so each page fits the card without
## scrolling (a single section taller than the card still scrolls inside its page).
func _paginate(text: String) -> Array[String]:
	var pages: Array[String] = []
	var current := ""
	for section in text.split("\n\n"):
		var candidate := section if current == "" else current + "\n\n" + section
		if current != "" and _text_height(candidate) > OVERLAY_BODY_SIZE.y:
			pages.append(current)
			current = section
		else:
			current = candidate
	if current != "" or pages.is_empty():
		pages.append(current)
	return pages


func _text_height(text: String) -> float:
	var font: Font = UI_FONT
	var size := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, OVERLAY_BODY_SIZE.x - 16, OVERLAY_BODY_FONT)
	return size.y


# ---------------------------------------------------------------- 3D scene (pixel-art render)

func _build_world() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	var container := SubViewportContainer.new()
	container.stretch = true
	container.stretch_shrink = 4
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(container)
	_view = SubViewport.new()
	_view.size = Vector2i(320, 180)
	_view.msaa_3d = Viewport.MSAA_DISABLED
	container.add_child(_view)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.06, 0.045, 0.07)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.36, 0.5)
	env.ambient_light_energy = 0.55
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_view.add_child(world_env)

	var cold: bool = Game.floor_data()["cold"]
	var suffix := "_cold" if cold else ""
	_env = env
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.04, 0.08) if not cold else Color(0.03, 0.05, 0.09)
	env.fog_density = 0.09
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.1

	# The hanging lamp over the table swings a little, so every shadow breathes.
	_lamp = OmniLight3D.new()
	_lamp.position = Vector3(0, 2.4, -0.4)
	_lamp.light_color = LAMP_WARM
	_lamp.light_energy = 2.4
	_lamp.omni_range = 4.5
	_lamp.shadow_enabled = true
	_view.add_child(_lamp)
	var shade := CylinderMesh.new()
	shade.top_radius = 0.08
	shade.bottom_radius = 0.32
	shade.height = 0.22
	_lamp_parts.append(_mesh(shade, Color(0.2, 0.32, 0.22), Vector3(0, 2.55, -0.4)))
	_lamp_parts.append(_mesh(_sphere(0.08), Color(1.0, 0.88, 0.6), Vector3(0, 2.42, -0.4), true))
	# A faint cone of light under the lamp, with dust drifting through it.
	var cone := CylinderMesh.new()
	cone.top_radius = 0.14
	cone.bottom_radius = 1.2
	cone.height = 1.6
	cone.radial_segments = 24
	cone.cap_top = false
	cone.cap_bottom = false
	var beam := MeshInstance3D.new()
	beam.mesh = cone
	beam.scale = Vector3(1, 1, 0.72)
	beam.position = Vector3(0, 2.42 - 0.8, -0.4)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.material_override = _glow_material(Color(1.0, 0.86, 0.6, 0.045))
	_lamp_parts.append(beam)
	for part in _lamp_parts:
		_view.add_child(part)
	_view.add_child(_dust())

	# Room: brick back wall and stone floor, with the same textures as the 2D floor.
	var wall := PlaneMesh.new()
	wall.size = Vector2(9, 4.5)
	var wall_node := _textured(wall, "wall" + suffix, Vector3(4.5, 4.5, 1), Vector3(0, 2.0, -3.0))
	wall_node.rotation.x = PI * 0.5
	_view.add_child(wall_node)
	var ground := PlaneMesh.new()
	ground.size = Vector2(10, 8)
	_view.add_child(_textured(ground, "stone" + suffix, Vector3(6, 5, 1), Vector3(0, 0, -0.5)))
	var rug := PlaneMesh.new()
	rug.size = Vector2(3.6, 2.4)
	_view.add_child(_textured(rug, "rug" + suffix, Vector3(1, 1, 1), Vector3(0, 0.01, -0.35)))
	for side in [-1.0, 1.0]:
		var pillar := BoxMesh.new()
		pillar.size = Vector3(0.5, 3.4, 0.5)
		_view.add_child(_textured(pillar, "stone" + suffix, Vector3(1, 3, 1), Vector3(side * 2.75, 1.7, -2.45)))
		var plinth := BoxMesh.new()
		plinth.size = Vector3(0.64, 0.16, 0.64)
		_view.add_child(_textured(plinth, "stone" + suffix, Vector3(1, 0.3, 1), Vector3(side * 2.75, 0.08, -2.45)))
		_view.add_child(_prop_sprite("banner" + suffix, 0.021, Vector3(side * 1.08, 1.98, -2.97)))
		var torch := _prop_sprite("torch" + suffix + "_0", 0.02, Vector3(side * 2.05, 1.95, -2.95))
		_view.add_child(torch)
		_flickers.append([torch, _frames("torch" + suffix + "_", 3), 7.0, randf() * 3.0])
	for i in 2:
		var glow := OmniLight3D.new()
		glow.position = Vector3(-2.05 if i == 0 else 2.05, 2.1, -2.7)
		glow.light_color = Color(0.4, 0.65, 1.0) if cold else Color(1.0, 0.55, 0.3)
		glow.light_energy = 1.4
		glow.omni_range = 3.0
		_view.add_child(glow)
		_torch_lights.append(glow)
	# Spectators: eyes in the dark that multiply as the stakes rise.
	var eye_spots := [[Vector3(-2.25, 0.62, -2.6), 0.0], [Vector3(2.35, 0.95, -2.75), 0.15], [Vector3(-2.6, 1.35, -2.8), 0.35], [Vector3(1.75, 0.5, -2.85), 0.5], [Vector3(-1.85, 1.0, -2.9), 0.65], [Vector3(2.62, 1.45, -2.7), 0.8]]
	for spot in eye_spots:
		var eye := _prop_sprite("eyes_red" if spot[1] >= 0.5 else "eyes", 0.018, spot[0])
		eye.modulate.a = 0.0
		_view.add_child(eye)
		_eyes.append([eye, randf_range(1.0, 4.0), spot[1]])

	_camera = Camera3D.new()
	_camera.position = Vector3(0, 1.62, 1.6)
	_camera.fov = BASE_FOV
	_view.add_child(_camera)
	_camera.look_at(Vector3(0, 1.0, -0.75))
	_camera.current = true

	# Oval card table: wooden skirt with brass studs, padded leather rail, printed felt.
	var skirt := CylinderMesh.new()
	skirt.top_radius = 1.34
	skirt.bottom_radius = 1.24
	skirt.height = 0.16
	skirt.radial_segments = 48
	var skirt_node := _textured(skirt, "wood", Vector3(8, 1, 1), Vector3(0, 0.75, -0.35))
	skirt_node.scale = Vector3(1, 1, 0.68)
	_view.add_child(skirt_node)
	var felt := PlaneMesh.new()
	felt.size = Vector2(2.4, 1.632)
	var felt_node := _textured(felt, "felt_top", Vector3(1, 1, 1), Vector3(0, TABLE_Y, -0.35))
	(felt_node.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	(felt_node.material_override as StandardMaterial3D).texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_view.add_child(felt_node)
	var rail := TorusMesh.new()
	rail.inner_radius = 1.14
	rail.outer_radius = 1.34
	rail.rings = 48
	rail.ring_segments = 10
	var rail_node := _mesh(rail, Color(0.27, 0.075, 0.085), Vector3(0, TABLE_Y + 0.02, -0.35))
	rail_node.scale = Vector3(1, 0.5, 0.68)
	(rail_node.material_override as StandardMaterial3D).roughness = 0.38
	(rail_node.material_override as StandardMaterial3D).metallic_specular = 0.7
	_view.add_child(rail_node)
	for i in 30:
		var angle := TAU * i / 30.0
		var stud := _mesh(_sphere(0.022), Color(0.85, 0.64, 0.28), Vector3(cos(angle) * 1.33, 0.76, -0.35 + sin(angle) * 1.33 * 0.68))
		(stud.material_override as StandardMaterial3D).roughness = 0.25
		_view.add_child(stud)
	var leg := CylinderMesh.new()
	leg.top_radius = 0.16
	leg.bottom_radius = 0.34
	leg.height = 0.7
	_view.add_child(_textured(leg, "wood", Vector3(2, 1, 1), Vector3(0, 0.35, -0.35)))

	# On the table, modelled in 3D: a brass dish of candles by the monster.
	_candle_light = OmniLight3D.new()
	_candle_light.position = Vector3(1.0, TABLE_Y + 0.32, -0.28)
	_candle_light.light_color = Color(1.0, 0.7, 0.4)
	_candle_light.light_energy = 1.0
	_candle_light.omni_range = 1.6
	_view.add_child(_candle_light)
	_view.add_child(Props3D.candle_dish(Vector3(1.0, TABLE_Y, -0.36), _flames3d))

	_chip_mesh = CylinderMesh.new()
	_chip_mesh.top_radius = 0.033
	_chip_mesh.bottom_radius = 0.033
	_chip_mesh.height = CHIP_H
	_chip_mesh.radial_segments = 12
	_chip_mesh.rings = 1
	_pot_mesh = Node3D.new()
	_view.add_child(_pot_mesh)
	_player_pile = Node3D.new()
	_view.add_child(_player_pile)
	_opp_pile = Node3D.new()
	_view.add_child(_opp_pile)

	_vignette = TextureRect.new()
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0, 0, 0, 0))
	gradient.set_color(1, Color(0.02, 0.0, 0.02, 0.85))
	gradient.add_point(0.55, Color(0, 0, 0, 0))
	var vignette_texture := GradientTexture2D.new()
	vignette_texture.gradient = gradient
	vignette_texture.fill = GradientTexture2D.FILL_RADIAL
	vignette_texture.fill_from = Vector2(0.5, 0.5)
	vignette_texture.fill_to = Vector2(1.08, 1.08)
	_vignette.texture = vignette_texture
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette.modulate.a = 0.6
	layer.add_child(_vignette)


func _prop_sprite(texture_name: String, pixel_size: float, at: Vector3) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = load(TABLE_ART + texture_name + ".png")
	sprite.pixel_size = pixel_size
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = false
	sprite.position = at
	return sprite


func _frames(prefix: String, count: int) -> Array[Texture2D]:
	var frames: Array[Texture2D] = []
	for i in count:
		frames.append(load(TABLE_ART + "%s%d.png" % [prefix, i]))
	return frames


func _glow_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	return material


func _dust() -> CPUParticles3D:
	var dust := CPUParticles3D.new()
	dust.amount = 36
	dust.lifetime = 9.0
	dust.preprocess = 9.0
	dust.position = Vector3(0, 1.55, -0.45)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(0.9, 0.55, 0.5)
	dust.direction = Vector3(0, 1, 0)
	dust.spread = 180.0
	dust.initial_velocity_min = 0.01
	dust.initial_velocity_max = 0.04
	dust.gravity = Vector3(0, -0.006, 0)
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.3, Color(1, 0.92, 0.75, 0.55))
	fade.add_point(0.7, Color(1, 0.92, 0.75, 0.55))
	dust.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2(0.016, 0.016)
	var material := _glow_material(Color(1, 1, 1, 1))
	material.vertex_color_use_as_albedo = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = material
	dust.mesh = quad
	return dust


func _build_opponent() -> void:
	var prefix: String = opp["art"]
	var model_key: String = opp.get("model", prefix)
	for expr in ["idle", "blink", "look", "smug", "angry", "worried", "tap"]:
		_portraits[expr] = load(TABLE_ART + "%s_%s.png" % [prefix, expr])
	_opp_sprite = Sprite3D.new()
	_opp_sprite.texture = _portraits["idle"]
	_opp_sprite.pixel_size = 0.0175
	_opp_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_opp_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_opp_sprite.shaded = false
	_opp_sprite.modulate = Color(1.0, 0.94, 0.88)
	_opp_sprite.position = Vector3(0, 1.36, -1.3)
	_view.add_child(_opp_sprite)
	if MODELS.has(model_key):
		_opp_sprite.visible = false
		# A soft cool light from the player's side, so faces read under the warm lamp.
		var fill := OmniLight3D.new()
		fill.position = Vector3(-0.5, 1.7, 0.4)
		fill.light_color = Color(0.72, 0.82, 1.0)
		fill.light_energy = 0.8
		fill.omni_range = 3.6
		_view.add_child(fill)
		_opp_body = Node3D.new()
		var tuning: Dictionary = MODEL_TUNING.get(model_key, {})
		_opp_body.position = Vector3(0, 0.3 + float(tuning.get("lift", 0.0)), -1.5)
		_opp_tint = tuning.get("tint", Color.WHITE)
		_view.add_child(_opp_body)
		_opp_model = _load_model(model_key, MODEL_HEIGHT)
		_opp_body.add_child(_opp_model)
		_opp_height = MODEL_HEIGHT + _opp_body.position.y
		var skeletons := _opp_model.find_children("*", "Skeleton3D", true, false)
		if not skeletons.is_empty():
			_opp_skeleton = skeletons[0]
			for bone in SOFT_BONES:
				var index := _opp_skeleton.find_bone(bone)
				if index >= 0:
					_soft_bones[bone] = index
			_set_pose("idle")
			_bone_now = _bone_target.duplicate()
		for mesh in _opp_model.find_children("*", "MeshInstance3D", true, false):
			for surface in (mesh as MeshInstance3D).mesh.get_surface_count():
				var material := (mesh as MeshInstance3D).mesh.surface_get_material(surface)
				if material is StandardMaterial3D:
					var own := (material as StandardMaterial3D).duplicate() as StandardMaterial3D
					own.roughness = 0.95
					own.metallic_specular = 0.15
					own.albedo_color = _opp_tint
					(mesh as MeshInstance3D).set_surface_override_material(surface, own)
					_opp_materials.append(own)


## Loads a model scaled so it stands `height` metres tall with its feet at the origin.
func _load_model(key: String, height: float) -> Node3D:
	var model := (load(MODELS[key]) as PackedScene).instantiate() as Node3D
	var box := AABB()
	var first := true
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		var local := (mesh as MeshInstance3D).get_aabb()
		box = local if first else box.merge(local)
		first = false
	var size := height / maxf(box.size.y, 0.01)
	model.scale = Vector3.ONE * size
	model.position.y = -box.position.y * size
	return model


func _set_pose(expr: String, burst: bool = true) -> void:
	if not _opp_model or not POSES.has(expr):
		return
	# A new trembling pose starts one short shake burst; holding or returning to it does not.
	if expr != _pose_expr and burst and float(POSES[expr][1]) > 0.0:
		_pose_shake = POSES[expr][1]
		_shake_left = SHAKE_BURST
	_pose_expr = expr
	if not _opp_skeleton:
		_pose_target = POSES[expr][0]
		return
	# Rigged: the body barely leans; arms, head and spine do the acting.
	_pose_target = POSES[expr][0] * 0.1
	_bone_target = {"spine": Vector3.ZERO, "head": Vector3.ZERO}
	var rest: Dictionary = ART_REST.get(opp["art"], REST_POSE)
	for bone in rest:
		_bone_target[bone] = rest[bone]
	var by_art: Dictionary = ART_POSES.get(opp["art"], {})
	var extra: Dictionary = by_art.get(expr, BONE_POSES.get(expr, {}))
	for bone in extra:
		_bone_target[bone] = extra[bone]
	_bone_speed = 22.0 if expr in ["tap", "lid", "giggle"] else 9.0


func _pose_bones(skeleton: Skeleton3D, pose: Dictionary) -> void:
	for bone in pose:
		var index := skeleton.find_bone(bone)
		if index >= 0:
			var degrees: Vector3 = pose[bone]
			skeleton.set_bone_pose_rotation(index, Quaternion.from_euler(degrees * (PI / 180.0)))


func _build_dealer() -> void:
	_dealer_root = Sprite3D.new()
	_dealer_root.texture = load(TABLE_ART + "dealer_idle.png")
	_dealer_root.pixel_size = 0.0165
	_dealer_root.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_dealer_root.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_dealer_root.shaded = false
	_dealer_root.modulate = Color(0.95, 0.9, 0.86)
	_dealer_root.position = Vector3(-1.62, 1.34, -1.2)
	_view.add_child(_dealer_root)
	if MODELS.has("dealer"):
		_dealer_root.visible = false
		var stand := Node3D.new()
		stand.position = Vector3(-1.62, 0.34, -1.5)
		stand.rotation_degrees.y = 28.0
		_view.add_child(stand)
		_dealer_model = _load_model("dealer", 1.3)
		stand.add_child(_dealer_model)
		var dealer_bones := _dealer_model.find_children("*", "Skeleton3D", true, false)
		if not dealer_bones.is_empty():
			_dealer_skeleton = dealer_bones[0]


func _build_sfx() -> void:
	for key in SFX:
		_add_sfx_player(key, SFX[key])
	for cue in SFX_CUES:
		for ext in [".ogg", ".wav"]:
			var path: String = SFX_CUE_DIR + cue + ext
			if ResourceLoader.exists(path):
				var stream := load(path) as AudioStream
				if stream:
					var player := _add_sfx_player("cue_" + cue, stream)
					player.volume_db += float(SFX_CUES[cue]["volume"])
					player.max_polyphony = 2
					break


func _add_sfx_player(key: String, stream: AudioStream) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = -4.0
	add_child(player)
	_sfx_players[key] = player
	return player


func has_sfx_cue(cue: String) -> bool:
	return _sfx_players.has("cue_" + cue)


## Plays a sound designer cue, or its fallback temp sound when the file isn't in.
func _play_cue(cue: String) -> void:
	var player: AudioStreamPlayer = _sfx_players.get("cue_" + cue)
	if player:
		player.play()
		return
	var fallback: String = SFX_CUES.get(cue, {}).get("fallback", "")
	if fallback != "":
		_play(fallback)


## Habit sounds: with tell_caught.ogg in, it plays once as the camera pushes in; otherwise the
## old temp clicks (knock / flip / tick) repeat with the motion as before.
func _tell_sound(fallback: String) -> void:
	if not has_sfx_cue("tell_caught"):
		if fallback != "":
			_play(fallback)
		return
	var now := Time.get_ticks_msec()
	if now - _last_tell_cue_ms > 900:
		_last_tell_cue_ms = now
		_play_cue("tell_caught")


func _play(key: String) -> void:
	var player: AudioStreamPlayer = _sfx_players.get(key)
	if player:
		player.play()


func _process(delta: float) -> void:
	if not _opp_sprite:
		return
	_animate_world(delta)
	if _expression_lock > 0.0:
		_expression_lock -= delta
		if _expression_lock <= 0.0:
			_opp_sprite.texture = _portraits[_base_expression]
			_set_pose(_base_expression, false)
		return
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_opp_sprite.texture = _portraits["blink"]
		_expression_lock = 0.13
		_blink_timer = randf_range(2.2, 4.0)


## Flames, the swinging lamp, breathing monster and a room that darkens as the pot grows.
func _animate_world(delta: float) -> void:
	_time += delta
	_mood = move_toward(_mood, _stakes(), delta * 0.6)
	for flicker in _flickers:
		var frames: Array = flicker[1]
		flicker[0].texture = frames[int(_time * flicker[2] + flicker[3]) % frames.size()]
	var swing := sin(_time * 0.7) * 0.05
	for part in _lamp_parts:
		part.position.x = swing
	_lamp.position.x = swing
	var jitter := sin(_time * 11.0) * 0.5 + sin(_time * 17.3) * 0.5
	_lamp.light_color = LAMP_WARM.lerp(LAMP_HOT, _mood * 0.7)
	_lamp.light_energy = lerpf(2.4, 2.0, _mood) + jitter * 0.04
	_candle_light.light_energy = 1.0 + jitter * 0.18
	Props3D.flicker(_flames3d, _time)
	for torch in _torch_lights:
		torch.light_energy = 1.4 + sin(_time * 9.0 + torch.position.x) * 0.15
	_env.ambient_light_energy = lerpf(0.55, 0.28, _mood)
	_vignette.modulate.a = lerpf(0.6, 1.0, _mood)
	_opp_sprite.scale = Vector3(1.0, 1.0 + sin(_time * 2.1) * 0.012, 1.0)
	_shake_left = maxf(0.0, _shake_left - delta)
	var shake_now := _pose_shake * minf(1.0, _shake_left / (SHAKE_BURST * 0.4))
	if _opp_model:
		_pose_now = _pose_now.lerp(_pose_target, minf(1.0, delta * 9.0))
		var shake := sin(_time * 38.0) * shake_now * 3.0
		_opp_model.rotation_degrees = Vector3(
			_pose_now.x + sin(_time * 1.3) * 1.2,
			_pose_now.y + sin(_time * 0.55) * 4.0 + shake,
			_pose_now.z + sin(_time * 0.9) * 1.0)
		var breath := sin(_time * 2.1) * 0.015
		var base_scale := _opp_model.scale.x
		_opp_model.scale.y = base_scale * (1.0 + breath)
	if _opp_skeleton:
		var weight := minf(1.0, delta * _bone_speed)
		var live := {}
		for bone in _bone_target:
			var now: Vector3 = _bone_now.get(bone, Vector3.ZERO)
			now = now.lerp(_bone_target[bone], weight)
			_bone_now[bone] = now
			live[bone] = now
		# Breathing and a restless head, plus a tremble when angry or scared.
		var tremble := sin(_time * 34.0) * shake_now * 4.0
		live["spine"] = live.get("spine", Vector3.ZERO) + Vector3(sin(_time * 2.1) * 1.8, 0, 0)
		live["head"] = live.get("head", Vector3.ZERO) + Vector3(sin(_time * 1.3) * 2.0, sin(_time * 0.5) * 5.0, tremble)
		# A hit snaps the body back and tips the head away, then it settles.
		_flinch = move_toward(_flinch, 0.0, delta * 2.4)
		live["spine"] += Vector3(-10.0, 0, 0) * _flinch
		live["head"] += Vector3(-7.0, 0, 9.0) * _flinch
		_pose_bones(_opp_skeleton, live)
		_animate_soft(delta)
	if _dealer_model:
		_dealer_model.rotation_degrees.y = sin(_time * 0.4) * 3.0
	if _dealer_skeleton:
		var dealer_pose := {"head": Vector3(sin(_time * 0.7) * 3.0, sin(_time * 0.35) * 8.0, 0), "spine": Vector3(sin(_time * 1.9) * 1.2, 0, 0)}
		for bone in REST_POSE:
			dealer_pose[bone] = REST_POSE[bone]
		for bone in DEALER_REACH:
			dealer_pose[bone] = (dealer_pose.get(bone, Vector3.ZERO) as Vector3).lerp(DEALER_REACH[bone], _dealer_reach)
		_pose_bones(_dealer_skeleton, dealer_pose)
	for eye in _eyes:
		var sprite: Sprite3D = eye[0]
		var wanted := 1.0 if _mood + 0.08 >= eye[2] else 0.0
		sprite.modulate.a = move_toward(sprite.modulate.a, wanted, delta * 1.5)
		eye[1] -= delta
		if eye[1] <= 0.0:
			sprite.visible = not sprite.visible
			eye[1] = 0.14 if not sprite.visible else randf_range(2.0, 5.0)


## Shows a facial expression for `seconds`, then returns to the base face.
func _express(expr: String, seconds: float) -> void:
	_opp_sprite.texture = _portraits.get(expr, _portraits["tap"])
	_expression_lock = seconds
	if expr != "blink":
		_set_pose(expr)


func _screen_of(world: Vector3) -> Vector2:
	return _camera.unproject_position(world) * 4.0


# ---------------------------------------------------------------- cards (UI layer)

func _board_spot(index: int) -> Vector2:
	return Vector2(404 + index * 96, 318)


func _hole_spot(mine: bool, index: int) -> Vector2:
	if mine:
		return Vector2(28 + index * 110, 548)
	# With a 3D monster the cards sit by its hand, clear of the face (tells live there).
	return Vector2(452 + index * 60, 246) if _opp_model else Vector2(574 + index * 70, 232)


func _opp_card_size() -> Vector2:
	return Vector2(54, 74) if _opp_model else Vector2(62, 84)


func _make_card_rect(size: Vector2) -> TextureRect:
	var rect := TextureRect.new()
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.custom_minimum_size = size
	rect.size = size
	rect.pivot_offset = size * 0.5
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


func _dealer_hand_screen() -> Vector2:
	if _dealer_model:
		return _screen_of(Vector3(-1.2, 1.0, -1.0))
	return _screen_of(_dealer_root.position + Vector3(0.35, -0.25, 0.1))


## Flies a card from the dealer's hand to `target`; returns the card rect.
func _fly_card(texture: Texture2D, target: Vector2, size: Vector2, delay: float) -> TextureRect:
	var rect := _make_card_rect(size)
	rect.texture = texture
	rect.position = _dealer_hand_screen() - size * 0.5
	rect.scale = Vector2.ONE * 0.35
	rect.modulate.a = 0.0
	_cards_layer().add_child(rect)
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(func() -> void:
		rect.modulate.a = 1.0
		_play("deal"))
	tween.set_parallel(true)
	tween.tween_property(rect, "position", target, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(rect, "scale", Vector2.ONE, 0.28)
	return rect


func _cards_layer() -> Control:
	return _ui.get_node("Cards")


func _deal_hole_cards() -> void:
	for rect in _player_card_rects + _opp_card_rects + _board_rects:
		rect.queue_free()
	_player_card_rects.clear()
	_opp_card_rects.clear()
	_board_rects.clear()
	_dealer_deal_motion(2)
	for i in 2:
		_player_card_rects.append(_fly_card(_card_textures[player_hole[i]], _hole_spot(true, i), Vector2(101, 138), i * 0.22))
		_opp_card_rects.append(_fly_card(_card_back, _hole_spot(false, i), _opp_card_size(), 0.11 + i * 0.22))


## The dealer slides board cards out face down and turns them over one by one.
func _deal_board(target_size: int) -> void:
	while board.size() < target_size:
		var index := board.size()
		var card := full_board[index]
		board.append(card)
		_dealer_deal_motion(1)
		var rect := _fly_card(_card_back, _board_spot(index), Vector2(88, 120), 0.0)
		_board_rects.append(rect)
		await get_tree().create_timer(0.34).timeout
		await _flip_rect(rect, _card_textures[card])
		await get_tree().create_timer(0.1 if target_size == 3 else 0.35).timeout


func _flip_rect(rect: TextureRect, texture: Texture2D) -> void:
	var tween := create_tween()
	tween.tween_property(rect, "scale:x", 0.0, 0.1)
	await tween.finished
	rect.texture = texture
	_play("flip")
	var back := create_tween()
	back.tween_property(rect, "scale:x", 1.0, 0.1)
	await back.finished


func _reveal_opponent_cards() -> void:
	for i in _opp_card_rects.size():
		await _flip_rect(_opp_card_rects[i], _card_textures[opp_hole[i]])
		await get_tree().create_timer(0.35).timeout


# ---------------------------------------------------------------- monster and dealer acting

## Each monster's portrait set has a "tap" frame for its habit; 3D models act it out (TELL_POSES).
func _play_tell(tell: String) -> void:
	if tell != "":
		_tell_focus()
		_tell_sound("")
	if tell == "look_away":
		_express("look", 1.6)
	elif tell != "":
		var sound := "flip" if tell == "giggle" else "knock"
		var pose: String = TELL_POSES.get(tell, "tap")
		var tween := create_tween()
		for i in 5:
			tween.tween_callback(func() -> void: _express(pose, 0.12))
			tween.tween_callback(_tell_sound.bind(sound))
			tween.tween_interval(0.2)


func _react(action: int) -> void:
	if action == BettingRound.Action.RAISE or action == BettingRound.Action.ALL_IN:
		_express("smug", 1.4)
		_bump(_opp_actor(), 0.06)
	elif action == BettingRound.Action.FOLD:
		_express("worried", 1.8)
	else:
		_bump(_opp_actor(), 0.025)


func _opp_actor() -> Node3D:
	return _opp_body if _opp_body else _opp_sprite


func _bump(node: Node3D, amount: float) -> void:
	var base := node.position
	var tween := create_tween()
	tween.tween_property(node, "position:y", base.y + amount, 0.1)
	tween.tween_property(node, "position:y", base.y, 0.16)


func _reset_pose() -> void:
	_base_expression = "angry" if ai.tilt > 0 else "idle"
	_opp_sprite.texture = _portraits[_base_expression]
	_expression_lock = 0.0
	_set_pose(_base_expression, false)


func _emote_show(text: String, color: Color) -> void:
	_emote.text = text
	_emote.add_theme_color_override("font_color", color)
	_emote.reset_size()
	var head := _screen_of(_opp_sprite.position + Vector3(0.5, 0.38, 0))
	if _opp_body:
		head = _screen_of(Vector3(0.55, _opp_height * 0.95, _opp_body.position.z))
	# Keep it below the top bar (name plate with its mood line, music / rules / notebook buttons)
	# and left of the top-right buttons, even for tall models whose head is near the top.
	var at := head - Vector2(0, _emote.size.y)
	at.y = maxf(at.y, EMOTE_MIN_Y)
	# Also clear of the open notebook (top right) and a companion's bubble (top left).
	var left := 250.0
	var right := 850.0
	if _notebook_panel and _notebook_panel.visible:
		right = minf(right, _notebook_panel.position.x - 8.0)
	if _companion_bubble and _companion_bubble.visible:
		var bubble := Rect2(_companion_bubble.position, _companion_bubble.size)
		if bubble.end.x + 8.0 + _emote.size.x <= right:
			left = maxf(left, bubble.end.x + 8.0)
		else:
			at.y = maxf(at.y, bubble.end.y + 6.0)
	at.x = clampf(at.x, left, maxf(left, right - _emote.size.x))
	_emote.position = at
	_emote.visible = true
	_emote.pivot_offset = _emote.size * 0.5
	_emote.scale = Vector2.ONE * 0.4
	var tween := create_tween()
	tween.tween_property(_emote, "scale", Vector2.ONE * 1.15, 0.12)
	tween.tween_property(_emote, "scale", Vector2.ONE, 0.08)
	tween.tween_interval(1.2)
	tween.tween_callback(func() -> void: _emote.visible = false)
	if text in ["으윽", "쳇"]:
		_express("worried", 1.4)
	elif text in ["크크", "후후"]:
		_express("smug", 1.4)
	elif text == "열받음!":
		_express("angry", 1.6)


func _update_tilt_visual() -> void:
	_base_expression = "angry" if ai.tilt > 0 else "idle"
	var amount := float(ai.tilt) / float(OpponentAI.MAX_TILT)
	_opp_sprite.modulate = Color(1.0, 0.94, 0.88).lerp(Color(1.0, 0.62, 0.55), amount * 0.8)
	for material in _opp_materials:
		material.albedo_color = _opp_tint.lerp(Color(1.0, 0.55, 0.5), amount * 0.8)
	var mood := "평온" if ai.tilt == 0 else ("짜증" if ai.tilt == 1 else "폭발 직전")
	_mood_label.text = "기분: %s %s" % [mood, "▲".repeat(ai.tilt)]
	_mood_label.add_theme_color_override("font_color", COLOR_MUTED if ai.tilt == 0 else COLOR_RED)


func _dealer_deal_motion(times: int) -> void:
	var idle := load(TABLE_ART + "dealer_idle.png") as Texture2D
	var deal := load(TABLE_ART + "dealer_deal.png") as Texture2D
	if _dealer_skeleton:
		var reach := create_tween()
		for i in times:
			reach.tween_property(self, "_dealer_reach", 1.0, 0.12).set_trans(Tween.TRANS_QUAD)
			reach.tween_property(self, "_dealer_reach", 0.0, 0.14)
	elif _dealer_model:
		var lean := create_tween()
		for i in times:
			lean.tween_property(_dealer_model, "rotation_degrees:x", 8.0, 0.12)
			lean.tween_property(_dealer_model, "rotation_degrees:x", 0.0, 0.12)
	var tween := create_tween()
	for i in times:
		tween.tween_callback(func() -> void: _dealer_root.texture = deal)
		tween.tween_interval(0.14)
		tween.tween_callback(func() -> void: _dealer_root.texture = idle)
		tween.tween_interval(0.08)


## A chip flies from the bettor's pile into the pot.
func _toss_chip(seat: int) -> void:
	var from := PLAYER_PILE if seat == 0 else OPP_PILE
	var chip := MeshInstance3D.new()
	chip.mesh = _chip_mesh
	chip.material_override = _chip_material((CHIP_PLAYER if seat == 0 else CHIP_OPP)[0])
	chip.position = Vector3(from.x, 0.9, from.y)
	_view.add_child(chip)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(chip, "position:x", _pot_x, 0.3)
	tween.tween_property(chip, "position:z", _pot_z, 0.3)
	var arc := create_tween()
	arc.tween_property(chip, "position:y", 1.15, 0.15).set_ease(Tween.EASE_OUT)
	arc.tween_property(chip, "position:y", 0.88, 0.15).set_ease(Tween.EASE_IN)
	arc.tween_callback(_play.bind("chip"))
	arc.tween_callback(chip.queue_free)
	_bump_label(_pot_label)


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
	tween.tween_property(_camera, "fov", BASE_FOV - 7.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _camera_reset() -> void:
	var tween := create_tween()
	tween.tween_property(_camera, "fov", BASE_FOV, 0.3)


## The monster takes a hit (it lost chips): it flinches, winces and, if rigged for it, its chest bounces.
func _monster_hurt(strength: float = 1.0) -> void:
	if not _opp_skeleton:
		return
	_flinch = minf(1.3, _flinch + strength)
	_grimace_left = GRIMACE_TIME
	if _soft_bones.has("breast_l"):
		_jiggle_vel[0] -= JIGGLE_KICK * strength
		_jiggle_vel[1] -= JIGGLE_KICK * 0.88 * strength


## Springs the chest bones and shapes the wince on the face bones.
func _animate_soft(delta: float) -> void:
	if _soft_bones.is_empty():
		return
	var steps := maxi(1, ceili(delta / 0.008))
	var dt := delta / steps
	for side in 2:
		var w: float = JIGGLE_FREQ[side]
		for _i in steps:
			var acc := -w * w * float(_jiggle[side]) - 2.0 * JIGGLE_DAMP * w * float(_jiggle_vel[side])
			_jiggle_vel[side] += acc * dt
			_jiggle[side] = clampf(_jiggle[side] + _jiggle_vel[side] * dt, -24.0, 24.0)
	var breathing := sin(_time * 2.1) * 0.8
	_soft_pose("breast_l", Vector3(_jiggle[0] + breathing, 0, 0), Vector3(0, -_jiggle[0] * 0.0004, 0), Vector3.ONE)
	_soft_pose("breast_r", Vector3(_jiggle[1] + breathing, 0, 0), Vector3(0, -_jiggle[1] * 0.0004, 0), Vector3.ONE)
	_grimace_left = maxf(0.0, _grimace_left - delta)
	var g := minf(1.0, (GRIMACE_TIME - _grimace_left) / 0.08) * minf(1.0, _grimace_left / 0.45)
	if _grimace_left <= 0.0:
		g = 0.0
	var squint := Vector3(1.0 + 0.06 * g, 1.0 - 0.55 * g, 1.0)
	_soft_pose("eye_l", Vector3.ZERO, Vector3.ZERO, squint)
	_soft_pose("eye_r", Vector3.ZERO, Vector3.ZERO, squint)
	_soft_pose("brow", Vector3.ZERO, Vector3(0, -0.012, 0.003) * g, Vector3(1.0 - 0.1 * g, 1, 1))
	_soft_pose("mouth", Vector3.ZERO, Vector3(0, 0.002, 0) * g, Vector3(1.0 - 0.12 * g, 1.0 - 0.5 * g, 1))
	_soft_pose("lip_l", Vector3.ZERO, Vector3(-0.004, -0.012, 0) * g, Vector3.ONE)
	_soft_pose("lip_r", Vector3.ZERO, Vector3(0.003, -0.006, 0) * g, Vector3.ONE)


func _soft_pose(bone: String, degrees: Vector3, offset: Vector3, scale: Vector3) -> void:
	var index: int = _soft_bones.get(bone, -1)
	if index < 0:
		return
	_opp_skeleton.set_bone_pose_rotation(index, Quaternion.from_euler(degrees * (PI / 180.0)))
	_opp_skeleton.set_bone_pose_position(index, _opp_skeleton.get_bone_rest(index).origin + offset)
	_opp_skeleton.set_bone_pose_scale(index, scale)


func _camera_shake() -> void:
	var tween := create_tween()
	for offset in [0.05, -0.04, 0.03, -0.015, 0.0]:
		tween.tween_property(_camera, "h_offset", offset, 0.05)


func _update_pot_visual() -> void:
	var pot := _pot_amount()
	_set_pile(_pot_mesh, pot, Vector2(_pot_x, _pot_z), CHIP_POT)
	_pot_mesh.visible = pot > 0
	var shown := _shown_stacks()
	_set_pile(_player_pile, shown[0], PLAYER_PILE, CHIP_PLAYER)
	_set_pile(_opp_pile, shown[1], OPP_PILE, CHIP_OPP)


## Builds a cluster of real chip stacks: one chip per soul chip, six to a stack.
func _set_pile(node: Node3D, chips: int, at: Vector2, colors: Array) -> void:
	node.position = Vector3(at.x, TABLE_Y, at.y)
	if node.get_meta("chips", -1) == chips and node.get_meta("colors", []) == colors:
		return
	node.set_meta("chips", chips)
	node.set_meta("colors", colors)
	for child in node.get_children():
		child.queue_free()
	chips = _pile_chips(chips)
	var per_stack := maxi(CHIPS_PER_STACK, ceili(float(chips) / STACK_SPOTS.size()))
	var stacks := ceili(float(chips) / per_stack)
	var noise := 17
	for s in stacks:
		var in_stack := mini(per_stack, chips - s * per_stack)
		var spot: Vector2 = STACK_SPOTS[s]
		var color: Color = colors[s % colors.size()]
		for k in in_stack:
			noise = (noise * 1103 + 12345) % 9973
			var chip := MeshInstance3D.new()
			chip.mesh = _chip_mesh
			chip.material_override = _chip_material(color.darkened(0.18) if k % 2 == 1 else color)
			var wobble := Vector2(float(noise % 7) - 3.0, float(noise % 5) - 2.0) * 0.0018
			chip.position = Vector3(spot.x + wobble.x, CHIP_H * (k + 0.5), spot.y + wobble.y)
			node.add_child(chip)


## How many chip meshes to draw for a pile of `chips` (exact while small, capped when rich).
static func _pile_chips(chips: int) -> int:
	if chips <= PILE_EXACT:
		return chips
	return mini(PILE_MAX, PILE_EXACT + int(sqrt(float(chips - PILE_EXACT)) * 4.0))


func _chip_material(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not _chip_materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.5
		_chip_materials[key] = material
	return _chip_materials[key]


func _shown_stacks() -> Array[int]:
	if betting and phase != Phase.RESULT:
		return [betting.stacks[0], betting.stacks[1]]
	return [player_stack, opp_stack]


func _mesh(mesh: Mesh, color: Color, at: Vector3, glow: bool = false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	if glow:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 1.6
	node.material_override = material
	node.position = at
	return node


func _textured(mesh: Mesh, texture_name: String, uv_scale: Vector3, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_texture = load(TABLE_ART + texture_name + ".png")
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	material.uv1_scale = uv_scale
	material.roughness = 0.9
	node.material_override = material
	node.position = at
	return node


func _sphere(radius: float) -> SphereMesh:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 12
	sphere.rings = 6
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
		_pop_speech(_dealer_box)


## Shows a speech box, then fades it out SPEECH_SECONDS later (a new line restarts the clock).
func _pop_speech(box: Control) -> void:
	if not box:
		return
	var running: Tween = _speech_fades.get(box)
	if running and running.is_valid():
		running.kill()
	box.visible = true
	box.modulate.a = 1.0
	var fade := create_tween()
	fade.tween_interval(SPEECH_SECONDS)
	fade.tween_property(box, "modulate:a", 0.0, 0.3)
	fade.tween_callback(func() -> void: box.visible = false)
	_speech_fades[box] = fade


# ---------------------------------------------------------------- UI

func _build_ui() -> void:
	for card in 52:
		_card_textures.append(load(TABLE_ART + "cards/card_%02d.png" % card))
	_card_back = load(TABLE_ART + "cards/card_back.png")
	for key in ["panel", "panel_dark", "bubble"]:
		_skin[key] = _stylebox(key, 9)

	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var theme := Theme.new()
	theme.default_font = UI_FONT
	theme.default_font_size = 18
	_ui.theme = theme
	layer.add_child(_ui)

	# Top left: where we are. Top right: rules and notebook.
	var tag := _panel(_ui, "panel_dark", Vector2(16, 12))
	var tag_label := _label(tag, 15, COLOR_BRASS)
	tag_label.text = "마왕성 %d층 · %s" % [Game.floor_number, _game_title()]
	_rules_button = _button(_ui, "족보·규칙", "dark", _on_rules_pressed, Vector2(130, 48))
	_rules_button.position = Vector2(1000, 12)
	var music := _button(_ui, Game.music_button_text(), "dark", func() -> void: pass, Vector2(130, 48))
	music.position = Vector2(862, 12)
	music.pressed.connect(func() -> void:
		Game.toggle_music()
		music.text = Game.music_button_text())
	_notebook_button = _button(_ui, "버릇 수첩", "dark", _toggle_notebook, Vector2(130, 48))
	_notebook_button.position = Vector2(1138, 12)
	_build_companion_bar()

	# Opponent: name, chips and mood float above the monster's head, no box.
	var plate_box := _vbox(_ui, 0)
	plate_box.position = Vector2(390, 6)
	plate_box.custom_minimum_size = Vector2(500, 0)
	plate_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := _label(plate_box, 26, COLOR_GOLD)
	name_label.text = opp["name"]
	_opp_plate_label = _label(plate_box, 17, COLOR_TEXT)
	_mood_label = _label(plate_box, 15, COLOR_MUTED)
	for floating in [name_label, _opp_plate_label, _mood_label]:
		floating.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		floating.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.06))
		floating.add_theme_constant_override("outline_size", 8)
	var bubble := PanelContainer.new()
	_speech_box = bubble
	bubble.visible = false
	bubble.add_theme_stylebox_override("panel", _skin["bubble"])
	bubble.position = Vector2(812, 196)
	bubble.custom_minimum_size = Vector2(300, 0)
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(bubble)
	_speech_label = _label(bubble, 16, Color("231a24"))
	_speech_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech_label.custom_minimum_size = Vector2(282, 0)

	# The dealer's calls, in a box under the dealer on the left.
	var dealer_box := _panel(_ui, "panel_dark", Vector2(16, 334))
	_dealer_box = dealer_box
	dealer_box.visible = false
	dealer_box.custom_minimum_size = Vector2(270, 0)
	_dealer_label = _label(dealer_box, 15, COLOR_DEALER)
	_dealer_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dealer_label.custom_minimum_size = Vector2(252, 0)

	# Board: five slots that stay visible while empty, pot under it.
	var slots := Control.new()
	_slots = slots
	slots.set_anchors_preset(Control.PRESET_FULL_RECT)
	slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(slots)
	var slot_texture := load(TABLE_ART + "cards/card_slot.png") as Texture2D
	for i in 5:
		var slot := _make_card_rect(Vector2(88, 120))
		slot.texture = slot_texture
		slot.position = _board_spot(i)
		slots.add_child(slot)
	var cards_layer := Control.new()
	cards_layer.name = "Cards"
	cards_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	cards_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(cards_layer)
	_pot_label = _label(_ui, 24, COLOR_GOLD)
	_pot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pot_label.position = Vector2(540, 446)
	_pot_label.size = Vector2(200, 34)
	_pot_label.pivot_offset = Vector2(100, 17)
	_pot_label.add_theme_constant_override("outline_size", 8)
	_pot_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))

	_stake_label = _label(_ui, 15, COLOR_TEXT)
	_stake_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stake_label.position = Vector2(470, 480)
	_stake_label.size = Vector2(340, 24)
	_stake_label.add_theme_constant_override("outline_size", 6)
	_stake_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))

	# Player corner: hand strength and chips above the two hole cards.
	var me := _panel(_ui, "panel_dark", Vector2(16, 486))
	var me_box := _vbox(me, 0)
	_hand_label = _label(me_box, 16, COLOR_GOLD)
	_my_chips_label = _label(me_box, 14, COLOR_TEXT)

	# Actions, bottom right: turn line, raise stepper, four big buttons.
	_turn_label = _label(_ui, 19, COLOR_TEXT)
	# Right-aligned so a long line grows left, never under the raise -/+ buttons at x 1000.
	_turn_label.position = Vector2(470, 560)
	_turn_label.size = Vector2(520, 40)
	_turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_turn_label.clip_text = true
	_turn_label.add_theme_constant_override("outline_size", 8)
	_turn_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_tip_label = _label(_ui, 16, COLOR_DEALER)
	_tip_label.position = Vector2(470, 528)
	_tip_label.size = Vector2(520, 28)
	_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tip_label.clip_text = true
	_tip_label.add_theme_constant_override("outline_size", 6)
	_tip_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_raise_less = _button(_ui, "−", "dark", _step_raise.bind(-1), Vector2(56, 44))
	_raise_less.position = Vector2(1000, 556)
	_raise_more = _button(_ui, "+", "dark", _step_raise.bind(1), Vector2(56, 44))
	_raise_more.position = Vector2(1062, 556)
	var row := HBoxContainer.new()
	_action_row = row
	row.add_theme_constant_override("separation", 8)
	row.position = Vector2(660, 606)
	_ui.add_child(row)
	_fold_button = _button(row, "폴드", "dark", _on_player_action.bind(BettingRound.Action.FOLD), Vector2(118, 92))
	_call_button = _button(row, "체크", "green", _on_player_action.bind(BettingRound.Action.CALL), Vector2(150, 92))
	_raise_button = _button(row, "레이즈", "brass", _on_player_action.bind(BettingRound.Action.RAISE), Vector2(170, 92))
	_all_in_button = _button(row, "올인", "red", _on_player_action.bind(BettingRound.Action.ALL_IN), Vector2(130, 92))
	for pair in [[_fold_button, "fold"], [_call_button, "call"], [_raise_button, "raise"], [_all_in_button, "allin"]]:
		var action_button: Button = pair[0]
		action_button.icon = load(TABLE_ART + "icon_%s.png" % pair[1])
		action_button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		action_button.add_theme_constant_override("h_separation", 4)
		action_button.add_theme_constant_override("icon_max_width", 30)

	if _game_id() == "holdem":
		_ranks_button = _button(_ui, "?", "dark", _on_rules_pressed, Vector2(52, 92))
		_ranks_button.position = Vector2(600, 606)
		_ranks_button.add_theme_font_size_override("font_size", 28)
		_ranks_button.tooltip_text = "족보와 규칙"
	# Same idea as odd-even: stand up without waiting for the match to end.
	_get_up_button = _button(_ui, "일어나기", "dark", _leave, Vector2(130, 48))
	_get_up_button.position = Vector2(248, 656)

	# Notebook drop-down (toggled from the top-right button).
	_notebook_panel = _panel(_ui, "panel", Vector2(812, 66))
	_notebook_panel.custom_minimum_size = Vector2(456, 0)
	_notebook_label = _label(_notebook_panel, 16, COLOR_TEXT)
	_notebook_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notebook_label.custom_minimum_size = Vector2(424, 0)
	_notebook_panel.visible = false

	_emote = _label(_ui, 34, COLOR_TEXT)
	_emote.add_theme_constant_override("outline_size", 12)
	_emote.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_emote.visible = false

	_banner = _label(_ui, 64, COLOR_GOLD)
	_banner.add_theme_constant_override("outline_size", 16)
	_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.position = Vector2(340, 170)
	_banner.size = Vector2(600, 90)
	_banner.pivot_offset = _banner.size * 0.5
	_banner.visible = false

	# Result card, centred, showing both hands.
	_result_panel = _panel(_ui, "panel", Vector2(330, 262))
	_result_panel.custom_minimum_size = Vector2(620, 0)
	var result_box := _vbox(_result_panel, 12)
	_result_title = _label(result_box, 40, COLOR_GOLD)
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_scroll = ScrollContainer.new()
	_result_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	result_box.add_child(_result_scroll)
	_result_label = _label(_result_scroll, 18, COLOR_TEXT)
	_result_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_label.custom_minimum_size = Vector2(580, 0)
	var hands_row := HBoxContainer.new()
	_hands_row = hands_row
	hands_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hands_row.add_theme_constant_override("separation", 40)
	result_box.add_child(hands_row)
	_result_mine = _mini_hand(hands_row, "나")
	_result_theirs = _mini_hand(hands_row, opp["name"])
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)
	result_box.add_child(buttons)
	_next_button = _button(buttons, "다음 판", "brass", _start_hand, Vector2(170, 64))
	_leave_button = _button(buttons, "일어나기", "dark", _leave, Vector2(170, 64))
	_result_panel.visible = false

	# Tutorial / rules: a dealer card with the dealer's portrait. It lives on its own layer
	# above every game button, dims the table and swallows clicks while it is open, and its
	# text scrolls and pages so nothing runs off the screen or hides under the buttons.
	var overlay_layer := CanvasLayer.new()
	overlay_layer.layer = 4
	add_child(overlay_layer)
	var overlay_root := Control.new()
	overlay_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	overlay_root.theme = theme
	overlay_layer.add_child(overlay_root)
	_overlay = PanelContainer.new()
	var shade := StyleBoxFlat.new()
	shade.bg_color = Color(0.03, 0.02, 0.04, 0.62)
	_overlay.add_theme_stylebox_override("panel", shade)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_root.add_child(_overlay)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(center)
	_overlay_card = _panel(center, "panel", Vector2.ZERO)
	_overlay_card.custom_minimum_size = Vector2(920, 0)
	var overlay_row := HBoxContainer.new()
	overlay_row.add_theme_constant_override("separation", 22)
	_overlay_card.add_child(overlay_row)
	var portrait := TextureRect.new()
	portrait.texture = load(TABLE_ART + "dealer_idle.png")
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size = Vector2(132, 192)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	overlay_row.add_child(portrait)
	var overlay_column := _vbox(overlay_row, 14)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 12)
	overlay_column.add_child(title_row)
	_overlay_title = _label(title_row, 26, COLOR_DEALER)
	_overlay_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_overlay_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_close = _button(title_row, "× 닫기", "dark", _close_overlay, Vector2(110, 44))
	_overlay_close.add_theme_font_size_override("font_size", 17)
	_overlay_scroll = ScrollContainer.new()
	_overlay_scroll.custom_minimum_size = OVERLAY_BODY_SIZE
	_overlay_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_overlay_scroll.follow_focus = false
	overlay_column.add_child(_overlay_scroll)
	_overlay_body = _label(_overlay_scroll, OVERLAY_BODY_FONT, COLOR_TEXT)
	_overlay_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_overlay_body.custom_minimum_size = Vector2(OVERLAY_BODY_SIZE.x - 16, 0)
	var overlay_buttons := HBoxContainer.new()
	overlay_buttons.alignment = BoxContainer.ALIGNMENT_END
	overlay_buttons.add_theme_constant_override("separation", 12)
	overlay_column.add_child(overlay_buttons)
	_overlay_prev = _button(overlay_buttons, "◀ 이전", "dark", _on_overlay_prev, Vector2(130, 60))
	_overlay_page_label = _label(overlay_buttons, 18, COLOR_MUTED)
	_overlay_page_label.custom_minimum_size = Vector2(70, 0)
	_overlay_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_page_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_overlay_skip = _button(overlay_buttons, "설명 건너뛰기", "dark", _finish_tutorial, Vector2(180, 60))
	_overlay_next = _button(overlay_buttons, "다음 ▶", "brass", _on_overlay_next, Vector2(150, 60))
	_overlay.visible = false

	_update_tilt_visual()


# ---------------------------------------------------------------- companions

## One button per companion down the left side: tap to use its skill (or hear its advice).
func _build_companion_bar() -> void:
	# Up to four companions: one column of wide buttons. More than four (8 by floor 5):
	# two columns of compact buttons, so the bar never runs down over the dealer and hand.
	var compact := Game.companions.size() > COMPANION_ONE_COLUMN
	_companion_column = GridContainer.new()
	_companion_column.columns = 2 if compact else 1
	_companion_column.add_theme_constant_override("h_separation", 6)
	_companion_column.add_theme_constant_override("v_separation", 6)
	_companion_column.position = Vector2(16, 70)
	_ui.add_child(_companion_column)
	var size := Vector2(184, 40) if compact else Vector2(226, 46)
	for id in Game.companions:
		var button := _button(_companion_column, "", "dark", _use_companion.bind(id), size)
		button.icon = load("res://assets/sprites/%s_0.png" % Game.opponents[id]["art"])
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 26 if compact else 30)
		button.add_theme_constant_override("h_separation", 6 if compact else 8)
		button.add_theme_font_size_override("font_size", 14 if compact else 16)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.clip_text = true
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_companion_buttons[id] = button
	_companion_bubble = PanelContainer.new()
	_companion_bubble.add_theme_stylebox_override("panel", _skin["bubble"])
	_companion_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_companion_bubble.visible = false
	_ui.add_child(_companion_bubble)
	_companion_bubble_label = _label(_companion_bubble, 17, Color("231a24"))
	_companion_bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_companion_bubble_label.custom_minimum_size = Vector2(300, 0)


func _companion_short(id: String) -> String:
	return String(Game.opponents[id]["name"]).split(" ")[0]


func _hand_live() -> bool:
	return (phase == Phase.BET or phase == Phase.DEALING) and not hand_over and player_hole.size() == 2


func _can_use_companion(id: String) -> bool:
	if Game.charges_left(id) <= 0 or not _hand_live():
		return false
	match id:
		"goblin":
			return phase == Phase.BET
		"mimic":
			return not _stash_armed
		"rat":
			return _peeked < 0 and _opp_card_rects.size() == 2
		"imp":
			return not _whispered and phase == Phase.BET
		"armor":
			return not _guard_armed and phase == Phase.BET
		"cerberus":
			return not _smelled
	return false


## Companion buttons: one use each for the whole run; a spent skill's button disappears.
func _update_companions() -> void:
	for id in _companion_buttons:
		var button: Button = _companion_buttons[id]
		var left := Game.charges_left(id)
		var skill: Dictionary = Game.companion_skill(id, _game_id())
		button.visible = left > 0 or (id == "mimic" and _stash_armed)
		if id == "mimic" and _stash_armed:
			button.text = "%s · 비상금 걸림" % _companion_short(id)
			button.disabled = true
			continue
		button.text = "%s · %s%s" % [_companion_short(id), skill["skill"], " ×%d" % left if left > 1 else ""]
		button.disabled = not _can_use_companion(id)


func _use_companion(id: String) -> void:
	if not _can_use_companion(id) or not Game.use_companion(id):
		return
	_play("tick")
	_apply_companion(id)
	_update_companions()


## What each companion does here; other games override this for their own rules.
func _apply_companion(id: String) -> void:
	match id:
		"goblin":
			_companion_say(id, _goblin_advice())
		"mimic":
			_stash_armed = true
			_companion_say(id, "철컥. 이번 판에 비상금 걸었어. 지면 잃은 칩 절반을 돌려줄게.")
		"rat":
			_peeked = rng.randi_range(0, 1)
			var rect := _opp_card_rects[_peeked]
			rect.texture = _card_textures[opp_hole[_peeked]]
			_flash(rect)
			_play("flip")
			_companion_say(id, "찍찍… 한 장은 %s야." % Cards.label(opp_hole[_peeked]))
		"imp":
			_whispered = true
			_play("flip")
			_companion_say(id, IMP_WHISPERS[opp_plan])
		"armor":
			_guard_armed = true
			_companion_say(id, "철컹. 이번 판은 물러서도 내가 엄호한다. 폴드하면 건 칩을 돌려받아.")
		"cerberus":
			_smelled = true
			_companion_say(id, "킁킁… " + _cerberus_holdem_smell())


## The cerberus pup sniffs the monster's two cards: a pair, and how many are big (10 and up).
func _cerberus_holdem_smell() -> String:
	var a := Cards.rank_of(opp_hole[0])
	var b := Cards.rank_of(opp_hole[1])
	if a == b:
		return "같은 냄새가 두 번 나! 페어야."
	var big := (1 if a >= 10 else 0) + (1 if b >= 10 else 0)
	return ["페어 냄새는 없어. 큰 카드 냄새도 안 나.", "페어 냄새는 없어. 큰 카드 한 장 냄새.", "페어 냄새는 없어. 둘 다 큰 카드 냄새야."][big]


## The goblin teaches pot odds: compare the chance to win with the share of the pot a call costs.
func _goblin_advice() -> String:
	var pct := roundi(player_equity * 100.0)
	if betting == null or betting.finished or betting.to_call(0) == 0:
		return "이길 확률 %d%%. 공짜로 볼 수 있으면 일단 보는 거야." % pct
	var to_call := mini(betting.to_call(0), betting.stacks[0])
	var need := roundi(100.0 * to_call / float(betting.pot() + to_call))
	return "이길 확률 %d%%. 콜하려면 %d%%는 넘어야 본전이야. %s" % [pct, need, "따라가!" if pct >= need else "접는 게 낫겠어."]


## The mimic's stash: if it was armed this hand and the hand was lost, half comes back.
func _mimic_stash() -> int:
	if not _stash_armed:
		return 0
	_stash_armed = false
	var lost := _stack_at_hand_start - player_stack
	if lost <= 0 or opp_stack <= 0:
		return 0
	var back := mini(ceili(lost / 2.0), opp_stack)
	player_stack += back
	opp_stack -= back
	_companion_say("mimic", "철컥… 상자에서 %d개 꺼냈어." % back)
	return back


func _companion_say(id: String, text: String) -> void:
	if not _companion_bubble:
		return
	# Line the bubble up with the speaker's button; spent buttons are hidden and the
	# column closes up, so count only the ones still showing above it.
	var index := 0
	for other in Game.companions:
		if other == id:
			break
		if _companion_buttons.has(other) and (_companion_buttons[other] as Button).visible:
			index += 1
	_companion_bubble_label.text = "%s: %s" % [_companion_short(id), text]
	_companion_bubble.reset_size()
	# A wrapping label only knows its height after a layout pass, so size the bubble again then.
	_companion_bubble.call_deferred("reset_size")
	var cols := _companion_column.columns
	var row_h := 46.0 if cols > 1 else 52.0
	var right := _companion_column.position.x + _companion_column.get_combined_minimum_size().x
	# Below the monster's mood line (y ~84), so the bubble never sits on the name plate text.
	_companion_bubble.position = Vector2(right + 10, maxf(70 + (index / cols) * row_h, COMPANION_BUBBLE_MIN_Y))
	_companion_bubble.visible = true
	_companion_bubble.modulate.a = 1.0
	if _companion_bubble_tween and _companion_bubble_tween.is_valid():
		_companion_bubble_tween.kill()
	_companion_bubble_tween = create_tween()
	_companion_bubble_tween.tween_interval(5.0)
	_companion_bubble_tween.tween_property(_companion_bubble, "modulate:a", 0.0, 0.4)
	_companion_bubble_tween.tween_callback(func() -> void: _companion_bubble.visible = false)


## Rolls the chip count up after a bounty, so winning feels like it pays.
func _count_up_chips(from: int, to: int) -> void:
	_play("win")
	var tween := create_tween()
	tween.tween_interval(0.6)
	tween.tween_method(func(value: int) -> void:
		_my_chips_label.text = "내 영혼 칩 %d   ·   %s" % [value, Game.reputation_text()], from, to, 1.2)
	tween.tween_callback(func() -> void: _bump_label(_my_chips_label))


func _mini_hand(parent: Control, title: String) -> HBoxContainer:
	var column := _vbox(parent, 6)
	var caption := _label(column, 16, COLOR_MUTED)
	caption.text = title
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	column.add_child(row)
	return row


func _fill_mini_hand(row: HBoxContainer, cards: Array, face_up: bool) -> void:
	for child in row.get_children():
		row.remove_child(child)
		child.queue_free()
	for card in cards:
		var rect := _make_card_rect(Vector2(66, 90))
		rect.texture = _card_textures[card] if face_up else _card_back
		row.add_child(rect)


func _update_actions() -> void:
	if not _fold_button:
		return
	if _result_panel.visible:
		for b in [_fold_button, _call_button, _raise_button, _all_in_button]:
			b.visible = false
		if _ranks_button:
			_ranks_button.visible = false
		_update_tip(false)
		_raise_less.visible = false
		_raise_more.visible = false
		if _get_up_button:
			_get_up_button.visible = false
		return
	var my_turn := phase == Phase.BET and betting != null and not betting.finished and betting.actor == 0
	var show_actions := phase == Phase.BET or phase == Phase.DEALING
	for b in [_fold_button, _call_button, _raise_button, _all_in_button]:
		b.visible = show_actions
	if _ranks_button:
		_ranks_button.visible = show_actions
	_update_tip(my_turn)
	_fold_button.disabled = not my_turn
	_call_button.disabled = not my_turn
	_raise_button.disabled = not (my_turn and betting.can_raise(0))
	_all_in_button.disabled = not (my_turn and betting.stacks[0] > 0)
	_raise_less.visible = show_actions
	_raise_more.visible = show_actions
	_raise_less.disabled = not (my_turn and betting.can_raise(0)) or _raise_steps <= 0
	_raise_more.disabled = not (my_turn and betting.can_raise(0)) or _current_raise() >= betting.max_raise(0)
	if my_turn:
		var to_call := betting.to_call(0)
		_turn_label.text = "▶ 내 차례 · " + ("체크하거나 올릴 수 있다" if to_call == 0 else "%d칩 더 내야 따라간다" % to_call)
		_turn_label.add_theme_color_override("font_color", COLOR_GOLD)
	elif phase == Phase.BET and betting != null and not betting.finished:
		_turn_label.text = "%s 생각 중…" % opp["name"]
		_turn_label.add_theme_color_override("font_color", COLOR_MUTED)
	elif phase == Phase.DEALING:
		_turn_label.text = "딜러가 카드를 돌리는 중…"
		_turn_label.add_theme_color_override("font_color", COLOR_MUTED)
	else:
		_turn_label.text = ""
	if _get_up_button:
		# On your turn, or in the brief pause after a hand. Hidden under the match-end card.
		var can_leave := my_turn or (phase == Phase.RESULT and not _result_panel.visible)
		_get_up_button.visible = can_leave
		_get_up_button.disabled = not can_leave


func _show_rows() -> void:
	_update_actions()


## Raise size chosen with the − / + stepper: steps of one big blind above the default.
func _current_raise() -> int:
	if betting == null:
		return big_blind
	var base := maxi(big_blind, floori(betting.pot() * 0.6))
	return clampi(base + _raise_steps * big_blind, 1, maxi(betting.max_raise(0), 1))


func _step_raise(direction: int) -> void:
	_play("tick")
	_raise_steps = maxi(0, _raise_steps + direction)
	_update_ui()


func _update_ui() -> void:
	var pot := betting.pot() if betting and phase != Phase.RESULT else 0
	var shown := _shown_stacks()
	_pot_label.text = "판돈 %d" % pot if pot > 0 else ""
	_my_chips_label.text = "내 영혼 칩 %d   ·   %s" % [shown[0], Game.reputation_text()]
	_opp_plate_label.text = "%s · 칩 %d" % [ai.profile()["label"], shown[1]]
	if player_hole.size() == 2:
		_hand_label.text = "지금: %s" % Holdem.hand_name(player_hole, board)
	else:
		_hand_label.text = "카드를 기다리는 중…"
	_update_pot_visual()
	if betting and not betting.finished:
		var to_call := betting.to_call(0)
		_call_button.text = "체크" if to_call == 0 else "콜\n%d" % mini(to_call, betting.stacks[0])
		_raise_button.text = "레이즈\n+%d" % _current_raise()
		_all_in_button.text = "올인\n%d" % betting.stacks[0]
	if phase != Phase.BET:
		_raise_steps = 0
	_update_actions()
	_update_companions()
	_update_stake_label()
	Game.set_tension_layer(_tension_wanted())


## How much is on the line right now, 0..1, for the music's tension layer.
func _stakes() -> float:
	if betting == null or phase == Phase.RESULT or phase == Phase.TUTORIAL:
		return 0.0
	if phase == Phase.SHOWDOWN or betting.stacks[0] == 0 or betting.stacks[1] == 0:
		return 1.0
	var smaller := mini(betting.stacks[0], betting.stacks[1]) + betting.pot()
	var share := float(betting.pot()) / float(maxi(smaller, 1))
	return clampf(share * 1.6 + street * 0.08, 0.0, 0.85)


func _update_notebook() -> void:
	var lines := Game.notebook.summary(opp["id"])
	var header := "버릇 수첩 · %s" % opp["name"]
	if lines.is_empty():
		_notebook_label.text = header + "\n아직 확인한 버릇이 없다. 결판까지 가면 적힌다."
		_notebook_button.text = "버릇 수첩"
	else:
		_notebook_label.text = header + "\n" + "\n".join(lines)
		_notebook_button.text = "버릇 수첩 %d" % lines.size()
		_flash(_notebook_button)


func _toggle_notebook() -> void:
	_notebook_panel.visible = not _notebook_panel.visible
	if _notebook_panel.visible:
		_emote.visible = false
		_play_cue("notebook_open")
	else:
		_play("tick")
	# Draw over emotes and bubbles that were added to the UI later.
	_notebook_panel.move_to_front()


func _show_result(text: String, can_continue: bool) -> void:
	# The card's title repeats the banner; the banner would sit on the card's top edge.
	_banner.visible = false
	_result_title.text = _last_banner if _last_banner != "" else "결과"
	_result_title.add_theme_color_override("font_color", _last_banner_color)
	_result_label.text = text
	var showdown := betting != null and betting.folded < 0 and board.size() == 5
	_fill_mini_hand(_result_mine, player_hole, true)
	_fill_mini_hand(_result_theirs, opp_hole, showdown)
	if _notebook_auto and _notebook_auto.is_valid():
		_notebook_auto.kill()
		_notebook_panel.visible = false
		_update_notebook()
	_next_button.visible = can_continue
	_leave_button.text = "일어나기" if can_continue else "테이블 떠나기"
	if _get_up_button:
		_get_up_button.visible = false
	_result_panel.visible = true
	_fit_result_panel()
	# Subclasses refill the card rows after this; fit again once they have.
	call_deferred("_fit_result_panel")
	_result_panel.scale = Vector2.ONE * 0.9
	var tween := create_tween()
	tween.tween_property(_result_panel, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Keeps the result card inside the screen: the text gets only the height left over by the
## title, cards and buttons (and scrolls past that), and the card moves up when it is tall.
func _fit_result_panel() -> void:
	if not _result_panel.visible:
		return
	var view := _ui.size if _ui.size.y > 0.0 else get_viewport().get_visible_rect().size
	_result_label.size.x = maxf(_result_label.size.x, _result_label.custom_minimum_size.x)
	var text_height := _result_label.get_combined_minimum_size().y
	_result_scroll.custom_minimum_size.y = 0.0
	var rest := _result_panel.get_combined_minimum_size().y
	var room := view.y - RESULT_MARGIN * 2.0 - rest
	_result_scroll.custom_minimum_size.y = clampf(text_height, 0.0, maxf(room, RESULT_MIN_TEXT))
	_result_scroll.scroll_vertical = 0
	_result_panel.reset_size()
	var size := _result_panel.size
	var top := minf(RESULT_TOP, view.y - RESULT_MARGIN - size.y)
	_result_panel.position = Vector2(
		roundf(maxf(RESULT_MARGIN, (view.x - size.x) * 0.5)),
		roundf(maxf(RESULT_MARGIN, top)))
	_result_panel.pivot_offset = size * 0.5


func _show_banner(text: String, color: Color) -> void:
	_last_banner = text
	_last_banner_color = color
	_banner.text = text
	_banner.add_theme_color_override("font_color", color)
	_banner.visible = true
	_banner.modulate.a = 1.0
	_banner.scale = Vector2.ONE * 0.5
	var tween := create_tween()
	tween.tween_property(_banner, "scale", Vector2.ONE * 1.12, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_banner, "scale", Vector2.ONE, 0.1)
	tween.tween_interval(0.7)
	tween.tween_property(_banner, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func() -> void: _banner.visible = false)


func _say(text: String) -> void:
	_speech_label.text = "“%s”" % text
	_pop_speech(_speech_box)


func _flash(node: CanvasItem) -> void:
	if not node:
		return
	var tween := create_tween()
	tween.tween_property(node, "modulate", Color(1.6, 1.5, 1.2), 0.08)
	tween.tween_property(node, "modulate", Color.WHITE, 0.3)


func _bump_label(label: Label) -> void:
	var tween := create_tween()
	tween.tween_property(label, "scale", Vector2.ONE * 1.15, 0.08)
	tween.tween_property(label, "scale", Vector2.ONE, 0.12)


func _stylebox(name: String, content: int) -> StyleBoxTexture:
	if name.begins_with("btn_"):
		return UIStyle.plaque_box(TABLE_ART + name + ".png")
	var box := StyleBoxTexture.new()
	box.texture = load(TABLE_ART + name + ".png")
	box.set_texture_margin_all(12)
	box.set_content_margin_all(content)
	return box


func _panel(parent: Control, style: String, at: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _skin[style])
	panel.position = at
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	return panel


func _vbox(parent: Control, separation: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	parent.add_child(box)
	return box


func _label(parent: Control, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _button(parent: Control, text: String, variant: String, on_press: Callable, min_size: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = min_size
	button.add_theme_font_size_override("font_size", 20)
	var fg := Color("231a24") if variant == "brass" else COLOR_TEXT
	button.add_theme_color_override("font_color", fg)
	button.add_theme_color_override("font_hover_color", fg)
	button.add_theme_color_override("font_pressed_color", fg)
	button.add_theme_color_override("font_focus_color", fg)
	button.add_theme_color_override("font_disabled_color", Color(fg, 0.45))
	button.add_theme_stylebox_override("normal", _stylebox("btn_" + variant, 10))
	button.add_theme_stylebox_override("hover", _stylebox("btn_" + variant, 10))
	button.add_theme_stylebox_override("pressed", _stylebox("btn_%s_pressed" % variant, 10))
	button.add_theme_stylebox_override("disabled", _stylebox("btn_%s_disabled" % variant, 10))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.pressed.connect(on_press)
	parent.add_child(button)
	return button
