extends Node3D

# power: positive supplies energy, negative consumes it
const TYPES := {
	"power": {"name": "POWER", "money": 150, "metal": 50, "power": 20, "time": 6.0, "size": 5.0, "height": 2.5, "color": Color(0.95, 0.75, 0.2)},
	"mine": {"name": "MINE", "money": 200, "metal": 0, "power": -5, "time": 8.0, "size": 5.0, "height": 2.0, "color": Color(0.55, 0.4, 0.3)},
	"barracks": {"name": "BARRACKS", "money": 200, "metal": 80, "power": -5, "time": 8.0, "size": 6.0, "height": 2.5, "color": Color(0.3, 0.65, 0.55)},
	"factory": {"name": "FACTORY", "money": 350, "metal": 150, "power": -10, "time": 12.0, "size": 7.0, "height": 3.5, "color": Color(0.5, 0.45, 0.8)},
}
const Structure = preload("res://structure.gd")
const PRODUCTS := {
	"soldier": {"from": "hq", "money": 60, "metal": 0, "time": 4.0},
	"rocket": {"from": "barracks", "money": 100, "metal": 20, "time": 6.0},
	"tank": {"from": "factory", "money": 200, "metal": 80, "time": 9.0},
}
const HQ_POSITION := Vector3(-34, 0, 34)
const DEPOSITS: Array[Vector3] = [Vector3(-36, 0, -26), Vector3(36, 0, 26)]

var camera
var army
var enemy_hq
var over := ""
var money := 500.0
var metal := 200.0
var list: Array = []
var placing := ""
var buttons := {}
var info: Label
var message := "Choose a building, then tap the ground"

func _ready() -> void:
	var hq := _add_block(HQ_POSITION, 7.0, 4.5, Color(0.85, 0.9, 1.0), 0, 800.0)
	list.append({"type": "hq", "position": HQ_POSITION, "size": 7.0, "left": 0.0, "node": hq})
	enemy_hq = _add_block(Vector3(34, 0.2, -34), 7.0, 4.5, Color(0.6, 0.2, 0.2), 1, 800.0)
	for at in [Vector3(21, 0, -20), Vector3(32, 0, -18)]:
		var turret = _add_block(at, 3.0, 3.0, Color(0.8, 0.3, 0.25), 1, 250.0)
		turret.damage = 10.0
	for i in 3:
		army.spawn("soldier", 1, Vector3(24 + i * 3, 0.2, -26))
		army.spawn("tank", 1, Vector3(36 + i * 3, 0.2, -26))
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
	for key in PRODUCTS:
		var button := Label.new()
		button.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		button.add_theme_stylebox_override("normal", StyleBoxFlat.new())
		button.text = "+%s\n$%d  M%d" % [key.to_upper(), PRODUCTS[key].money, PRODUCTS[key].metal]
		ui.add_child(button)
		buttons[key] = button

func _add_block(at: Vector3, size: float, height: float, color: Color, team := 0, hp := 300.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size, height, size)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var node := Structure.new()
	node.team = team
	node.max_hp = hp
	node.radius = size / 2.0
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
	if over == "":
		if not is_instance_valid(enemy_hq):
			over = "VICTORY! Tap to restart"
		elif not list.any(func(it): return it.type == "hq" and is_instance_valid(it.node)):
			over = "DEFEAT! Tap to restart"
	list = list.filter(func(it): return is_instance_valid(it.node))
	for it in list:
		if it.get("making", "") != "":
			message = "Training %s... %d" % [it.making, ceili(it.timer)]
	money += 5.0 * delta
	for item in list:
		if item.get("making", "") != "" and item.left <= 0.0:
			item.timer -= delta
			if item.timer <= 0.0:
				var out: Vector3 = item.position + Vector3(randf_range(-2.0, 2.0), 0.2, -item.size / 2.0 - 2.0)
				army.spawn(item.making, 0, out)
				message = "%s is ready!" % item.making
				item.making = ""
		if item.left > 0.0:
			item.left -= delta
			var progress: float = clampf(1.0 - item.left / TYPES[item.type].time, 0.1, 1.0)
			item.node.scale.y = progress
			item.node.position.y = item.base + TYPES[item.type].height * progress / 2.0
		elif item.type == "mine":
			metal += 4.0 * delta
	var screen := get_viewport().get_visible_rect().size
	var height := screen.y * 0.13
	var font := int(screen.y / 30.0)
	var i := 0
	for key in buttons:
		var product := PRODUCTS.has(key)
		var columns := PRODUCTS.size() if product else TYPES.size()
		var column := i - TYPES.size() if product else i
		var width := screen.x / columns
		var button: Label = buttons[key]
		button.position = Vector2(column * width + 3, screen.y - (height + 6) * (2 if product else 1))
		button.size = Vector2(width - 6, height)
		button.add_theme_font_size_override("font_size", font)
		button.modulate = Color(0.5, 1.0, 0.5) if key == placing else Color.WHITE
		i += 1
	var power := _power()
	info.position = Vector2(20, screen.y * 0.16)
	info.add_theme_font_size_override("font_size", font)
	info.text = "Money %d   Metal %d   Power %d/%d\n%s" % [int(money), int(metal), power.x, power.y, message if over == "" else over]

# Returns true when the tap was used by the build system
func handle_tap(screen: Vector2) -> bool:
	if over != "":
		get_tree().reload_current_scene()
		return true
	for key in buttons:
		if buttons[key].get_global_rect().has_point(screen):
			if PRODUCTS.has(key):
				_train(key)
				return true
			placing = "" if placing == key else key
			message = "" if placing == "" else "Tap a yellow deposit" if key == "mine" else "Tap near your HQ"
			return true
	if placing == "":
		return false
	var hit = Plane(Vector3.UP, 0).intersects_ray(camera.project_ray_origin(screen), camera.project_ray_normal(screen))
	if hit != null:
		_try_place(hit)
	return true

func _train(kind: String) -> void:
	var product: Dictionary = PRODUCTS[kind]
	if money < product.money or metal < product.metal:
		message = "Not enough resources"
		return
	for item in list:
		if item.type == product.from and item.left <= 0.0 and item.get("making", "") == "":
			money -= product.money
			metal -= product.metal
			item.making = kind
			item.timer = product.time
			message = "Training %s..." % kind
			return
	message = "Need a free %s" % product.from.to_upper()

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
