extends SceneTree
## Gives an unrigged A-pose character a simple skeleton (hips, spine, head, two three-bone arms)
## and skin weights, then writes a skinned GLB.
## Usage: godot --headless --path . --script res://rig.gd -- in.glb out.glb <name>
## Landmarks per character were read off front and side orthographic renders (model units).

const RIGS := {
	"goblin": {"hips": 0.25, "neck": 0.5, "top": 0.98, "head_r": 0.2, "head_min_y": 0.55, "head_half_w": 0.5,
		"shoulder": Vector3(0.13, 0.46, 0.0), "elbow": Vector3(0.24, 0.43, 0.03), "wrist": Vector3(0.31, 0.40, 0.06),
		"tip": Vector3(0.43, 0.35, 0.06), "body_r": 0.14, "arm_r": 0.045, "hand_r": 0.06},
	"rat": {"hips": 0.2, "neck": 0.47, "top": 0.88, "head_r": 0.17, "head_min_y": 0.53, "head_half_w": 0.5,
		"shoulder": Vector3(0.1, 0.47, 0.0), "elbow": Vector3(0.22, 0.47, 0.0), "wrist": Vector3(0.32, 0.48, 0.0),
		"tip": Vector3(0.4, 0.47, 0.02), "body_r": 0.14, "arm_r": 0.035, "hand_r": 0.045},
	"dealer": {"hips": 0.2, "neck": 0.42, "top": 1.0, "head_r": 0.2, "head_min_y": 0.61, "head_half_w": 0.24,
		"shoulder": Vector3(0.1, 0.42, 0.0), "elbow": Vector3(0.25, 0.47, 0.0), "wrist": Vector3(0.33, 0.52, 0.0),
		"tip": Vector3(0.45, 0.58, 0.0), "body_r": 0.12, "arm_r": 0.035, "hand_r": 0.05},
}
## Non-humanoid or object-holding models (armor, gargoyle, arachne, cerberus): `no_arms` parks the
## arm bones far from the mesh so only hips, spine and head carry weights; `hips_z`/`neck_z` shift
## the spine axis forward/back when the body is not centred on z = 0.
const RIGS_EXTRA := {
	"armor": {"hips": 0.15, "neck": 0.34, "top": 0.95, "head_r": 0.3, "head_min_y": 0.36, "head_half_w": 0.5,
		"no_arms": true, "hips_z": 0.0, "neck_z": 0.0, "body_r": 0.2, "arm_r": 0.05, "hand_r": 0.06},
	"gargoyle": {"hips": 0.2, "neck": 0.42, "top": 0.72, "head_r": 0.14, "head_min_y": 0.45, "head_half_w": 0.17,
		"no_arms": true, "hips_z": -0.05, "neck_z": 0.2, "body_r": 0.2, "arm_r": 0.05, "hand_r": 0.06},
	"arachne": {"hips": 0.2, "neck": 0.46, "top": 1.0, "head_r": 0.22, "head_min_y": 0.47, "head_half_w": 0.5,
		"no_arms": true, "hips_z": -0.08, "neck_z": -0.05, "body_r": 0.2, "arm_r": 0.05, "hand_r": 0.06},
	# Spider lady (floor 1 calculator): the arms hold a pose (hand on hip, jar), so only the trunk and
	# head carry weights, plus soft bones for a chest that bounces and a face that can wince.
	"spider": {"hips": 0.22, "neck": 0.62, "top": 1.0, "head_r": 0.16, "head_min_y": 0.63, "head_half_w": 0.22,
		"no_arms": true, "hips_z": 0.05, "neck_z": 0.05, "body_r": 0.2, "arm_r": 0.05, "hand_r": 0.06,
		"soft": [
			{"bone": "breast_l", "parent": "spine", "joint": Vector3(0.126, 0.43, 0.15),
				"center": Vector3(0.126, 0.42, 0.25), "radii": Vector3(0.085, 0.085, 0.12), "inner": 0.5, "outer": 1.05},
			{"bone": "breast_r", "parent": "spine", "joint": Vector3(-0.05, 0.43, 0.15),
				"center": Vector3(-0.05, 0.42, 0.25), "radii": Vector3(0.085, 0.085, 0.12), "inner": 0.5, "outer": 1.05},
			{"bone": "eye_l", "parent": "head", "joint": Vector3(0.116, 0.764, 0.2),
				"center": Vector3(0.116, 0.764, 0.2), "radii": Vector3(0.028, 0.017, 0.035), "no_gold": true},
			{"bone": "eye_r", "parent": "head", "joint": Vector3(0.025, 0.746, 0.2),
				"center": Vector3(0.025, 0.746, 0.2), "radii": Vector3(0.028, 0.017, 0.035), "no_gold": true},
			{"bone": "brow", "parent": "head", "joint": Vector3(0.07, 0.783, 0.2),
				"center": Vector3(0.07, 0.783, 0.2), "radii": Vector3(0.08, 0.013, 0.04), "no_gold": true},
			{"bone": "mouth", "parent": "head", "joint": Vector3(0.08, 0.688, 0.2),
				"center": Vector3(0.08, 0.688, 0.2), "radii": Vector3(0.042, 0.018, 0.035), "no_gold": true},
			{"bone": "lip_l", "parent": "head", "joint": Vector3(0.109, 0.704, 0.2),
				"center": Vector3(0.109, 0.702, 0.2), "radii": Vector3(0.018, 0.014, 0.035), "no_gold": true, "inner": 0.3},
			{"bone": "lip_r", "parent": "head", "joint": Vector3(0.048, 0.691, 0.2),
				"center": Vector3(0.048, 0.69, 0.2), "radii": Vector3(0.018, 0.014, 0.035), "no_gold": true, "inner": 0.3},
		]},
	"cerberus": {"hips": 0.2, "neck": 0.5, "top": 1.0, "head_r": 0.2, "head_min_y": 0.52, "head_half_w": 0.6,
		"no_arms": true, "hips_z": -0.05, "neck_z": 0.05, "body_r": 0.25, "arm_r": 0.05, "hand_r": 0.06},
}
const BONES := ["hips", "spine", "head", "arm_l", "forearm_l", "hand_l", "arm_r", "forearm_r", "hand_r"]
const SOFTNESS := 0.018


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var rig: Dictionary = RIGS[args[2]] if RIGS.has(args[2]) else RIGS_EXTRA[args[2]]
	if rig.get("no_arms", false):
		rig = rig.duplicate()
		rig["shoulder"] = Vector3(3.0, 0.3, 0.0)
		rig["elbow"] = Vector3(3.1, 0.3, 0.0)
		rig["wrist"] = Vector3(3.2, 0.3, 0.0)
		rig["tip"] = Vector3(3.3, 0.3, 0.0)
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_file(args[0], state)
	var importer: ImporterMesh = (state.meshes[0] as GLTFMesh).mesh
	var arrays := importer.get_surface_arrays(0)
	var material := importer.get_surface_material(0)

	# Joint positions (model space). +X is the character's left side in these models.
	var hips := Vector3(0, rig["hips"], rig.get("hips_z", 0.0))
	var neck := Vector3(0, rig["neck"], rig.get("neck_z", 0.0))
	var chest := hips.lerp(neck, 0.5)
	var joints := {
		"hips": hips, "spine": chest, "head": neck,
		"arm_l": rig["shoulder"], "forearm_l": rig["elbow"], "hand_l": rig["wrist"],
		"arm_r": _mirror(rig["shoulder"]), "forearm_r": _mirror(rig["elbow"]), "hand_r": _mirror(rig["wrist"]),
	}
	var parents := {"hips": "", "spine": "hips", "head": "spine", "arm_l": "spine", "forearm_l": "arm_l",
		"hand_l": "forearm_l", "arm_r": "spine", "forearm_r": "arm_r", "hand_r": "forearm_r"}

	var skeleton := Skeleton3D.new()
	skeleton.name = "Skeleton"
	for bone in BONES:
		var index := skeleton.add_bone(bone)
		var parent: String = parents[bone]
		if parent != "":
			skeleton.set_bone_parent(index, BONES.find(parent))
		var local: Vector3 = joints[bone] - (joints[parent] if parent != "" else Vector3.ZERO)
		skeleton.set_bone_rest(index, Transform3D(Basis.IDENTITY, local))
	var soft: Array = rig.get("soft", [])
	var bone_names: Array = BONES.duplicate()
	for entry in soft:
		var index := skeleton.add_bone(entry["bone"])
		skeleton.set_bone_parent(index, BONES.find(entry["parent"]))
		skeleton.set_bone_rest(index, Transform3D(Basis.IDENTITY, entry["joint"] - joints[entry["parent"]]))
		bone_names.append(entry["bone"])
	skeleton.reset_bone_poses()
	var albedo: Image = null
	if material is StandardMaterial3D and (material as StandardMaterial3D).albedo_texture:
		albedo = (material as StandardMaterial3D).albedo_texture.get_image()
		if albedo and albedo.is_compressed():
			albedo.decompress()
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	if not soft.is_empty():
		print("soft bones ", soft.size(), ", albedo for gold mask: ", albedo != null)

	# Shapes each bone owns: capsules [a, b, radius].
	var shapes := {
		"hips": [Vector3(0, 0.0, hips.z), hips, rig["body_r"]],
		"spine": [hips, neck, rig["body_r"]],
		"head": [neck + Vector3(0, rig["head_r"] * 0.9, 0), Vector3(0, rig["top"] - rig["head_r"], neck.z), rig["head_r"]],
		"arm_l": [rig["shoulder"], rig["elbow"], rig["arm_r"]],
		"forearm_l": [rig["elbow"], rig["wrist"], rig["arm_r"]],
		"hand_l": [rig["wrist"], rig["tip"], rig["hand_r"]],
	}
	for side in ["arm", "forearm", "hand"]:
		var left: Array = shapes[side + "_l"]
		shapes[side + "_r"] = [_mirror(left[0]), _mirror(left[1]), left[2]]

	var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	bones.resize(positions.size() * 4)
	weights.resize(positions.size() * 4)
	var head_index := BONES.find("head")
	for v in positions.size():
		var p := positions[v]
		var scores := []
		var forced_head: bool = p.y > rig["head_min_y"] and absf(p.x) < rig["head_half_w"]
		for b in BONES.size():
			var shape: Array = shapes[BONES[b]]
			var distance := _capsule(p, shape[0], shape[1]) - float(shape[2])
			scores.append([exp(-maxf(distance, 0.0) / SOFTNESS), b])
		if forced_head:
			scores = [[1.0, head_index]]
		scores.sort_custom(func(a, b) -> bool: return a[0] > b[0])
		var total := 0.0
		for k in mini(4, scores.size()):
			total += scores[k][0]
		var mixed := []
		for k in mini(4, scores.size()):
			if total > 0.0:
				mixed.append([scores[k][0] / total, scores[k][1]])
		if not soft.is_empty():
			mixed = _blend_soft(mixed, p, soft, albedo, uvs[v] if v < uvs.size() else Vector2.ZERO)
		for k in 4:
			if k < mixed.size():
				bones[v * 4 + k] = mixed[k][1]
				weights[v * 4 + k] = mixed[k][0]
			else:
				bones[v * 4 + k] = 0
				weights[v * 4 + k] = 0.0

	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = positions
	out[Mesh.ARRAY_NORMAL] = arrays[Mesh.ARRAY_NORMAL]
	out[Mesh.ARRAY_TEX_UV] = arrays[Mesh.ARRAY_TEX_UV]
	out[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
	out[Mesh.ARRAY_BONES] = bones
	out[Mesh.ARRAY_WEIGHTS] = weights
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	mesh.surface_set_material(0, material)

	var root_node := Node3D.new()
	root_node.name = args[2]
	root_node.add_child(skeleton)
	skeleton.owner = root_node
	var instance := MeshInstance3D.new()
	instance.name = "body"
	instance.mesh = mesh
	skeleton.add_child(instance)
	instance.owner = root_node
	instance.skeleton = NodePath("..")
	instance.skin = skeleton.create_skin_from_rest_transforms()

	var out_doc := GLTFDocument.new()
	var out_state := GLTFState.new()
	out_doc.image_format = "JPEG"
	out_doc.lossy_quality = 0.85
	out_doc.append_from_scene(root_node, out_state)
	var err := out_doc.write_to_filesystem(out_state, args[1])
	print("rigged ", args[2], " -> ", args[1], " err ", err)
	quit()


func _mirror(p: Vector3) -> Vector3:
	return Vector3(-p.x, p.y, p.z)


func _capsule(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## Mixes soft bones (ellipsoid regions with a smooth edge) over the trunk weights.
func _blend_soft(mixed: Array, p: Vector3, soft: Array, albedo: Image, uv: Vector2) -> Array:
	var gold := false
	if albedo:
		var px := Vector2i(clampi(int(fposmod(uv.x, 1.0) * albedo.get_width()), 0, albedo.get_width() - 1),
			clampi(int(fposmod(uv.y, 1.0) * albedo.get_height()), 0, albedo.get_height() - 1))
		var c := albedo.get_pixelv(px)
		gold = c.r > 0.5 and c.g > 0.38 and c.b < 0.45 and c.r - c.b > 0.25
	var extra := []
	var sum := 0.0
	for i in soft.size():
		var entry: Dictionary = soft[i]
		if gold and entry.get("no_gold", false):
			continue
		var rel: Vector3 = (p - (entry["center"] as Vector3)) / (entry["radii"] as Vector3)
		var d := rel.length()
		var inner: float = entry.get("inner", 0.45)
		var outer: float = entry.get("outer", 1.0)
		var w := 1.0 - smoothstep(inner, outer, d)
		if w > 0.01:
			extra.append([w, BONES.size() + i])
			sum += w
	if extra.is_empty():
		return mixed
	if sum > 1.0:
		for e in extra:
			e[0] /= sum
		sum = 1.0
	var out := []
	for m in mixed:
		out.append([m[0] * (1.0 - sum), m[1]])
	out.append_array(extra)
	out.sort_custom(func(a, b) -> bool: return a[0] > b[0])
	out.resize(mini(4, out.size()))
	var t := 0.0
	for o in out:
		t += o[0]
	for o in out:
		o[0] /= maxf(t, 0.0001)
	return out
