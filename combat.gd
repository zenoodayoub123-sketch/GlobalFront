extends RefCounted

const Sfx = preload("res://sfx.gd")
const Fx = preload("res://fx.gd")

static var tracer: BoxMesh
static var shell: BoxMesh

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
	var parent := from.get_parent()
	var kind = from.get("kind")
	Sfx.play(parent, "cannon" if kind in ["tank", "heavy", "artillery"] else "shot")
	if kind in ["tank", "heavy", "artillery"]:
		_fire_shell(parent, a + (b - a).normalized() * 2.2, b, to, damage, from.team, kind == "artillery")
		return
	if tracer == null:
		tracer = BoxMesh.new()
		tracer.size = Vector3(0.12, 0.12, 1.0)
		tracer.material = material(Color(1.0, 0.9, 0.4), true)
	var line := MeshInstance3D.new()
	line.mesh = tracer
	parent.add_child(line)
	line.look_at_from_position((a + b) / 2.0, b)
	line.scale.z = maxf(a.distance_to(b), 0.1)
	from.get_tree().create_timer(0.08).timeout.connect(line.queue_free)
	to.take_damage(damage)

# The damage lands when the shell arrives. Artillery flies in an arc and hurts an area.
static func _fire_shell(parent: Node, a: Vector3, b: Vector3, to: Node3D, damage: float, team: int, arc: bool) -> void:
	if shell == null:
		shell = BoxMesh.new()
		shell.size = Vector3(0.22, 0.22, 0.9)
		shell.material = material(Color(1.0, 0.75, 0.25), true)
	var node := MeshInstance3D.new()
	node.mesh = shell
	parent.add_child(node)
	node.look_at_from_position(a, b)
	Fx.muzzle(parent, a)
	var time := a.distance_to(b) / (22.0 if arc else 70.0)
	var height := 7.0 if arc else 0.0
	var victim := weakref(to)
	var fly := func(t: float) -> void: node.position = a.lerp(b, t) + Vector3.UP * sin(t * PI) * height
	var land := func() -> void:
		node.queue_free()
		Fx.impact(parent, b)
		if arc:
			Fx.explosion(parent, b, 1.0)
			for other in parent.get_tree().get_nodes_in_group("combat"):
				if other.team != team and not other.air and Vector2(other.position.x - b.x, other.position.z - b.z).length() - other.radius <= 4.0:
					other.take_damage(damage)
		else:
			var target = victim.get_ref()
			if target != null and target.hp > 0.0:
				target.take_damage(damage)
	var tween := node.create_tween()
	tween.tween_method(fly, 0.0, 1.0, time)
	tween.tween_callback(land)

static func explode(parent: Node, at: Vector3, size: float) -> void:
	Sfx.play(parent, "boom")
	Fx.explosion(parent, at + Vector3(0, 0.6, 0), size)
