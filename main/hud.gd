extends Node2D

const DISPLAY := preload("res://assets/fonts/Rye-Regular.ttf")
const PIXEL := preload("res://assets/fonts/PixelifySans.ttf")
const INK := Color("2d1926")
const LEATHER := Color("482531")
const CREAM := Color("fff1c0")
const GOLD := Color("ffbf50")
const BLUE := Color("64ffdf")
const TRIM := Color("cd7f3d")

const NEXT_BUTTON := Rect2(650, 535, 343, 67)
const TOUCH_NEXT := Rect2(650, 525, 343, 90)
const RELOAD_TRACK := Rect2(240, 672, 800, 22)
const ROWS := ["Main", "Music", "Effects"]
var sliders: Array[HSlider] = []
var shop_opened_at := 0

@onready var mixer: GulchSound = $"../../Sound"
@onready var game: Gulch = $"../.."
@onready var touch := game.touch


func _ready() -> void:
	game.pause_changed.connect(_show_settings)
	for i in ROWS.size():
		var bus: String = GulchSound.BUSES[i]
		var slider := HSlider.new()
		slider.name = ROWS[i]
		slider.position = Vector2(510, 263 + i * 65)
		slider.size = Vector2(300, 42)
		slider.step = 1
		slider.value = mixer.level(bus)
		slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		slider.add_theme_stylebox_override("slider", _bar(INK))
		slider.add_theme_stylebox_override("grabber_area", _bar(BLUE))
		slider.add_theme_stylebox_override("grabber_area_highlight", _bar(GOLD))
		slider.value_changed.connect(_volume_changed.bind(bus))
		slider.drag_ended.connect(_drag_ended.bind(bus))
		slider.hide()
		add_child(slider)
		sliders.append(slider)


func _bar(tint: Color) -> StyleBoxFlat:
	var bar := StyleBoxFlat.new()
	bar.bg_color = tint
	bar.set_content_margin_all(6)
	return bar


func _show_settings(value: bool) -> void:
	for slider in sliders:
		slider.visible = value
	if not value:
		mixer.save_levels()


func _volume_changed(value: float, bus: String) -> void:
	mixer.set_level(bus, roundi(value))


func _drag_ended(changed: bool, bus: String) -> void:
	if changed:
		mixer.save_levels()
		if bus == "Effects":
			mixer.play("coin")


func _exit_tree() -> void:
	if game.paused:
		mixer.save_levels()


func _process(_delta: float) -> void:
	if game.paused:
		for slider in sliders:
			slider.visible = not touch.portrait
	queue_redraw()


func _text(
	words: String, x: float, y: float, size: int, color := CREAM, font: Font = PIXEL
) -> void:
	var pos := Vector2(x - font.get_string_size(words, 0, -1, size).x / 2, y).round()
	draw_string(font, pos + Vector2(1, 2), words, 0, -1, size, Color("1b1020"))
	draw_string(font, pos, words, 0, -1, size, color)


func _plaque(r: Rect2) -> void:
	# Stepped corners and a double brass inlay.
	var shade := r
	shade.position.y += 5
	draw_rect(shade, Color("30101e8e"))
	for color in [INK, TRIM, INK, LEATHER]:
		draw_rect(r.grow_individual(0, -5, 0, -5), color)
		draw_rect(r.grow_individual(-5, 0, -5, 0), color)
		r = r.grow(-2)


func _star(p: Vector2, radius: float) -> void:
	var star := PackedVector2Array()
	for i in 10:
		star.append(
			p + Vector2.from_angle(i * PI / 5 - PI / 2) * radius * (1 if i % 2 == 0 else 0.48)
		)
	draw_colored_polygon(star, GOLD)


