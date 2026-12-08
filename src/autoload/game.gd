extends Node
## Global run state and the switch between the 2D floor and the 3D table.
## Registered as the autoload "Game" in project.godot.

const FLOOR_SCENE := "res://scenes/floor_2d.tscn"
const TABLE_SCENE := "res://scenes/table_3d.tscn"
## Which table scene each game uses.
const GAME_SCENES := {
	"holdem": "res://scenes/table_3d.tscn",
	"oddeven": "res://scenes/oddeven_3d.tscn",
	"blackjack": "res://scenes/blackjack_3d.tscn",
	"liar": "res://scenes/liars_dice_3d.tscn",
}
const GAME_NAMES := {"holdem": "텍사스 홀덤", "oddeven": "홀짝", "blackjack": "블랙잭", "liar": "라이어 다이스"}
## The game each floor plays, floors 1-9 (5 is the rest floor). Floor 10 is a poker boss.
const FLOOR_GAMES := {1: "holdem", 2: "oddeven", 3: "blackjack", 4: "liar", 5: "rest",
	6: "holdem", 7: "oddeven", 8: "blackjack", 9: "liar", 10: "holdem"}
## v1.1 (20f_structure.md §5-1): 60 = 15 big blinds on floor 1, so one lost all-in is not the end.
const START_CHIPS := 60
const FADE_TIME := 0.35
## Music by name (HANDOFF.md "음악"). Each track: its file in assets/music/, the old track
## used when that file is missing, and whether it loops. Replacing a file with the same name
## needs no code change. The new set is -16 LUFS, 2-4 dB louder than the old one, so the
## levels below follow the composer's README (map -13.5, table -11).
const MUSIC_DIR := "res://assets/music/"
const MUSIC_TRACKS := {
	"lobby": {"file": "title_lobby.ogg", "fallback": "floor_theme.ogg", "loop": true},
	"opening": {"file": "opening_story.ogg", "fallback": "floor_theme.ogg", "loop": false},
	"floor1": {"file": "floor1_dungeon.ogg", "fallback": "table_base.ogg", "loop": true},
	"floor2": {"file": "floor2_oddeven.ogg", "fallback": "table_base.ogg", "loop": true},
	"floor3": {"file": "floor3_blackjack.ogg", "fallback": "table_base.ogg", "loop": true},
	"floor4": {"file": "floor4_liarsdice.ogg", "fallback": "table_base.ogg", "loop": true},
	"floor5": {"file": "floor5_rest.ogg", "fallback": "floor_theme.ogg", "loop": true},
	"tension": {"file": "tension_layer.ogg", "fallback": "table_tension.ogg", "loop": true},
	"victory": {"file": "victory_sting.ogg", "fallback": "", "loop": false},
	"defeat": {"file": "defeat_sting.ogg", "fallback": "", "loop": false},
}
## Volume per place: the floor map sits 2.5 dB under the table ("outside the door").
const MUSIC_DB := {"lobby": -13.5, "opening": -12.0, "map": -13.5, "table": -11.0, "rest": -12.0, "sting": -10.0}
## Floors 1-4 tables: the tension layer rides on the table track this much lower (>= 3 dB).
const TENSION_OVERLAY_DB := -4.0
const TENSION_FADE_IN := 0.8
const TENSION_FADE_OUT := 1.5
## Floor 5: the tension track replaces the rest track with this crossfade.
const TENSION_SWAP_FADE := 1.0
## The game's music track for a floor: floors 6+ repeat 1-4 by game, the rest floor has its own.
const GAME_MUSIC := {"holdem": "floor1", "oddeven": "floor2", "blackjack": "floor3", "liar": "floor4", "rest": "floor5"}
const SILENT_DB := -60.0
const META_PATH := "user://meta.cfg"
const OPENING_SCENE := "res://scenes/opening.tscn"
const TITLE_SCENE := "res://scenes/title.tscn"
## "Tough soul" brings the player back with this many base stakes u of the current floor (5u).
const REVIVE_STAKES := 5
## Boss rooms (entry-fee floors) play at 1.5x the base stake of their floor (approved v1.1 option).
const BOSS_FLOORS := [10, 15, 19, 20]
const BOSS_STAKE_SCALE := 1.5
## The castle's height as the goal banner names it (20f_structure.md v1.1).
const TOP_FLOOR := 20
## Infamy for the first hand of a run won by reading a monster's habit right.
const FIRST_READ_INFAMY := 2

