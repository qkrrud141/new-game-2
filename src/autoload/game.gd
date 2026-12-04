extends Node
## Global run state and the switch between the 2D floor and the 3D table.
## Registered as the autoload "Game" in project.godot.

const FLOOR_SCENE := "res://scenes/floor_2d.tscn"
const TABLE_SCENE := "res://scenes/table_3d.tscn"
const START_CHIPS := 30
const FADE_TIME := 0.35
const MUSIC := {
	"floor": preload("res://assets/music/floor_theme.ogg"),
	"table": preload("res://assets/music/table_base.ogg"),
	"tension": preload("res://assets/music/table_tension.ogg"),
}
const MUSIC_DB := {"floor": -11.0, "table": -9.0}
const SILENT_DB := -60.0

## Every opponent in the castle. art: sprite name prefix in assets/sprites and assets/table.
var opponents := {
	"goblin": {
		"name": "고블린 계산원",
		"personality": OpponentAI.Personality.CALCULATOR,
		"chips": 24,
		"art": "goblin",
		"color": Color(0.42, 0.6, 0.3),
		"companion": "확률을 대충 계산해 준다",
	},
	"rat": {
		"name": "쥐 허풍쟁이",
		"personality": OpponentAI.Personality.BLUFFER,
		"chips": 20,
		"art": "rat",
		"color": Color(0.58, 0.52, 0.5),
		"companion": "상대 패 한 장을 훔쳐본다",
	},
	"skeleton": {
		"name": "해골 노름꾼",
		"personality": OpponentAI.Personality.SKELETON,
		"chips": 30,
		"art": "skeleton",
		"color": Color(0.9, 0.87, 0.78),
		"companion": "한 번, 진 판의 손해를 절반으로 줄인다",
	},
	"bat": {
		"name": "박쥐 사기꾼",
		"personality": OpponentAI.Personality.BAT,
		"chips": 26,
		"art": "bat",
		"color": Color(0.45, 0.32, 0.6),
		"companion": "어둠 속에서 상대 버릇을 한 번 더 본다",
	},
}

## Floors built so far. The rest of the 40 are in docs/GDD.md.
const FLOORS := {
	1: {"area": "지하 감옥", "subtitle": "규칙을 배우는 곳", "bg": "floor1_bg", "cold": false, "opponents": ["goblin", "rat"],
		"intro": ""},
	2: {"area": "지하 감옥 깊은 곳", "subtitle": "버릇을 읽는 곳", "bg": "floor2_bg", "cold": true, "opponents": ["skeleton", "bat"],
		"intro": "2층 몬스터들의 버릇은 1층과 뜻이 다르다. 수첩을 새로 채우자."},
}
const LAST_BUILT_FLOOR := 2

var soul_chips := START_CHIPS
var floor_number := 1
var bluff_attempts := 0
var bluffs_caught := 0
var defeated := {}
var opponent_chips := {}
var companions: Array[String] = []
var current_opponent_id := ""
var player_floor_position := Vector2.ZERO
var has_floor_position := false
var last_message := ""
## Knowledge the player keeps even after losing a run (roguelike meta-progress).
var notebook := TellNotebook.new()
var tutorial_done := {}
var hands_played := {}

var music_on := true
var _music_players := {}
var _music_fades := {}
var _current_music := ""
var _tension := 0.0
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _switching := false


func _ready() -> void:
	_setup_input()
	_setup_music()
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


## 0..1, how much of a bluffer the castle thinks the player is. Starts at 0.5.
func bluff_reputation() -> float:
	return float(bluffs_caught + 1) / float(bluff_attempts + 2)


func reputation_text() -> String:
	return "허세꾼 평판 %d%%" % roundi(bluff_reputation() * 100.0)


func record_bluff(caught: bool) -> void:
	bluff_attempts += 1
	if caught:
		bluffs_caught += 1


func count_hand(game_id: String) -> void:
	hands_played[game_id] = int(hands_played.get(game_id, 0)) + 1


func mark_defeated(id: String) -> void:
	defeated[id] = true
	var data := opponent(id)
	companions.append(data["name"])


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


func go_up() -> void:
	floor_number += 1
	has_floor_position = false
	last_message = floor_data()["intro"]
	_switch_to(FLOOR_SCENE)


func enter_table(id: String, from_position: Vector2) -> void:
	current_opponent_id = id
	player_floor_position = from_position
	has_floor_position = true
	_switch_to(TABLE_SCENE)


func leave_table(message: String, opponent_chips_left: int) -> void:
	opponent_chips[current_opponent_id] = opponent_chips_left
	last_message = message
	_switch_to(FLOOR_SCENE)


func game_over() -> void:
	soul_chips = START_CHIPS
	floor_number = 1
	bluff_attempts = 0
	bluffs_caught = 0
	defeated.clear()
	opponent_chips.clear()
	companions.clear()
	has_floor_position = false
	last_message = "영혼 칩을 모두 잃었다… 마왕성 1층에서 다시 깨어났다."
	_switch_to(FLOOR_SCENE)


func _switch_to(path: String) -> void:
	if _switching:
		return
	_switching = true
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
	for key in MUSIC:
		var stream: AudioStreamOggVorbis = MUSIC[key]
		stream.loop = true
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.bus = "Music"
		player.volume_db = SILENT_DB
		add_child(player)
		_music_players[key] = player


## "floor" or "table". Cross-fades from whatever is playing; the table also starts its
## tension layer in sync (silent until set_tension raises it).
func play_music(key: String) -> void:
	if key == _current_music:
		return
	_current_music = key
	for other in _music_players:
		var player: AudioStreamPlayer = _music_players[other]
		var wanted: bool = other == key or (key == "table" and other == "tension")
		if wanted:
			if not player.playing:
				player.play()
			var target: float = MUSIC_DB.get(other, SILENT_DB) if other != "tension" else _tension_db()
			_fade(other, target, 1.2, false)
		elif player.playing:
			_fade(other, SILENT_DB, 0.9, true)
	if key == "table":
		var base: AudioStreamPlayer = _music_players["table"]
		var tension: AudioStreamPlayer = _music_players["tension"]
		tension.play(base.get_playback_position())


## 0 calm .. 1 everything on the line. Smoothly raises the heartbeat/strings layer.
func set_tension(value: float) -> void:
	value = clampf(value, 0.0, 1.0)
	if is_equal_approx(value, _tension):
		return
	_tension = value
	if _current_music == "table":
		_fade("tension", _tension_db(), 0.8, false)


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


func _tension_db() -> float:
	return SILENT_DB if _tension <= 0.01 else lerpf(-26.0, -7.0, _tension)


func toggle_music() -> void:
	music_on = not music_on
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), not music_on)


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