func _heart(p: Vector2, filled: bool) -> void:
	var color := Color("ff4c42") if filled else Color("74404a")
	var widths := [3, 5, 5, 4, 3, 2, 1]
	for row in widths.size():
		var w: int = widths[row] * 3
		draw_rect(Rect2(p.x - w, p.y + row * 3, 2 * w, 3), color)
	draw_rect(Rect2(p.x - 3, p.y, 6, 3), LEATHER)
	if filled:
		draw_rect(Rect2(p.x - 9, p.y + 3, 6, 3), CREAM)
		draw_rect(Rect2(p.x - 12, p.y + 6, 3, 3), CREAM)


func _status() -> void:
	draw_set_transform(Vector2(0, touch.hud_top))
	_plaque(Rect2(20, 18, 395, 83))
	for i in game.hero.max_hp:
		_heart(
			Vector2(
				129 + (i - (game.hero.max_hp - 1) * 0.5) * (38 if game.hero.max_hp == 5 else 32), 37
			),
			i < game.hero.hp
		)
	_text("ROLL", 64, 84, 18)
	draw_rect(Rect2(95, 70, 122, 15), INK)
	var ready := clampf(1.0 - game.hero.recovery / game.hero.roll_cooldown, 0, 1)
	draw_rect(Rect2(98, 73, roundf(116 * ready), 9), BLUE if ready >= 1 else TRIM)
	draw_rect(Rect2(237, 34, 2, 51), TRIM)
	_ammo()

	if not game.upgrades.owned.is_empty():
		_plaque(Rect2(20, 108, 26 + 32 * game.upgrades.owned.size(), 44))
		for i in game.upgrades.owned.size():
			Badges.paint(self, game.upgrades.owned[i], Vector2(49 + 32 * i, 130), 2)
	_plaque(Rect2(883, 18, 377, 62))
	_text("ROOM", 932, 56, 22)
	_text("%d/3" % (game.room + 1), 989, 57, 23, GOLD, ThemeDB.fallback_font)
	draw_rect(Rect2(1015, 33, 2, 32), TRIM)
	_text("WAVE", 1064, 56, 22)
	_text("%d/2" % (game.wave + 1), 1124, 57, 23, GOLD, ThemeDB.fallback_font)
	draw_rect(Rect2(1156, 33, 2, 32), TRIM)
	_text("$%02d" % game.cash, 1207, 58, 25, GOLD, ThemeDB.fallback_font)
	if GulchSound.muted:
		_text("MUTED", 1208, 108, 20)
	draw_set_transform(Vector2.ZERO)


func _ammo() -> void:
	var gun := game.gun
	for i in gun.capacity:
		var x := 258 + roundi(125.0 * i / (gun.capacity - 1))
		var filled := i < gun.rounds
		var color := GOLD if filled else Color("74404a")
		if gun.bonus_ready and i == gun.rounds - 1:
			color = BLUE
		draw_rect(Rect2(x + 3, 35, 6, 4), color)
		draw_rect(Rect2(x, 39, 12, 14), color)
		draw_rect(Rect2(x, 55, 12, 3), color)
		if filled:
			draw_rect(Rect2(x + 2, 40, 3, 11), CREAM)
	if gun.state == SixShooter.State.MISSED:
		_text("MISSED", 326, 84, 18, Color("ff786a"))
	elif gun.is_reloading():
		_text("ON GOLD" if touch.enabled else "R  ON GOLD", 326, 84, 18, GOLD)
	elif gun.bonus_ready:
		_text("+1 DAMAGE", 326, 84, 18, BLUE)
	elif touch.enabled:
		_text("AUTO AIM", 326, 84, 18, BLUE)
	else:
		_text("R", 280, 84, 18, GOLD)
		_text("RELOAD", 340, 84, 18)


