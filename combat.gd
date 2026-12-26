extends RefCounted

const Sfx = preload("res://sfx.gd")

static var tracer: BoxMesh
static var fire: StandardMaterial3D

static func material(color: Color, unshaded := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

static func health_bar(parent: Node3D, height: float, team: int) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(2.0, 0.2, 0.2)
	mesh.material = material(Color.GREEN if team == 0 else Color.RED, true)
	var bar := MeshInstance3D.new()
	bar.mesh = mesh
	bar.position.y = height
	parent.add_child(bar)
	return bar

static func distance(a: Node3D, b: Node3D) -> float:
	return Vector2(a.position.x - b.position.x, a.position.z - b.position.z).length() - b.radius

static func nearest(from: Node3D, reach: float) -> Node3D:
	var best: Node3D = null
	for other in from.get_tree().get_nodes_in_group("combat"):
		if other.team != from.team and (from.anti_air or not other.air):
			var d := distance(from, other)
			if d <= reach:
				best = other
				reach = d
	return best

static func shoot(from: Node3D, to: Node3D, damage: float) -> void:
	var a := from.position + Vector3(0, 1.2, 0)
	var b := to.position + Vector3(0, 0.8, 0)
	if tracer == null:
		tracer = BoxMesh.new()
		tracer.size = Vector3(0.12, 0.12, 1.0)
		tracer.material = material(Color(1.0, 0.9, 0.4), true)
	var line := MeshInstance3D.new()
	line.mesh = tracer
	from.get_parent().add_child(line)
	line.look_at_from_position((a + b) / 2.0, b)
	line.scale.z = maxf(a.distance_to(b), 0.1)
	from.get_tree().create_timer(0.08).timeout.connect(line.queue_free)
	Sfx.play(from.get_parent(), "shot")
	to.take_damage(damage)

static func explode(parent: Node, at: Vector3, size: float) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = size * 0.6
	mesh.height = size * 1.2
	if fire == null:
		fire = material(Color(1.0, 0.55, 0.1), true)
	mesh.material = fire
	var ball := MeshInstance3D.new()
	ball.mesh = mesh
	ball.position = at
	parent.add_child(ball)
	Sfx.play(parent, "boom")
	var tween := ball.create_tween()
	tween.tween_property(ball, "scale", Vector3.ONE * 2.5, 0.25)
	tween.tween_callback(ball.queue_free)