## What a beaten monster does once it joins you. Every skill is one use for the whole run:
## spend it in a pinch, or save it for a boss.
const COMPANION_SKILLS := {
	"goblin": {"skill": "계산", "desc": "지금 이길 확률과 따라갈 만한지를 계산해 준다", "charges": 1},
	"rat": {"skill": "훔쳐보기", "desc": "상대의 숨긴 것을 하나 훔쳐본다", "charges": 1},
	"mimic": {"skill": "비상금", "desc": "이번 판에 걸어 두면, 지는 경우 잃은 칩 절반을 돌려준다", "charges": 1},
	"imp": {"skill": "속삭임", "desc": "상대의 속셈을 귓속말로 알려 준다", "charges": 1},
	"armor": {"skill": "방패", "desc": "이번 판에 걸어 두면, 지는 경우 한 번 막아 준다", "charges": 1},
	"cerberus": {"skill": "냄새", "desc": "상대가 숨긴 것의 냄새를 맡아 대충 알려 준다", "charges": 1},
	# Floor 4 monsters. So far only their liar's dice skills exist (floors 6-9 add the rest).
	"arachne": {"skill": "별 세기", "desc": "상대 컵 속 별(1)이 몇 개인지 알려 준다", "charges": 1},
	"gargoyle": {"skill": "돌 얼굴", "desc": "이번 판 한 번, 상대가 '거짓말!'을 못 하고 더 불러야 한다", "charges": 1},
}
## The same companions do something that fits each game. Missing entries fall back to
## COMPANION_SKILLS. Uses are still shared: one per run, whatever the game.
const GAME_SKILLS := {
	"holdem": {
		"armor": {"skill": "엄호", "desc": "이번 판에 걸어 두면, 폴드해도 건 칩을 돌려받는다"},
		"cerberus": {"skill": "냄새", "desc": "상대 손패에 페어가 있는지, 큰 카드(10 이상)가 몇 장인지 맡는다"},
	},
	"oddeven": {
		"armor": {"skill": "방패", "desc": "이번 판에 걸어 두면, 지더라도 칩을 하나도 잃지 않는다"},
		"cerberus": {"skill": "냄새", "desc": "사발 밑 구슬이 많은지(4·5개) 적은지(1~3개) 맡는다"},
	},
	"liar": {
		"goblin": {"skill": "계산", "desc": "지금 선언이 맞을 확률을 내 주사위로 계산해 준다"},
		"rat": {"skill": "훔쳐보기", "desc": "상대 컵 속 주사위 두 개를 훔쳐본다"},
		"mimic": {"skill": "되굴리기", "desc": "내 주사위 중 쓸모없는 것들을 삼켰다가 다시 굴려 준다 (내 첫 선언 전까지)"},
		"imp": {"skill": "속삭임", "desc": "상대가 방금 한 선언이 진짜인지 허세인지 귓속말로 알려 준다"},
		"armor": {"skill": "방패", "desc": "이번 판에 걸어 두면, 져도 참가비만큼만 잃는다"},
		"cerberus": {"skill": "냄새", "desc": "상대 컵 속에 지금 선언한 눈이 없는지, 조금인지, 많은지 맡는다"},
	},
	"blackjack": {
		"goblin": {"skill": "계산", "desc": "한 장 더 받으면 터질 확률과, 지금 멈추면 이길 확률을 계산해 준다"},
		"rat": {"skill": "훔쳐보기", "desc": "상대가 엎은 카드를 훔쳐본다"},
		"mimic": {"skill": "삼키기", "desc": "방금 받은 카드 한 장을 삼켜 없던 일로 만든다"},
		"imp": {"skill": "밑장 보기", "desc": "다음에 나올 카드를 귓속말로 알려 준다"},
		"armor": {"skill": "방패", "desc": "이번 판에 걸어 두면, 21을 넘겨도 한 번은 무승부로 막아 준다"},
		"cerberus": {"skill": "냄새", "desc": "상대가 엎은 카드가 큰지 작은지 냄새로 맡는다"},
	},
}

## Permanent upgrades bought with infamy at the altar on floor 1. One cost per level.
const UPGRADES := {
	"purse": {"name": "두둑한 주머니", "desc": "시작 영혼 칩 +5", "costs": [5, 10, 15, 25]},
	"bounty": {"name": "현상금 사냥꾼", "desc": "몬스터 현상금 +50%", "costs": [8, 16]},
	"rumor": {"name": "소문 관리", "desc": "허세꾼 평판이 25%로 시작해서 블러프가 잘 통한다", "costs": [10]},
	"hands": {"name": "손버릇", "desc": "동료 능력을 한 번씩 더 쓸 수 있다", "costs": [20]},
	"soul": {"name": "질긴 영혼", "desc": "한 판에 한 번, 칩이 바닥나도 그 층 기본 판돈 5배(1층 20칩)로 버틴다", "costs": [25]},
}
const UPGRADE_ORDER := ["purse", "bounty", "rumor", "hands", "soul"]