func _reload_meter() -> void:
	var gun := game.gun
	if gun.state == SixShooter.State.READY:
		return
	if not gun.is_reloading():
		var perfect := gun.state == SixShooter.State.PERFECT
		_plaque(Rect2(465, 656, 350, 54))
		_star(Vector2(496, 683), 11)
		_star(Vector2(784, 683), 11)
		if perfect:
			_text("PERFECT!  +1 DAMAGE", 640, 691, 24, BLUE)
		else:
			_text("QUICK RELOAD!", 640, 691, 24, GOLD)
		return

	var track := RELOAD_TRACK
	var missed := gun.state == SixShooter.State.MISSED
	if touch.enabled:
		_plaque(Rect2(298, 620, 574, 88))
		track = Rect2(326, 664, 518, 22)
		_text("MISSED" if missed else "TAP RELOAD ON GOLD", 585, 652, 26, GOLD)
	else:
		_plaque(Rect2(124, 656, 1032, 54))
	var cursor := track.position.x + roundf(track.size.x * gun.progress)
	draw_rect(track.grow(4), INK)
	draw_rect(track, Color("70404a"))
	var fill := Color("ff6157") if missed else BLUE
	draw_rect(Rect2(track.position, Vector2(cursor - track.position.x, track.size.y)), fill)
	if missed and not touch.enabled:
		_text("MISSED", 184, 690, 21, fill)
		_text("WAIT", 1096, 690, 21, CREAM)
	elif not touch.enabled:
		_text("TAP", 165, 690, 21)
		draw_rect(Rect2(192, 669, 28, 28), GOLD)
		draw_string(PIXEL, Vector2(199, 691), "R", 0, -1, 23, INK)
		_text("ON GOLD", 1096, 690, 20, GOLD)
	if not missed:
		for zone in [SixShooter.QUICK_ZONE, SixShooter.PERFECT_ZONE]:
			var left := track.position.x + roundf(track.size.x * zone.x)
			var width := roundf(track.size.x * (zone.y - zone.x))
			var band := Rect2(left, track.position.y, width, track.size.y)
			draw_rect(band, GOLD if zone == SixShooter.QUICK_ZONE else Color.WHITE)
	var marker := Rect2(cursor - 4, track.position.y - 7, 8, track.size.y + 14)
	draw_rect(marker.grow(3), INK)
	draw_rect(marker, CREAM)


func _controls() -> void:
	_plaque(Rect2(198, 645, 884, 58))
	for item in [
		[267, "WASD", "Move"],
		[444, "LMB", "Shoot"],
		[625, "SPACE", "Roll"],
		[802, "ESC", "Options"],
		[961, "M", "Mute"]
	]:
		_text(item[1], item[0], 681, 21, GOLD)
		_text(item[2], item[0] + 69, 681, 21)


func _title(words: String, y: int, size: int) -> void:
	var x := 640 - DISPLAY.get_string_size(words, 0, -1, size).x / 2
	var p := Vector2(x, y)
	draw_string_outline(DISPLAY, p + Vector2(0, 6), words, 0, -1, size, 12, Color("8c3726"))
	draw_string_outline(DISPLAY, p, words, 0, -1, size, 10, INK)
	draw_string(DISPLAY, p, words, 0, -1, size, CREAM)


func _pause_menu() -> void:
	_title("PAUSED", 149, 60)
	_plaque(Rect2(302, 187, 676, 309))
	_text("AUDIO", 640, 236, 26, GOLD, DISPLAY)
	_star(Vector2(546, 226), 10)
	_star(Vector2(734, 226), 10)
	for i in sliders.size():
		var y := 292 + i * 65
		_text(ROWS[i], 407, y, 25)
		_text("%d%%" % sliders[i].value, 886, y, 23, GOLD, ThemeDB.fallback_font)
	if touch.enabled:
		_text("Tap Reload on gold. Hit white for +1 damage.", 640, 472, 24)
		_button(touch.mute_box, "Unmute" if GulchSound.muted else "Mute")
		_button(touch.resume_box, "Resume")
		if touch.can_fullscreen:
			var full := touch.is_fullscreen(get_window())
			_button(TouchControls.FULLSCREEN, "Exit fullscreen" if full else "Fullscreen")
		return
	_text("M   Unmute" if GulchSound.muted else "M   Mute", 640, 473, 21, CREAM)
	_plaque(Rect2(505, 530, 270, 61))
	_text("ESC   Resume", 640, 569, 26, GOLD)
	_text("Tap R on gold for a quick reload. Hit white for +1 damage.", 640, 625, 20)
	_controls()


