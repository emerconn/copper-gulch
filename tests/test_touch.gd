extends SceneTree

const STEP := 1.0 / 60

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


func test_safe_area() -> void:
	var controls := TouchControls.new()
	# A 844 × 390 landscape viewport with 59 px side insets and a 21 px home indicator.
	controls.area = Rect2(-139, 0, 1558, 720)
	controls._layout(Vector4(109, 0, 109, 39))
	var safe := controls.area.grow_individual(-109, 0, -109, -39)
	check(safe.encloses(controls.exit_box), "Exit fullscreen behind cutout")
	check(controls.exit_box.position.y >= 115, "Exit fullscreen overlaps the score")
	check(controls.stick.x - TouchControls.STICK_RADIUS >= safe.position.x, "Stick behind cutout")
	check(controls.roll.x + TouchControls.ROLL_RADIUS <= safe.end.x, "Roll behind cutout")
	check(controls.fire.x + TouchControls.FIRE_RADIUS <= safe.end.x, "Fire behind cutout")
	check(controls.bottom_offset.y + 708 <= safe.end.y, "Reload meter under home indicator")
	check(controls.press(1, controls.fire) == &"fire", "Fire hit area did not move with the button")
	controls._layout(Vector4.ZERO)
	check(controls.fire == controls.area.end - Vector2(145, 163), "Insets persisted after resize")

	check(controls.exit_box.position.x > 1260, "Exit should use the space beside the score")


func test_fullscreen_input() -> void:
	var button := TouchControls.FULLSCREEN.get_center()
	finger(3, button, true)
	check(pad.fullscreen_id == -1, "Invisible fullscreen button accepted a touch")
	finger(3, button, false)
	pad.can_fullscreen = true
	finger(3, button, true)
	check(pad.fullscreen_id == 3, "Fullscreen did not capture the touch")
	finger(3, button, false, true)
	check(pad.fullscreen_id == -1, "Canceled fullscreen touch stayed active")
	finger(3, button, true)
	finger(3, pad.exit_box.get_center(), false)
	check(pad.fullscreen_id == -1, "Sliding off fullscreen did not release the touch")
	check(game.phase == Gulch.Phase.READY, "Fullscreen touch started the run")
	pad.can_fullscreen = false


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
	tap(pad.reload_box.get_center())
	check(game.gun.is_reloading(), "Touch reload did not start")
	game.gun.tick(SixShooter.DURATION * 0.5)
	tap(pad.reload_box.get_center())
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
	tap(pad.mute_box.get_center())
	check(not GulchSound.muted, "Touch mute toggle failed")
	tap(pad.mute_box.get_center())
	tap(pad.resume_box.get_center())
	check(not game.paused and pad.movement == Vector2.ZERO, "Resume reused stale input")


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
