extends Node2D

const SAVE := "user://world.json"
static var mine := ""
static var owned := []
static var target := ""  # set while a battle is being played
static var report := ""

var countries := {}  # code -> {name, rings, nodes, power}
var chosen := ""
var camera: Camera2D
var info: Label
var buttons: Array = []
var touches := {}
var start := Vector2.ZERO
var moved := false

static func save() -> void:
	FileAccess.open(SAVE, FileAccess.WRITE).store_string(JSON.stringify({"mine": mine, "owned": owned}))

static func finish(won: bool) -> void:
	if won and not owned.has(target):
		owned.append(target)
		save()
	report = "انتصرت وسيطرت على الدولة" if won else "فشل الهجوم"
	target = ""

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.08, 0.18, 0.30))
	if mine == "" and FileAccess.file_exists(SAVE):
		var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if data:
			mine = data.mine
			owned = data.owned
	camera = Camera2D.new()
	camera.position = Vector2(300, -250)
	add_child(camera)
	_load()
	var ui := CanvasLayer.new()
	add_child(ui)
	for i in 3:
		var label := Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_stylebox_override("normal", StyleBoxFlat.new())
		ui.add_child(label)
		if i == 0:
			info = label
		else:
			buttons.append(label)
	_paint()

func _load() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world.geojson"))
	for feature in data.features:
		var p: Dictionary = feature.properties
		if p.NAME == "Antarctica":
			continue
		var geometry: Dictionary = feature.geometry
		var polygons: Array = geometry.coordinates if geometry.type == "MultiPolygon" else [geometry.coordinates]
		var country := {"name": p.NAME_AR, "rings": [], "nodes": [], "power": sqrt(maxf(p.POP_EST, 0) / 1e6) + sqrt(maxf(p.GDP_MD, 0) / 1e4) + 1.0}
		for polygon in polygons:
			var ring := PackedVector2Array()
			for point in polygon[0]:
				ring.append(Vector2(point[0], -point[1]) * 10.0)
			ring.remove_at(ring.size() - 1)
			var shape := Polygon2D.new()
			shape.polygon = ring
			add_child(shape)
			var border := Line2D.new()
			border.points = ring
			border.closed = true
			border.width = 0.8
			border.default_color = Color(0.05, 0.08, 0.05)
			add_child(border)
			country.rings.append(ring)
			country.nodes.append(shape)
		countries[p.ADM0_A3] = country

func _paint() -> void:
	for code in countries:
		var color := Color(0.42, 0.46, 0.36)
		if owned.has(code):
			color = Color(0.25, 0.45, 0.85)
		if code == chosen:
			color = color.lightened(0.35)
		for node in countries[code].nodes:
			node.color = color

func _near(code: String) -> bool:
	for own in owned:
		for a in countries[own].rings:
			for b in countries[code].rings:
				for point in a:
					for other in b:
						if point.distance_squared_to(other) < 3600.0:
							return true
	return false

func _strength() -> float:
	var total := 0.0
	for code in owned:
		total += countries[code].power
	return total

func _process(_delta: float) -> void:
	var screen := get_viewport().get_visible_rect().size
	var font := int(screen.y / 30.0)
	var text := "v10  اختر دولتك" if mine == "" else "v10  دولك: %d  القوة: %d" % [owned.size(), int(_strength())]
	if chosen != "":
		text += "\n%s  (قوتها %d)" % [countries[chosen].name, int(countries[chosen].power)]
	info.text = text + ("\n" + report if report != "" else "")
	info.add_theme_font_size_override("font_size", font)
	info.position = Vector2(10, 10)
	var names := ["", ""]
	if chosen != "" and mine == "":
		names = ["هذه دولتي", ""]
	elif chosen == mine and mine != "":
		names = ["", "لعبة جديدة"]
	elif chosen != "" and not owned.has(chosen):
		names = ["هجوم", "حسم تلقائي"]
	for i in 2:
		buttons[i].text = names[i]
		buttons[i].visible = names[i] != ""
		buttons[i].add_theme_font_size_override("font_size", font)
		buttons[i].size = Vector2(screen.x * 0.3, screen.y * 0.14)
		buttons[i].position = Vector2(screen.x * (0.18 + 0.34 * i), screen.y * 0.84)

func _press_button(index: int) -> void:
	if mine == "":
		mine = chosen
		owned = [chosen]
		save()
	elif chosen == mine:
		mine = ""
		owned = []
		chosen = ""
		save()
	elif not _near(chosen):
		report = "الدولة بعيدة: سيطر على دولة أقرب أولاً"
	elif index == 0:
		target = chosen
		get_tree().reload_current_scene()
	else:
		var a := _strength()
		var won: bool = randf() < a / (a + countries[chosen].power)
		target = chosen
		finish(won)
	_paint()

func _tap(screen: Vector2) -> void:
	for i in 2:
		if buttons[i].visible and buttons[i].get_global_rect().has_point(screen):
			_press_button(i)
			return
	var at := get_canvas_transform().affine_inverse() * screen
	chosen = ""
	report = ""
	for code in countries:
		for ring in countries[code].rings:
			if Geometry2D.is_point_in_polygon(at, ring):
				chosen = code
	_paint()

func _zoom(factor: float) -> void:
	camera.zoom = Vector2.ONE * clampf(camera.zoom.x * factor, 0.4, 8.0)

func _move(at: Vector2, relative: Vector2) -> void:
	if at.distance_to(start) > get_viewport().get_visible_rect().size.y * 0.035:
		moved = true
	if moved:
		camera.position -= relative / camera.zoom.x

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			# index 0 starts a new gesture, so lost releases are dropped
			if event.index == 0:
				touches.clear()
			if touches.is_empty():
				start = event.position
				moved = false
			else:
				moved = true
			touches[event.index] = event.position
		else:
			touches.erase(event.index)
			if touches.is_empty() and not moved:
				_tap(event.position)
	elif event is InputEventScreenDrag and touches.has(event.index):
		var previous: Vector2 = touches[event.index]
		if touches.size() == 1:
			_move(event.position, event.position - previous)
		else:
			for key in touches:
				if key != event.index:
					var before: float = previous.distance_to(touches[key])
					if before > 10.0:
						_zoom(clampf(event.position.distance_to(touches[key]) / before, 0.8, 1.25))
					break
		touches[event.index] = event.position
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_move(event.position, event.relative)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				start = event.position
				moved = false
			elif not moved:
				_tap(event.position)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(1.15)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(0.87)
