extends SceneTree
## Mid-match (no result card) and match-end result card for floor 3 blackjack, at 1024x608.
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 \
##   --resolution 1024x608 --script res://tests/screenshot_match_end_blackjack.gd -- <out_dir>

var out_dir := "user://shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	var game: Node = root.get_node("Game")
	game.floor_number = 3
	game.soul_chips = 40
	game.enter_table("armor", Vector2(224, 118))
	await create_timer(1.6).timeout
	var table: Node = current_scene
	if table._overlay.visible:
		table._overlay_skip.pressed.emit()

	var mid := false
	for i in 800:
		await create_timer(0.05).timeout
		if table.phase == table.Phase.RESULT and not table._result_panel.visible and table.player_stack > 0 and table.opp_stack > 0:
			await create_timer(0.35).timeout
			_shot("bj_mid_hand_no_panel.png")
			mid = true
			break
		if table.turn == table.Turn.ANSWER and table._answer_bar.visible:
			table._take_button.pressed.emit()
		elif table._player_can_act() and not table._stand_button.disabled:
			table._stand_button.pressed.emit()
	if not mid:
		print("SHOT note: missed the pause between blackjack hands")
		_shot("bj_mid_hand_no_panel.png")

	var prefix := "승리! 내 20 vs 상대 25 버스트.\n악명 +1\n본 버릇을 수첩에 적었다.\n갑옷 파수꾼이(가) 열받았다! (분노 1/2)"
	table.opp_stack = 0
	table._end_match(prefix)
	await create_timer(1.6).timeout
	_shot("bj_match_end_panel.png")
	var panel: Control = table._result_panel
	var view: Rect2 = table._ui.get_global_rect()
	var leave: Rect2 = table._leave_button.get_global_rect()
	print("panel %s in %s, leave %s, visible %s, fits %s, leave_fits %s" % [
		panel.get_global_rect(), view, leave, panel.visible,
		view.encloses(panel.get_global_rect()), view.encloses(leave)])
	quit()


func _shot(file_name: String) -> void:
	var image := root.get_texture().get_image()
	var path := out_dir.path_join(file_name)
	image.save_png(path)
	print("saved %s (%dx%d) panel=%s" % [
		path, image.get_width(), image.get_height(), current_scene._result_panel.visible])
