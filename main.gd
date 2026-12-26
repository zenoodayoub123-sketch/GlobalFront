extends Node3D

const CameraRig = preload("res://camera.gd")
const Minimap = preload("res://minimap.gd")
const SelfTest = preload("res://selftest.gd")
const World = preload("res://world.gd")
const Models = preload("res://models.gd")
const Units = preload("res://units.gd")
const Ai = preload("res://ai.gd")
const Buildings = preload("res://buildings.gd")
const Commander = preload("res://commander.gd")

func _ready() -> void:
	var font: FontFile = load("res://font.ttf")
	font.fallbacks = [ThemeDB.fallback_font]
	ThemeDB.get_default_theme().default_font = font
	if OS.has_environment("GF_TEST"):
		World.target = "TEST"
	if World.target == "":
		add_child(World.new())
		return
	RenderingServer.set_default_clear_color(Color(0.08, 0.12, 0.1))
	Models.scenery(self)
	_build_map()
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color(0.45, 0.58, 0.68)
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color(0.62, 0.7, 0.85)
	sky.ambient_light_energy = 0.55
	var world_env := WorldEnvironment.new()
	world_env.environment = sky
	add_child(world_env)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48, 35, 0)
	light.light_color = Color(1.0, 0.93, 0.8)
	light.light_energy = 1.1
	light.shadow_enabled = true
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	light.directional_shadow_max_distance = 130.0
	add_child(light)
	var camera := CameraRig.new()
	add_child(camera)
	var units := Units.new()
	units.camera = camera
	add_child(units)
	var layer := CanvasLayer.new()
	add_child(layer)
	var minimap := Minimap.new()
	minimap.camera = camera
	units.minimap = minimap
	layer.add_child(minimap)
	var buildings := Buildings.new()
	buildings.camera = camera
	units.builder = buildings
	camera.builder = buildings
	buildings.army = units
	add_child(buildings)
	var ai := Ai.new()
	ai.army = units
	ai.builder = buildings
	units.ai = ai
	add_child(ai)
	var commander := Commander.new()
	commander.camera = camera
	commander.builder = buildings
	units.commander = commander
	add_child(commander)
	if OS.has_environment("GF_TEST"):
		var test := SelfTest.new()
		test.army = units
		test.builder = buildings
		test.ai = ai
		test.commander = commander
		add_child(test)

func _build_map() -> void:
	_box(0, 0, 1600, 1600, 0.0, Color(0.27, 0.42, 0.22))
	_box(0, 0, 1600, 8, 0.05, Color(0.18, 0.38, 0.62))      # river
	for x in [-63, 63]:                                     # bridges
		_box(x, 0, 8, 10, 0.3, Color(0.45, 0.42, 0.38))
	_box(-85, 85, 20, 20, 0.2, Color(0.25, 0.35, 0.75))    # player base
	_box(85, -85, 24, 24, 0.2, Color(0.72, 0.25, 0.22))    # enemy base
	_box(-88, -60, 8, 8, 1.0, Color(0.85, 0.70, 0.20))     # metal
	_box(88, 60, 8, 8, 1.0, Color(0.85, 0.70, 0.20))

# x/z is the center, top is the height of the upper face
func _box(x: float, z: float, width: float, depth: float, top: float, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, 1, depth)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	if width >= 240.0 and depth >= 240.0:
		_texture(material, color, width / 20.0)
	elif depth == 8.0 and width >= 240.0:
		material.roughness = 0.15
		material.metallic = 0.35
		_texture(material, color, width / 10.0)
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = Vector3(x, top - 0.5, z)
	add_child(node)

# Patchy colour generated from noise, so no image files are needed
func _texture(material: StandardMaterial3D, color: Color, repeat: float) -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	noise.fractal_octaves = 5
	var ramp := Gradient.new()
	ramp.set_color(0, color.darkened(0.3))
	ramp.set_color(1, color.lightened(0.18))
	var texture := NoiseTexture2D.new()
	texture.seamless = true
	texture.noise = noise
	texture.color_ramp = ramp
	material.albedo_color = Color.WHITE
	material.albedo_texture = texture
	material.uv1_scale = Vector3(repeat, repeat, repeat)
