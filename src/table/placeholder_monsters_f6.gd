class_name PlaceholderMonstersF6
extends RefCounted
## Stand-in 3D bodies for the floor 6 monsters until their Tripo models arrive.
## NOT cute: broad, hunched, rough, about 4 to 5 heads tall, like the goblin/rat/mimic/imp.
## Same contract as PlaceholderMonsters: feet at the origin, facing +Z, meta "parts" / "paint".
##   orc:   "arm_r" reaches for the apron knot (honest habit), "head" cracks sideways (fake habit)
##   gnoll: "tongue" licks the fangs (honest habit), "ear_l" / "ear_r" twitch (fake habit)
## Remove a monster from here once its real model is in assets/models and Table3D.MODELS.

const ARTS := ["orc", "gnoll"]


static func has(art: String) -> bool:
	return art in ARTS


static func build(art: String) -> Node3D:
	var root := Node3D.new()
	root.name = "PlaceholderF6_" + art
	root.set_meta("parts", {})
	root.set_meta("paint", [])
	match art:
		"orc":
			_orc(root)
		"gnoll":
			_gnoll(root)
	return root


# ---------------------------------------------------------------- orc torturer

static func _orc(root: Node3D) -> void:
	var P := PlaceholderMonsters
	var skin := P._paint(root, Color(0.32, 0.48, 0.3), 0.95)
	var skin_dark := P._paint(root, Color(0.21, 0.32, 0.21), 0.95)
	var apron := P._paint(root, Color(0.27, 0.17, 0.12), 0.9)
	var apron_stain := P._paint(root, Color(0.2, 0.1, 0.09), 0.9)
	var iron := P._paint(root, Color(0.3, 0.3, 0.34), 0.5, 0.6)
	var bone := P._paint(root, Color(0.78, 0.72, 0.58), 0.8)
	var hair := P._paint(root, Color(0.06, 0.05, 0.06), 0.9)
	var scar := P._paint(root, Color(0.52, 0.22, 0.2), 0.9)
	var eye := Props3D.solid(Color(0.85, 0.66, 0.16), 0.6)
	# Legs under the table, a broad trunk and a hump of back.
	for side in [-1.0, 1.0]:
		P._add(root, P._box(Vector3(0.2, 0.34, 0.22)), skin_dark, Vector3(side * 0.14, 0.17, 0))
	P._add(root, P._box(Vector3(0.62, 0.52, 0.38)), skin, Vector3(0, 0.6, -0.02))
	P._add(root, P._sphere(0.3, 0.2), skin_dark, Vector3(0, 0.86, -0.14), Vector3(1.3, 1.0, 0.9))
	# Leather apron up to the chest, stained, with neck straps, a belt, a hook and the knot he plays with.
	P._add(root, P._box(Vector3(0.4, 0.56, 0.03)), apron, Vector3(0, 0.58, 0.19))
	P._add(root, P._box(Vector3(0.18, 0.2, 0.032)), apron_stain, Vector3(-0.07, 0.48, 0.2), Vector3.ONE, Vector3(0, 0, 8))
	P._add(root, P._box(Vector3(0.64, 0.06, 0.4)), apron_stain, Vector3(0, 0.74, -0.02))
	for side in [-1.0, 1.0]:
		P._add(root, P._box(Vector3(0.035, 0.2, 0.03)), apron_stain, Vector3(side * 0.1, 0.93, 0.15), Vector3.ONE, Vector3(-14, 0, side * -22))
	P._add(root, P._sphere(0.045, 0.04), apron_stain, Vector3(0, 0.88, 0.215), Vector3(1.5, 1.0, 0.9))
	P._add(root, P._box(Vector3(0.025, 0.07, 0.02)), apron_stain, Vector3(-0.03, 0.83, 0.225), Vector3.ONE, Vector3(0, 0, 18))
	P._add(root, P._box(Vector3(0.025, 0.07, 0.02)), apron_stain, Vector3(0.03, 0.83, 0.225), Vector3.ONE, Vector3(0, 0, -18))
	P._add(root, P._box(Vector3(0.05, 0.08, 0.04)), iron, Vector3(0.18, 0.66, 0.2))
	P._add(root, P._cone(0.03, 0.12), iron, Vector3(0.18, 0.58, 0.2), Vector3.ONE, Vector3(180, 0, 0))
	# The ledger he writes your habits in; only on the table while he rewrites a line.
	var ledger := Node3D.new()
	ledger.name = "ledger"
	ledger.position = Vector3(0.0, 0.5, 0.62)
	ledger.rotation_degrees = Vector3(0, 12, 0)
	root.add_child(ledger)
	P._add(ledger, P._box(Vector3(0.3, 0.03, 0.2)), apron_stain, Vector3.ZERO)
	P._add(ledger, P._box(Vector3(0.27, 0.02, 0.17)), bone, Vector3(0, 0.02, 0))
	ledger.visible = false
	P._part(root, "ledger", ledger)
	# Shoulders. The left arm lies on the table edge, the right arm can reach for the knot.
	for side in [-1.0, 1.0]:
		P._add(root, P._sphere(0.17, 0.14), skin, Vector3(side * 0.37, 0.84, -0.02), Vector3(1.0, 0.85, 1.0))
	var arm_l := Node3D.new()
	arm_l.position = Vector3(-0.37, 0.8, 0.0)
	root.add_child(arm_l)
	arm_l.rotation_degrees = Vector3(-62, 0, -10)
	P._add(arm_l, P._capsule(0.085, 0.5), skin, Vector3(0, -0.27, 0))
	P._add(arm_l, P._sphere(0.1, 0.09), skin_dark, Vector3(0, -0.55, 0))
	P._add(arm_l, P._torus(0.075, 0.1), iron, Vector3(0, -0.38, 0), Vector3(1, 0.6, 1))
	var arm_r := Node3D.new()
	arm_r.name = "arm_r"
	arm_r.position = Vector3(0.37, 0.8, 0.0)
	root.add_child(arm_r)
	P._add(arm_r, P._capsule(0.085, 0.5), skin, Vector3(0, -0.27, 0))
	P._add(arm_r, P._sphere(0.1, 0.09), skin_dark, Vector3(0, -0.55, 0))
	P._add(arm_r, P._torus(0.075, 0.1), iron, Vector3(0, -0.38, 0), Vector3(1, 0.6, 1))
	arm_r.rotation_degrees = Vector3(-62, 0, 10)
	P._part(root, "arm_r", arm_r)
	# Head sunk into the shoulders: bald, scarred, heavy brow, underbite tusks, topknot.
	var head := Node3D.new()
	head.name = "head"
	head.position = Vector3(0, 1.0, 0.1)
	root.add_child(head)
	P._add(head, P._sphere(0.17, 0.16), skin, Vector3.ZERO, Vector3(1.0, 1.0, 1.05))
	P._add(head, P._box(Vector3(0.34, 0.07, 0.12)), skin_dark, Vector3(0, 0.05, 0.12))
	P._add(head, P._box(Vector3(0.3, 0.1, 0.17)), skin_dark, Vector3(0, -0.1, 0.07))
	P._add(head, P._sphere(0.045, 0.035), skin_dark, Vector3(0, -0.01, 0.185), Vector3(1.0, 1.0, 1.0))
	for side in [-1.0, 1.0]:
		P._add(head, P._box(Vector3(0.05, 0.022, 0.03)), eye, Vector3(side * 0.07, 0.01, 0.168))
		P._add(head, P._cone(0.022, 0.1), bone, Vector3(side * 0.095, -0.07, 0.16), Vector3.ONE, Vector3(-15, 0, side * 6))
		var ear := P._add(head, P._cone(0.045, 0.17), skin_dark, Vector3(side * 0.19, 0.03, -0.02))
		ear.rotation_degrees = Vector3(0, 0, -side * 80)
	P._add(head, P._box(Vector3(0.015, 0.13, 0.015)), scar, Vector3(-0.05, 0.07, 0.17), Vector3.ONE, Vector3(0, 0, 25))
	P._add(head, P._cylinder(0.04, 0.05, 0.12), hair, Vector3(0, 0.17, -0.03))
	P._part(root, "head", head)