func _draw() -> void:
	_draw_game()
	if (
		touch.enabled
		and not touch.portrait
		and touch.can_fullscreen
		and touch.is_fullscreen(get_window())
	):
		_plaque(touch.exit_box)
		var center := touch.exit_box.get_center()
		for x in [-1, 1]:
			for y in [-1, 1]:
				var corner := center + Vector2(x, y) * 8
				draw_line(corner, corner + Vector2(x * 14, 0), GOLD, 5)
				draw_line(corner, corner + Vector2(0, y * 14), GOLD, 5)


func _draw_game() -> void:
	if touch.portrait:
		_rotate_prompt()
		return
	if game.at_stop() and not game.paused:
		_stop_menu()
		return
	_status()
	if game.hit_flash > 0:
		draw_rect(touch.area, Color(0.95, 0.08, 0.03, game.hit_flash))
	if game.paused or game.phase in [Gulch.Phase.WON, Gulch.Phase.LOST]:
		draw_rect(touch.area, Color("170d22a8"))
		if game.paused:
			_pause_menu()
			return
		var headline := "TRAIL CLEARED" if game.phase == Gulch.Phase.WON else "DUSTED"
		_title(headline, 311, 68)
		_text(
			"%d OUTLAWS    /    $%d    /    %ds" % [game.defeated, game.cash, game.elapsed],
			640,
			372,
			23,
			CREAM,
			ThemeDB.fallback_font
		)
		if touch.enabled:
			_button(TouchControls.RESTART, "Ride again")
		else:
			_plaque(Rect2(505, 411, 270, 61))
			_text("R   Ride again", 640, 450, 26, GOLD)
		return
	if game.phase == Gulch.Phase.READY:
		_title("COPPER GULCH", 238, 58)
		_plaque(Rect2(460, 263, 360, 48))
		_star(Vector2(490, 287), 11)
		_star(Vector2(790, 287), 11)
		if touch.enabled:
			_text("Move or fire to start", 640, 295, 24, GOLD)
			if touch.can_fullscreen and not touch.is_fullscreen(get_window()):
				_button(TouchControls.FULLSCREEN, "Fullscreen")
			draw_set_transform(touch.bottom_offset)
			_plaque(Rect2(286, 625, 596, 65))
			_text("Drag to move   •   Hold FIRE to shoot", 584, 667, 27)
			draw_set_transform(Vector2.ZERO)
		else:
			_text("Move or shoot to start", 640, 294, 22, GOLD)
			_controls()
	elif game.phase == Gulch.Phase.BREAK:
		_title("WAVE CLEARED", 225, 44)
		_plaque(Rect2(499, 250, 282, 48))
		_text("Wave 2 in %d" % ceili(game.break_timer), 640, 282, 23, GOLD, ThemeDB.fallback_font)
	elif game.phase == Gulch.Phase.FIGHT:
		draw_set_transform(touch.bottom_offset)
		_reload_meter()
		draw_set_transform(Vector2.ZERO)
	if touch.enabled:
		_touch_controls()
	else:
		_crosshair(get_viewport().get_mouse_position())


func _crosshair(p: Vector2) -> void:
	for width in [5, 2]:
		var color := INK if width == 5 else CREAM
		draw_arc(p, 12, 0, TAU, 24, color, width)
		for v in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(p + v * 7, p + v * 19, color, width)
	draw_circle(p, 3, INK)
	draw_circle(p, 1.5, Color.WHITE)


