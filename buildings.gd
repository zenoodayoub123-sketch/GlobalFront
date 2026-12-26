extends Node3D

const Structure = preload("res://structure.gd")
const World = preload("res://world.gd")
const Models = preload("res://models.gd")
# power: positive supplies energy, negative consumes it
const TYPES := {
	"power": {"name": "طاقة", "money": 150, "metal": 50, "power": 20, "time": 6.0, "size": 5.0, "height": 2.5, "color": Color(0.95, 0.75, 0.2)},
	"mine": {"name": "منجم", "money": 200, "metal": 0, "power": -5, "time": 8.0, "size": 5.0, "height": 2.0, "color": Color(0.55, 0.4, 0.3)},
	"barracks": {"name": "ثكنة", "money": 200, "metal": 80, "power": -5, "time": 8.0, "size": 6.0, "height": 2.5, "color": Color(0.3, 0.65, 0.55)},
	"factory": {"name": "مصنع", "money": 350, "metal": 150, "power": -10, "time": 12.0, "size": 7.0, "height": 3.5, "color": Color(0.5, 0.45, 0.8)},
}
const PRODUCTS := {
	"soldier": {"name": "جندي", "from": "hq", "money": 60, "metal": 0, "time": 4.0},
	"rocket": {"name": "صاروخي", "from": "barracks", "money": 100, "metal": 20, "time": 6.0},
	"tank": {"name": "دبابة", "from": "factory", "money": 200, "metal": 80, "time": 9.0},
}
const HQ_POSITION := Vector3(-85, 0, 85)
const DEPOSITS: Array[Vector3] = [Vector3(-88, 0, -60), Vector3(88, 0, 60)]

var camera
var army
var enemy_hq
var over := ""
var money := 500.0
var metal := 200.0
var list: Array = []
var placing := ""  # type shown as a ghost
var moving = null  # building being moved
var chosen = null  # selected building
var ghost: MeshInstance3D
var buttons := {}
var actions: Array = []
var info: Label
var message := "اختر مبنى من الأسفل"

func _ready() -> void:
	var hq := _add_block(HQ_POSITION, 7.0, 4.5, Color(0.85, 0.9, 1.0), 0, 800.0)
	Models.building(hq, "hq", 4.5)
	list.append({"type": "hq", "position": HQ_POSITION, "size": 7.0, "left": 0.0, "node": hq})
	enemy_hq = _add_block(Vector3(85, 0.2, -85), 7.0, 4.5, Color(0.6, 0.2, 0.2), 1, 800.0)
	Models.building(enemy_hq, "hq", 4.5)
	for at in [Vector3(66, 0, -66), Vector3(82, 0, -62), Vector3(64, 0, -82), Vector3(76, 0, -72)]:
		var turret = _add_block(at, 3.0, 2.0, Color(0.8, 0.3, 0.25), 1, 250.0)
		turret.damage = 10.0
		Models.building(turret, "turret", 2.0)
	for i in 8:
		army.spawn("soldier", 1, Vector3(62 + i * 3, 0.2, -60))
	for i in 5:
		army.spawn("tank", 1, Vector3(66 + i * 4, 0.2, -76))
	var ui := CanvasLayer.new()
	add_child(ui)
	info = _label(ui, "")
	info.remove_theme_stylebox_override("normal")
	info.add_theme_constant_override("outline_size", 8)
	info.add_theme_color_override("font_outline_color", Color.BLACK)
	for set_of in [TYPES, PRODUCTS]:
		for key in set_of:
			var item: Dictionary = set_of[key]
			buttons[key] = _label(ui, "%s\n%d$  %d معدن" % [item.name, item.money, item.metal])
	for i in 3:
		actions.append(_label(ui, ""))

