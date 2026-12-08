extends SceneTree
## Mock-up shots of the opening story: every scene with its line typed out, one scene caught
## mid-typewriter, and the title with the rewatch button. Skip control is visible in all of them.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##   --resolution 1280x720 --script res://tests/screenshot_opening.gd -- <out_dir>

var out_dir := "user://shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	var game: Node = root.get_node("Game")
	game.story_seen = false
	game.start_game()
	await create_timer(1.4).timeout
	var scene: Node = current_scene
	scene.exit_on_finish = false
	for i in OpeningStory.scene_count():
		if i > 0:
			scene.advance()
			await create_timer(0.7).timeout
		if i == 1:
			# Catch scene 2 while its line is half typed.
			await create_timer(0.55).timeout
			_shot("opening_%d_typing.png" % (i + 1))
		while scene.typing:
			await create_timer(0.1).timeout
		await create_timer(0.4).timeout
		_shot("opening_%d.png" % (i + 1))
	scene.advance()
	await create_timer(0.1).timeout
	# After seeing it, the title offers a rewatch button.
	game.story_seen = true
	change_scene_to_file("res://scenes/title.tscn")
	await create_timer(2.5).timeout
	_shot("title_with_replay.png")
	game.story_seen = false
	quit()


func _shot(file_name: String) -> void:
	var image := root.get_texture().get_image()
	var path := out_dir.path_join(file_name)
	image.save_png(path)
	print("saved %s (%dx%d)" % [path, image.get_width(), image.get_height()])