func _rotate_prompt() -> void:
	draw_rect(touch.area, Color("261725"))
	_title("COPPER GULCH", 166, 95)
	_plaque(Rect2(485, 256, 310, 175))
	draw_rect(Rect2(520, 277, 238, 132), INK)
	_star(Vector2(639, 343), 50)
	_text("Turn your device sideways", 640, 550, 62, CREAM)
	_text("to play in landscape", 640, 629, 53, GOLD)


func _disc(p: Vector2, radius: float, trim: Color, pressed := false) -> void:
	draw_circle(p, radius, Color("361524e3") if pressed else Color("29152890"))
	draw_arc(p, radius, 0, TAU, 64, INK, 9, true)
	draw_arc(p, radius, 0, TAU, 64, trim, 4, true)


func _touch_controls() -> void:
	var foe := game.nearest_foe()
	if foe:
		var target := foe.global_position - Vector2(0, 4)
		for i in 4:
			var a := PI * (i * 0.5 + 0.12)
			draw_arc(target, 43, a, a + 0.8, 10, INK, 8, true)
			draw_arc(target, 43, a, a + 0.8, 10, GOLD, 4, true)

	_plaque(touch.pause_box)
	for x in [25, 47]:
		draw_rect(Rect2(touch.pause_box.position + Vector2(x, 25), Vector2(12, 34)), GOLD)

	_disc(touch.stick, TouchControls.STICK_RADIUS, CREAM)
	for i in 4:
		var direction := Vector2.from_angle(i * PI / 2)
		var tip := touch.stick + direction * 91
		for side: int in [-1, 1]:
			var end := tip - direction * 13 + direction.orthogonal() * 13 * side
			draw_line(tip, end, CREAM, 6, true)
	var knob := touch.stick + touch.movement * TouchControls.STICK_TRAVEL
	_disc(knob, 46, BLUE, touch.stick_id != -1)
	_star(knob, 24)

	var held := touch.fire_id != -1
	_disc(touch.fire, TouchControls.FIRE_RADIUS, BLUE if held else GOLD, held)
	_crosshair(touch.fire - Vector2(0, 20))
	_text("FIRE", touch.fire.x, touch.fire.y + 40, 35, BLUE if held else CREAM)

	var ready := 1.0 - game.hero.recovery / game.hero.roll_cooldown
	_disc(touch.roll, TouchControls.ROLL_RADIUS, BLUE if ready >= 1 else TRIM)
	if ready < 1:
		draw_arc(touch.roll, TouchControls.ROLL_RADIUS, -PI / 2, TAU * ready - PI / 2, 48, BLUE, 5)
	_text("ROLL", touch.roll.x, touch.roll.y + 10, 29)
	_button(touch.reload_box, "RELOAD")


func _card_rect(slot: int) -> Rect2:
	var x := 132 + 348 * slot
	if game.phase == Gulch.Phase.SHOP:
		return Rect2(x, 194, 320, 302)
	return Rect2(x, 226, 320, 238)


func _unhandled_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		get_viewport().set_input_as_handled()
		if not touch.portrait:
			_touch_pressed(event)
		return
	if not game.at_stop() or game.paused or not event is InputEventMouseButton:
		return
	if event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	get_viewport().set_input_as_handled()
	_select_at(event.position, event.double_click)


func _touch_pressed(event: InputEventScreenTouch) -> void:
	var point := event.position
	var full := touch.is_fullscreen(get_window())
	var ready := game.phase == Gulch.Phase.READY and not full
	if touch.can_fullscreen and full and touch.exit_box.has_point(point):
		touch.fullscreen_id = event.index
		touch.fullscreen_press = touch.exit_box
		return
	if (
		touch.can_fullscreen
		and (ready or game.paused)
		and TouchControls.FULLSCREEN.has_point(point)
	):
		touch.fullscreen_id = event.index
		touch.fullscreen_press = TouchControls.FULLSCREEN
	elif game.paused:
		if touch.resume_box.has_point(point):
			game.press_action(&"toggle_pause")
		elif touch.mute_box.has_point(point):
			game.press_action(&"toggle_audio")
	elif game.at_stop():
		_select_at(point, event.double_tap or Time.get_ticks_msec() - shop_opened_at < 350)
	elif game.phase in [Gulch.Phase.LOST, Gulch.Phase.WON]:
		if TouchControls.RESTART.has_point(point):
			game.press_action(&"restart")
	else:
		game.press_action(touch.press(event.index, point))