## Every opponent in the castle. art: sprite name prefix in assets/sprites and assets/table.
var opponents := {
	"goblin": {
		"name": "고블린 계산원",
		"personality": OpponentAI.Personality.CALCULATOR,
		"chips": 24,
		"art": "goblin",
		"color": Color(0.42, 0.6, 0.3),
		"companion": "확률을 대충 계산해 준다",
		"bounty": 8,
	},
	"rat": {
		"name": "쥐 허풍쟁이",
		"personality": OpponentAI.Personality.BLUFFER,
		"chips": 20,
		"bounty": 8,
		"art": "rat",
		"color": Color(0.58, 0.52, 0.5),
		"companion": "상대 패 한 장을 훔쳐본다",
	},
	"mimic": {
		"name": "미믹 수집가",
		"personality": OpponentAI.Personality.MIMIC,
		"chips": 56,
		"bounty": 20,
		"art": "mimic",
		"color": Color(0.85, 0.62, 0.25),
		"companion": "상자 속 비상금을 꺼내 준다",
	},
	"imp": {
		"name": "임프 타짜",
		"personality": OpponentAI.Personality.IMP,
		"chips": 48,
		"bounty": 20,
		"art": "imp",
		"color": Color(0.85, 0.2, 0.18),
		"companion": "상대 속셈을 귓속말로 알려 준다",
	},
	"armor": {
		"name": "갑옷 파수꾼",
		"personality": OpponentAI.Personality.ARMOR,
		"chips": 84,
		"bounty": 32,
		"art": "armor",
		"color": Color(0.62, 0.66, 0.74),
		"companion": "방패로 한 번 막아 준다",
	},
	"cerberus": {
		"name": "케르베로스 삼둥이",
		"personality": OpponentAI.Personality.CERBERUS,
		"chips": 76,
		"bounty": 32,
		"art": "cerberus",
		"color": Color(0.32, 0.26, 0.3),
		"companion": "숨긴 것의 냄새를 맡는다",
	},
	# Floor 4, the forbidden archive. The arachne is an apprentice of Arachne, the liar's
	# dice queen of the four heavenly kings (floor 38).
	"arachne": {
		"name": "아라크네 사서",
		"personality": OpponentAI.Personality.ARACHNE,
		"chips": 96,
		"bounty": 44,
		"art": "arachne",
		"color": Color(0.56, 0.42, 0.7),
		"companion": "남의 주사위를 계산해 준다",
	},
	"gargoyle": {
		"name": "가고일 꼬마",
		"personality": OpponentAI.Personality.GARGOYLE,
		"chips": 88,
		"bounty": 44,
		"art": "gargoyle",
		"color": Color(0.55, 0.58, 0.6),
		"companion": "돌처럼 버텨 준다",
	},
}

## Floors built so far. The rest of the 40 are in docs/GDD.md.
const FLOORS := {
	1: {"area": "지하 감옥", "subtitle": "규칙을 배우는 곳", "bg": "floor1_bg", "cold": false, "opponents": ["goblin", "rat"], "blinds": [2, 4],
		"intro": ""},
	2: {"area": "보물 창고", "subtitle": "홀짝 · 몸짓을 읽는 곳", "bg": "floor2_bg", "cold": true, "opponents": ["mimic", "imp"], "blinds": [4, 8], "bets": [5, 12],
		"intro": "2층은 홀짝. 쥔 구슬이 홀인지 짝인지, 몸짓을 보고 맞혀라."},
	3: {"area": "근위대 병영", "subtitle": "블랙잭 · 21을 넘기지 마라", "bg": "floor3_bg", "cold": false, "opponents": ["armor", "cerberus"], "blinds": [6, 12], "ante": 8,
		"intro": "3층은 블랙잭. 엎어 둔 카드는 몸짓으로 읽어라."},
	4: {"area": "금서 서고", "subtitle": "라이어 다이스 · 거짓 선언을 가려내라", "bg": "floor4_bg", "cold": false, "opponents": ["arachne", "gargoyle"], "blinds": [8, 16], "ante": 10,
		"intro": "4층은 라이어 다이스. 선언이 진짜인지, 몸짓을 보고 가려내라."},
	5: {"area": "마왕군 오락실", "subtitle": "휴식층 · 한 판 최대 5칩", "bg": "floor5_bg", "cold": false, "opponents": [], "rest": true,
		"intro": "5층은 휴식층. 경마, 슬롯, 대소 주사위, 복권을 가볍게 한 판씩."},
}
const LAST_BUILT_FLOOR := 5

