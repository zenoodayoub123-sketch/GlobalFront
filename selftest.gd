extends Node

const Buildings = preload("res://buildings.gd")

# Runs only on GitHub: plays a short battle so script errors stop the build
var army
var builder
var ai
var commander
var time := 0.0
var checked := false
var finished := false

func _ready() -> void:
	builder.money = 99999.0
	builder.metal = 99999.0
	var spot := 0
	# three power plants first, so every other building has enough power
	for key in ["power", "power"] + Buildings.TYPES.keys():
		builder._start(key, Vector2(500, 300))
		builder.ghost.position = Buildings.DEPOSITS[0] if key == "mine" else Vector3(-104 + (spot % 4) * 13, 0, 66 - int(spot / 4.0) * 13)
		builder._confirm()
		# finish construction at once
		var item: Dictionary = builder.list.back()
		if item.type != "hq":
			item.left = 0.0
		spot += 1
	await get_tree().create_timer(1.0).timeout
	for key in Buildings.PRODUCTS:
		builder._train(key)

func _process(delta: float) -> void:
	time += delta
	# 1) count trained units before any fighting starts
	if time > 40.0 and not checked:
		checked = true
		var made: int = army.units.size()
		print("SELFTEST units: ", made, " buildings: ", builder.list.map(func(it): return it.type))
		# 3 starting tanks + 7 trained
		if made < 10:
			print("SCRIPT ERROR: selftest, expected 10 units, got ", made, ". Last message: ", builder.message)
		# 2) now fight, to run the combat code
		ai.wave = 6
		ai._send_wave()
		for unit in army.units:
			unit.attack(builder.enemy_hq)
		# run both commander powers
		commander.airstrike(Vector3(85, 0, -70))
		commander.barrage(Vector3(85, 0, -85))
	if time > 47.0 and checked and not finished:
		finished = true
		print("SELFTEST done")
