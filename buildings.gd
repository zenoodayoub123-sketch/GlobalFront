extends Node3D

# power: positive supplies energy, negative consumes it
const TYPES := {
	"power": {"name": "POWER", "money": 150, "metal": 50, "power": 20, "time": 6.0, "size": 5.0, "height": 2.5, "color": Color(0.95, 0.75, 0.2)},
	"mine": {"name": "MINE", "money": 200, "metal": 0, "power": -5, "time": 8.0, "size": 5.0, "height": 2.0, "color": Color(0.55, 0.4, 0.3)},
	"barracks": {"name": "BARRACKS", "money": 200, "metal": 80, "power": -5, "time": 8.0, "size": 6.0, "height": 2.5, "color": Color(0.3, 0.65, 0.55)},
	"factory": {"name": "FACTORY", "money": 350, "metal": 150, "power": -10, "time": 12.0, "size": 7.0, "height": 3.5, "color": Color(0.5, 0.45, 0.8)},
}
const HQ_POSITION := Vector3(-34, 0, 34)
const DEPOSITS: Array[Vector3] = [Vector3(-36, 0, -26), Vector3(36, 0, 26)]

var camera
var money := 500.0
var metal := 200.0
var list: Array = []
var placing := ""
var buttons := {}
var info: Label
var message := "Choose a building, then tap the ground"

func _ready() -> void:
	_add_block(HQ_POSITION, 7.0, 4.5, Color(0.85, 0.9, 1.0))
	list.append({"type": "hq", "position": HQ_POSITION, "size": 7.0, "left": 0.0, "node": null})
	var ui := CanvasLayer.new()
	add_child(ui)
	info = Label.new()
	info.position = Vector2(20, 100)
	info.add_theme_constant_override("outline_size", 8)
	info.add_theme_color_override("font_outline_color", Color.BLACK)
	ui.add_child(info)
	for key in TYPES:
		var button := Label.new()
		button.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		button.add_theme_stylebox_override("normal", StyleBoxFlat.new())
		button.text = "%s\n$%d  M%d" % [TYPES[key].name, TYPES[key].money, TYPES[key].metal]
		ui.add_child(button)
		buttons[key] = button

func _add_block(at: Vector3, size: float, height: float, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size, height, size)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at + Vector3(0, height / 2.0, 0)
	add_child(node)
	return node

func _power() -> Vector2i:
	var used := 0
	var supply := 10  # from the HQ
	for item in list:
		if item.type == "hq":
			continue
		var power: int = TYPES[item.type].power
		if power < 0:
			used -= power
		elif item.left <= 0.0:
			supply += power
	return Vector2i(used, supply)

func _process(delta: float) -> void:
	money += 5.0 * delta
	for item in list:
		if item.left > 0.0:
			item.left -= delta
			var progress: float = clampf(1.0 - item.left / TYPES[item.type].time, 0.1, 1.0)
			item.node.scale.y = progress
			item.node.position.y = item.base + TYPES[item.type].height * progress / 2.0
		elif item.type == "mine":
			metal += 4.0 * delta
	var screen := get_viewport().get_visible_rect().size
	var width := screen.x / TYPES.size()
	var height := maxf(80.0, screen.y * 0.1)
	var font := int(clampf(screen.x / 38.0, 14.0, 28.0))
	var i := 0
	for key in buttons:
		var button: Label = buttons[key]
		button.position = Vector2(i * width + 3, screen.y - height - 6)
		button.size = Vector2(width - 6, height)
		button.add_theme_font_size_override("font_size", font)
		button.modulate = Color(0.5, 1.0, 0.5) if key == placing else Color.WHITE
		i += 1
	var power := _power()
	info.add_theme_font_size_override("font_size", font)
	info.text = "Money %d   Metal %d   Power %d/%d\n%s" % [int(money), int(metal), power.x, power.y, message]

# Returns true when the tap was used by the build system
func handle_tap(screen: Vector2) -> bool:
	for key in buttons:
		if buttons[key].get_global_rect().has_point(screen):
			placing = "" if placing == key else key
			message = "" if placing == "" else "Tap a yellow deposit" if key == "mine" else "Tap near your HQ"
			return true
	if placing == "":
		return false
	var hit = Plane(Vector3.UP, 0).intersects_ray(camera.project_ray_origin(screen), camera.project_ray_normal(screen))
	if hit != null:
		_try_place(hit)
	return true

func _try_place(at: Vector3) -> void:
	var type: Dictionary = TYPES[placing]
	var power := _power()
	if money < type.money or metal < type.metal:
		message = "Not enough resources"
		return
	if type.power < 0 and power.x - type.power > power.y:
		message = "Not enough power: build POWER first"
		return
	if placing == "mine":
		var found := false
		for deposit in DEPOSITS:
			if at.distance_to(deposit) < 7.0:
				at = deposit
				found = true
		if not found:
			message = "Mine must be on a yellow deposit"
			return
	else:
		var half: float = type.size / 2.0
		if at.distance_to(HQ_POSITION) > 24.0 or at.z - half < 5.0 or absf(at.x) + half > 50.0 or absf(at.z) + half > 50.0:
			message = "Too far from HQ or outside the map"
			return
	for item in list:
		var gap: float = (type.size + item.size) / 2.0
		if absf(at.x - item.position.x) < gap and absf(at.z - item.position.z) < gap:
			message = "Space is occupied"
			return
	money -= type.money
	metal -= type.metal
	var base := Vector3(at.x, 1.0 if placing == "mine" else 0.2, at.z)
	var node := _add_block(base, type.size, type.height, type.color)
	list.append({"type": placing, "position": at, "size": type.size, "left": type.time, "node": node, "base": base.y})
	message = "Building %s..." % type.name
	placing = ""
