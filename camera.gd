extends Camera3D

signal tapped(screen: Vector2)
signal box_changed(rect: Rect2)
signal box_done(rect: Rect2)

var focus := Vector3(-80, 0, 80)
var distance := 45.0
var touches := {}
var select_mode := false
var start := Vector2.ZERO
var moved := false
var multi := false
var builder
var grabbing := false
var browser = null

func _ready() -> void:
	rotation_degrees = Vector3(-60, 0, 0)
	current = true
	if OS.has_feature("web"):
		# Ask the browser how many fingers are really on the screen
		JavaScriptBridge.eval("window.gfTouches=0;['touchstart','touchend','touchcancel'].forEach(function(n){window.addEventListener(n,function(e){window.gfTouches=e.touches.length;},true);});", true)
		browser = JavaScriptBridge.get_interface("window")
	_apply()
	position = _goal()

# Smooth movement
func _process(delta: float) -> void:
	position = position.lerp(_goal(), 1.0 - exp(-25.0 * delta))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if _real_fingers() <= 1:
				touches.clear()
			touches[event.index] = event.position
			if touches.size() == 1:
				_press(event.position)
			else:
				multi = true
				box_changed.emit(Rect2())
		else:
			touches.erase(event.index)
			if touches.is_empty():
				_release(event.position)
	elif event is InputEventScreenDrag:
		if not touches.has(event.index):
			return
		if _real_fingers() == 1 and touches.size() > 1:
			touches = {event.index: touches[event.index]}
		var previous: Vector2 = touches[event.index]
		var relative: Vector2 = event.position - previous
		if touches.size() == 1:
			_drag(event.position, relative)
		else:
			for key in touches:
				if key != event.index:
					var other: Vector2 = touches[key]
					var now: float = event.position.distance_to(other)
					if now > 10.0:
						distance *= clampf(previous.distance_to(other) / now, 0.8, 1.25)
					break
		touches[event.index] = event.position
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_drag(event.position, event.relative)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press(event.position)
			else:
				_release(event.position)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance *= 0.9
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance *= 1.1
	_apply()

func _real_fingers() -> int:
	if OS.has_feature("web"):
		return int(browser.gfTouches)
	return touches.size() + 1

func _press(at: Vector2) -> void:
	start = at
	moved = false
	multi = false
	grabbing = builder != null and builder.grabs(at)

func _drag(at: Vector2, relative: Vector2) -> void:
	if at.distance_to(start) > get_viewport().get_visible_rect().size.y * 0.035:
		moved = true
	if grabbing:
		if moved and not multi:
			builder.move_ghost(at)
		return
	if not select_mode:
		if moved:
			_pan(relative)
	elif moved and not multi:
		box_changed.emit(Rect2(start, at - start).abs())

func _release(at: Vector2) -> void:
	box_changed.emit(Rect2())
	if multi:
		return
	if not moved:
		tapped.emit(at)
	elif select_mode:
		box_done.emit(Rect2(start, at - start).abs())

# Screen pixels are converted to world units, so the map follows the finger
func _pan(pixels: Vector2) -> void:
	var height := get_viewport().get_visible_rect().size.y
	var units_per_pixel := 2.0 * distance * tan(deg_to_rad(fov) / 2.0) / height
	focus.x -= pixels.x * units_per_pixel
	focus.z -= pixels.y * units_per_pixel / sin(deg_to_rad(60.0))
	_apply()

func _goal() -> Vector3:
	return focus + basis.z * distance

func _apply() -> void:
	distance = clampf(distance, 15.0, 160.0)
	focus.x = clampf(focus.x, -120.0, 120.0)
	focus.z = clampf(focus.z, -120.0, 120.0)
