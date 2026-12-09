extends SceneTree
## Renders a rigged model with test bone poses (rotation degrees, position offset, scale).
## Usage: pose_test.gd -- in.glb out.png cx cy size mode   (mode: rest | hurt)
func _initialize():
	var a := OS.get_cmdline_user_args()
	var doc := GLTFDocument.new(); var st := GLTFState.new(); doc.append_from_file(a[0], st)
	var scene: Node3D = doc.generate_scene(st); root.add_child(scene)
	var sk: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	if a[5] == "hurt" or a[5] == "up":
		var g := 1.0
		var sgn := 1.0 if a[5] == "hurt" else -1.0
		_pose(sk, "breast_l", Vector3(14 * sgn, 0, 0), Vector3(0, -0.01 * sgn, 0), Vector3.ONE)
		_pose(sk, "breast_r", Vector3(11 * sgn, 0, 0), Vector3(0, -0.008 * sgn, 0), Vector3.ONE)
		_pose(sk, "eye_l", Vector3.ZERO, Vector3.ZERO, Vector3(1.06, 1.0 - 0.55 * g, 1))
		_pose(sk, "eye_r", Vector3.ZERO, Vector3.ZERO, Vector3(1.06, 1.0 - 0.55 * g, 1))
		_pose(sk, "brow", Vector3.ZERO, Vector3(0, -0.012 * g, 0.003), Vector3(0.9, 1, 1))
		_pose(sk, "lip_l", Vector3.ZERO, Vector3(-0.004, -0.012 * g, 0), Vector3.ONE)
		_pose(sk, "lip_r", Vector3.ZERO, Vector3(0.003, -0.006 * g, 0), Vector3.ONE)
		_pose(sk, "mouth", Vector3.ZERO, Vector3(0, 0.002, 0), Vector3(1.0 - 0.12 * g, 1.0 - 0.5 * g, 1))
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.2, 0.2, 0.25)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE; env.environment.ambient_light_energy = 0.8
	root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-30, -20, 0); root.add_child(sun)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = float(a[4]); cam.position = Vector3(float(a[2]), float(a[3]), 3); root.add_child(cam)
	await process_frame; await process_frame; await process_frame
	root.get_viewport().get_texture().get_image().save_png(a[1]); quit()

func _pose(sk: Skeleton3D, bone: String, rot: Vector3, off: Vector3, scl: Vector3) -> void:
	var i := sk.find_bone(bone)
	if i < 0:
		print("missing ", bone); return
	sk.set_bone_pose_rotation(i, Quaternion.from_euler(rot * PI / 180.0))
	sk.set_bone_pose_position(i, sk.get_bone_rest(i).origin + off)
	sk.set_bone_pose_scale(i, scl)
