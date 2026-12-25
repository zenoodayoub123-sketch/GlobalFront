extends Node3D

const LEVELS := [
	{"name": "EASY", "first": 120.0, "every": 60.0},
	{"name": "NORMAL", "first": 80.0, "every": 45.0},
	{"name": "HARD", "first": 60.0, "every": 30.0},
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
	label.add_theme_stylebox_override("normal", StyleBoxFlat.new())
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
	label.text = "v7  %s\nWave %d in %ds" % [LEVELS[level].name, wave + 1, int(timer)]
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
	var target = null
	var enemies := 0
	for node in get_tree().get_nodes_in_group("combat"):
		if node.team == 1 and "kind" in node:
			enemies += 1
	for item in builder.list:
		if item.type == "hq" and is_instance_valid(item.node):
			target = item.node
	if target == null:
		return
	var count := mini(2 + wave, 24 - enemies)
	for i in count:
		var kind := "soldier"
		if i % 3 == 2:
			kind = "tank"
		elif i % 3 == 1 and wave > 1:
			kind = "rocket"
		var at := Vector3(24 + (i % 5) * 3, 0.2, -30 + int(i / 5.0) * 3)
		army.spawn(kind, 1, at).attack(target)
	builder.message = "Enemy attack incoming!"
