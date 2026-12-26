extends Node3D

# Commander powers: destroying the enemy earns points that pay for them
const UI = preload("res://ui.gd")
const Fx = preload("res://fx.gd")
const Sfx = preload("res://sfx.gd")
const Glb = preload("res://glb.gd")
const POWERS := [{"name": "غارة جوية", "cost": 6}, {"name": "قصف مدفعي", "cost": 10}]

var camera
var builder
var points := 0
var armed := -1
var buttons: Array = []

func _ready() -> void:
	add_to_group("commander")
	var ui := CanvasLayer.new()
	add_child(ui)
	for power in POWERS:
		var label := Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_stylebox_override("normal", UI.style())
		ui.add_child(label)
		buttons.append(label)

func add_points(amount: int) -> void:
	points += amount

func _process(_delta: float) -> void:
	var screen := get_viewport().get_visible_rect().size
	for i in buttons.size():
		var cost: int = POWERS[i].cost
		buttons[i].text = "%s\n%d / %d" % [POWERS[i].name, mini(points, cost), cost]
		buttons[i].size = Vector2(screen.y * 0.3, screen.y * 0.11)
		buttons[i].position = Vector2(20, screen.y * (0.3 + 0.13 * i))
		buttons[i].add_theme_font_size_override("font_size", int(screen.y / 36.0))
		buttons[i].modulate = Color(1.0, 0.6, 0.3) if armed == i else Color.WHITE if points >= cost else Color(0.6, 0.6, 0.6)

func handle_tap(screen: Vector2) -> bool:
	if builder.over != "":
		return false
	for i in buttons.size():
		if buttons[i].get_global_rect().has_point(screen):
			if armed == i:
				armed = -1
			elif points >= int(POWERS[i].cost):
				armed = i
				builder.message = "المس موقع الضربة"
			else:
				builder.message = "دمّر وحدات العدو لتجمع النقاط"
			return true
	if armed < 0:
		return false
	# a tap on the build bar cancels the strike
	if screen.y > get_viewport().get_visible_rect().size.y * 0.65:
		armed = -1
		return false
	var hit = Plane(Vector3.UP, 0).intersects_ray(camera.project_ray_origin(screen), camera.project_ray_normal(screen))
	if hit != null:
		points -= int(POWERS[armed].cost)
		if armed == 0:
			airstrike(hit)
		else:
			barrage(hit)
		armed = -1
	return true

func airstrike(at: Vector3) -> void:
	var jet := Node3D.new()
	add_child(jet)
	Glb.add(jet, "plane", Color(0.3, 0.55, 0.95))
	jet.scale = Vector3.ONE * 1.6
	jet.position = at + Vector3(0, 14, 70)
	Sfx.play(self, "jet")
	var flight := jet.create_tween()
	flight.tween_property(jet, "position", at + Vector3(0, 14, -70), 2.4)
	flight.tween_callback(jet.queue_free)
	for i in 5:
		_later(1.0 + i * 0.12, at + Vector3(0, 0, 8 - i * 4), 6.0, 70.0)

func barrage(at: Vector3) -> void:
	for i in 12:
		var offset := Vector3(randf_range(-9.0, 9.0), 0, randf_range(-9.0, 9.0))
		_later(1.0 + i * 0.3, at + offset, 4.0, 60.0)

func _later(delay: float, at: Vector3, radius: float, damage: float) -> void:
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(_hit.bind(at, radius, damage))

func _hit(at: Vector3, radius: float, damage: float) -> void:
	Sfx.play(self, "boom")
	Fx.explosion(self, at + Vector3(0, 0.6, 0), 2.5)
	for other in get_tree().get_nodes_in_group("combat"):
		if other.team == 1 and not other.air and Vector2(other.position.x - at.x, other.position.z - at.z).length() - other.radius <= radius:
			other.take_damage(damage)
