extends SceneTree

const STEP := 1.0 / 60.0

var arena: Gulch
var failed := false


func _initialize() -> void:
	run_test.call_deferred()


func check(condition: bool, description: String) -> void:
	if not condition:
		failed = true
		push_error(description)


func run_test() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene", "")
	if path.is_empty() or change_scene_to_file(path) != OK:
		push_error("Cannot open startup scene")
		quit(1)
		return
	await scene_changed
	arena = current_scene
	arena.set_physics_process(false)
	arena.sound.toggle_mute()
	check(arena.sound.music.stream == GulchSound.PORCH, "Expected the relaxed opening music")
	seed(123)
	for frame in 120:
		arena.advance(STEP, Vector2.ZERO, Vector2.RIGHT, false, false)
	check(arena.phase == Gulch.Phase.READY, "The game must wait for input")
	check(arena.foes.size() == 3, "Opening group missing")
	test_controls()
	test_loss()
	var restart := InputEventKey.new()
	restart.physical_keycode = KEY_R
	restart.pressed = true
	root.push_input(restart)
	await scene_changed
	arena = current_scene
	arena.set_physics_process(false)
	check(arena.phase == Gulch.Phase.READY and arena.hero.hp == 5, "Restart should reset health")
	check(arena.cash == 0 and arena.wave == 0, "Restart should reset the run")
	check(arena.sound.level("Music") == 25, "Restart should keep the music setting")
	check(arena.sound.level("Effects") == 0, "Effects setting did not persist")
	check(arena.sound.level("Master") == 50, "Main volume did not persist")
	test_victory()
	quit(1 if failed else 0)


func test_controls() -> void:
	var hero := arena.hero
	var cursor := hero.position + Vector2.RIGHT * 300
	arena.advance(STEP, Vector2.DOWN, cursor, true, false)
	check(arena.sound.music.stream == GulchSound.STAMPEDE, "Expected the combat arrangement")
	check(arena.shots[0].origin.is_equal_approx(hero.shot_origin()), "Tracer must start at the tip")
	check(arena.shots[0].origin.x > hero.position.x + 35, "Shot started inside the player")
	check(hero.position.y > Gulch.START.y, "Movement must be independent of aim")
	check(arena.shots.size() == 1 and arena.shots[0].velocity.x > 0, "Manual shot failed")
	arena.advance(STEP, Vector2.ZERO, cursor, true, false)
	check(arena.shots.size() == 1, "Fire rate limit failed")
	var pause := InputEventKey.new()
	pause.physical_keycode = KEY_ESCAPE
	pause.pressed = true
	root.push_input(pause)
	var before := hero.position
	arena.advance(STEP, Vector2.LEFT, cursor, false, false)
	check(arena.paused and hero.position == before, "Pause must freeze movement")
	test_mix()
	root.push_input(pause)
	check(not arena.paused, "Resume failed")
	arena.shots.append(Gulch.Shot.new(hero.position, Vector2.RIGHT, true))
	arena.advance(STEP, Vector2.LEFT, cursor, false, true)
	check(hero.hp == hero.max_hp and hero.roll_left > 0, "Rolling should avoid damage")
	for frame in 25:
		arena.advance(STEP, Vector2.ZERO, cursor, false, false)
	check(hero.position.x < before.x - 150, "Roll should follow movement")
	arena.advance(STEP, Vector2.RIGHT, cursor, false, true)
	check(hero.roll_left == 0 and hero.recovery > 0, "Roll cooldown failed")
	for i in 2:
		arena.shots.append(Gulch.Shot.new(hero.position, Vector2.RIGHT, true))
	arena.advance(STEP, Vector2.ZERO, cursor, false, false)
	check(hero.hp == hero.max_hp - 1, "Stacked hits should respect temporary immunity")


func test_mix() -> void:
	var main: HSlider = arena.get_node("Overlay/HUD/Main")
	var music: HSlider = arena.get_node("Overlay/HUD/Music")
	var effects: HSlider = arena.get_node("Overlay/HUD/Effects")
	check(main.visible and music.visible and effects.visible, "Missing pause controls")
	check(arena.sound.music.bus == &"Music", "Music is on the wrong bus")
	for cue in arena.sound.voices.values():
		check(cue.bus == &"Effects", "Effect is on the wrong bus")
	for bus in ["Music", "Effects"]:
		check(
			AudioServer.get_bus_send(AudioServer.get_bus_index(bus)) == &"Master",
			"Missing main routing"
		)
	main.value = 50
	music.value = 25
	effects.value = 0
	for bus in GulchSound.BUSES:
		var volume := AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus))
		check(
			is_equal_approx(volume, arena.sound.level(bus) / 100.0), "Incorrect volume for " + bus
		)
	check(AudioServer.is_bus_mute(0), "Changing volume should preserve mute")


