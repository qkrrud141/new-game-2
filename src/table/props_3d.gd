class_name Props3D
## Small 3D props shared by the table and title scenes.


static func solid(color: Color, roughness := 0.6, metallic := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


static func cylinder(top: float, bottom: float, height: float, material: Material, at: Vector3) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 1
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at + Vector3(0, height * 0.5, 0)
	return node


## Three wax candles of different heights on a brass dish, each with a flickering flame.
static func candle_dish(at: Vector3, flames: Array[Node3D]) -> Node3D:
	var root := Node3D.new()
	root.position = at
	var brass := solid(Color(0.78, 0.56, 0.24), 0.35, 0.4)
	root.add_child(cylinder(0.085, 0.075, 0.012, brass, Vector3.ZERO))
	root.add_child(cylinder(0.07, 0.07, 0.006, solid(Color(0.9, 0.7, 0.32), 0.3, 0.4), Vector3(0, 0.012, 0)))
	var wax := solid(Color(0.93, 0.87, 0.74), 0.8)
	var drip := solid(Color(0.98, 0.95, 0.86), 0.7)
	var flame_core := StandardMaterial3D.new()
	flame_core.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_core.albedo_color = Color(1.6, 1.1, 0.5)
	var flame_glow := StandardMaterial3D.new()
	flame_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flame_glow.albedo_color = Color(1.0, 0.45, 0.12, 0.55)
	for spec in [[Vector3(-0.035, 0, 0.01), 0.15, 0.021], [Vector3(0.025, 0, -0.025), 0.21, 0.024], [Vector3(0.03, 0, 0.035), 0.1, 0.019]]:
		var base: Vector3 = spec[0] + Vector3(0, 0.018, 0)
		var height: float = spec[1]
		var radius: float = spec[2]
		root.add_child(cylinder(radius, radius * 1.05, height, wax, base))
		root.add_child(cylinder(radius * 1.08, radius * 1.08, 0.012, drip, base + Vector3(0, height - 0.012, 0)))
		var wick := cylinder(0.002, 0.002, 0.012, solid(Color(0.1, 0.08, 0.06)), base + Vector3(0, height, 0))
		root.add_child(wick)
		var flame := Node3D.new()
		flame.position = base + Vector3(0, height + 0.03, 0)
		root.add_child(flame)
		var core := MeshInstance3D.new()
		var core_mesh := SphereMesh.new()
		core_mesh.radius = 0.008
		core_mesh.height = 0.03
		core.mesh = core_mesh
		core.material_override = flame_core
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.add_child(core)
		var glow := MeshInstance3D.new()
		var glow_mesh := SphereMesh.new()
		glow_mesh.radius = 0.016
		glow_mesh.height = 0.05
		glow.mesh = glow_mesh
		glow.material_override = flame_glow
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.add_child(glow)
		flames.append(flame)
	return root


## Makes candle flames flicker; call every frame with the flames candle_dish collected.
static func flicker(flames: Array[Node3D], time: float) -> void:
	for i in flames.size():
		var wobble := sin(time * 13.0 + i * 2.1) * 0.5 + sin(time * 21.0 + i) * 0.5
		flames[i].scale = Vector3(1.0 - wobble * 0.08, 1.0 + wobble * 0.18, 1.0 - wobble * 0.08)
		flames[i].rotation.z = wobble * 0.08