## Phone (touch) layout: on Android/iOS, or with SOULSTAKES_TOUCH=1 for desktop testing.
## The 1280x720 canvas is shown about 1.5x on a 1080 px tall phone, so buttons get at least
## TOUCH_MIN_TAP canvas px (about 5-6 mm) each way and text at least TOUCH_MIN_FONT px.
const TOUCH_MIN_TAP := 56.0
const TOUCH_MIN_FONT := 16
var touch_ui := OS.has_feature("mobile") or OS.get_environment("SOULSTAKES_TOUCH") == "1"
var soul_chips := START_CHIPS
var floor_number := 1
var bluff_attempts := 0
var bluffs_caught := 0
var defeated := {}
var opponent_chips := {}
## Opponent ids that joined the player, in the order they were beaten.
var companions: Array[String] = []
## companion id -> uses left in this run (they never refill).
var companion_charges := {}
var floor_start_chips := START_CHIPS
var revive_used := false
## The first right read of this run already paid its infamy bonus.
var first_read_done := false
## Hands played against each monster in this run (floor-1 habits start out unmistakable).
var hands_vs := {}

# Meta progress, saved to META_PATH and kept between runs.
var infamy := 0
var run_infamy := 0
var upgrades := {}
var best_floor := 1
var best_chips := START_CHIPS
var runs := 1
## The opening story has been watched (or skipped) once; saved with the meta progress.
var story_seen := false
## Watching it again from the title screen: it ends back on the title instead of the first floor.
var opening_replay := false
## Where save_meta/load_meta read and write (tests point it at a scratch file).
var meta_path := META_PATH
## Off in test and tool runs (headless or --script) so they never read or write the player's save.
var persist: bool = DisplayServer.get_name() != "headless" and not OS.get_cmdline_args().has("--script")
var current_opponent_id := ""
var player_floor_position := Vector2.ZERO
var has_floor_position := false
var last_message := ""
## Knowledge the player keeps even after losing a run (roguelike meta-progress).
var notebook := TellNotebook.new()
var tutorial_done := {}
## One-line table tips already shown (saved, so each tip appears once per save).
var tips_seen := {}
## The altar was pointed out after a first read (saved, shown once per save).
var altar_hint_seen := false
var hands_played := {}

var music_on := true
var _music_players := {}
var _music_fades := {}
var _current_music := ""
var _current_track := ""
var _tension_on := false
## Which file each track really got (for the music check): "" = none at all.
var music_loaded := {}
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _switching := false
var _hush_tween: Tween


## A button's minimum size, grown to a finger-sized target in the phone layout.
func tap_size(size: Vector2) -> Vector2:
	if not touch_ui:
		return size
	return Vector2(maxf(size.x, TOUCH_MIN_TAP), maxf(size.y, TOUCH_MIN_TAP))


## A font size, raised to the smallest size readable on a phone in the phone layout.
func font_px(size: int) -> int:
	return maxi(size, TOUCH_MIN_FONT) if touch_ui else size


func _ready() -> void:
	load_meta()
	soul_chips = start_chips()
	floor_start_chips = soul_chips
	_setup_input()
	_setup_music()
	if "--music-check" in OS.get_cmdline_user_args():
		_music_check_and_quit.call_deferred()
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 100
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0, 0, 0, 0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade_rect)


func opponent(id: String) -> Dictionary:
	var data: Dictionary = opponents.get(id, opponents["goblin"]).duplicate()
	data["id"] = id if opponents.has(id) else "goblin"
	data["chips"] = opponent_chips.get(data["id"], data["chips"])
	return data


## 0..1, how much of a bluffer the castle thinks the player is. Starts at 0.5
## (0.25 with the "rumor" upgrade, which counts two honest bets in advance).
func bluff_reputation() -> float:
	var head_start := 2 * upgrade_level("rumor")
	return float(bluffs_caught + 1) / float(bluff_attempts + 2 + head_start)


func reputation_text() -> String:
	return "허세꾼 평판 %d%%" % roundi(bluff_reputation() * 100.0)


func record_bluff(caught: bool) -> void:
	bluff_attempts += 1
	if caught:
		bluffs_caught += 1


func count_hand(game_id: String) -> void:
	hands_played[game_id] = int(hands_played.get(game_id, 0)) + 1
	if current_opponent_id != "":
		hands_vs[current_opponent_id] = int(hands_vs.get(current_opponent_id, 0)) + 1


## A hand won by reading the monster's habit right. The first one of a run pays
## FIRST_READ_INFAMY at once; returns the infamy paid (0 after the first).
func reward_first_read() -> int:
	if first_read_done:
		return 0
	first_read_done = true
	add_infamy(FIRST_READ_INFAMY)
	return FIRST_READ_INFAMY


## True once per save: the first time a read pays, point the player at the altar.
func take_altar_hint() -> bool:
	if altar_hint_seen:
		return false
	altar_hint_seen = true
	save_meta()
	return true


