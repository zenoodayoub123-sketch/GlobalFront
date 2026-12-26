extends Control

const HALF := 120.0
var camera

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	var screen := get_viewport().get_visible_rect().size
	size = Vector2.ONE * screen.y * 0.3
	position = Vector2(screen.x - size.x - 20, screen.y * 0.16)
	queue_redraw()

func _to_map(x: float, z: float) -> Vector2:
	return (Vector2(x, z) + Vector2.ONE * HALF) / (HALF * 2.0) * size

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.15, 0.25, 0.13, 0.9))
	draw_rect(Rect2(_to_map(-HALF, -4), Vector2(size.x, size.y * 8.0 / (HALF * 2.0))), Color(0.2, 0.45, 0.75))
	for node in get_tree().get_nodes_in_group("combat"):
		var dot := 4.0 if "kind" in node else 9.0
		var color := Color(0.4, 0.7, 1.0) if node.team == 0 else Color(1.0, 0.35, 0.3)
		draw_rect(Rect2(_to_map(node.position.x, node.position.z) - Vector2.ONE * dot / 2.0, Vector2.ONE * dot), color)
	draw_circle(_to_map(camera.focus.x, camera.focus.z), 6.0, Color.WHITE, false, 2.0)

# Tapping the minimap jumps the camera there
func handle_tap(screen: Vector2) -> bool:
	if not get_global_rect().has_point(screen):
		return false
	var at := (screen - global_position) / size * HALF * 2.0 - Vector2.ONE * HALF
	camera.focus = Vector3(at.x, 0, at.y)
	camera._apply()
	return true