func _label(ui: CanvasLayer, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_stylebox_override("normal", StyleBoxFlat.new())
	ui.add_child(label)
	return label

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
			over = "انتصرت! المس للعودة إلى العالم"
		elif not list.any(func(it): return it.type == "hq" and is_instance_valid(it.node)):
			over = "خسرت! المس للعودة إلى العالم"
	list = list.filter(func(it): return is_instance_valid(it.node))
	if chosen != null and not list.has(chosen):
		chosen = null
	if moving != null and not list.has(moving):
		_cancel()
	money += 5.0 * delta
	for item in list:
		if item.get("making", "") != "":
			message = "جاري تدريب %s... %d" % [PRODUCTS[item.making].name, ceili(item.timer)]
			item.timer -= delta
			if item.timer <= 0.0:
				var out: Vector3 = item.position + Vector3(randf_range(-2.0, 2.0), 0.2, -item.size / 2.0 - 2.0)
				army.spawn(item.making, 0, out)
				message = "%s جاهز" % PRODUCTS[item.making].name
				item.making = ""
		if item.left > 0.0:
			item.left -= delta
			var progress: float = clampf(1.0 - item.left / TYPES[item.type].time, 0.1, 1.0)
			item.node.scale.y = progress
			item.node.position.y = item.base + TYPES[item.type].height * progress / 2.0
		elif item.type == "mine":
			metal += 4.0 * delta
	if placing != "":
		ghost.material_override.albedo_color = Color(0.2, 1, 0.3, 0.5) if _error(ghost.position) == "" else Color(1, 0.2, 0.2, 0.5)
	_layout()

func _layout() -> void:
	var screen := get_viewport().get_visible_rect().size
	var height := screen.y * 0.13
	var font := int(screen.y / 30.0)
	var keys := buttons.keys()
	for i in keys.size():
		var product := PRODUCTS.has(keys[i])
		var width := screen.x / (PRODUCTS.size() if product else TYPES.size())
		var column := i - TYPES.size() if product else i
		_place_label(buttons[keys[i]], Vector2(column * width, screen.y - (height + 6) * (2 if product else 1)), Vector2(width - 6, height), font)
	var names := ["تأكيد", "تدوير", "إلغاء"] if placing != "" else ["نقل", "تدوير", "حذف"]
	for i in 3:
		actions[i].visible = placing != "" or chosen != null
		actions[i].text = names[i]
		actions[i].modulate = [Color(0.5, 1, 0.5), Color.WHITE, Color(1, 0.5, 0.5)][i]
		_place_label(actions[i], Vector2(screen.x * (0.2 + 0.2 * i), screen.y - (height + 6) * 3), Vector2(screen.x * 0.2 - 8, height), font)
	var power := _power()
	info.position = Vector2(20, screen.y * 0.16)
	info.add_theme_font_size_override("font_size", font)
	info.text = "المال %d   المعدن %d   الطاقة %d/%d\n%s" % [int(money), int(metal), power.x, power.y, message if over == "" else over]

func _place_label(label: Label, at: Vector2, size: Vector2, font: int) -> void:
	label.add_theme_font_size_override("font_size", font)
	label.position = at
	label.size = size

func _ground(screen: Vector2) -> Vector3:
	var hit = Plane(Vector3.UP, 0).intersects_ray(camera.project_ray_origin(screen), camera.project_ray_normal(screen))
	return HQ_POSITION if hit == null else hit

# Used by the camera: dragging that starts on the ghost moves the ghost
func grabs(screen: Vector2) -> bool:
	return placing != "" and camera.unproject_position(ghost.position).distance_to(screen) < get_viewport().get_visible_rect().size.y * 0.15

func move_ghost(screen: Vector2) -> void:
	var at := _ground(screen)
	if placing == "mine":
		for deposit in DEPOSITS:
			if at.distance_to(deposit) < 7.0:
				at = deposit
	ghost.position = Vector3(at.x, TYPES[placing].height / 2.0 + (1.0 if placing == "mine" else 0.2), at.z)

func _start(type: String, screen: Vector2) -> void:
	_cancel()
	placing = type
	var size: float = TYPES[type].size
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size, TYPES[type].height, size)
	ghost = MeshInstance3D.new()
	ghost.mesh = mesh
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost.material_override = material
	add_child(ghost)
	move_ghost(screen)
	message = "اسحب المبنى لمكانه ثم اضغط تأكيد"

func _cancel() -> void:
	if placing != "":
		ghost.queue_free()
	placing = ""
	moving = null
	chosen = null

