extends Node3D

const UI = preload("res://ui.gd")
const Models = preload("res://models.gd")

# the enemy builds in this order, and rebuilds what you destroy
const PLAN := [
	["power", Vector3(100, 0, -85)], ["mine", Vector3(100, 0, -68)],
	["barracks", Vector3(100, 0, -102)], ["factory", Vector3(84, 0, -104)],
	["mine", Vector3(66, 0, -104)], ["factory", Vector3(50, 0, -94)],
	["airfield", Vector3(50, 0, -74)], ["factory", Vector3(98, 0, -52)],
]
var built := {}
var reserve: Array = []
var money := 250.0
var train := 0.0

const LEVELS := [
	{"name": "سهل", "first": 180.0, "every": 70.0},
	{"name": "متوسط", "first": 120.0, "every": 55.0},
	{"name": "صعب", "first": 80.0, "every": 40.0},
]
static var level := 0  # kept after restarting

var army
var builder
var timer := 0.0
var wave := 0
var label: Label

func _ready() -> void:
	timer = LEVELS[level].first
	var ui := CanvasLayer.new()
	add_child(ui)
	label = Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_stylebox_override("normal", UI.style())
	ui.add_child(label)

# Difficulty can be changed only before the first wave
func handle_tap(screen: Vector2) -> bool:
	if not label.get_global_rect().has_point(screen):
		return false
	if wave == 0:
		level = (level + 1) % LEVELS.size()
		timer = LEVELS[level].first
	return true

func _process(delta: float) -> void:
	label.text = "v19  %s  FPS %d\nالموجة %d بعد %d" % [LEVELS[level].name, Engine.get_frames_per_second(), wave + 1, int(timer)]
	var screen := get_viewport().get_visible_rect().size
	label.add_theme_font_size_override("font_size", int(screen.y / 30.0))
	label.size = Vector2(screen.y * 0.45, screen.y * 0.12)
	label.position = Vector2(screen.x - label.size.x - 20, 20)
	if builder.over != "" or not is_instance_valid(builder.enemy_hq):
		return
	_economy(delta)
	timer -= delta
	if timer <= 0.0:
		timer = LEVELS[level].every
		wave += 1
		_send_wave()

func _send_wave() -> void:
	var targets: Array = []
	var hq = null
	var enemies := 0
	for node in get_tree().get_nodes_in_group("combat"):
		if node.team == 1 and "kind" in node:
			enemies += 1
	for item in builder.list:
		if is_instance_valid(item.node):
			targets.append(item.node)
			if item.type == "hq":
				hq = item.node
	if hq == null:
		return
	var goal = hq if wave % 2 == 0 else targets.pick_random()
	var pool := ["soldier", "soldier", "tank"]
	if wave > 1:
		pool.append("rocket")
	if wave > 2:
		pool.append_array(["artillery", "drone"])
	if wave > 4:
		pool.append_array(["heavy", "plane"])
	var count := mini(3 + wave * 2, 45 - enemies)
	for i in count:
		var at := Vector3(70 + (i % 6) * 3, 0.2, -92 + int(i / 6.0) * 3)
		var unit = army.spawn(pool[i % pool.size()], 1, at)
		unit.hunter = true
		unit.attack(goal)
	for unit in reserve:
		if is_instance_valid(unit):
			unit.hunter = true
			unit.attack(goal)
	reserve.clear()
	builder.message = "العدو يهاجم!"

func _economy(delta: float) -> void:
	var have := {}
	var missing := -1
	for i in PLAN.size():
		if built.has(i) and is_instance_valid(built[i]) and built[i].hp > 0.0:
			have[PLAN[i][0]] = have.get(PLAN[i][0], 0) + 1
		elif missing < 0:
			missing = i
	money += delta * (6.0 + 7.0 * have.get("mine", 0) + 3.0 * have.get("power", 0)) * [0.7, 1.0, 1.5][level]
	if missing >= 0:
		var type: Dictionary = builder.TYPES[PLAN[missing][0]]
		if money >= type.money:
			money -= type.money
			var node = builder._add_block(PLAN[missing][1], type.size, type.height, Color(0.6, 0.25, 0.22), 1, 350.0)
			Models.building(node, PLAN[missing][0], type.height)
			built[missing] = node
			return
	reserve = reserve.filter(func(u): return is_instance_valid(u))
	train -= delta
	if train > 0.0 or reserve.size() >= 20 or money < 120.0:
		return
	var pool: Array = ["soldier"]
	if have.has("barracks"):
		pool.append("rocket")
	if have.has("factory"):
		pool.append_array(["tank", "tank", "artillery"])
	if have.get("factory", 0) >= 2:
		pool.append("heavy")
	if have.has("airfield"):
		pool.append_array(["drone", "plane"])
	var alive := 0
	for node in get_tree().get_nodes_in_group("combat"):
		if node.team == 1 and "kind" in node:
			alive += 1
	if alive >= 45:
		return
	var kind: String = pool.pick_random()
	money -= 80.0 if kind in ["soldier", "rocket"] else 200.0
	train = 9.0 / (1.0 + have.get("factory", 0))
	var at := Vector3(70 + (reserve.size() % 5) * 3, 0.2, -95 + int(reserve.size() / 5.0) * 3)
	reserve.append(army.spawn(kind, 1, at))
