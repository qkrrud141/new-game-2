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
	await create_timer(2.6).timeout
	_shot("2_table_deal.png")

	var table: Node = current_scene
	if not table._raise_button.disabled:
		table._raise_button.pressed.emit()
	for i in 400:
		if table._result_panel.visible or not table._call_button.disabled:
			break
		await process_frame
	await create_timer(0.6).timeout
	_shot("3_table_after_raise.png")
	if not table._result_panel.visible and not table._call_button.disabled:
		table._call_button.pressed.emit()
	for i in 400:
		if table._result_panel.visible:
			break
		await process_frame
	await create_timer(0.5).timeout
	_shot("4_table_result.png")
	quit()


func _shot(file_name: String) -> void:
	var image := root.get_viewport().get_texture().get_image()
	image.save_png(out_dir.path_join(file_name))
	print("saved ", out_dir.path_join(file_name))
