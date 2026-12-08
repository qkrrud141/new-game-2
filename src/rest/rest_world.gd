class_name RestWorld
extends RefCounted
## The 3D room behind the rest-floor games, built the same way as the floor 1-3 tables
## (src/table/table_3d.gd): a 320x180 SubViewport shown 4x with nearest filtering, a swinging
## warm lamp, brick wall, stone floor, pillars, banners, torches, drifting dust and a vignette.
## Also the small mesh helpers the four boards share.

const TABLE_ART := "res://assets/table/"
const LAMP_WARM := Color(1.0, 0.8, 0.55)
const TABLE_Y := 0.835
const BASE_FOV := 48.0

var view: SubViewport
var camera: Camera3D
var lamp: OmniLight3D
var lamp_parts: Array[Node3D] = []
var flames: Array[Node3D] = []
var _flickers: Array = []
var _time := 0.0
var _lamp_shift := Vector3.ZERO


## Builds the room under `owner` (a CanvasLayer at -1 holds the 3D picture).
func build(owner: Node) -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1
	owner.add_child(layer)
	var container := SubViewportContainer.new()
	container.stretch = true
	container.stretch_shrink = 4
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(container)
	view = SubViewport.new()
	view.size = Vector2i(320, 180)
	view.msaa_3d = Viewport.MSAA_DISABLED
	container.add_child(view)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.06, 0.045, 0.07)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.36, 0.5)
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.04, 0.08)
	env.fog_density = 0.09
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.1
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	view.add_child(world_env)

	lamp = OmniLight3D.new()
	lamp.position = Vector3(0, 2.4, -0.4)
	lamp.light_color = LAMP_WARM
	lamp.light_energy = 2.4
	lamp.omni_range = 4.5
	lamp.shadow_enabled = true
	view.add_child(lamp)
	var shade := CylinderMesh.new()
	shade.top_radius = 0.08
	shade.bottom_radius = 0.32
	shade.height = 0.22
	lamp_parts.append(mesh(shade, Color(0.32, 0.16, 0.3), Vector3(0, 2.55, -0.4)))
	lamp_parts.append(mesh(sphere(0.08), Color(1.0, 0.88, 0.6), Vector3(0, 2.42, -0.4), true))
	for part in lamp_parts:
		view.add_child(part)
	view.add_child(dust())

	# Room: plum brick wall (the game room), stone floor, two pillars, banners and torches.
	var wall := PlaneMesh.new()
	wall.size = Vector2(9, 4.5)
	var wall_node := textured(wall, "wall", Vector3(4.5, 4.5, 1), Vector3(0, 2.0, -3.0))
	wall_node.rotation.x = PI * 0.5
	(wall_node.material_override as StandardMaterial3D).albedo_color = Color(0.85, 0.72, 0.92)
	view.add_child(wall_node)
	var ground := PlaneMesh.new()
	ground.size = Vector2(10, 8)
	view.add_child(textured(ground, "stone", Vector3(6, 5, 1), Vector3(0, 0, -0.5)))
	var rug := PlaneMesh.new()
	rug.size = Vector2(3.6, 2.4)
	view.add_child(textured(rug, "rug", Vector3(1, 1, 1), Vector3(0, 0.01, -0.35)))
	for side in [-1.0, 1.0]:
		var pillar := BoxMesh.new()
		pillar.size = Vector3(0.5, 3.4, 0.5)
		view.add_child(textured(pillar, "stone", Vector3(1, 3, 1), Vector3(side * 2.75, 1.7, -2.45)))
		view.add_child(prop_sprite("banner", 0.021, Vector3(side * 1.08, 1.98, -2.97)))
		var torch := prop_sprite("torch_0", 0.02, Vector3(side * 2.05, 1.95, -2.95))
		view.add_child(torch)
		_flickers.append([torch, [load(TABLE_ART + "torch_0.png"), load(TABLE_ART + "torch_1.png"), load(TABLE_ART + "torch_2.png")], 7.0, randf() * 3.0])
		var glow := OmniLight3D.new()
		glow.position = Vector3(side * 2.05, 2.1, -2.7)
		glow.light_color = Color(1.0, 0.55, 0.3)
		glow.light_energy = 1.4
		glow.omni_range = 3.0
		view.add_child(glow)

	camera = Camera3D.new()
	camera.fov = BASE_FOV
	view.add_child(camera)
	set_camera(Vector3(0, 1.62, 1.6), Vector3(0, 1.0, -0.75))
	camera.current = true

	var vignette := TextureRect.new()
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0, 0, 0, 0))
	gradient.set_color(1, Color(0.02, 0.0, 0.02, 0.85))
	gradient.add_point(0.55, Color(0, 0, 0, 0))
	var vignette_texture := GradientTexture2D.new()
	vignette_texture.gradient = gradient
	vignette_texture.fill = GradientTexture2D.FILL_RADIAL
	vignette_texture.fill_from = Vector2(0.5, 0.5)
	vignette_texture.fill_to = Vector2(1.08, 1.08)
	vignette.texture = vignette_texture
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.modulate.a = 0.6
	layer.add_child(vignette)


