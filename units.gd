extends Node3D

const UI = preload("res://ui.gd")

const Unit = preload("res://unit.gd")

var camera
var builder
var ai
var minimap
var commander
var units: Array = []
var selected: Array = []
var button: Label
var box: ColorRect
var commands: Array = []

func _ready() -> void:
	for i in 3:
		spawn("tank", 0, Vector3(-88 + i * 4, 0.2, 73))
	var ui := CanvasLayer.new()
	add_child(ui)
	box = ColorRect.new()
	box.color = Color(0.3, 1.0, 0.4, 0.25)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size = Vector2.ZERO
	ui.add_child(box)
	button = Label.new()
	button.position = Vector2(20, 20)
	button.size = Vector2(200, 70)
	button.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_theme_font_size_override("font_size", 26)
	button.add_theme_stylebox_override("normal", UI.style())
	ui.add_child(button)
	_update_button()
	for text in ["كل الجيش", "توقف"]:
		var label := Label.new()
		label.text = text
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_stylebox_override("normal", UI.style())
		ui.add_child(label)
		commands.append(label)
	camera.tapped.connect(_on_tap)
	camera.box_changed.connect(_on_box_changed)
	camera.box_done.connect(_on_box_done)

func spawn(kind: String, team: int, at: Vector3) -> Node3D:
	var unit := Unit.new()
	unit.kind = kind
	unit.team = team
	unit.position = at
	add_child(unit)
	if team == 0:
		units.append(unit)
	return unit

func _process(_delta: float) -> void:
	var h := get_viewport().get_visible_rect().size.y
	button.size = Vector2(h * 0.45, h * 0.12)
	button.size = Vector2(h * 0.36, h * 0.11)
	button.add_theme_font_size_override("font_size", int(h / 34.0))
	for i in commands.size():
		commands[i].size = Vector2(h * 0.25, h * 0.11)
		commands[i].position = Vector2(30 + h * 0.36 + i * (h * 0.25 + 10), 20)
		commands[i].add_theme_font_size_override("font_size", int(h / 34.0))
	units = units.filter(func(u): return is_instance_valid(u))
	selected = selected.filter(func(u): return is_instance_valid(u))

func _update_button() -> void:
	button.text = "تحديد: مفعّل" if camera.select_mode else "تحديد المجموعة"
	button.modulate = Color(0.5, 1.0, 0.5) if camera.select_mode else Color.WHITE

func _select(list: Array) -> void:
	selected = list
	for unit in units:
		unit.ring.visible = unit in selected

func _on_tap(screen: Vector2) -> void:
	if button.get_global_rect().has_point(screen):
		camera.select_mode = not camera.select_mode
		_update_button()
		return
	if commands[0].get_global_rect().has_point(screen):
		_select(units.duplicate())
		return
	if commands[1].get_global_rect().has_point(screen):
		for unit in selected:
			unit.move_to(unit.position)
		return
	if minimap.handle_tap(screen):
		return
	if ai.handle_tap(screen):
		return
	if commander.handle_tap(screen):
		return
	if builder.handle_tap(screen):
		return
	var best = null
	var best_distance := get_viewport().get_visible_rect().size.y * 0.07
	for unit in units:
		var d: float = camera.unproject_position(unit.position).distance_to(screen)
		if d < best_distance:
			best = unit
			best_distance = d
	if best != null:
		_select([best])
		return
	if selected.is_empty() and builder.pick(screen):
		return
	builder.chosen = null
	for other in get_tree().get_nodes_in_group("combat"):
		if other.team == 1 and camera.unproject_position(other.position).distance_to(screen) < get_viewport().get_visible_rect().size.y * 0.09:
			# with nothing selected, the whole army attacks
			for unit in (units if selected.is_empty() else selected):
				unit.attack(other)
			return
	var hit = Plane(Vector3.UP, 0).intersects_ray(camera.project_ray_origin(screen), camera.project_ray_normal(screen))
	if hit == null or selected.is_empty():
		return
	var columns: int = ceili(sqrt(selected.size()))
	for i in selected.size():
		var offset := Vector3(i % columns - (columns - 1) / 2.0, 0, i / columns) * 3.0
		selected[i].move_to(hit + offset)

func _on_box_changed(rect: Rect2) -> void:
	box.position = rect.position
	box.size = rect.size

func _on_box_done(rect: Rect2) -> void:
	_select(units.filter(func(unit): return rect.has_point(camera.unproject_position(unit.position))))
	camera.select_mode = false
	_update_button()
