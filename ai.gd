extends Node3D

const UI = preload("res://ui.gd")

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
	label.text = "v17  %s\nالموجة %d بعد %d" % [LEVELS[level].name, wave + 1, int(timer)]
	var screen := get_viewport().get_visible_rect().size
	label.add_theme_font_size_override("font_size", int(screen.y / 30.0))
	label.size = Vector2(screen.y * 0.45, screen.y * 0.12)
	label.position = Vector2(screen.x - label.size.x - 20, 20)
	if builder.over != "" or not is_instance_valid(builder.enemy_hq):
		return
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
	builder.message = "العدو يهاجم!"
