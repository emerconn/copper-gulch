extends SceneTree

const STEP := 1.0 / 60


class SafariFullscreen:
	var active := false
	var prompted := false

	func enter() -> void:
		prompted = true


var game: Gulch
var pad: TouchControls
var failed := false


func _initialize() -> void:
	run_test.call_deferred()


func check(condition: bool, description: String) -> void:
	if not condition:
		failed = true
		push_error(description)


func finger(id: int, point: Vector2, down: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = point
	event.pressed = down
	event.canceled = canceled
	root.push_input(event, true)


func tap(point: Vector2) -> void:
	finger(5, point, true)
	finger(5, point, false)


func drag(id: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = id
	event.position = point
	root.push_input(event, true)


func click(emulated: bool) -> void:
	var event := InputEventMouseButton.new()
	event.device = InputEvent.DEVICE_ID_EMULATION if emulated else InputEvent.DEVICE_ID_MOUSE
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)


func run_test() -> void:
	test_safe_area()
	test_mobile_startup()
	change_scene_to_file("res://main/main.tscn")
	await scene_changed
	game = current_scene
	game.set_physics_process(false)
	game.sound.toggle_mute()
	pad = game.touch
	check(not pad.enabled, "A desktop run should start with manual aim")
	tap(Gulch.START)
	click(true)
	game._physics_process(STEP)
	check(pad.enabled and game.phase == Gulch.Phase.READY, "A stray touch fired or started play")
	test_fullscreen_input()
	test_stick_and_fire()
	test_pause()
	await test_shop()
	click(false)
	check(not pad.enabled and game.fire_buffer > 0, "A physical mouse should restore manual fire")
	game._finish(false)
	tap(TouchControls.RESTART.get_center())
	await scene_changed
	check(current_scene.phase == Gulch.Phase.READY, "Ride again did not restart the run")
	quit(1 if failed else 0)


func test_mobile_startup() -> void:
	var original := root.size
	root.size = Vector2i(390, 844)
	game = preload("res://main/main.tscn").instantiate()
	pad = game.touch
	pad.mobile = true
	root.add_child(game)
	check(pad.enabled and pad.portrait, "Mobile launch should show the rotation prompt")
	check(game.sound.music == null, "Opening music started in portrait")
	click(false)
	tap(pad.fire)
	game._physics_process(STEP)
	check(pad.portrait and game.phase == Gulch.Phase.READY, "Launch click bypassed portrait")

	root.size = Vector2i(844, 390)
	click(false)
	game._physics_process(STEP)
	check(pad.enabled and not pad.portrait, "Rotation should reveal touch controls")
	check(game.phase == Gulch.Phase.READY and game.shots.is_empty(), "Rotation started a fight")
	check(
		game.sound.music != null and game.sound.music.stream == GulchSound.PORCH,
		"Landscape should cue the opening music before play"
	)
	tap(pad.fire)
	game._physics_process(STEP)
	check(game.phase == Gulch.Phase.FIGHT, "A fresh fire tap should start the fight")
	root.size = Vector2i(390, 844)
	check(game.paused, "Rotating upright during combat should pause")
	game.free()
	root.size = original


func test_safe_area() -> void:
	var controls := TouchControls.new()
	# A 844 × 390 landscape viewport with 59 px side insets and a 21 px home indicator.
	controls.area = Rect2(-139, 0, 1558, 720)
	controls._layout(Vector4(109, 0, 109, 39))
	var safe := controls.area.grow_individual(-109, 0, -109, -39)
	var left := controls.left_status.x + 20
	var right := controls.right_status.x + 1260
	check(left > controls.area.position.x and left < safe.position.x, "Unused left corner")
	check(right < controls.area.end.x and right > safe.end.x, "Unused right corner")
	check(controls.pause_box.end.x == right, "Pause should align with the score")
	check(controls.pause_box.position.y >= 115, "Pause overlaps the score or mute indicator")
	check(controls.stick.x - TouchControls.STICK_RADIUS < safe.position.x, "Stick too far in")
	check(controls.fire.x + TouchControls.FIRE_RADIUS > safe.end.x, "Fire too far in")
	check(safe.has_point(controls.stick) and safe.has_point(controls.fire), "Thumb behind cutout")
	check(controls.roll.x + 40 <= safe.end.x, "Roll label behind cutout")
	check(controls.bottom_offset.y + 708 <= safe.end.y, "Reload meter under home indicator")
	for button in [controls.fire, controls.roll, controls.reload]:
		check(controls.area.has_point(button), "Button outside the viewport")
	check(
		(
			controls.reload.x + TouchControls.RELOAD_RADIUS + 20
			< controls.fire.x - TouchControls.FIRE_RADIUS
		),
		"Reload and Fire hit areas overlap"
	)
	check(
		controls.reload.y + TouchControls.RELOAD_RADIUS <= safe.end.y,
		"Reload overlaps the home indicator"
	)
	check(controls.press(3, controls.reload) == &"reload", "Reload hit area")
	check(controls.press(3, controls.reload + Vector2(60, 60)) == &"", "Reload hit area is square")
	check(controls.press(1, controls.fire) == &"fire", "Fire hit area did not move with the button")
	check(controls.press(2, controls.pause_box.get_center()) == &"toggle_pause", "Pause hit area")
	controls._layout(Vector4.ZERO)
	check(controls.fire == controls.area.end - Vector2(118, 163), "Insets persisted after resize")
	check(controls.right_status.x == 139, "Score should follow the wide viewport")


func test_fullscreen_input() -> void:
	var button := pad.fullscreen_box.get_center()
	finger(3, button, true)
	check(pad.fullscreen_id == -1, "Invisible fullscreen button accepted a touch")
	finger(3, button, false)
	var safari := SafariFullscreen.new()
	pad.safari_fullscreen = safari
	button = pad.fullscreen_box.get_center()
	finger(3, button, true)
	check(pad.fullscreen_id == 3, "Fullscreen did not capture the touch")
	finger(3, button, false, true)
	check(pad.fullscreen_id == -1, "Canceled fullscreen touch stayed active")
	finger(3, button, true)
	finger(3, pad.pause_box.get_center(), false)
	check(pad.fullscreen_id == -1, "Sliding off fullscreen did not release the touch")
	check(not safari.prompted, "Canceled fullscreen touch opened the prompt")
	tap(pad.fire)
	tap(pad.pause_box.get_center())
	tap(button)
	check(safari.prompted and pad.needs_fullscreen(), "Prompt alone must not unlock play")
	finger(1, pad.stick + Vector2.RIGHT * 60, true)
	finger(2, pad.fire, true)
	tap(pad.roll)
	game._physics_process(STEP)
	check(not game.paused and game.phase == Gulch.Phase.READY, "Played behind the prompt")
	safari.active = true
	game._physics_process(STEP)
	check(game.phase == Gulch.Phase.READY, "Blocked gestures carried into fullscreen")
	finger(1, pad.stick, false)
	finger(2, pad.fire, false)
	finger(3, button, true)
	check(pad.fullscreen_id == -1, "Fullscreen was offered while Safari was already expanded")
	finger(3, button, false)
	pad.safari_fullscreen = null


func test_stick_and_fire() -> void:
	finger(2, pad.stick + Vector2(3, 0), true)
	game._physics_process(STEP)
	check(game.phase == Gulch.Phase.READY, "Joystick dead zone did not suppress a small movement")
	drag(2, pad.stick + Vector2.LEFT * 240)
	var aim := Gulch.START.direction_to(game.foes[1].position)
	finger(7, pad.fire, true)
	drag(7, pad.stick)
	game._physics_process(STEP)
	check(game.hero.aim.is_equal_approx(aim), "Auto aim missed the nearest enemy")
	check(game.gun.rounds == 5, "Touch fire failed")
	check(is_equal_approx(game.hero.position.x, Gulch.START.x - Gulch.WALK * STEP), "Stick speed")
	game.foes[0].position = game.hero.position + Vector2.UP * 120
	game._physics_process(STEP)
	check(game.hero.aim.is_equal_approx(Vector2.UP), "Auto aim must track a new closest enemy")
	finger(2, Vector2.ZERO, false, true)
	for i in 14:
		game._physics_process(STEP)
	check(
		pad.movement == Vector2.ZERO and game.gun.rounds == 4, "Cancel must release only one finger"
	)
	finger(7, Vector2.ZERO, false)
	tap(pad.reload)
	check(game.gun.is_reloading(), "Touch reload did not start")
	game.gun.tick(SixShooter.DURATION * 0.5)
	tap(pad.reload)
	check(game.gun.bonus_ready, "Touch reload missed a perfect tap")
	finger(1, pad.stick + Vector2.DOWN * 80, true)
	tap(pad.roll)
	game._physics_process(STEP)
	check(game.hero.roll_dir == Vector2.DOWN, "Roll should follow the stick instead of the target")


func test_pause() -> void:
	finger(3, pad.fire, true)
	tap(pad.pause_box.get_center())
	check(
		game.paused and pad.fire_id == -1 and pad.stick_id == -1, "Pause must release both fingers"
	)
	drag(1, pad.stick + Vector2.UP * 80)
	tap(TouchControls.MUTE.get_center())
	check(not GulchSound.muted, "Touch mute toggle failed")
	tap(TouchControls.MUTE.get_center())
	tap(TouchControls.RESUME.get_center())
	check(not game.paused and pad.movement == Vector2.ZERO, "Resume reused stale input")
	finger(2, pad.fire, true)
	pad.safari_fullscreen = SafariFullscreen.new()
	var elapsed := game.elapsed
	game._physics_process(STEP)
	check(game.paused and game.elapsed == elapsed, "Toolbar returning should pause the fight")
	check(pad.fire_id == -1, "Toolbar returning left Fire held")
	tap(TouchControls.RESUME.get_center())
	check(game.paused, "Resume bypassed fullscreen")
	pad.safari_fullscreen.active = true
	tap(TouchControls.RESUME.get_center())
	check(not game.paused, "Could not resume after expanding Safari again")
	pad.safari_fullscreen = null


func test_shop() -> void:
	game.cash = 40
	finger(3, pad.fire, true)
	game._clear_room()
	tap(Vector2(285, 310))
	check(game.phase == Gulch.Phase.SHOP, "Tapping a free card should open the store")
	tap(Vector2(285, 310))
	check(game.cash == 40, "Repeated tap on a free card spent cash")
	var next_tap := Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < next_tap:
		await process_frame
	tap(Vector2(285, 310))
	check(game.cash < 40, "A fresh tap should buy the card")
	tap(Vector2(820, 570))
	check(game.room == 1 and pad.fire_id == -1, "Ride on must start a new room with fire released")
