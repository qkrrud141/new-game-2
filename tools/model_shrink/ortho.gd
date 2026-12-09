extends SceneTree
## Orthographic render for reading landmarks: 1 px = (size / res) model units.
## Usage: ortho.gd -- in.glb out.png yaw center_x center_y size res
func _initialize():
	var a := OS.get_cmdline_user_args()
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	doc.append_from_file(a[0], st)
	var scene: Node3D = doc.generate_scene(st); root.add_child(scene)
	scene.rotation_degrees.y = float(a[2])
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.2, 0.2, 0.25)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE; env.environment.ambient_light_energy = 0.8
	root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-30, -20, 0); root.add_child(sun)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = float(a[5]); cam.position = Vector3(float(a[3]), float(a[4]), 3); root.add_child(cam)
	await process_frame; await process_frame; await process_frame
	root.get_viewport().get_texture().get_image().save_png(a[1]); quit()
