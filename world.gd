extends Node2D

const UI = preload("res://ui.gd")
const Factions = preload("res://factions.gd")

const SAVE := "user://world.json"
const COSTS := {"auto": 100, "sea": 200, "air": 350, "missile": 150}
const LABELS := {"claim": "هذه دولتي", "reset": "لعبة جديدة", "play": "هجوم", "auto": "حسم تلقائي", "sea": "غزو بحري", "air": "غزو جوي", "missile": "صواريخ"}
const LANDLOCKED := "AFG AND ARM AUT AZE BLR BTN BOL BWA BFA BDI CAF TCD CZE SWZ ETH HUN KAZ KOS KGZ LAO LSO LIE LUX MWI MLI MDA MNG NPL NER MKD PRY RWA SMR SRB SVK SDS CHE TJK TKM UGA UZB ZMB ZWE"
static var money := 500.0
static var hits := {}  # missile strikes received by each country
static var mine := ""
static var owned := []
static var target := ""  # set while a battle is being played
static var report := ""
static var enemy_power := 10.0

var countries := {}  # code -> {name, rings, nodes, power}
var chosen := ""
var near := false
var actions: Array = []
var save_timer := 0.0
var camera: Camera2D
var info: Label
var buttons: Array = []
var touches := {}
var start := Vector2.ZERO
var moved := false

static func save() -> void:
	FileAccess.open(SAVE, FileAccess.WRITE).store_string(JSON.stringify({"mine": mine, "owned": owned, "money": money, "hits": hits}))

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
			money = data.get("money", 500.0)
			hits = data.get("hits", {})
	camera = Camera2D.new()
	camera.position = Vector2(300, -250)
	add_child(camera)
	_load()
	var ui := CanvasLayer.new()
	add_child(ui)
	for i in 4:
		var label := Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_stylebox_override("normal", UI.style())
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
			var shadow := Polygon2D.new()
			shadow.polygon = ring
			shadow.position = Vector2(3, 5)
			shadow.color = Color(0, 0, 0, 0.45)
			shadow.z_index = -1
			add_child(shadow)
			var shape := Polygon2D.new()
			shape.polygon = ring
			add_child(shape)
			var border := Line2D.new()
			border.points = ring
			border.closed = true
			border.width = 0.7
			border.default_color = Color(0.86, 0.8, 0.6, 0.8)
			add_child(border)
			country.rings.append(ring)
			country.nodes.append(shape)
		countries[p.ADM0_A3] = country

func _paint() -> void:
	for code in countries:
		var tone: int = absi(code.hash()) % 5
		var color: Color = [Color(0.38, 0.47, 0.27), Color(0.47, 0.49, 0.3), Color(0.58, 0.52, 0.33), Color(0.33, 0.43, 0.3), Color(0.52, 0.45, 0.31)][tone]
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

# Missile strikes weaken a country
func _power(code: String) -> float:
	return countries[code].power * pow(0.75, hits.get(code, 0))

func _has_coast() -> bool:
	return owned.any(func(code): return not LANDLOCKED.contains(code))

func _process(delta: float) -> void:
	if mine != "":
		money += (5.0 + _strength() * 0.2) * delta
		save_timer += delta
		if save_timer > 10.0:
			save_timer = 0.0
			save()
	var screen := get_viewport().get_visible_rect().size
	var font := int(screen.y / 30.0)
	var text := "v20  اختر دولتك" if mine == "" else "v20  دولك: %d  القوة: %d  المال: %d" % [owned.size(), int(_strength()), int(money)]
	if chosen != "":
		text += "\n%s  (قوتها %d)  دبابتها %s" % [countries[chosen].name, ceili(_power(chosen)), Factions.tank_name(chosen)]
	info.text = text + ("\n" + report if report != "" else "")
	info.add_theme_font_size_override("font_size", font)
	info.position = Vector2(10, 10)
	actions = []
	if chosen != "" and mine == "":
		actions = ["claim"]
	elif chosen != "" and chosen == mine:
		actions = ["reset"]
	elif chosen != "" and not owned.has(chosen):
		if near:
			actions = ["play", "auto", "missile"]
		else:
			if _has_coast() and not LANDLOCKED.contains(chosen):
				actions.append("sea")
			actions.append_array(["air", "missile"])
	for i in 3:
		buttons[i].visible = i < actions.size()
		if i < actions.size():
			var cost: int = COSTS.get(actions[i], 0)
			buttons[i].text = LABELS[actions[i]] + ("\n%d$" % cost if cost > 0 else "")
			if actions[i] in ["auto", "sea", "air"]:
				buttons[i].text += "  فوز %d%%" % int(_chance(actions[i]) * 100.0)
		buttons[i].add_theme_font_size_override("font_size", font)
		buttons[i].size = Vector2(screen.x * 0.3, screen.y * 0.14)
		buttons[i].position = Vector2(screen.x * (0.02 + 0.33 * i), screen.y * 0.84)

func _chance(action: String) -> float:
	var attack: float = _strength() * {"auto": 1.0, "sea": 0.7, "air": 0.85}[action]
	return attack / (attack + _power(chosen))

func _press_button(index: int) -> void:
	var action: String = actions[index]
	var cost: int = COSTS.get(action, 0)
	if action == "claim":
		mine = chosen
		owned = [chosen]
	elif action == "reset":
		mine = ""
		owned = []
		chosen = ""
		money = 500.0
		hits = {}
	elif money < cost:
		report = "المال لا يكفي"
		return
	elif action == "play":
		target = chosen
		enemy_power = _power(chosen)
		save()
		get_tree().reload_current_scene()
		return
	elif action == "missile":
		money -= cost
		hits[chosen] = mini(hits.get(chosen, 0) + 1, 5)
		report = "أصابت الصواريخ الهدف وأضعفته"
	else:
		money -= cost
		# landing troops is harder than attacking a neighbour
		var won: bool = randf() < _chance(action)
		target = chosen
		finish(won)
		if not won:
			money = maxf(money - 100.0, 0.0)
			report = "فشل الهجوم وخسرت 100$ إضافية"
	save()
	_paint()

func _tap(screen: Vector2) -> void:
	for i in 3:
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
	near = chosen != "" and mine != "" and not owned.has(chosen) and _near(chosen)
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