## True the first time a tip id is asked for (then remembered in the save).
func take_tip(id: String) -> bool:
	if tips_seen.get(id, false):
		return false
	tips_seen[id] = true
	return true


## The very first hold'em hand of a save deals a set deck (first10min.md ②).
func first_hand_scripted() -> bool:
	return int(hands_played.get("holdem", 0)) == 0 and floor_number == 1


func mark_defeated(id: String) -> void:
	defeated[id] = true
	if not companions.has(id):
		companions.append(id)
		companion_charges[id] = int(COMPANION_SKILLS[id]["charges"]) + upgrade_level("hands")
	add_infamy(3 * floor_number)


## Chips paid for beating a monster. Adds them to the soul chips and returns the amount.
func claim_bounty(id: String) -> int:
	var amount := roundi(int(opponents[id].get("bounty", 0)) * (1.0 + 0.5 * upgrade_level("bounty")))
	soul_chips += amount
	note_chips()
	return amount


func companion_names() -> Array[String]:
	var names: Array[String] = []
	for id in companions:
		names.append(opponents[id]["name"])
	return names


func has_companion(id: String) -> bool:
	return companions.has(id)


func charges_left(id: String) -> int:
	return int(companion_charges.get(id, 0))


## Spends one use of a companion's skill at this table. False when none are left.
func use_companion(id: String) -> bool:
	if charges_left(id) <= 0:
		return false
	companion_charges[id] = charges_left(id) - 1
	return true


## A companion's skill name and text for one game (falls back to the shared one).
func companion_skill(id: String, game_id: String = "") -> Dictionary:
	var skill: Dictionary = COMPANION_SKILLS.get(id, {"skill": "", "desc": "", "charges": 1}).duplicate()
	var by_game: Dictionary = GAME_SKILLS.get(game_id, {})
	skill.merge(by_game.get(id, {}), true)
	return skill


## Blackjack and liar's dice ante for this floor (each side puts this in before the cards).
func ante() -> int:
	if FLOORS.has(floor_number) and floor_data().has("ante"):
		return int(floor_data()["ante"])
	return base_stake()


func floor_game(floor_index: int = -1) -> String:
	return FLOOR_GAMES.get(floor_number if floor_index < 0 else floor_index, "holdem")


## Odd-even bet range for this floor: [min, max].
func bets() -> Array:
	var f := floor_number
	if FLOORS.has(f) and floor_data().has("bets"):
		return floor_data()["bets"]
	return [base_stake(f), _boss_scaled(f, 5 * f)]


func blinds() -> Array:
	var f := floor_number
	if FLOORS.has(f) and floor_data().has("blinds"):
		return floor_data()["blinds"]
	var u := base_stake(f)
	return [ceili(u / 2.0), u]


## Base stake u(f) (first10min.md §3-2): hold'em big blind = odd-even minimum bet =
## blackjack / liar's dice ante. Floors 1-4 keep their PR #7 table values; from floor 6 on
## u = 2n, and boss rooms (10, 15, 19, 20) play at 1.5u (rounded up).
func base_stake(floor_index: int = -1) -> int:
	var f := floor_number if floor_index < 0 else floor_index
	if FLOORS.has(f):
		var data: Dictionary = FLOORS[f]
		if data.has("ante"):
			return int(data["ante"])
		if data.has("bets") and FLOOR_GAMES.get(f, "") == "oddeven":
			return int(data["bets"][0])
		if data.has("blinds") and FLOOR_GAMES.get(f, "") == "holdem":
			return int(data["blinds"][1])
		if data.get("rest", false):
			# The rest floor has no tables; it borrows the floor below.
			return base_stake(f - 1)
	return _boss_scaled(f, 2 * f)


func is_boss_floor(floor_index: int = -1) -> bool:
	return BOSS_FLOORS.has(floor_number if floor_index < 0 else floor_index)


func _boss_scaled(f: int, value: int) -> int:
	return ceili(value * BOSS_STAKE_SCALE) if BOSS_FLOORS.has(f) else value


func revive_chips() -> int:
	return REVIVE_STAKES * base_stake()


func start_chips() -> int:
	return START_CHIPS + 5 * upgrade_level("purse")


## Used once per run: brings the player back from zero chips.
func try_revive() -> bool:
	if revive_used or upgrade_level("soul") == 0:
		return false
	revive_used = true
	soul_chips = revive_chips()
	return true


func note_chips() -> void:
	if soul_chips > best_chips:
		best_chips = soul_chips
		save_meta()


# ---------------------------------------------------------------- infamy (meta progress)

func add_infamy(amount: int) -> void:
	infamy += amount
	run_infamy += amount
	save_meta()


func upgrade_level(id: String) -> int:
	return int(upgrades.get(id, 0))


