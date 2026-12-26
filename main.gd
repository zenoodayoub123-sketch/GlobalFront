extends Node3D

const CameraRig = preload("res://camera.gd")
const Minimap = preload("res://minimap.gd")
const SelfTest = preload("res://selftest.gd")
const World = preload("res://world.gd")
const Models = preload("res://models.gd")
const Units = preload("res://units.gd")
const Ai = preload("res://ai.gd")
const Buildings = preload("res://buildings.gd")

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
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, 30, 0)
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
	if OS.has_environment("GF_TEST"):
		var test := SelfTest.new()
		test.army = units
		test.builder = buildings
		test.ai = ai
		add_child(test)

func _build_map() -> void:
	_box(0, 0, 240, 240, 0.0, Color(0.27, 0.42, 0.22))
	_box(0, 0, 240, 8, 0.05, Color(0.18, 0.38, 0.62))      # river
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
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = Vector3(x, top - 0.5, z)
	add_child(node)
