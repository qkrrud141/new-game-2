extends SceneTree
func _initialize():
	var args := OS.get_cmdline_user_args()
	root.transparent_bg = true
	var doc := GLTFDocument.new(); var state := GLTFState.new()
	doc.append_from_file(args[0], state)
	var scene: Node3D = doc.generate_scene(state)
	root.add_child(scene)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.75
	root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-35, -25, 0); sun.light_energy = 0.8; root.add_child(sun)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = float(args[2]); cam.position = Vector3(0, float(args[3]), 3.0)
	root.add_child(cam)
	await process_frame; await process_frame; await process_frame
	root.get_viewport().get_texture().get_image().save_png(args[1])
	quit()
