extends SceneTree
## Shrinks a huge scanned-style GLB into a game-ready one.
## Usage: godot --headless --path . --script res://decimate.gd -- in.glb out.glb target_tris tex_size
## Uses Godot's built-in LOD generator (meshoptimizer), keeps the LOD closest to target_tris,
## drops unused vertices, shrinks the base color texture and drops the detail maps.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var source: String = args[0]
	var target: String = args[1]
	var target_tris := int(args[2])
	var tex_size := int(args[3])

	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(source, state)
	if err != OK:
		push_error("load failed %d" % err)
		quit(1)
		return
	var importer: ImporterMesh = (state.meshes[0] as GLTFMesh).mesh
	var arrays := importer.get_surface_arrays(0)
	var full: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	print("source tris ", full.size() / 3)
	var t0 := Time.get_ticks_msec()
	importer.generate_lods(60.0, 60.0, [])
	var lods := importer.get_surface_lod_count(0)
	var best: PackedInt32Array = full
	for i in lods:
		var ids := importer.get_surface_lod_indices(0, i)
		print("  lod ", i, " tris ", ids.size() / 3)
		if absi(ids.size() / 3 - target_tris) < absi(best.size() / 3 - target_tris):
			best = ids
	print("picked ", best.size() / 3, " tris in ", Time.get_ticks_msec() - t0, " ms")

	# Keep only the vertices the chosen LOD uses.
	var remap := {}
	var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var new_pos := PackedVector3Array()
	var new_nrm := PackedVector3Array()
	var new_uv := PackedVector2Array()
	var new_idx := PackedInt32Array()
	new_idx.resize(best.size())
	for k in best.size():
		var old := best[k]
		if not remap.has(old):
			remap[old] = new_pos.size()
			new_pos.append(positions[old])
			if normals.size() > 0:
				new_nrm.append(normals[old])
			new_uv.append(uvs[old])
		new_idx[k] = remap[old]
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = new_pos
	if new_nrm.size() > 0:
		out[Mesh.ARRAY_NORMAL] = new_nrm
	out[Mesh.ARRAY_TEX_UV] = new_uv
	out[Mesh.ARRAY_INDEX] = new_idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	print("vertices ", new_pos.size())

	var source_material := importer.get_surface_material(0) as BaseMaterial3D
	var material := StandardMaterial3D.new()
	var image := source_material.albedo_texture.get_image()
	if image.is_compressed():
		image.decompress()
	image.resize(tex_size, tex_size, Image.INTERPOLATE_LANCZOS)
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.roughness = 0.75

	var root := Node3D.new()
	root.name = target.get_file().get_basename()
	var instance := MeshInstance3D.new()
	instance.name = "body"
	instance.mesh = mesh
	instance.material_override = null
	mesh.surface_set_material(0, material)
	root.add_child(instance)
	instance.owner = root

	var out_doc := GLTFDocument.new()
	var out_state := GLTFState.new()
	out_doc.image_format = "JPEG"
	out_doc.lossy_quality = 0.85
	out_doc.append_from_scene(root, out_state)
	err = out_doc.write_to_filesystem(out_state, target)
	print("wrote ", target, " err ", err)
	quit()