func test_loss() -> void:
	var saw_warning := false
	var saw_shot := false
	for frame in 60 * 30:
		arena.advance(STEP, Vector2.ZERO, Vector2.ZERO, false, false)
		for shot in arena.shots:
			if shot.hostile and not saw_shot:
				var bandit := arena.foes[2]
				check(
					shot.origin.is_equal_approx(bandit.shot_origin()), "Enemy shot missed the tip"
				)
				check(shot.origin.distance_to(bandit.position) > 32, "Shot started inside bandit")
				saw_shot = true
		for enemy in arena.foes:
			if enemy.windup > 0:
				saw_warning = true
		if arena.phase == Gulch.Phase.LOST:
			break
	check(saw_warning and saw_shot, "Expected a warning and a ranged attack")
	check(arena.hero.hp == 0 and arena.phase == Gulch.Phase.LOST, "Idle player should lose")


func key_press(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	root.push_input(event)


func click(point: Vector2, double_click := false) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.double_click = double_click
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)


func test_stop() -> int:
	var deck := arena.upgrades
	var balance := arena.cash
	var perks := deck.owned.size()
	check(deck.choices.size() == 3, "Expected three offers")
	check(arena.sound.music.stream == GulchSound.PORCH, "Expected saloon music")
	key_press(KEY_ENTER)
	check(arena.phase == Gulch.Phase.PICK, "Choose an upgrade before leaving")
	for key in [KEY_1, KEY_2, KEY_3]:
		key_press(key)
	click(Vector2(285, 482))
	check(deck.selected == -1, "A number or click below a free card picked a perk")
	click(Vector2(285, 300))
	check(arena.phase == Gulch.Phase.SHOP, "Choosing a free upgrade must open the store")
	check(deck.selected == deck.choices[0] and perks + 1 == deck.owned.size(), "One free pick only")
	click(Vector2(285, 300), true)
	check(arena.cash == balance and deck.sold.is_empty(), "Free pick also bought a store item")
	for key in [KEY_1, KEY_2, KEY_3]:
		key_press(key)
	check(deck.sold.is_empty() and arena.cash == balance, "Number keys must not buy items")
	if arena.room == 1:
		key_press(KEY_ENTER)
		check(arena.room == 2 and arena.cash == balance, "Skipping must keep the balance")
		return 0
	var cost: int = Upgrades.PRICES[deck.stock[0]]
	click(Vector2(285, 300))
	click(Vector2(285, 300))
	check(arena.cash == balance - cost and deck.owned.size() == perks + 2, "Charge once per item")
	click(Vector2(830, 550))
	check(arena.room == 1 and arena.wave == 0, "Expected a new room after shopping")
	return cost


func test_victory() -> void:
	# Play both waves with the same movement, targeting and fire limits as a player.
	var spent := 0
	var rested := false
	var swept := [false, false]
	for frame in 60 * 180:
		var angle := frame * STEP * 1.35
		var destination := Gulch.START + Vector2(cos(angle) * 220, sin(angle) * 155)
		var move := arena.hero.position.direction_to(destination)
		var cursor := Vector2.ZERO
		var closest := INF
		for foe in arena.foes:
			var distance := arena.hero.position.distance_to(foe.position)
			if distance < closest:
				closest = distance
				cursor = foe.position
		arena.advance(STEP, move, cursor, true, false)
		if arena.phase == Gulch.Phase.SWEEP and not arena.coins.is_empty():
			swept[arena.wave] = true
			check(
				arena.cash + spent + arena.coins.size() == arena.defeated,
				"Incorrect coin count during sweep"
			)
		if arena.phase == Gulch.Phase.BREAK:
			rested = true
			check(
				arena.cash + spent == arena.defeated and arena.coins.is_empty(),
				"All first wave coins must be paid"
			)
			check(arena.shots.is_empty(), "Wave break should be safe")
		if arena.at_stop():
			spent += test_stop()
			if failed:
				return
		if arena.phase in [Gulch.Phase.WON, Gulch.Phase.LOST]:
			break
	check(swept[0] and swept[1], "Leftover coins should fly to the player in both waves")
	check(arena.sound.music.stream == GulchSound.PORCH, "Expected music to relax after the run")
	check(rested and arena.wave == 1, "Expected a break and a second wave")
	check(arena.phase == Gulch.Phase.WON, "Expected to win after clearing both waves")
	check(
		arena.room == 2 and arena.defeated == 81 and arena.cash + spent == 81,
		"Each defeat should award one coin"
	)
	print(
		"Run duration: %.1fs, HP: %d, defeated: %d" % [arena.elapsed, arena.hero.hp, arena.defeated]
	)
