class_name GulchSound
extends Node
## Short synthesized arcade cues. Build PCM clips once and reuse them across shots.

enum ShotTone { BOOM, SNAP, RING, KNOCK, SLAPBACK, RASP }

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
var _shots: Array[AudioStreamPlayer] = []
var _shot_index := 0


func _ready() -> void:
	settings.load(SETTINGS)
	for bus in BUSES:
		set_level(bus, settings.get_value("volumes", bus, 100))
	AudioServer.set_bus_mute(0, muted)
	for cue in CUES:
		var clip: AudioStream = _enemy_shots() if cue == "enemy" else _make_sound(CUES[cue])
		voices[cue] = _voice(clip, -18 if cue == "roll" else -11)
	voices["reload"] = _voice(_make_ding())
	for tone in ShotTone.values():
		_shots.append(_voice(_make_shot(tone)))


func _voice(clip: AudioStream, volume_db := -11) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = &"Effects"
	player.stream = clip
	player.volume_db = volume_db
	player.max_polyphony = 3
	add_child(player)
	return player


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


func sync_music(audible: bool) -> void:
	if music:
		music.stream_paused = not audible
	elif audible:
		set_combat(false)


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
	if muted:
		return
	if cue == "shot":
		# Play every take once per shuffle, including across partial reloads.
		if _shot_index == 0:
			_shots.shuffle()
			if _shots.front() == voices.get("shot"):
				_shots.append(_shots.pop_front())
		voices[cue] = _shots[_shot_index]
		if not voices[cue].playing:
			voices[cue].pitch_scale = randf_range(0.95, 1.05)
		_shot_index = (_shot_index + 1) % _shots.size()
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


func _enemy_shots() -> AudioStreamRandomizer:
	# Vary each playback independently so a new shot won't retune a fading one.
	var bank := AudioStreamRandomizer.new()
	bank.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	bank.random_pitch = 1.035
	bank.random_volume_offset_db = 0.6
	for i in 4:
		bank.add_stream(i, _make_sound(CUES.enemy))
	return bank


func _make_shot(tone: ShotTone) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 314 + tone
	var clip := AudioStreamWAV.new()
	clip.mix_rate = RATE
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	var data := PackedByteArray()
	var count := int(RATE * 0.36)
	data.resize(2 * count)
	var low := 0.0
	var mid := 0.0
	var echo := roundi(RATE * 0.068)
	for i in count:
		var t := float(i) / RATE
		var phase := TAU * t
		var noise := rng.randf_range(-1, 1)
		mid = lerpf(mid, noise, 0.39)
		low = lerpf(low, mid, 0.13)
		# Share a short initial crack, then give each take its own rhythm and tone.
		var sample := noise * 0.75 * exp(-145 * t)
		match tone:
			ShotTone.BOOM:
				var bass := sin(phase * 65 - 13 * exp(-70 * t))
				sample += (0.83 * bass + 2.4 * low) * exp(-15 * t)
				sample += mid * 1.5 * exp(-55 * t)
			ShotTone.SNAP:
				sample += (1.1 * sin(phase * 201) + 2.1 * mid) * exp(-51 * t)
				sample += (noise - mid) * 1.6 * exp(-82 * t)
			ShotTone.RING:
				sample += (sin(phase * 108) + mid * 2.3) * exp(-37 * t)
				sample += (0.33 * sin(phase * 858) + 0.19 * sin(phase * 1423)) * exp(-18 * t)
			ShotTone.KNOCK:
				var hollow := sin(phase * 157) + 0.6 * sin(phase * 367)
				sample += (0.82 * hollow + 1.4 * low) * exp(-28 * t)
				sample += mid * 1.8 * exp(-90 * t)
			ShotTone.SLAPBACK:
				sample += (sin(phase * 119 - 9 * exp(-110 * t)) + 3.2 * mid) * exp(-43 * t)
				if i >= echo:
					sample += 0.52 * data.decode_s16((i - echo) * 2) / 32768.0
			ShotTone.RASP:
				sample += sin(phase * 89 - 5 * exp(-100 * t)) * 0.7 * exp(-32 * t)
				sample += (mid - low) * 2.5 * exp(-19 * t)
		var envelope := minf(1, t * 1800) * minf(1, (0.36 - t) * 50)
		data.encode_s16(2 * i, int(31000 * tanh(sample) * envelope))
	clip.data = data
	return clip


func _make_ding() -> AudioStreamWAV:
	# A steady bell note with bright, quickly fading overtones, distinct from the coin sweep.
	var clip := AudioStreamWAV.new()
	clip.mix_rate = RATE
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	var count := int(RATE * 0.5)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / RATE
		var angle := TAU * 1174.66 * t
		var bell := 0.55 * sin(angle) * exp(-10 * t)
		bell += 0.25 * sin(2.01 * angle) * exp(-18 * t)
		bell += 0.16 * sin(3.87 * angle) * exp(-38 * t)
		var envelope := minf(1, t * 500) * minf(1, (0.5 - t) * 50)
		data.encode_s16(i * 2, int(32000 * bell * envelope))
	clip.data = data
	return clip
