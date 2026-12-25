extends Camera3D

var focus := Vector3(-30, 0, 30)
var distance := 45.0
var touches := {}

func _ready() -> void:
	rotation_degrees = Vector3(-60, 0, 0)
	current = true
	_apply()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index] = event.position
		else:
			touches.erase(event.index)
	elif event is InputEventScreenDrag:
		if touches.size() == 1:
			_pan(event.position - event.relative, event.position)
		elif touches.size() >= 2:
			var keys := touches.keys()
			var other: Vector2 = touches[keys[1] if keys[0] == event.index else keys[0]]
			var now: float = event.position.distance_to(other)
			if now > 1.0:
				distance *= (event.position - event.relative).distance_to(other) / now
		touches[event.index] = event.position
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_pan(event.position - event.relative, event.position)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance *= 0.9
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance *= 1.1
	_apply()

func _ground(screen: Vector2) -> Vector3:
	var hit = Plane(Vector3.UP, 0).intersects_ray(project_ray_origin(screen), project_ray_normal(screen))
	return focus if hit == null else hit

func _pan(from: Vector2, to: Vector2) -> void:
	focus += _ground(from) - _ground(to)
	_apply()

func _apply() -> void:
	distance = clampf(distance, 15.0, 90.0)
	focus.x = clampf(focus.x, -50.0, 50.0)
	focus.z = clampf(focus.z, -50.0, 50.0)
	position = focus + basis.z * distance
