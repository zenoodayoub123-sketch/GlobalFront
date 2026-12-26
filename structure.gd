extends MeshInstance3D

const Combat = preload("res://combat.gd")

var team := 0
var max_hp := 300.0
var hp := 300.0
var radius := 3.0
var damage := 0.0
var air := false
var anti_air := true
var cooldown := 0.0
var bar: MeshInstance3D

func _ready() -> void:
	add_to_group("combat")
	add_to_group("obstacle")
	set_meta("radius", radius)
	hp = max_hp
	bar = Combat.health_bar(self, mesh.size.y / 2.0 + 1.0, team)
	bar.scale.x = 2.0

func take_damage(amount: float) -> void:
	hp -= amount
	bar.scale.x = clampf(hp / max_hp, 0.01, 1.0) * 2.0
	if hp <= 0.0:
		remove_from_group("combat")
		if team == 1:
			get_tree().call_group("commander", "add_points", 3)
		remove_from_group("obstacle")
		Combat.explode(get_parent(), position, radius)
		queue_free()

func _process(delta: float) -> void:
	cooldown -= delta
	if damage > 0.0 and cooldown <= 0.0 and hp > 0.0:
		var enemy := Combat.nearest(self, 11.0)
		if enemy != null:
			Combat.shoot(self, enemy, damage)
			cooldown = 1.0
