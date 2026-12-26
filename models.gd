extends RefCounted

static func part(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, color: Color) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	mesh.material = m
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node

static func box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return part(parent, mesh, at, color)

static func cyl(parent: Node3D, top: float, bottom: float, height: float, at: Vector3, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	part(parent, mesh, at, color)

static func unit(node: Node3D, kind: String, color: Color) -> void:
	var dark := Color(0.12, 0.12, 0.12)
	if kind == "heavy":
		var big := Node3D.new()
		big.scale = Vector3.ONE * 1.5
		node.add_child(big)
		unit(big, "tank", color.darkened(0.2))
	elif kind == "artillery":
		box(node, Vector3(1.6, 0.6, 2.4), Vector3(0, 0.6, 0), color.darkened(0.3))
		box(node, Vector3(0.3, 0.3, 3.2), Vector3(0, 1.5, -1.2), dark)
	elif kind == "drone":
		box(node, Vector3(0.7, 0.3, 0.7), Vector3.ZERO, color)
		for x in [-0.8, 0.8]:
			for z in [-0.8, 0.8]:
				cyl(node, 0.45, 0.45, 0.08, Vector3(x, 0.2, z), dark)
	elif kind == "plane":
		box(node, Vector3(0.7, 0.6, 3.6), Vector3.ZERO, color)
		box(node, Vector3(4.2, 0.15, 1.0), Vector3(0, 0, 0.2), color.lightened(0.2))
		box(node, Vector3(0.15, 1.0, 0.7), Vector3(0, 0.6, 1.5), color)
	elif kind == "tank":
		_tank(node, color)
	else:
		cyl(node, 0.28, 0.35, 0.9, Vector3(0, 0.7, 0), color)
		var head := SphereMesh.new()
		head.radius = 0.28
		head.height = 0.56
		part(node, head, Vector3(0, 1.45, 0), Color(0.85, 0.65, 0.5))
		var big := 0.3 if kind == "rocket" else 0.12
		box(node, Vector3(big, big, 1.2), Vector3(0.35, 1.0, -0.4), dark)

static func _tank(node: Node3D, team_color: Color) -> void:
	var paint := Color(0.29, 0.32, 0.18).lerp(team_color, 0.2)
	var steel := Color(0.09, 0.09, 0.08)
	var wheel := Color(0.2, 0.21, 0.17)
	for x in [-0.82, 0.82]:
		box(node, Vector3(0.4, 0.5, 2.5), Vector3(x, 0.38, 0), steel)
		# fender over the track
		box(node, Vector3(0.55, 0.08, 2.75), Vector3(x, 0.72, 0), paint.darkened(0.25))
		for z in [-0.95, -0.32, 0.32, 0.95]:
			_tube(node, 0.27, 0.5, Vector3(x, 0.32, z), Vector3(0, 0, 90), wheel)
	box(node, Vector3(1.25, 0.42, 2.4), Vector3(0, 0.72, 0), paint)
	# sloped front armour
	var front := box(node, Vector3(1.25, 0.1, 0.75), Vector3(0, 0.8, -1.3), paint.lightened(0.08))
	front.rotation_degrees.x = -28.0
	_tube(node, 0.68, 0.38, Vector3(0, 1.12, 0.12), Vector3.ZERO, paint.lightened(0.05))
	box(node, Vector3(0.9, 0.32, 0.55), Vector3(0, 1.13, 0.72), paint.darkened(0.1))
	_tube(node, 0.1, 1.8, Vector3(0, 1.14, -1.35), Vector3(90, 0, 0), paint.darkened(0.2))
	_tube(node, 0.15, 0.25, Vector3(0, 1.14, -2.3), Vector3(90, 0, 0), steel)
	_tube(node, 0.22, 0.14, Vector3(0.28, 1.37, 0.25), Vector3.ZERO, paint.darkened(0.15))
	box(node, Vector3(0.04, 0.9, 0.04), Vector3(-0.42, 1.75, 0.55), steel)
	# team mark, so the two armies are easy to tell apart
	box(node, Vector3(0.5, 0.05, 0.28), Vector3(-0.12, 1.33, -0.12), team_color)

static func _tube(parent: Node3D, radius: float, length: float, at: Vector3, angle: Vector3, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 10
	mesh.rings = 1
	var tube := part(parent, mesh, at, color)
	tube.rotation_degrees = angle

# "node" is centered on its main block, "h" is that block's height
static func building(node: Node3D, type: String, h: float) -> void:
	var top := h / 2.0
	var grey := Color(0.75, 0.75, 0.78)
	match type:
		"airfield":
			box(node, Vector3(2.0, 0.15, 7.6), Vector3(-2, top + 0.1, 0), Color(0.15, 0.15, 0.17))
			cyl(node, 0.7, 0.9, 3.5, Vector3(2.5, top + 1.7, 2), grey)
		"bank":
			for x in [-1.5, 0.0, 1.5]:
				cyl(node, 0.3, 0.3, 2.0, Vector3(x, top + 1.0, 0), Color.WHITE)
			box(node, Vector3(4.5, 0.6, 2), Vector3(0, top + 2.3, 0), Color(1, 0.8, 0.2))
		"lab":
			var dome := SphereMesh.new()
			dome.radius = 2.2
			dome.height = 4.4
			part(node, dome, Vector3(0, top, 0), Color(0.6, 0.85, 1.0))
		"hq":
			box(node, Vector3(4, 1.5, 4), Vector3(0, top + 0.75, 0), grey)
			cyl(node, 0.1, 0.1, 4.0, Vector3(0, top + 3.0, 0), grey)
			box(node, Vector3(1.8, 1.0, 0.1), Vector3(0.9, top + 4.4, 0), Color(1, 0.8, 0.2))
		"power":
			for x in [-1.2, 1.2]:
				cyl(node, 0.7, 1.1, 2.5, Vector3(x, top + 1.2, 0), grey)
		"mine":
			cyl(node, 0.2, 1.6, 3.0, Vector3(0, top + 1.5, 0), Color(0.35, 0.3, 0.25))
		"barracks":
			var roof := PrismMesh.new()
			roof.size = Vector3(6.2, 1.8, 6.2)
			part(node, roof, Vector3(0, top + 0.9, 0), Color(0.25, 0.4, 0.25))
		"factory":
			box(node, Vector3(7, 0.6, 2), Vector3(0, top + 0.3, -1), grey)
			for x in [-2.0, 2.0]:
				cyl(node, 0.5, 0.6, 3.0, Vector3(x, top + 1.5, 2), Color(0.3, 0.3, 0.32))
			box(node, Vector3(3, 2.2, 0.2), Vector3(0, -top + 1.1, -3.55), Color(0.15, 0.15, 0.15))
		"turret":
			cyl(node, 0.9, 1.1, 1.0, Vector3(0, top + 0.5, 0), grey)
			box(node, Vector3(0.35, 0.35, 2.2), Vector3(0, top + 0.7, 1.2), Color(0.15, 0.15, 0.15))

static func scenery(parent: Node3D) -> void:
	for p in [Vector2(-46, 12), Vector2(-40, 14), Vector2(-12, 30), Vector2(-8, 36), Vector2(-14, 40), Vector2(10, 16), Vector2(46, 12), Vector2(12, -30), Vector2(8, -38), Vector2(16, -40), Vector2(-10, -16), Vector2(-46, -12), Vector2(46, -12), Vector2(40, -14)]:
		cyl(parent, 0.3, 0.4, 1.5, Vector3(p.x, 0.7, p.y) * Vector3(2.4, 1, 2.4), Color(0.4, 0.26, 0.15))
		cyl(parent, 0.0, 1.8, 3.5, Vector3(p.x * 2.4, 3.0, p.y * 2.4), Color(0.1, 0.35, 0.15))
	for p in [Vector2(-4, -46), Vector2(4, 46), Vector2(-46, -46), Vector2(46, 46), Vector2(0, -22), Vector2(0, 22)]:
		cyl(parent, 0.8, 5.0, 6.0, Vector3(p.x * 2.4, 3.0, p.y * 2.4), Color(0.45, 0.42, 0.38))
		var rock := Node3D.new()
		rock.position = Vector3(p.x * 2.4, 0, p.y * 2.4)
		rock.set_meta("radius", 4.0)
		rock.add_to_group("obstacle")
		parent.add_child(rock)