# ---------------------------------------------------------------- gnoll debt collector

static func _gnoll(root: Node3D) -> void:
	var P := PlaceholderMonsters
	var fur := P._paint(root, Color(0.36, 0.31, 0.24), 0.97)
	var fur_dark := P._paint(root, Color(0.23, 0.19, 0.15), 0.97)
	var mane := P._paint(root, Color(0.1, 0.08, 0.08), 0.95)
	var vest := P._paint(root, Color(0.34, 0.12, 0.13), 0.9)
	var iron := P._paint(root, Color(0.42, 0.42, 0.48), 0.45, 0.6)
	var bone := P._paint(root, Color(0.86, 0.82, 0.7), 0.7)
	var tongue_paint := P._paint(root, Color(0.62, 0.22, 0.26), 0.7)
	var eye := Props3D.solid(Color(0.92, 0.72, 0.1), 0.6)
	# A lean, hunched body: torso leaning over the table, torn vest.
	for side in [-1.0, 1.0]:
		P._add(root, P._box(Vector3(0.16, 0.34, 0.2)), fur_dark, Vector3(side * 0.12, 0.17, 0))
	var torso := Node3D.new()
	torso.position = Vector3(0, 0.34, 0)
	root.add_child(torso)
	torso.rotation_degrees = Vector3(18, 0, 0)
	P._add(torso, P._capsule(0.22, 0.7), fur, Vector3(0, 0.3, 0), Vector3(1.05, 1.0, 0.85))
	P._add(torso, P._box(Vector3(0.34, 0.5, 0.05)), vest, Vector3(0, 0.3, 0.17))
	P._add(torso, P._box(Vector3(0.06, 0.5, 0.055)), fur_dark, Vector3(-0.15, 0.3, 0.17), Vector3.ONE, Vector3(0, 0, 6))
	for spot in [Vector3(-0.2, 0.2, 0.1), Vector3(0.2, 0.4, 0.1), Vector3(0.16, 0.12, 0.12), Vector3(-0.18, 0.5, 0.1)]:
		P._add(torso, P._sphere(0.04, 0.03), fur_dark, spot, Vector3(1.0, 1.3, 0.5))
	# Mane down the back of the neck.
	for i in 5:
		P._add(root, P._cone(0.04, 0.16), mane, Vector3(0, 0.98 - i * 0.07, -0.2 - i * 0.015), Vector3.ONE, Vector3(-28 - i * 6, 0, 0))
	# Long arms, hands flat on the table edge.
	for side in [-1.0, 1.0]:
		P._add(root, P._sphere(0.12, 0.11), fur, Vector3(side * 0.28, 0.82, -0.02))
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.28, 0.8, 0.0)
		root.add_child(arm)
		arm.rotation_degrees = Vector3(-58, 0, side * 8)
		P._add(arm, P._capsule(0.06, 0.55), fur, Vector3(0, -0.29, 0))
		P._add(arm, P._sphere(0.075, 0.06), fur_dark, Vector3(0, -0.6, 0), Vector3(1.2, 0.8, 1.3))
	# Spiked iron collar.
	P._add(root, P._torus(0.14, 0.2), iron, Vector3(0, 0.95, 0.04), Vector3(1.0, 0.7, 1.0))
	for i in 7:
		var angle := -PI * 0.5 + (i - 3) * 0.5
		P._add(root, P._cone(0.016, 0.07), iron, Vector3(sin(angle) * 0.19, 0.99, cos(angle) * 0.17 + 0.04), Vector3.ONE, Vector3(0, 0, -sin(angle) * 55))
	# Head: narrow skull, long dark snout, sneering fangs, tall notched ears.
	var head := Node3D.new()
	head.name = "head"
	head.position = Vector3(0, 1.1, 0.16)
	root.add_child(head)
	head.rotation_degrees = Vector3(14, 0, 0)
	P._add(head, P._sphere(0.14, 0.13), fur, Vector3.ZERO, Vector3(0.95, 1.0, 1.1))
	var snout := P._add(head, P._cylinder(0.065, 0.1, 0.22), mane, Vector3(0, -0.045, 0.16), Vector3.ONE, Vector3(90, 0, 0))
	snout.scale = Vector3(1.1, 1.0, 0.85)
	P._add(head, P._sphere(0.05, 0.04), mane, Vector3(0, -0.01, 0.275))
	P._add(head, P._box(Vector3(0.16, 0.025, 0.2)), mane, Vector3(0, -0.105, 0.16))
	for side in [-1.0, 1.0]:
		P._add(head, P._cone(0.016, 0.075), bone, Vector3(side * 0.05, -0.105, 0.255), Vector3.ONE, Vector3(180, 0, side * -6))
		P._add(head, P._cone(0.012, 0.055), bone, Vector3(side * 0.085, -0.1, 0.2), Vector3.ONE, Vector3(180, 0, side * -10))
		P._add(head, P._cone(0.014, 0.06), bone, Vector3(side * 0.03, -0.14, 0.255), Vector3.ONE, Vector3(0, 0, 0))
		P._add(head, P._box(Vector3(0.055, 0.02, 0.03)), eye, Vector3(side * 0.07, 0.035, 0.125))
		P._add(head, P._box(Vector3(0.095, 0.03, 0.04)), mane, Vector3(side * 0.07, 0.065, 0.128), Vector3.ONE, Vector3(0, 0, -side * 24))
		var ear := Node3D.new()
		ear.name = "ear_l" if side < 0.0 else "ear_r"
		ear.position = Vector3(side * 0.1, 0.1, -0.03)
		head.add_child(ear)
		ear.rotation_degrees = Vector3(0, 0, -side * 26)
		P._add(ear, P._cone(0.075, 0.2), fur_dark, Vector3(0, 0.1, 0))
		P._add(ear, P._cone(0.05, 0.14), mane, Vector3(0, 0.08, 0.02))
		P._part(root, ear.name, ear)
	var tongue := Node3D.new()
	tongue.name = "tongue"
	tongue.position = Vector3(0.0, -0.135, 0.27)
	head.add_child(tongue)
	P._add(tongue, P._box(Vector3(0.06, 0.022, 0.14)), tongue_paint, Vector3(0, -0.01, 0.04), Vector3.ONE, Vector3(28, 0, 0))
	tongue.visible = false
	P._part(root, "tongue", tongue)
	P._part(root, "head", head)
