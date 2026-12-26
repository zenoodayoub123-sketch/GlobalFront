extends RefCounted

# Battle effects. CPU particles, so they also work in the web build.
const LIMIT := 60
static var meshes := {}

static func _mesh(color: Color, size: float, glow: bool) -> Mesh:
	var key := "%s %.2f %s" % [color.to_html(), size, glow]
	if not meshes.has(key):
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE * size
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if glow:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material = m
		meshes[key] = mesh
	return meshes[key]

static func burst(parent: Node, at: Vector3, color: Color, size: float, amount: int, speed: float, life: float, gravity: float, glow := false) -> void:
	# skip extra effects in very large battles, to protect the frame rate
	if parent.get_tree().get_nodes_in_group("fx").size() >= LIMIT:
		return
	var p := CPUParticles3D.new()
	p.add_to_group("fx")
	p.mesh = _mesh(color, size, glow)
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 75.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	p.position = at
	parent.add_child(p)
	p.emitting = true
	parent.get_tree().create_timer(life + 0.3).timeout.connect(p.queue_free)

static func muzzle(parent: Node, at: Vector3) -> void:
	burst(parent, at, Color(1.0, 0.8, 0.3), 0.35, 6, 3.0, 0.12, 0.0, true)
	burst(parent, at, Color(0.6, 0.6, 0.58, 0.6), 0.4, 5, 2.0, 0.7, 1.0)

static func impact(parent: Node, at: Vector3) -> void:
	burst(parent, at, Color(1.0, 0.65, 0.2), 0.25, 10, 8.0, 0.25, -12.0, true)
	burst(parent, at, Color(0.45, 0.38, 0.28, 0.7), 0.45, 8, 3.5, 0.8, -1.0)

static func explosion(parent: Node, at: Vector3, size: float) -> void:
	var k := sqrt(maxf(size, 0.5))
	burst(parent, at, Color(1.0, 0.85, 0.35), 0.9 * k, 10, 4.0 * k, 0.3, 0.0, true)
	burst(parent, at, Color(1.0, 0.4, 0.05), 0.7 * k, 18, 7.0 * k, 0.55, -3.0, true)
	burst(parent, at, Color(0.12, 0.11, 0.1, 0.75), 1.1 * k, 14, 2.5 * k, 2.2, 1.5)
	burst(parent, at, Color(0.2, 0.18, 0.15), 0.25 * k, 16, 11.0 * k, 1.1, -22.0)

# Burnt hull that stays on the ground and smokes for a while
static func wreck(unit: Node3D) -> void:
	var parent := unit.get_parent()
	for part_name in ["Body", "Turret"]:
		var part := unit.get_node_or_null(part_name) as MeshInstance3D
		if part == null:
			continue
		var burnt := MeshInstance3D.new()
		burnt.mesh = part.mesh
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.08, 0.07, 0.06)
		burnt.material_override = m
		parent.add_child(burnt)
		burnt.global_transform = part.global_transform
		parent.get_tree().create_timer(12.0).timeout.connect(burnt.queue_free)
	burst(parent, unit.position + Vector3(0, 1.2, 0), Color(0.1, 0.1, 0.1, 0.6), 0.9, 10, 1.2, 4.0, 1.0)
