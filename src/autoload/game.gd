extends Node
## Global run state and the switch between the 2D floor and the 3D table.
## Registered as the autoload "Game" in project.godot.

const FLOOR_SCENE := "res://scenes/floor_2d.tscn"
const TABLE_SCENE := "res://scenes/table_3d.tscn"
const START_CHIPS := 30
const FADE_TIME := 0.35

## Prototype floor 1 opponents. personality: OpponentAI.Personality value.
var opponents := {
	"goblin": {
		"name": "고블린 계산원",
		"personality": OpponentAI.Personality.CALCULATOR,
		"chips": 24,
		"color": Color(0.42, 0.6, 0.3),
		"companion": "확률을 대충 계산해 준다",
	},
	"rat": {
		"name": "쥐 허풍쟁이",
		"personality": OpponentAI.Personality.BLUFFER,
		"chips": 20,
		"color": Color(0.58, 0.52, 0.5),
		"companion": "상대 패 한 장을 훔쳐본다",
	},
}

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

var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _switching := false


func _ready() -> void:
	_setup_input()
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


func all_defeated() -> bool:
	for id in opponents:
		if not defeated.has(id):
			return false
	return true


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
