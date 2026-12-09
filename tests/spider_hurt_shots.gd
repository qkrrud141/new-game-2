extends SceneTree
## Screenshots of the floor 1 spider at the poker table: idle, then frames through a hit
## (chest bounce + wince). Run with xvfb like tests/ui_qa_screens.gd; arg: output dir.

var out_dir := "user://spider_hurt"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	var game: Node = root.get_node("Game")
	game.game_over()
	game.floor_number = 1
	game.soul_chips = 80
	game.player_floor_position = Vector2(96, 122)
	game.has_floor_position = true
	game.tutorial_done = {"holdem": true, "poker": true}
	await create_timer(0.8).timeout
	game.enter_table("goblin", Vector2(96, 122))
	var table: Node = null
	for i in 150:
		await create_timer(0.1).timeout
		if current_scene != null and current_scene.has_method("_monster_hurt"):
			table = current_scene
			break
	if table.get("_overlay") and table._overlay.visible:
		table._overlay_skip.pressed.emit()
	await create_timer(2.5).timeout
	print("soft bones: ", table._soft_bones.keys())
	_shot("0_idle.png")
	# Frame by frame through two hits, for a GIF.
	# Game time runs at a tenth so saving each frame keeps up; one shot per 1/30 s of game time.
	Engine.time_scale = 0.1
	var frame := 0
	for hit in 2:
		table._monster_hurt(1.0 if hit == 0 else 1.3)
		for i in 54:
			await create_timer(1.0 / 30.0).timeout
			_shot("gif_%03d.png" % frame)
			frame += 1
	Engine.time_scale = 1.0
	quit()


func _shot(file_name: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(out_dir.path_join(file_name))
