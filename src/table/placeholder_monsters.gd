class_name PlaceholderMonsters
## Stand-in 3D bodies for monsters whose Tripo model has not arrived yet, built from simple
## shapes in the 2-heads-tall style (head about as big as the body). Each one stands about
## 1.45 m with its feet at the origin and faces +Z (the player), like a shrunk Tripo model.
## The parts that act out a habit are named, so the table can move just that part:
##   armor:    "helmet" hops off the neck (a blue soul-flame shows underneath)
##   cerberus: "tail" wags, "head_l" / "head_c" / "head_r" perk up
##   arachne:  "arm_r" lifts to "glasses", which slide up and glint
##   gargoyle: "wing_l" / "wing_r" flutter
## Remove a monster from here once its real model is in assets/models and Table3D.MODELS.

const ARTS := ["armor", "cerberus", "arachne", "gargoyle"]


static func has(art: String) -> bool:
	return art in ARTS


## Returns the body; meta "parts" maps part names to nodes, meta "paint" lists
## [material, base colour] pairs (for the red tint of a tilted monster).
static func build(art: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Placeholder_" + art
	root.set_meta("parts", {})
	root.set_meta("paint", [])
	match art:
		"armor":
			_armor(root)
		"cerberus":
			_cerberus(root)
		"arachne":
			_arachne(root)
		"gargoyle":
			_gargoyle(root)
	return root


# ---------------------------------------------------------------- living armor

static func _armor(root: Node3D) -> void:
	var steel := _paint(root, Color(0.6, 0.64, 0.72), 0.45, 0.55)
	var steel_dark := _paint(root, Color(0.34, 0.36, 0.42), 0.5, 0.5)
	var cloth := _paint(root, Color(0.55, 0.12, 0.14), 0.9)
	var brass := _paint(root, Color(0.85, 0.64, 0.28), 0.35, 0.5)
	var soul := _glow(Color(0.45, 0.85, 1.0), 2.2)
	# Stubby legs and boots.
	for side in [-1.0, 1.0]:
		_add(root, _box(Vector3(0.15, 0.28, 0.17)), steel_dark, Vector3(side * 0.1, 0.14, 0))
		_add(root, _box(Vector3(0.18, 0.08, 0.24)), steel, Vector3(side * 0.1, 0.04, 0.03))
	# Round breastplate with a red tabard and a brass belt.
	var chest := _sphere(0.27, 0.3)
	var chest_node := _add(root, chest, steel, Vector3(0, 0.5, 0))
	chest_node.scale = Vector3(1.0, 0.95, 0.85)
	_add(root, _box(Vector3(0.24, 0.3, 0.03)), cloth, Vector3(0, 0.42, 0.22))
	_add(root, _torus(0.24, 0.29), brass, Vector3(0, 0.32, 0), Vector3(1, 0.6, 0.85))
	# Shoulder plates and arms; the gauntlets rest on the table edge.
	for side in [-1.0, 1.0]:
		var pauldron := _add(root, _sphere(0.13, 0.14), steel, Vector3(side * 0.28, 0.64, 0))
		pauldron.scale = Vector3(1.1, 0.75, 1.0)
		var arm := _add(root, _capsule(0.055, 0.3), steel_dark, Vector3(side * 0.31, 0.52, 0.1))
		arm.rotation_degrees = Vector3(55, 0, side * 12)
		_add(root, _sphere(0.075, 0.08), steel, Vector3(side * 0.29, 0.52, 0.27))
	# The neck is empty: a soul-flame burns where a head would be.
	var neck := _add(root, _sphere(0.12, 0.2), soul, Vector3(0, 0.8, 0))
	neck.scale = Vector3(1.0, 0.8, 1.0)
	# The big helmet sits on top and can hop off.
	var helmet := Node3D.new()
	helmet.name = "helmet"
	helmet.position = Vector3(0, 0.8, 0)
	root.add_child(helmet)
	_add(helmet, _cylinder(0.26, 0.28, 0.32), steel, Vector3(0, 0.16, 0), Vector3(1.0, 1.0, 0.95))
	var dome := SphereMesh.new()
	dome.radius = 0.26
	dome.height = 0.26
	dome.is_hemisphere = true
	dome.radial_segments = 20
	dome.rings = 6
	_add(helmet, dome, steel, Vector3(0, 0.32, 0), Vector3(1.0, 0.85, 0.95))
	# A dark visor band with two soul-flame eyes glowing through it.
	_add(helmet, _box(Vector3(0.38, 0.08, 0.05)), steel_dark, Vector3(0, 0.19, 0.245))
	for side in [-1.0, 1.0]:
		_add(helmet, _sphere(0.032, 0.026), soul, Vector3(side * 0.085, 0.19, 0.275))
	# Breathing holes and a brass rim at the bottom.
	_add(helmet, _torus(0.25, 0.29), brass, Vector3(0, 0.01, 0), Vector3(1.0, 0.5, 0.95))
	# A red crest along the top.
	_add(helmet, _box(Vector3(0.06, 0.12, 0.4)), cloth, Vector3(0, 0.5, -0.02))
	_part(root, "helmet", helmet)


# ---------------------------------------------------------------- three-headed pup

static func _cerberus(root: Node3D) -> void:
	var fur := _paint(root, Color(0.24, 0.21, 0.26), 0.95)
	var fur_light := _paint(root, Color(0.4, 0.34, 0.38), 0.95)
	var nose := _paint(root, Color(0.08, 0.06, 0.08), 0.4)
	var collar := _paint(root, Color(0.62, 0.12, 0.14), 0.7)
	var gold := _paint(root, Color(0.88, 0.68, 0.3), 0.35, 0.5)
	var tongue := _paint(root, Color(0.92, 0.45, 0.52), 0.6)
	var ember := _glow(Color(1.0, 0.55, 0.2), 2.4)
	# Sitting body with a pale belly.
	var body := _add(root, _sphere(0.3, 0.34), fur, Vector3(0, 0.36, 0))
	body.scale = Vector3(1.05, 1.05, 0.95)
	_add(root, _sphere(0.18, 0.2), fur_light, Vector3(0, 0.34, 0.17), Vector3(1.0, 1.2, 0.6))
	# Back legs folded at the sides, front paws on the table edge.
	for side in [-1.0, 1.0]:
		_add(root, _sphere(0.13, 0.14), fur, Vector3(side * 0.24, 0.12, 0.06), Vector3(0.9, 0.7, 1.3))
		var leg := _add(root, _capsule(0.06, 0.32), fur, Vector3(side * 0.13, 0.44, 0.2))
		leg.rotation_degrees = Vector3(50, 0, 0)
		_add(root, _sphere(0.075, 0.08), fur_light, Vector3(side * 0.13, 0.54, 0.32), Vector3(1.0, 0.7, 1.2))
	# A studded collar.
	_add(root, _torus(0.2, 0.25), collar, Vector3(0, 0.62, 0), Vector3(1.3, 0.9, 1.0))
	for i in 7:
		var angle := -PI * 0.5 + (i - 3) * 0.42
		_add(root, _sphere(0.025, 0.03), gold, Vector3(cos(angle) * 0.3, 0.62, -sin(angle) * 0.24))
	# Three heads: the big middle one and two smaller ones turned outwards.
	var spots := {"head_l": [Vector3(-0.31, 0.86, -0.02), 0.2, 28.0], "head_c": [Vector3(0, 0.98, 0.04), 0.25, 0.0], "head_r": [Vector3(0.31, 0.86, -0.02), 0.2, -28.0]}
	for key in spots:
		var spot: Array = spots[key]
		var head := Node3D.new()
		head.name = key
		head.position = spot[0]
		head.rotation_degrees.y = -float(spot[2])
		root.add_child(head)
		var r: float = spot[1]
		_add(head, _sphere(r, r * 1.05), fur, Vector3.ZERO, Vector3(1.08, 0.95, 1.0))
		_add(head, _sphere(r * 0.45, r * 0.5), fur_light, Vector3(0, -r * 0.28, r * 0.78), Vector3(1.1, 0.75, 0.9))
		_add(head, _sphere(r * 0.14, r * 0.15), nose, Vector3(0, -r * 0.16, r * 1.12))
		for side in [-1.0, 1.0]:
			var ear := _add(head, _cone(r * 0.32, r * 0.7), fur, Vector3(side * r * 0.62, r * 0.78, -r * 0.1))
			ear.rotation_degrees = Vector3(-10, 0, -side * 24)
			_add(head, _sphere(r * 0.12, r * 0.13), ember, Vector3(side * r * 0.38, r * 0.12, r * 0.84))
		if key != "head_c":
			_add(head, _box(Vector3(r * 0.3, r * 0.08, r * 0.3)), tongue, Vector3(r * 0.12, -r * 0.55, r * 0.8), Vector3.ONE, Vector3(30, 0, 0))
		_part(root, key, head)
	# A tail that curls up beside the right head, with an ember at the tip.
	var tail := Node3D.new()
	tail.name = "tail"
	tail.position = Vector3(0.4, 0.34, -0.05)
	root.add_child(tail)
	_add(tail, _capsule(0.05, 0.44), fur, Vector3(0.16, 0.2, 0), Vector3.ONE, Vector3(0, 0, -38))
	_add(tail, _capsule(0.045, 0.22), fur, Vector3(0.34, 0.42, 0), Vector3.ONE, Vector3(0, 0, -62))
	_add(tail, _sphere(0.08, 0.1), ember, Vector3(0.45, 0.5, 0))
	_part(root, "tail", tail)


# ---------------------------------------------------------------- arachne librarian

static func _arachne(root: Node3D) -> void:
	var shell := _paint(root, Color(0.3, 0.2, 0.36), 0.6)
	var stripe := _paint(root, Color(0.62, 0.42, 0.78), 0.7)
	var skin := _paint(root, Color(0.86, 0.78, 0.9), 0.85)
	var hair := _paint(root, Color(0.42, 0.3, 0.58), 0.9)
	var robe := _paint(root, Color(0.2, 0.24, 0.36), 0.9)
	var gold := _paint(root, Color(0.9, 0.7, 0.32), 0.3, 0.6)
	var ink := _paint(root, Color(0.08, 0.06, 0.1), 0.4)
	var white := _paint(root, Color(0.97, 0.95, 0.98), 0.5)
	var ruby := _glow(Color(0.95, 0.25, 0.4), 1.6)
	# Spider half: a striped abdomen behind and a small thorax under the robe.
	var abdomen := _add(root, _sphere(0.3, 0.27), shell, Vector3(0, 0.36, -0.32), Vector3(1.0, 0.9, 1.15))
	abdomen.rotation_degrees.x = -15
	for i in 3:
		_add(root, _torus(0.2 - i * 0.05, 0.24 - i * 0.05), stripe, Vector3(0, 0.42 + i * 0.07, -0.4 - i * 0.03), Vector3(1.1, 0.5, 1.0), Vector3(-70, 0, 0))
	_add(root, _sphere(0.2, 0.18), shell, Vector3(0, 0.36, 0.0))
	# Four spider legs arch up behind her shoulders, two segments each.
	for side in [-1.0, 1.0]:
		for k in 2:
			var base := Vector3(side * 0.16, 0.5 - k * 0.08, -0.12 - k * 0.1)
			var knee := Vector3(side * (0.46 + k * 0.08), 1.0 - k * 0.12, -0.22 - k * 0.1)
			var foot := Vector3(side * (0.62 + k * 0.08), 0.62 - k * 0.1, -0.12 - k * 0.12)
			_limb(root, base, knee, 0.035, shell)
			_limb(root, knee, foot, 0.03, shell)
			_add(root, _sphere(0.045, 0.045), stripe, knee)
	# Robe-like torso and a gold collar pin.
	var torso := _add(root, _sphere(0.18, 0.2), robe, Vector3(0, 0.62, 0.04))
	torso.scale = Vector3(1.0, 1.0, 0.85)
	_add(root, _sphere(0.035, 0.035), gold, Vector3(0, 0.72, 0.19))
	# The left arm rests on the table edge; the right arm is a part so it can reach up.
	_add(root, _capsule(0.045, 0.28), robe, Vector3(-0.2, 0.56, 0.14), Vector3.ONE, Vector3(60, 0, 15))
	_add(root, _sphere(0.05, 0.05), skin, Vector3(-0.22, 0.5, 0.28))
	var arm := Node3D.new()
	arm.name = "arm_r"
	arm.position = Vector3(0.17, 0.7, 0.06)
	root.add_child(arm)
	_add(arm, _capsule(0.045, 0.28), robe, Vector3(0.03, -0.1, 0.1), Vector3.ONE, Vector3(60, 0, -15))
	_add(arm, _sphere(0.05, 0.05), skin, Vector3(0.05, -0.16, 0.22))
	_part(root, "arm_r", arm)
	# Big head with hair buns, two big eyes and four small spider eyes on the brow.
	var head := Node3D.new()
	head.name = "head"
	head.position = Vector3(0, 1.02, 0.03)
	root.add_child(head)
	_add(head, _sphere(0.29, 0.28), skin, Vector3.ZERO, Vector3(1.05, 1.0, 0.95))
	_add(head, _sphere(0.31, 0.3), hair, Vector3(0, 0.05, -0.06), Vector3(1.06, 1.0, 0.95))
	_add(head, _box(Vector3(0.5, 0.1, 0.1)), hair, Vector3(0, 0.2, 0.2), Vector3.ONE, Vector3(-20, 0, 0))
	for side in [-1.0, 1.0]:
		_add(head, _sphere(0.11, 0.11), hair, Vector3(side * 0.22, 0.27, -0.04))
		_add(head, _sphere(0.065, 0.075), ink, Vector3(side * 0.1, -0.02, 0.25))
		_add(head, _sphere(0.022, 0.022), white, Vector3(side * 0.1 - 0.02, 0.01, 0.31))
		for j in 2:
			_add(head, _sphere(0.018, 0.018), ruby, Vector3(side * (0.05 + j * 0.06), 0.12 + j * 0.02, 0.26))
	_add(head, _box(Vector3(0.06, 0.015, 0.02)), ink, Vector3(0, -0.13, 0.27))
	# Round gold glasses that slide up when she pushes them.
	var glasses := Node3D.new()
	glasses.name = "glasses"
	glasses.position = Vector3(0, -0.02, 0.29)
	head.add_child(glasses)
	for side in [-1.0, 1.0]:
		_add(glasses, _torus(0.07, 0.085), gold, Vector3(side * 0.1, 0, 0), Vector3.ONE, Vector3(90, 0, 0))
	_add(glasses, _box(Vector3(0.06, 0.015, 0.015)), gold, Vector3(0, 0.02, 0))
	_part(root, "glasses", glasses)
	_part(root, "head", head)


# ---------------------------------------------------------------- stone gargoyle

static func _gargoyle(root: Node3D) -> void:
	var stone := _paint(root, Color(0.5, 0.52, 0.56), 0.95)
	var stone_dark := _paint(root, Color(0.34, 0.36, 0.4), 0.95)
	var moss := _paint(root, Color(0.36, 0.46, 0.3), 0.95)
	var fang := _paint(root, Color(0.92, 0.9, 0.82), 0.6)
	var mouth := _paint(root, Color(0.12, 0.08, 0.1), 0.6)
	var amber := _glow(Color(1.0, 0.68, 0.2), 2.4)
	# Crouching chubby body on its haunches.
	var body := _add(root, _sphere(0.28, 0.3), stone, Vector3(0, 0.46, 0))
	body.scale = Vector3(1.05, 1.0, 0.95)
	_add(root, _sphere(0.16, 0.17), stone_dark, Vector3(0, 0.44, 0.17), Vector3(1.0, 1.15, 0.55))
	for side in [-1.0, 1.0]:
		_add(root, _sphere(0.14, 0.14), stone, Vector3(side * 0.24, 0.2, 0.06), Vector3(0.9, 0.8, 1.3))
		# Arms forward, clawed hands on the table edge.
		var arm := _add(root, _capsule(0.065, 0.3), stone, Vector3(side * 0.22, 0.58, 0.16))
		arm.rotation_degrees = Vector3(55, 0, side * 10)
		_add(root, _sphere(0.08, 0.07), stone_dark, Vector3(side * 0.24, 0.5, 0.3))
		for j in 3:
			_add(root, _cone(0.018, 0.05), fang, Vector3(side * 0.24 + (j - 1) * 0.035, 0.47, 0.37), Vector3.ONE, Vector3(90, 0, 0))
	# A curled tail with an arrow tip.
	_add(root, _capsule(0.04, 0.4), stone_dark, Vector3(-0.34, 0.3, -0.12), Vector3.ONE, Vector3(0, 0, 50))
	_add(root, _cone(0.07, 0.12), stone_dark, Vector3(-0.5, 0.44, -0.12), Vector3.ONE, Vector3(0, 0, 40))
	# Wings: stone fans that fold back, each its own part.
	for side in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "wing_l" if side < 0 else "wing_r"
		wing.position = Vector3(side * 0.2, 0.72, -0.14)
		root.add_child(wing)
		# Wide enough to show past the big head, darker so the silhouette reads on brick.
		for k in 3:
			var rib := _add(wing, _capsule(0.026, 0.5 - k * 0.08), stone, Vector3(side * (0.18 + k * 0.07), 0.16 - k * 0.09, -0.02), Vector3.ONE, Vector3(0, 0, -side * (48 + k * 26)))
			rib.name = "rib%d" % k
		var membrane := _add(wing, _sphere(0.3, 0.22), stone_dark, Vector3(side * 0.28, 0.08, -0.04), Vector3(1.0, 0.85, 0.16))
		membrane.rotation_degrees.z = -side * 30
		_part(root, wing.name, wing)
	# Big round head: stubby horns, pointed ears, glowing eyes and a toothy grin.
	var head := Node3D.new()
	head.name = "head"
	head.position = Vector3(0, 0.98, 0.02)
	root.add_child(head)
	_add(head, _sphere(0.3, 0.27), stone, Vector3.ZERO, Vector3(1.1, 1.0, 1.0))
	_add(head, _sphere(0.12, 0.08), moss, Vector3(-0.12, 0.22, 0.05), Vector3(1.4, 0.5, 1.2))
	for side in [-1.0, 1.0]:
		var horn := _add(head, _cone(0.055, 0.2), stone_dark, Vector3(side * 0.14, 0.27, -0.02))
		horn.rotation_degrees = Vector3(-15, 0, -side * 25)
		var ear := _add(head, _cone(0.06, 0.18), stone, Vector3(side * 0.33, 0.04, -0.02))
		ear.rotation_degrees = Vector3(0, 0, -side * 75)
		_add(head, _sphere(0.055, 0.045), amber, Vector3(side * 0.11, 0.03, 0.26))
		_add(head, _box(Vector3(0.12, 0.035, 0.04)), stone_dark, Vector3(side * 0.11, 0.1, 0.26), Vector3.ONE, Vector3(0, 0, side * 18))
		_add(head, _cone(0.022, 0.06), fang, Vector3(side * 0.07, -0.14, 0.27), Vector3.ONE, Vector3(180, 0, 0))
	_add(head, _box(Vector3(0.24, 0.05, 0.04)), mouth, Vector3(0, -0.11, 0.27))
	_add(head, _sphere(0.04, 0.035), stone_dark, Vector3(0, -0.03, 0.3))
	_part(root, "head", head)


# ---------------------------------------------------------------- helpers

## A capsule from `a` to `b` (for spindly legs).
static func _limb(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var node := _add(parent, _capsule(radius, a.distance_to(b) + radius * 2.0), material, (a + b) * 0.5)
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD)
	if side.length() < 0.01:
		side = up.cross(Vector3.RIGHT)
	side = side.normalized()
	node.basis = Basis(side, up, side.cross(up)).orthonormalized()
	return node


static func _part(root: Node3D, key: String, node: Node3D) -> void:
	var parts: Dictionary = root.get_meta("parts")
	parts[key] = node


static func _paint(root: Node3D, color: Color, roughness := 0.85, metallic := 0.0) -> StandardMaterial3D:
	var material := Props3D.solid(color, roughness, metallic)
	(root.get_meta("paint") as Array).append([material, color])
	return material


static func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


static func _add(parent: Node3D, mesh: Mesh, material: Material, at: Vector3, scale := Vector3.ONE, degrees := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.scale = scale
	node.rotation_degrees = degrees
	parent.add_child(node)
	return node


static func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func _sphere(radius: float, half_height: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = half_height * 2.0
	mesh.radial_segments = 18
	mesh.rings = 9
	return mesh


static func _capsule(radius: float, height: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 4
	return mesh


static func _cylinder(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 20
	mesh.rings = 1
	return mesh


static func _cone(radius: float, height: float) -> CylinderMesh:
	return _cylinder(0.0, radius, height)


static func _torus(inner: float, outer: float) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 20
	mesh.ring_segments = 8
	return mesh
