extends SceneTree
## Saves screenshots of the 2D floor and the 3D table (needs a display or xvfb, not --headless).
## Run: xvfb-run godot --path . --rendering-driver opengl3 --script res://tests/screenshot.gd -- <out_dir>

var out_dir := "user://shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	var game: Node = root.get_node("Game")

	change_scene_to_file("res://scenes/floor_2d.tscn")
	await create_timer(1.0).timeout
	_shot("1_floor.png")

	game.enter_table("goblin", Vector2(400, 420))
	await create_timer(1.6).timeout
	var table: Node = current_scene
	_shot("2_tutorial_page1.png")
	table._overlay_next.pressed.emit()
	await create_timer(0.3).timeout
	_shot("3_tutorial_ranks.png")
	table._overlay_skip.pressed.emit()

	await _wait_turn(table)
	await create_timer(1.2).timeout
	_shot("4_first_bet_with_hint.png")
	if not table._raise_button.disabled:
		table._raise_button.pressed.emit()
	elif not table._call_button.disabled:
		table._call_button.pressed.emit()
	await _wait_turn(table)
	await create_timer(0.4).timeout
	_shot("5_after_raise.png")

	for i in 12:
		await _wait_turn(table)
		if table._result_panel.visible:
			break
		if table._exchange_row.visible and not table._keep_button.disabled:
			_shot("6_exchange.png")
			table._swap1_button.pressed.emit()
		elif not table._call_button.disabled:
			table._call_button.pressed.emit()
	await create_timer(0.3).timeout
	_shot("7_result.png")
	quit()


func _wait_turn(table: Node) -> void:
	for i in 300:
		if table._result_panel.visible or not table._call_button.disabled:
			return
		if table._exchange_row.visible and not table._keep_button.disabled:
			return
		await create_timer(0.05).timeout


func _shot(file_name: String) -> void:
	var image := root.get_viewport().get_texture().get_image()
	image.save_png(out_dir.path_join(file_name))
	print("saved ", out_dir.path_join(file_name))