func _select_at(cursor: Vector2, repeated: bool) -> void:
	# The shop opens under the pointer. A double tap on a free pick must not spend cash.
	for i in 3:
		if _card_rect(i).has_point(cursor):
			if game.phase == Gulch.Phase.SHOP and repeated:
				return
			if game.phase == Gulch.Phase.PICK:
				shop_opened_at = Time.get_ticks_msec()
			game.select_card(i)
			return
	var next := TOUCH_NEXT if touch.enabled else NEXT_BUTTON
	if game.phase == Gulch.Phase.SHOP and next.has_point(cursor):
		game.ride_on()


func _stop_menu() -> void:
	var shop := game.phase == Gulch.Phase.SHOP
	draw_rect(touch.area, Color("170e20c9"))
	_status()
	_title("GENERAL STORE" if shop else "ROOM CLEARED", 110, 46)
	if shop:
		var equipped: String = Upgrades.TITLES[game.upgrades.selected]
		_text(equipped + " equipped", 640, 160, 25, BLUE)
	else:
		var prompt := (
			"Tap a card for a free upgrade"
			if touch.enabled
			else "Click a card to choose one free upgrade"
		)
		_text(prompt, 640, 160, 25)
	for i in 3:
		_card(i, shop)
	if not shop:
		_text("The general store opens after your choice", 640, 550, 22)
		return
	_text("No purchase required", 450, 577, 22)
	if touch.enabled:
		_button(TOUCH_NEXT, "Ride on")
	else:
		_button(NEXT_BUTTON, "Enter    Ride on")
	_text("Next stop   " + Gulch.ROOMS[game.room + 1], 640, 660, 23, CREAM)


func _button(box: Rect2, caption: String) -> void:
	var hover := not touch.enabled and box.has_point(get_viewport().get_mouse_position())
	_plaque(box)
	if hover:
		draw_rect(box.grow(-2), BLUE, false, 3)
	_text(caption, box.get_center().x, box.get_center().y + 9, 27, BLUE if hover else GOLD)


func _card(slot: int, shop: bool) -> void:
	var deck := game.upgrades
	var item := deck.stock[slot] if shop else deck.choices[slot]
	var box := _card_rect(slot)
	var x := box.get_center().x
	var status := deck.unavailable(item, game.hero, game.cash) if shop else ""
	var hover := (
		not touch.enabled
		and status.is_empty()
		and box.has_point(get_viewport().get_mouse_position())
	)
	var highlight := hover or status == "Sold"
	if hover:
		box.position.y -= 6
	var y := box.position.y
	_plaque(box)
	if highlight:
		draw_rect(box.grow(-2), BLUE, false, 3)
	draw_circle(Vector2(x, y + 74), 54, INK)
	draw_arc(Vector2(x, y + 74), 53, 0, TAU, 48, TRIM, 2)
	Badges.paint(self, item, Vector2(x, y + 74), 6)
	_text(Upgrades.TITLES[item], x, y + 167, 28, CREAM, DISPLAY)
	_text(Upgrades.DETAILS[item], x, y + 204, 20, CREAM, ThemeDB.fallback_font)
	if not shop:
		return
	draw_rect(Rect2(x - 125, y + 222, 250, 2), TRIM)
	var label := "Buy   $%d" % Upgrades.PRICES[item] if status.is_empty() else status
	_text(label, x, y + 267, 22, BLUE if highlight else GOLD, ThemeDB.fallback_font)
