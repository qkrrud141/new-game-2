extends SceneTree
## Screenshots of the longest result card (a full win where the monster joins as a companion).
## Run: xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 \
##   --resolution 1024x608 --script res://tests/screenshot_result.gd -- <out_dir> <name>

var out_dir := "user://shots"
var tag := "result"
## "full": a full win with a new companion. "long": far more text than fits (it scrolls).
## "short": one ordinary hand, which should look exactly as before.
var mode := "full"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	if args.size() > 1:
		tag = args[1]
	if args.size() > 2:
		mode = args[2]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	var game: Node = root.get_node("Game")
	game.floor_number = 1
	game.enter_table("goblin", Vector2(400, 420))
	await create_timer(1.6).timeout
	var table: Node = current_scene
	if table._overlay.visible:
		table._overlay_skip.pressed.emit()
	for i in 300:
		if not table._call_button.disabled:
			break
		await create_timer(0.05).timeout
	# The text a real showdown leaves before the match ends (win, cards, infamy, notebook, tilt).
	var prefix := "승리! 내 투 페어(킹과 7) vs 상대 원 페어(9).\n상대 카드: ♠9 ♦4\n악명 +1\n본 버릇을 수첩에 적었다.\n고블린 계산원이(가) 열받았다! (분노 1/2)"
	if mode == "short":
		table._show_banner("승리 +4", Color(1.0, 0.82, 0.3))
		table._show_result("승리! 내 투 페어 vs 상대 원 페어.\n악명 +1", true)
	else:
		if mode == "long":
			for i in 8:
				prefix += "\n지난 판 기록 %d: 고블린 계산원이 계산을 틀렸다." % (i + 1)
		table.opp_stack = 0
		table._end_match(prefix)
	await create_timer(1.6).timeout
	_shot("%s_%s.png" % [tag, mode])
	quit()


func _shot(file_name: String) -> void:
	var image := root.get_texture().get_image()
	var path := out_dir.path_join(file_name)
	image.save_png(path)
	print("saved %s (%dx%d)" % [path, image.get_width(), image.get_height()])
	var panel: Control = current_scene._result_panel
	var view: Rect2 = current_scene._ui.get_global_rect()
	print("panel %s in %s, buttons %s" % [panel.get_global_rect(), view, current_scene._leave_button.get_global_rect()])