func upgrade_maxed(id: String) -> bool:
	return upgrade_level(id) >= UPGRADES[id]["costs"].size()


func upgrade_cost(id: String) -> int:
	if upgrade_maxed(id):
		return 0
	return UPGRADES[id]["costs"][upgrade_level(id)]


func buy_upgrade(id: String) -> bool:
	if upgrade_maxed(id) or infamy < upgrade_cost(id):
		return false
	infamy -= upgrade_cost(id)
	upgrades[id] = upgrade_level(id) + 1
	# A bigger purse pays out at once while the run is still at its start.
	if id == "purse" and floor_number == 1 and defeated.is_empty():
		soul_chips += 5
		floor_start_chips += 5
	save_meta()
	return true


func save_meta() -> void:
	if not persist:
		return
	var config := ConfigFile.new()
	config.set_value("meta", "infamy", infamy)
	config.set_value("meta", "upgrades", upgrades)
	config.set_value("meta", "best_floor", best_floor)
	config.set_value("meta", "best_chips", best_chips)
	config.set_value("meta", "runs", runs)
	config.set_value("meta", "notebook", notebook.entries)
	config.set_value("meta", "tutorial_done", tutorial_done)
	config.set_value("meta", "hands_played", hands_played)
	config.set_value("meta", "story_seen", story_seen)
	config.set_value("meta", "tips_seen", tips_seen)
	config.set_value("meta", "altar_hint_seen", altar_hint_seen)
	config.save(meta_path)


func load_meta() -> void:
	if not persist:
		return
	var config := ConfigFile.new()
	if config.load(meta_path) != OK:
		return
	infamy = config.get_value("meta", "infamy", 0)
	upgrades = config.get_value("meta", "upgrades", {})
	best_floor = config.get_value("meta", "best_floor", 1)
	best_chips = config.get_value("meta", "best_chips", START_CHIPS)
	runs = config.get_value("meta", "runs", 1)
	notebook.entries = config.get_value("meta", "notebook", {})
	tutorial_done = config.get_value("meta", "tutorial_done", {})
	hands_played = config.get_value("meta", "hands_played", {})
	story_seen = config.get_value("meta", "story_seen", false)
	tips_seen = config.get_value("meta", "tips_seen", {})
	altar_hint_seen = config.get_value("meta", "altar_hint_seen", false)


func floor_data() -> Dictionary:
	return FLOORS.get(floor_number, FLOORS[LAST_BUILT_FLOOR])


func floor_opponents() -> Array:
	return floor_data()["opponents"]


## True when every table on the current floor is beaten (the stairs open).
func all_defeated() -> bool:
	for id in floor_opponents():
		if not defeated.has(id):
			return false
	return true


func can_go_up() -> bool:
	return all_defeated() and FLOORS.has(floor_number + 1)


## From the title screen into the first floor.
func start_game() -> void:
	has_floor_position = false
	if OpeningStory.should_play(story_seen):
		opening_replay = false
		_switch_to(OPENING_SCENE)
		return
	_switch_to(FLOOR_SCENE)


## Title screen's rewatch button.
func replay_opening() -> void:
	opening_replay = true
	_switch_to(OPENING_SCENE)


## The opening ended or was skipped: remember it, then go on to the first floor (or back to the title).
func finish_opening() -> void:
	story_seen = true
	save_meta()
	_switch_to(TITLE_SCENE if opening_replay else FLOOR_SCENE)
	opening_replay = false


func go_up() -> void:
	var cleared := floor_number
	add_infamy(5 * cleared)
	var summary := "%d층 돌파!  영혼 칩 %d → %d  ·  악명 +%d" % [cleared, floor_start_chips, soul_chips, 5 * cleared]
	floor_number += 1
	floor_start_chips = soul_chips
	if floor_number > best_floor:
		best_floor = floor_number
		save_meta()
	has_floor_position = false
	last_message = summary + "\n" + floor_data()["intro"]
	_switch_to(FLOOR_SCENE)


func enter_table(id: String, from_position: Vector2) -> void:
	current_opponent_id = id
	player_floor_position = from_position
	has_floor_position = true
	_switch_to(GAME_SCENES.get(floor_game(), TABLE_SCENE))


func leave_table(message: String, opponent_chips_left: int) -> void:
	opponent_chips[current_opponent_id] = opponent_chips_left
	note_chips()
	save_meta()
	last_message = message
	_switch_to(FLOOR_SCENE)


