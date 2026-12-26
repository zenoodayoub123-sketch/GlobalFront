extends Node3D

const Combat = preload("res://combat.gd")
const Models = preload("res://models.gd")
const STATS := {
	"soldier": {"hp": 40.0, "damage": 5.0, "reload": 0.7, "range": 7.0, "speed": 10.0, "size": Vector3(0.7, 1.4, 0.7)},
	"rocket": {"hp": 35.0, "damage": 8.0, "reload": 1.2, "range": 8.0, "speed": 9.0, "size": Vector3(0.7, 1.4, 1.2)},
	"tank": {"hp": 150.0, "damage": 18.0, "reload": 1.4, "range": 9.0, "speed": 12.0, "size": Vector3(1.6, 0.9, 2.2)},
}

var kind := "tank"
var team := 0
var hp := 1.0
var radius := 1.0
var cooldown := 0.0
var repath := 0.0
var target = null
var path: Array[Vector3] = []
var ring: MeshInstance3D
var bar: MeshInstance3D

func _ready() -> void:
	add_to_group("combat")
	hp = STATS[kind].hp
	var disc := CylinderMesh.new()
	disc.top_radius = 1.4
	disc.bottom_radius = 1.4
	disc.height = 0.1
	ring = _part(disc, 0.1, Color(1.0, 1.0, 0.4))
	ring.visible = false
	var color := Color(0.3, 0.55, 0.95) if team == 0 else Color(0.9, 0.35, 0.3)
	if kind == "rocket":
		color = color.darkened(0.35)
	Models.unit(self, kind, color)
	bar = Combat.health_bar(self, 2.4, team)

func _part(mesh: PrimitiveMesh, y: float, color: Color) -> MeshInstance3D:
	mesh.material = Combat.material(color)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position.y = y
	add_child(node)
	return node

func take_damage(amount: float) -> void:
	hp -= amount
	bar.scale.x = clampf(hp / STATS[kind].hp, 0.01, 1.0)
	if hp <= 0.0:
		remove_from_group("combat")
		Combat.explode(get_parent(), position, radius)
		queue_free()

func move_to(at: Vector3) -> void:
	target = null
	_route(at)

func attack(enemy: Node3D) -> void:
	target = enemy
	repath = 0.0

# The river can only be crossed on the two bridges (x = -26 and x = 26)
func _route(at: Vector3) -> void:
	at.x = clampf(at.x, -119.0, 119.0)
	at.z = clampf(at.z, -119.0, 119.0)
	if absf(at.z) < 5.0 and absf(absf(at.x) - 63.0) >= 3.0:
		at.z = 5.0 if at.z >= 0.0 else -5.0
	path.clear()
	var side := signf(position.z)
	if absf(position.z) < 5.0:
		var near := -63.0 if position.x < 0.0 else 63.0
		path.append(Vector3(near, 0, 6.0 if at.z >= 0.0 else -6.0))
	elif side != signf(at.z):
		var bx := -63.0
		if absf(position.x - 63.0) + absf(at.x - 63.0) < absf(position.x + 63.0) + absf(at.x + 63.0):
			bx = 63.0
		path.append(Vector3(bx, 0, side * 6.0))
		path.append(Vector3(bx, 0, -side * 6.0))
	path.append(Vector3(at.x, 0, at.z))

func _process(delta: float) -> void:
	if hp <= 0.0:
		return
	cooldown -= delta
	repath -= delta
	var stats: Dictionary = STATS[kind]
	var enemy = null
	if is_instance_valid(target) and target.hp > 0.0:
		if Combat.distance(self, target) <= stats.range:
			path.clear()
			enemy = target
		elif repath <= 0.0:
			_route(target.position)
			repath = 1.0
	else:
		target = null
	if not is_instance_valid(target) and team == 0 and path.is_empty():
		target = Combat.nearest(self, 16.0)
	if enemy == null and cooldown <= 0.0:
		enemy = Combat.nearest(self, stats.range)
	if enemy != null and cooldown <= 0.0:
		var bonus := 3.0 if kind == "rocket" and "kind" in enemy and enemy.kind == "tank" else 1.0
		Combat.shoot(self, enemy, stats.damage * bonus)
		cooldown = stats.reload
	if path.is_empty() or (team == 1 and cooldown > 0.0):
		return
	var flat := Vector3(position.x, 0, position.z)
	var next := path[0]
	if flat.distance_to(next) > 0.01:
		rotation.y = atan2(flat.x - next.x, flat.z - next.z)
	flat = flat.move_toward(next, stats.speed * delta)
	position = Vector3(flat.x, 0.35 if absf(flat.z) < 5.0 else 0.2, flat.z)
	if flat.distance_to(next) < 0.05:
		path.remove_at(0)
