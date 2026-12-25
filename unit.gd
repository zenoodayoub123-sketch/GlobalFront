extends Node3D

const SPEED := 9.0

var path: Array[Vector3] = []
var ring: MeshInstance3D

func _ready() -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = 1.6
	disc.bottom_radius = 1.6
	disc.height = 0.1
	ring = _part(disc, Vector3(0, 0.1, 0), Color(0.3, 1.0, 0.4))
	ring.visible = false
	var body := BoxMesh.new()
	body.size = Vector3(1.6, 0.8, 2.2)
	_part(body, Vector3(0, 0.6, 0), Color(0.3, 0.55, 0.95))
	var barrel := BoxMesh.new()
	barrel.size = Vector3(0.3, 0.3, 1.6)
	_part(barrel, Vector3(0, 1.2, -0.8), Color(0.85, 0.9, 1.0))

func _part(mesh: PrimitiveMesh, at: Vector3, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	add_child(node)
	return node

# The river can only be crossed on the two bridges (x = -26 and x = 26)
func move_to(target: Vector3) -> void:
	target.x = clampf(target.x, -49.0, 49.0)
	target.z = clampf(target.z, -49.0, 49.0)
	var on_bridge := absf(absf(target.x) - 26.0) < 3.0
	if absf(target.z) < 5.0 and not on_bridge:
		target.z = 5.0 if target.z >= 0.0 else -5.0
	path.clear()
	var side := signf(position.z)
	var in_river := absf(position.z) < 5.0
	if in_river:
		var near := -26.0 if position.x < 0.0 else 26.0
		var exit_side := 1.0 if target.z >= 0.0 else -1.0
		path.append(Vector3(near, 0, exit_side * 6.0))
	elif side != signf(target.z):
		var bx := -26.0
		if absf(position.x - 26.0) + absf(target.x - 26.0) < absf(position.x + 26.0) + absf(target.x + 26.0):
			bx = 26.0
		path.append(Vector3(bx, 0, side * 6.0))
		path.append(Vector3(bx, 0, -side * 6.0))
	path.append(Vector3(target.x, 0, target.z))

func _process(delta: float) -> void:
	if path.is_empty():
		return
	var flat := Vector3(position.x, 0, position.z)
	var next := path[0]
	if flat.distance_to(next) > 0.01:
		rotation.y = atan2(flat.x - next.x, flat.z - next.z)
	flat = flat.move_toward(next, SPEED * delta)
	position = Vector3(flat.x, 0.35 if absf(flat.z) < 5.0 else 0.2, flat.z)
	if flat.distance_to(next) < 0.05:
		path.remove_at(0)