func _error(at: Vector3) -> String:
	var type: Dictionary = TYPES[placing]
	var half: float = type.size / 2.0
	if placing == "mine":
		if not DEPOSITS.any(func(d): return Vector2(d.x - at.x, d.z - at.z).length() < 1.0):
			return "المنجم يوضع على المربع الأصفر"
	elif Vector2(at.x - HQ_POSITION.x, at.z - HQ_POSITION.z).length() > 40.0 or at.z - half < 5.0 or absf(at.x) + half > 120.0 or absf(at.z) + half > 120.0:
		return "بعيد عن مركز القيادة أو خارج الخريطة"
	for item in list:
		var gap: float = (type.size + item.size) / 2.0
		if not is_same(item, moving) and absf(at.x - item.position.x) < gap and absf(at.z - item.position.z) < gap:
			return "المكان مشغول"
	return ""

func _confirm() -> void:
	var type: Dictionary = TYPES[placing]
	var at := Vector3(ghost.position.x, 0, ghost.position.z)
	var error := _error(at)
	if error == "" and moving == null:
		var power := _power()
		if money < type.money or metal < type.metal:
			error = "الموارد لا تكفي"
		elif type.power < 0 and power.x - type.power > power.y:
			error = "الطاقة لا تكفي: ابنِ محطة طاقة"
	if error != "":
		message = error
		return
	var base := 1.0 if placing == "mine" else 0.2
	if moving == null:
		money -= type.money
		metal -= type.metal
		var node := _add_block(Vector3(at.x, base, at.z), type.size, type.height, type.color)
		Models.building(node, placing, type.height)
		node.rotation.y = ghost.rotation.y
		list.append({"type": placing, "position": at, "size": type.size, "left": type.time, "node": node, "base": base})
	else:
		moving.position = at
		moving.node.position.x = at.x
		moving.node.position.z = at.z
		moving.node.rotation.y = ghost.rotation.y
	message = "تم"
	_cancel()

func _train(kind: String) -> void:
	var product: Dictionary = PRODUCTS[kind]
	if money < product.money or metal < product.metal:
		message = "الموارد لا تكفي"
		return
	for item in list:
		if item.type == product.from and item.left <= 0.0 and item.get("making", "") == "":
			money -= product.money
			metal -= product.metal
			item.making = kind
			item.timer = product.time
			return
	message = "تحتاج %s غير مشغول" % ("مركز قيادة" if product.from == "hq" else TYPES[product.from].name)

func _action(index: int) -> void:
	if placing != "":
		if index == 0:
			_confirm()
		elif index == 1:
			ghost.rotation.y += PI / 2.0
		else:
			_cancel()
		return
	var item: Dictionary = chosen
	if index == 0:
		_start(item.type, camera.unproject_position(item.node.position))
		moving = item
		ghost.rotation.y = item.node.rotation.y
	elif index == 1:
		item.node.rotation.y += PI / 2.0
	else:
		money += TYPES[item.type].money / 2.0
		metal += TYPES[item.type].metal / 2.0
		item.node.remove_from_group("combat")
		item.node.queue_free()
		list.erase(item)
		chosen = null
		message = "حُذف المبنى واستُرجع نصف ثمنه"

# Returns true when the tap was used by the build system
func handle_tap(screen: Vector2) -> bool:
	if over != "":
		World.finish(not is_instance_valid(enemy_hq))
		get_tree().reload_current_scene()
		return true
	for i in 3:
		if actions[i].visible and actions[i].get_global_rect().has_point(screen):
			_action(i)
			return true
	for key in buttons:
		if buttons[key].get_global_rect().has_point(screen):
			if PRODUCTS.has(key):
				_train(key)
			else:
				_start(key, get_viewport().get_visible_rect().size / 2.0)
			return true
	if placing != "":
		move_ghost(screen)
		return true
	return false

# Select one of your buildings (not the HQ)
func pick(screen: Vector2) -> bool:
	chosen = null
	for item in list:
		if item.type != "hq" and camera.unproject_position(item.node.position).distance_to(screen) < get_viewport().get_visible_rect().size.y * 0.09:
			chosen = item
			message = TYPES[item.type].name
			return true
	return false
