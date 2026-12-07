extends SceneTree
func _initialize():
	var args := OS.get_cmdline_user_args()
	var doc := GLTFDocument.new(); var state := GLTFState.new()
	doc.append_from_file(args[0], state)
	var scene: Node3D = doc.generate_scene(state)
	root.add_child(scene)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.25, 0.25, 0.3)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.6
	root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40, -30, 0); root.add_child(sun)
	var yaw := float(args[2]) if args.size() > 2 else 0.0
	scene.rotation_degrees.y = yaw
	var cam := Camera3D.new(); cam.position = Vector3(0, 0.55, 1.9); cam.fov = 35; root.add_child(cam); cam.look_at(Vector3(0, 0.48, 0))
	await process_frame; await process_frame; await process_frame
	root.get_viewport().get_texture().get_image().save_png(args[1])
	quit()
