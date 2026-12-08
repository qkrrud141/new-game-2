extends SceneTree
## Mid-match (no result card) and match-end result card, at 1024x608.
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 \
##   --resolution 1024x608 --script res://tests/screenshot_match_end.gd -- <out_dir>

var out_dir := "user://shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	var game: Node = root.get_node("Game")
	game.floor_number = 1
	game.soul_chips = 40
	game.enter_table("goblin", Vector2(400, 420))
	await create_timer(1.6).timeout
	var table: Node = current_scene
	if table._overlay.visible:
		table._overlay_skip.pressed.emit()
	# Fold the first hand so it ends quickly, then catch the brief pause before the next deal.
	var mid := false
	for i in 400:
		await create_timer(0.05).timeout
		if table.phase == table.Phase.RESULT and not table._result_panel.visible and table.player_stack > 0 and table.opp_stack > 0:
			await create_timer(0.35).timeout
			_shot("mid_hand_no_panel.png")
			mid = true
			break
		if not table._fold_button.disabled:
			table._fold_button.pressed.emit()
		elif not table._call_button.disabled:
			table._call_button.pressed.emit()
	if not mid:
		print("SHOT note: missed the pause between hands")
		_shot("mid_hand_no_panel.png")

	# End the match during the same pause so a dealing next hand cannot cover the card.
	var prefix := "승리! 내 투 페어(킹과 7) vs 상대 원 페어(9).\n상대 카드: ♠9 ♦4\n악명 +1\n본 버릇을 수첩에 적었다.\n고블린 계산원이(가) 열받았다! (분노 1/2)"
	table.opp_stack = 0
	table._end_match(prefix)
	await create_timer(1.6).timeout
	_shot("match_end_panel.png")
	var panel: Control = table._result_panel
	var view: Rect2 = table._ui.get_global_rect()
	print("panel %s in %s, leave %s, visible %s" % [
		panel.get_global_rect(), view, table._leave_button.get_global_rect(), panel.visible])
	quit()


func _shot(file_name: String) -> void:
	var image := root.get_texture().get_image()
	var path := out_dir.path_join(file_name)
	image.save_png(path)
	print("saved %s (%dx%d) panel=%s" % [
		path, image.get_width(), image.get_height(), current_scene._result_panel.visible])