func set_camera(at: Vector3, look: Vector3) -> void:
	camera.position = at
	camera.look_at(look)


## Moves the hanging lamp over a board's centre.
func set_lamp(at: Vector3) -> void:
	_lamp_shift = at - Vector3(0, 2.4, -0.4)


## Torches flicker, the lamp swings a little, candle flames dance.
func animate(delta: float) -> void:
	_time += delta
	for flicker in _flickers:
		var frames: Array = flicker[1]
		flicker[0].texture = frames[int(_time * flicker[2] + flicker[3]) % frames.size()]
	var swing := Vector3(sin(_time * 0.9) * 0.03, 0, 0) + _lamp_shift
	lamp.position = Vector3(0, 2.4, -0.4) + swing
	lamp_parts[0].position = Vector3(0, 2.55, -0.4) + swing
	lamp_parts[1].position = Vector3(0, 2.42, -0.4) + swing
	lamp.light_energy = 2.4 + sin(_time * 13.0) * 0.04
	Props3D.flicker(flames, _time)


## Screen position (1280x720 UI pixels) of a point in the room.
func screen_of(world: Vector3) -> Vector2:
	return camera.unproject_position(world) * 4.0


# ---------------------------------------------------------------- shared builders

## Round felt table like the floor 1-3 tables (wood skirt, padded rail, brass studs), plain felt.
func round_table(center_z: float, radius: float = 1.0, felt_color: Color = Color(0.11, 0.32, 0.21)) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(0, 0, center_z)
	view.add_child(root)
	var skirt := CylinderMesh.new()
	skirt.top_radius = radius
	skirt.bottom_radius = radius - 0.1
	skirt.height = 0.16
	skirt.radial_segments = 48
	var skirt_node := textured(skirt, "wood", Vector3(8, 1, 1), Vector3(0, 0.75, 0))
	skirt_node.scale = Vector3(1, 1, 0.72)
	root.add_child(skirt_node)
	var top := CylinderMesh.new()
	top.top_radius = radius - 0.15
	top.bottom_radius = radius - 0.15
	top.height = 0.01
	top.radial_segments = 48
	var felt := textured(top, "felt", Vector3(6, 6, 1), Vector3(0, TABLE_Y - 0.005, 0))
	(felt.material_override as StandardMaterial3D).albedo_color = felt_color.lightened(0.6)
	felt.scale = Vector3(1, 1, 0.72)
	root.add_child(felt)
	var rail := TorusMesh.new()
	rail.inner_radius = radius - 0.2
	rail.outer_radius = radius
	rail.rings = 48
	rail.ring_segments = 10
	var rail_node := mesh(rail, Color(0.27, 0.075, 0.085), Vector3(0, TABLE_Y + 0.02, 0))
	rail_node.scale = Vector3(1, 0.5, 0.72)
	(rail_node.material_override as StandardMaterial3D).roughness = 0.38
	(rail_node.material_override as StandardMaterial3D).metallic_specular = 0.7
	root.add_child(rail_node)
	for i in 30:
		var angle := TAU * i / 30.0
		var stud := mesh(sphere(0.022), Color(0.85, 0.64, 0.28), Vector3(cos(angle) * (radius - 0.01), 0.76, sin(angle) * (radius - 0.01) * 0.72))
		(stud.material_override as StandardMaterial3D).roughness = 0.25
		root.add_child(stud)
	var leg := CylinderMesh.new()
	leg.top_radius = 0.16
	leg.bottom_radius = 0.34
	leg.height = 0.7
	root.add_child(textured(leg, "wood", Vector3(2, 1, 1), Vector3(0, 0.35, 0)))
	return root


