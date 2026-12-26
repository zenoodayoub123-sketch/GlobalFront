extends RefCounted

const World = preload("res://world.gd")
const Factions = preload("res://factions.gd")

# file, length in game units, turn in degrees (flip by 180 if it drives backwards)
const MODELS := {
	"tank": ["res://tank.glb", 3.8, 0.0],
	"heavy": ["res://heavy.glb", 5.0, 0.0],
	"drone": ["res://drone.glb", 2.0, 0.0],
	"plane": ["res://plane.glb", 4.5, 0.0],
}
static var cache := {}

static func add(node: Node3D, kind: String, team_color: Color) -> bool:
	if not MODELS.has(kind):
		return false
	var info: Array = MODELS[kind]
	if kind == "tank" or kind == "heavy":
		# each side drives the tank of its country; team 1 is the attacked country
		var side = node.get("team")
		if side == null:
			side = node.get_parent().get("team")
		var code: String = World.mine if side == 0 else World.target
		info = [("res://tank.glb" if Factions.eastern(code) else "res://abrams.glb"), info[1], info[2]]
	var key: String = kind + info[0]
	if not cache.has(key):
		cache[key] = _load(info)
	if cache[key] == null:
		return false
	var model: Array = cache[key]
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = model[0]
	node.add_child(body)
	var top: float = body.mesh.get_aabb().end.y
	if model[1] != null:
		var turret := MeshInstance3D.new()
		turret.name = "Turret"
		turret.mesh = model[1]
		turret.position = model[2]
		node.add_child(turret)
		top = maxf(top, turret.position.y + turret.mesh.get_aabb().end.y)
	# team mark, so the two armies are easy to tell apart
	var mark := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.5, 0.18, 0.5)
	var material := StandardMaterial3D.new()
	material.albedo_color = team_color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	mark.mesh = mesh
	mark.position.y = top + 0.25
	node.add_child(mark)
	return true

# Joins the many parts of a model into one mesh, so phones can draw a whole army
static func _load(info: Array):
	var scene := load(info[0]) as PackedScene
	if scene == null:
		return null
	var root := scene.instantiate()
	var parts: Array = []
	var bounds := AABB()
	for item in root.find_children("*", "MeshInstance3D", true, false):
		var at: Transform3D = item.transform
		var parent: Node = item.get_parent()
		while parent != root and parent is Node3D:
			at = parent.transform * at
			parent = parent.get_parent()
		var box: AABB = at * item.mesh.get_aabb()
		bounds = box if parts.is_empty() else bounds.merge(box)
		parts.append([item, at])
	if parts.is_empty():
		root.free()
		return null
	# longest side points forward, scaled to the wanted length, standing on the ground
	var turn: float = info[2]
	if bounds.size.x > bounds.size.z and info[0] != "res://plane.glb":
		turn += 90.0
	var size: float = info[1] / maxf(bounds.size.x, bounds.size.z)
	var center := bounds.get_center()
	var fit := Transform3D(Basis(Vector3.UP, deg_to_rad(turn)).scaled(Vector3.ONE * size), Vector3.ZERO)
	fit = fit * Transform3D(Basis(), -Vector3(center.x, bounds.position.y, center.z))
	var tools := {}
	var turret_tools := {}
	var pivot := Vector3.ZERO
	for part in parts:
		var item: MeshInstance3D = part[0]
		var group: Dictionary = tools
		var shift := Transform3D()
		if String(item.name).begins_with("Turret"):
			group = turret_tools
			pivot = fit * part[1].origin
			shift.origin = -pivot
		for i in item.mesh.get_surface_count():
			var material: Material = item.get_active_material(i)
			if not group.has(material):
				group[material] = SurfaceTool.new()
			group[material].append_from(item.mesh, i, shift * fit * part[1])
	var result := [_commit(tools), _commit(turret_tools), pivot]
	root.free()
	return result

static func _commit(tools: Dictionary):
	if tools.is_empty():
		return null
	var mesh := ArrayMesh.new()
	for material in tools:
		tools[material].commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	return mesh
