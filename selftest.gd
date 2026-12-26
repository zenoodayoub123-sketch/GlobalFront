extends Node

const Buildings = preload("res://buildings.gd")

# Runs only on GitHub: plays a short battle so script errors stop the build
var army
var builder
var ai
var time := 0.0
var checked := false

func _ready() -> void:
	builder.money = 99999.0
	builder.metal = 99999.0
	var spot := 0
	for key in Buildings.TYPES:
		builder._start(key, Vector2(500, 300))
		builder.ghost.position = Buildings.DEPOSITS[0] if key == "mine" else Vector3(-104 + (spot % 4) * 13, 0, 66 - int(spot / 4.0) * 13)
		builder._confirm()
		spot += 1
	for item in builder.list:
		if item.type != "hq":
			item.left = 0.001
	await get_tree().create_timer(1.0).timeout
	for key in Buildings.PRODUCTS:
		builder._train(key)
	ai.wave = 6
	ai._send_wave()
	for unit in army.units:
		unit.attack(builder.enemy_hq)

func _process(delta: float) -> void:
	time += delta
	if time > 40.0 and not checked:
		checked = true
		if army.units.size() < 5:
			print("SCRIPT ERROR: selftest, training produced no units")
		print("SELFTEST done, player units: ", army.units.size())