## A brass dish of candles (with a warm light), as on the floor 1-3 tables.
func candles(at: Vector3) -> void:
	var light := OmniLight3D.new()
	light.position = at + Vector3(0, 0.32, 0.08)
	light.light_color = Color(1.0, 0.7, 0.4)
	light.light_energy = 1.0
	light.omni_range = 1.6
	view.add_child(light)
	view.add_child(Props3D.candle_dish(at, flames))


static func mesh(m: Mesh, color: Color, at: Vector3, glow: bool = false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = m
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	if glow:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 1.6
	node.material_override = material
	node.position = at
	return node


static func box(size: Vector3, color: Color, at: Vector3, glow: bool = false) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return mesh(b, color, at, glow)


static func textured(m: Mesh, texture_name: String, uv_scale: Vector3, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = m
	var material := StandardMaterial3D.new()
	material.albedo_texture = load(TABLE_ART + texture_name + ".png")
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	material.uv1_scale = uv_scale
	material.roughness = 0.9
	node.material_override = material
	node.position = at
	return node


## A flat picture lying on a surface (ticket, symbols), alpha-cut pixel art.
static func decal(texture: Texture2D, size: Vector2, at: Vector3) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = size
	var node := MeshInstance3D.new()
	node.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.roughness = 0.8
	node.material_override = material
	node.position = at
	return node


static func sphere(radius: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 12
	s.rings = 6
	return s


static func glow_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	return material


static func prop_sprite(texture_name: String, pixel_size: float, at: Vector3) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = load(TABLE_ART + texture_name + ".png")
	sprite.pixel_size = pixel_size
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = false
	sprite.position = at
	return sprite


## Text printed flat on felt or card (pixel font, like the table art).
static func print_text(text: String, size: int, color: Color, at: Vector3, pixel: float = 0.001) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = preload("res://assets/fonts/NotoSansKR-Subset.otf")
	label.font_size = size
	label.pixel_size = pixel
	label.modulate = color
	# A same-colour outline keeps thin strokes alive at the 320x180 render size.
	label.outline_size = maxi(2, size / 10)
	label.outline_modulate = color
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	label.rotation.x = PI * 0.5
	# Lying flat it is seen from its back, so flip it to read the right way from the camera.
	label.scale.y = -1.0
	label.position = at
	return label


static func dust() -> CPUParticles3D:
	var d := CPUParticles3D.new()
	d.amount = 36
	d.lifetime = 9.0
	d.preprocess = 9.0
	d.position = Vector3(0, 1.55, -0.45)
	d.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	d.emission_box_extents = Vector3(0.9, 0.55, 0.5)
	d.direction = Vector3(0, 1, 0)
	d.spread = 180.0
	d.initial_velocity_min = 0.01
	d.initial_velocity_max = 0.04
	d.gravity = Vector3(0, -0.006, 0)
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.3, Color(1, 0.92, 0.75, 0.55))
	fade.add_point(0.7, Color(1, 0.92, 0.75, 0.55))
	d.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2(0.016, 0.016)
	var material := glow_material(Color(1, 1, 1, 1))
	material.vertex_color_use_as_albedo = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = material
	d.mesh = quad
	return d