func game_over() -> void:
	var reached := floor_number
	var earned := run_infamy
	runs += 1
	run_infamy = 0
	revive_used = false
	first_read_done = false
	hands_vs.clear()
	companion_charges.clear()
	soul_chips = start_chips()
	floor_start_chips = soul_chips
	floor_number = 1
	bluff_attempts = 0
	bluffs_caught = 0
	defeated.clear()
	opponent_chips.clear()
	companions.clear()
	has_floor_position = false
	save_meta()
	last_message = "영혼 칩을 모두 잃었다… %d층에서 쓰러졌다.  이번 판 악명 +%d (모은 악명 %d)\n입구의 악명 제단에서 영원히 강해질 수 있다." % [reached, earned, infamy]
	_switch_to(FLOOR_SCENE)


func _switch_to(path: String) -> void:
	if _switching:
		return
	_switching = true
	if path == FLOOR_SCENE:
		path = floor_scene()
	if _fade_rect == null or not is_inside_tree():
		# Called before the autoload is ready (unit tests run game_over() at load): switch
		# without the fade, or not at all when there is no tree yet.
		if is_inside_tree():
			get_tree().change_scene_to_file(path)
		_switching = false
		return
	var tween := create_tween()
	tween.tween_property(_fade_rect, "color:a", 1.0, FADE_TIME)
	await tween.finished
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	var back := create_tween()
	back.tween_property(_fade_rect, "color:a", 0.0, FADE_TIME)
	await back.finished
	_switching = false


# ---------------------------------------------------------------- music

func _setup_music() -> void:
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, "Music")
	# Stings get their own bus so the music duck under them doesn't duck them too.
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, "Sting")
	for key in MUSIC_TRACKS:
		var stream := _load_track(key)
		if stream == null:
			continue
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.bus = "Sting" if key in ["victory", "defeat"] else "Music"
		player.volume_db = SILENT_DB
		add_child(player)
		_music_players[key] = player


## Exported-build smoke (`SoulStakes.exe -- --music-check`): prints which file every track
## got and quits, exit code 1 when a track fell back to an old file or is missing.
func _music_check_and_quit() -> void:
	var good := 0
	for key in MUSIC_TRACKS:
		var want: String = MUSIC_TRACKS[key]["file"]
		var got: String = music_loaded.get(key, "")
		var player: AudioStreamPlayer = _music_players.get(key)
		var ok := got == want and player != null and player.stream.get_length() > 1.0
		if ok:
			good += 1
		print("MUSIC %s: %s -> %s (%.1f s)" % ["ok" if ok else "FAIL", key, got if got != "" else "missing", player.stream.get_length() if player else 0.0])
	print("MUSIC check: %d/%d tracks loaded" % [good, MUSIC_TRACKS.size()])
	get_tree().quit(0 if good == MUSIC_TRACKS.size() else 1)


## The track's file, or the old file when it is missing (null when neither is there).
func _load_track(key: String) -> AudioStream:
	var info: Dictionary = MUSIC_TRACKS[key]
	music_loaded[key] = ""
	for file in [info["file"], info["fallback"]]:
		if file == "" or not ResourceLoader.exists(MUSIC_DIR + file):
			continue
		var stream := load(MUSIC_DIR + file) as AudioStream
		if stream == null:
			continue
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = bool(info["loop"])
		music_loaded[key] = file
		return stream
	return null


## The track and level for a place: "lobby", "opening", "floor" (this floor's map) or
## "table" (this floor's table / rest games).
func _music_for(place: String) -> Array:
	if place in ["lobby", "opening"]:
		return [place, MUSIC_DB[place]]
	var track: String = GAME_MUSIC.get(FLOOR_GAMES.get(floor_number, "holdem"), "floor1")
	if track == "floor5":
		return [track, MUSIC_DB["rest"]]
	return [track, MUSIC_DB["map"] if place == "floor" else MUSIC_DB["table"]]


## "lobby", "opening", "floor" or "table". Cross-fades from whatever is playing; the same
## track (a floor's map and its table) just changes level. The tension layer goes quiet.
func play_music(place: String) -> void:
	var pick := _music_for(place)
	var track: String = pick[0]
	if place == _current_music and track == _current_track:
		return
	_current_music = place
	_tension_on = false
	for other in _music_players:
		if other in ["victory", "defeat"]:
			continue
		var player: AudioStreamPlayer = _music_players[other]
		if other == track:
			if not player.playing:
				player.play()
			_fade(other, float(pick[1]), 1.2, false)
		elif player.playing:
			_fade(other, SILENT_DB, 0.9, true)
	_current_track = track


