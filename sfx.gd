extends RefCounted

# Sounds are generated in code, so no audio files are needed
static var cache := {}
static var last := {}

static func play(node: Node, kind: String) -> void:
	if not node.is_inside_tree():
		return
	var now := Time.get_ticks_msec()
	# many units fire together: do not stack the same sound
	if now - int(last.get(kind, -1000)) < 90:
		return
	last[kind] = now
	if not cache.has(kind):
		cache[kind] = _make(kind)
	var player := AudioStreamPlayer.new()
	player.stream = cache[kind]
	player.volume_db = -14.0 if kind == "shot" else -6.0
	node.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

static func _make(kind: String) -> AudioStreamWAV:
	var length := 0.09 if kind == "shot" else 0.5
	var smooth := 0.6 if kind == "shot" else 0.08
	var gain := 1.0 if kind == "shot" else 2.5
	var count := int(22050 * length)
	var data := PackedByteArray()
	data.resize(count * 2)
	var low := 0.0
	for i in count:
		low = lerpf(low, randf_range(-1.0, 1.0), smooth)
		var fade := pow(1.0 - float(i) / count, 2.0)
		data.encode_s16(i * 2, int(clampf(low * fade * gain, -1.0, 1.0) * 32000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.data = data
	return wav
