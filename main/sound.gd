class_name GulchSound
extends Node
## Short synthesized arcade cues. Build PCM clips once and reuse them across shots.

const RATE := 22050
# Starting frequency, ending frequency, duration, noise mix.
const CUES := {
	"enemy": [610, 124, 0.24, 0.28],
	"hit": [155, 55, 0.11, 0.38],
	"roll": [85, 260, 0.28, 0.88],
	"coin": [880, 1620, 0.17, 0],
	"clear": [392, 784, 0.65, 0],
	"lost": [220, 55, 1.0, 0.08],
	"hurt": [290, 76, 0.37, 0.21]
}

const PORCH := preload("res://assets/music/porch.ogg")
const STAMPEDE := preload("res://assets/music/stampede.ogg")

const SETTINGS := "user://audio.cfg"
const BUSES := ["Master", "Music", "Effects"]

static var muted := false
var settings := ConfigFile.new()
var voices: Dictionary[String, AudioStreamPlayer] = {}

var music: AudioStreamPlayer


func _ready() -> void:
	settings.load(SETTINGS)
	for bus in BUSES:
		set_level(bus, settings.get_value("volumes", bus, 100))
	AudioServer.set_bus_mute(0, muted)
	set_combat(false)
	for cue in CUES.keys() + ["shot"]:
		var player := AudioStreamPlayer.new()
		player.bus = &"Effects"
		player.stream = _make_shot() if cue == "shot" else _make_sound(CUES[cue])
		player.volume_db = -11 if cue != "roll" else -18
		player.max_polyphony = 3
		add_child(player)
		voices[cue] = player


func level(bus: String) -> int:
	return settings.get_value("volumes", bus, 100)


func set_level(bus: String, percent: int) -> void:
	var value := clampi(percent, 0, 100)
	settings.set_value("volumes", bus, value)
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus), value / 100.0)


func save_levels() -> void:
	if settings.save(SETTINGS) != OK:
		push_warning("Could not save audio preferences")


func toggle_mute() -> void:
	muted = not muted
	AudioServer.set_bus_mute(0, muted)


func pause_music(value: bool) -> void:
	music.stream_paused = value


func set_combat(active: bool) -> void:
	var previous := music
	music = AudioStreamPlayer.new()
	music.bus = &"Music"
	music.stream = STAMPEDE if active else PORCH
	music.volume_linear = 0
	add_child(music)
	# A headless run has no mixer to drain looping streams on shutdown.
	if DisplayServer.get_name() != "headless":
		music.play()
	var fade := create_tween().set_parallel()
	fade.tween_property(music, "volume_linear", 0.28 if active else 0.35, 0.35)
	if previous:
		fade.tween_property(previous, "volume_linear", 0.0, 0.35)
		fade.chain().tween_callback(previous.queue_free)


func play(cue: String) -> void:
	if not muted:
		voices[cue].play()


func _make_sound(params: Array) -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.mix_rate = RATE
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	var data := PackedByteArray()
	var count := int(params[2] * RATE)
	data.resize(count * 2)
	var angle := 0.0
	for i in count:
		var u := float(i) / count
		angle += TAU * lerpf(params[0], params[1], sqrt(u)) / RATE
		var sample := lerpf(sin(angle), randf_range(-1, 1), params[3])
		var envelope := minf(1.0, u * 100) * (1 - u) * (1 - u)
		data.encode_s16(i * 2, int(32000 * sample * envelope))
	clip.data = data
	return clip


func _make_shot() -> AudioStreamWAV:
	# Short pitch fall, a low wooden thump and a filtered, receding room tail.
	var rng := RandomNumberGenerator.new()
	rng.seed = 314
	var clip := AudioStreamWAV.new()
	clip.mix_rate = RATE
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	var data := PackedByteArray()
	var count := int(RATE * 0.36)
	data.resize(2 * count)
	var air := 0.0
	var body := 0.0
	var angle := 0.0
	for i in count:
		var t := float(i) / RATE
		air = lerpf(air, rng.randf_range(-1, 1), 0.28)
		body = lerpf(body, air, 0.32)
		angle += TAU * (72 + 205 * exp(-64 * t)) / RATE
		var thump := sin(angle) * 0.69 * exp(-24 * t)
		var snap := sin(angle * 2.43) * 0.29 * exp(-53 * t)
		var sample := thump + snap + body * (1.8 * exp(-45 * t) + 0.6 * exp(-14 * t))
		if i >= 1544:
			sample += 0.18 * data.decode_s16((i - 1544) * 2) / 32768.0
		data.encode_s16(2 * i, int(31000 * tanh(sample) * minf(1, t * 1800)))
	clip.data = data
	return clip