## On when the monster is under 25% of its chips (fear band "terrified").
## Floors 1-4: the tension layer rides on the table track, TENSION_OVERLAY_DB under it, started
## at the same position (same 96 BPM grid). Floor 5: it crossfades in place of the rest track.
func set_tension_layer(on: bool) -> void:
	if on == _tension_on or _current_music != "table" or not _music_players.has("tension"):
		return
	_tension_on = on
	var tension: AudioStreamPlayer = _music_players["tension"]
	var base: AudioStreamPlayer = _music_players.get(_current_track)
	var table_db := float(_music_for("table")[1])
	if _current_track == "floor5":
		if on:
			tension.play(0.0)
			_fade("tension", table_db, TENSION_SWAP_FADE, false)
			if base:
				_fade(_current_track, SILENT_DB, TENSION_SWAP_FADE, false)
		else:
			_fade("tension", SILENT_DB, TENSION_SWAP_FADE, true)
			if base:
				_fade(_current_track, table_db, TENSION_SWAP_FADE, false)
		return
	if on:
		if not tension.playing:
			tension.play(base.get_playback_position() if base and base.playing else 0.0)
		_fade("tension", table_db + TENSION_OVERLAY_DB, TENSION_FADE_IN, false)
	else:
		_fade("tension", SILENT_DB, TENSION_FADE_OUT, true)


func tension_layer_on() -> bool:
	return _tension_on


## Win / lose sting: the music bus ducks to -12 dB for the sting, then comes back over 1.5 s.
func play_sting(won: bool) -> void:
	var key := "victory" if won else "defeat"
	var player: AudioStreamPlayer = _music_players.get(key)
	if player == null:
		return
	player.volume_db = MUSIC_DB["sting"]
	player.play()
	var bus := AudioServer.get_bus_index("Music")
	if _hush_tween and _hush_tween.is_valid():
		_hush_tween.kill()
	var set_db := func(db: float) -> void: AudioServer.set_bus_volume_db(bus, db)
	_hush_tween = create_tween()
	_hush_tween.tween_method(set_db, AudioServer.get_bus_volume_db(bus), -12.0, 0.3)
	_hush_tween.tween_interval(maxf(player.stream.get_length() - 1.0, 0.5))
	_hush_tween.tween_method(set_db, -12.0, 0.0, 1.5)


## The all-in hush: the whole music bus dips for `seconds`, then comes back.
func hush_music(seconds: float) -> void:
	var bus := AudioServer.get_bus_index("Music")
	if bus < 0:
		return
	if _hush_tween and _hush_tween.is_valid():
		_hush_tween.kill()
	var set_db := func(db: float) -> void: AudioServer.set_bus_volume_db(bus, db)
	_hush_tween = create_tween()
	_hush_tween.tween_method(set_db, AudioServer.get_bus_volume_db(bus), -20.0, 0.12)
	_hush_tween.tween_interval(maxf(seconds - 0.12, 0.0))
	_hush_tween.tween_method(set_db, -20.0, 0.0, 0.5)


## Old continuous tension hook (pot share). The tension music now follows the monster's
## chips (set_tension_layer); kept so older callers still compile.
func set_tension(_value: float) -> void:
	pass


## One volume fade per track at a time: a new fade replaces the running one.
func _fade(key: String, target_db: float, seconds: float, stop_after: bool) -> void:
	var running: Tween = _music_fades.get(key)
	if running and running.is_valid():
		running.kill()
	var player: AudioStreamPlayer = _music_players[key]
	var tween := create_tween()
	tween.tween_property(player, "volume_db", target_db, seconds)
	if stop_after:
		tween.tween_callback(player.stop)
	_music_fades[key] = tween


func toggle_music() -> void:
	music_on = not music_on
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), not music_on)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Sting"), not music_on)


func music_button_text() -> String:
	return "음악 끄기" if music_on else "음악 켜기"


func _setup_input() -> void:
	_add_keys("move_left", [KEY_A, KEY_LEFT])
	_add_keys("move_right", [KEY_D, KEY_RIGHT])
	_add_keys("move_up", [KEY_W, KEY_UP])
	_add_keys("move_down", [KEY_S, KEY_DOWN])
	_add_keys("interact", [KEY_E, KEY_SPACE, KEY_ENTER])


func _add_keys(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)


# ---------------------------------------------------------------- rest floor (floor 5)

## Floors that use their own 2D scene instead of FLOOR_SCENE.
const FLOOR_SCENES := {5: RestFloor.FLOOR_SCENE}


func floor_scene() -> String:
	return FLOOR_SCENES.get(floor_number, FLOOR_SCENE)


func is_rest_floor() -> bool:
	return bool(floor_data().get("rest", false))


## From a rest-floor booth into its mini game. current_opponent_id holds the game id.
func enter_rest_game(game_id: String, from_position: Vector2) -> void:
	current_opponent_id = game_id
	player_floor_position = from_position
	has_floor_position = true
	_switch_to(RestFloor.SCENE)


func leave_rest_game(message: String) -> void:
	note_chips()
	save_meta()
	last_message = message
	_switch_to(FLOOR_SCENE)
