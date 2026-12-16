extends SceneTree

const STEP := 1.0 / 60.0

var failed := false
var completions := 0


func _initialize() -> void:
	run_test.call_deferred()


func check(condition: bool, description: String) -> void:
	if not condition:
		failed = true
		push_error(description)


func run_test() -> void:
	test_automatic_reload()
	test_timing()
	change_scene_to_file("res://main/main.tscn")
	await scene_changed
	var game: Gulch = current_scene
	game.set_physics_process(false)
	test_sounds(game.sound)
	game.sound.toggle_mute()
	test_input(game)
	# Let the headless audio driver drain the shot playbacks before shutdown.
	await create_timer(0.6).timeout
	quit(1 if failed else 0)


func test_automatic_reload() -> void:
	var gun := SixShooter.new()
	gun.reloaded.connect(func() -> void: completions += 1)
	gun.press_reload()
	check(not gun.is_reloading(), "Full ammo should ignore reload")
	for i in gun.capacity:
		check(gun.fire(1) == 1, "A loaded round should fire")
	check(gun.rounds == 0 and gun.is_reloading(), "Empty should start a reload")
	gun.tick(SixShooter.DURATION - STEP)
	check(gun.fire(1) == 0 and completions == 0, "Shot or ding before reload finished")
	gun.tick(STEP * 2)
	gun.tick(SixShooter.DURATION)
	check(gun.rounds == gun.capacity and completions == 1, "Expected one refill and ding")


func test_timing() -> void:
	var gun := SixShooter.new()
	gun.fire(1)
	gun.press_reload()
	gun.tick(SixShooter.DURATION * 0.4)
	gun.press_reload()
	check(gun.state == SixShooter.State.QUICK and gun.fire(2) == 2, "Gold should only save time")
	gun.press_reload()
	gun.tick(SixShooter.DURATION * 0.1)
	gun.press_reload()
	gun.tick(SixShooter.DURATION * 0.4)
	gun.press_reload()
	check(gun.state == SixShooter.State.MISSED, "A miss should lock out further attempts")
	gun.tick(SixShooter.DURATION * 0.5)
	check(gun.fire(1) == 0, "A miss should delay completion")
	gun.tick(SixShooter.MISS_PENALTY + STEP)
	check(gun.fire(1) == 1, "Miss penalty never expired")


func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	root.push_input(event)


func test_input(game: Gulch) -> void:
	var aim := Gulch.START + Vector2.DOWN * 250
	game.advance(STEP, Vector2.ZERO, aim, true, false)
	press(KEY_R)
	check(game.gun.is_reloading(), "R did not start an early reload")
	press(KEY_ESCAPE)
	press(KEY_R)
	game.advance(1.5, Vector2.ZERO, aim, true, false)
	check(game.gun.state == SixShooter.State.LOADING and game.gun.progress == 0, "Pause failed")
	press(KEY_ESCAPE)
	for i in roundi(SixShooter.DURATION * 0.5 / STEP):
		game.advance(STEP, Vector2.ZERO, aim, true, false)
	check(game.gun.rounds == game.gun.capacity - 1, "Held fire interrupted reload")
	press(KEY_R)
	check(game.gun.state == SixShooter.State.PERFECT, "Center press should be perfect")
	game.hero.damage = 2
	game.advance(STEP, Vector2.ZERO, aim, true, false)
	check(game.shots.back().damage == 3, "Perfect bonus should stack with upgrades")
	for i in 15:
		game.advance(STEP, Vector2.ZERO, aim, true, false)
	check(game.shots.back().damage == 2, "Perfect bonus should only apply once")


func test_sounds(sound: GulchSound) -> void:
	var bank := sound.voices.enemy.stream as AudioStreamRandomizer
	check(bank.streams_count > 1, "Missing enemy shot variants")
	check(bank.playback_mode == AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS, "Enemy repeat")
	check(sound.voices.reload.stream.get_length() > 0, "Missing reload ding")
	var previous := PackedByteArray()
	var orders := {}
	seed(123)
	for cycle in 20:
		var clips: Array[PackedByteArray] = []
		for i in GulchSound.ShotTone.size():
			sound.play("shot")
			var player := sound.voices.shot
			var clip := player.stream as AudioStreamWAV
			check(player.bus == &"Effects", "Shot bypassed Effects volume")
			check(clip.data != previous, "Back-to-back shot repeat across shuffles")
			check(clip.data not in clips, "Repeated a shot before playing the full set")
			clips.append(clip.data)
			previous = clip.data
		orders[hash(clips)] = true
	check(orders.size() > 1, "Shot order never changed")
