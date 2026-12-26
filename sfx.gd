extends RefCounted

# Sounds are generated in code, so no audio files are needed
static var cache := {}
static var last := {}

# length, noise smoothing, noise gain, bass start Hz, bass gain, volume dB, min gap ms
const KINDS := {
	"shot": [0.09, 0.6, 1.0, 0.0, 0.0, -14.0, 90],
	"cannon": [0.55, 0.14, 1.8, 110.0, 0.8, -6.0, 130],
	"boom": [1.3, 0.05, 2.8, 70.0, 0.9, -4.0, 120],
	"jet": [2.4, 0.22, 1.1, 190.0, 0.15, -8.0, 500],
}

static func play(node: Node, kind: String) -> void:
	if not node.is_inside_tree():
		return
	var info: Array = KINDS[kind]
	var now := Time.get_ticks_msec()
	# many units fire together: do not stack the same sound
	if now - int(last.get(kind, -1000)) < info[6]:
		return
	last[kind] = now
	if not cache.has(kind):
		cache[kind] = _make(kind)
	var player := AudioStreamPlayer.new()
	player.stream = cache[kind]
	player.volume_db = info[5]
	player.pitch_scale = randf_range(0.9, 1.1)
	node.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

static func _make(kind: String) -> AudioStreamWAV:
	var info: Array = KINDS[kind]
	var length: float = info[0]
	var count := int(22050 * length)
	var data := PackedByteArray()
	data.resize(count * 2)
	var low := 0.0
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		low = lerpf(low, randf_range(-1.0, 1.0), info[1])
		var fade := pow(1.0 - t, 2.5)
		if kind == "jet":
			fade = sin(t * PI)
		phase += TAU * float(info[3]) * (1.0 - t * 0.6) / 22050.0
		var value: float = (low * float(info[2]) + sin(phase) * float(info[4])) * fade
		data.encode_s16(i * 2, int(clampf(value, -1.0, 1.0) * 30000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.data = data
	return wav
