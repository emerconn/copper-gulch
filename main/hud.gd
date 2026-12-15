extends Node2D

const DISPLAY := preload("res://assets/fonts/Rye-Regular.ttf")
const PIXEL := preload("res://assets/fonts/PixelifySans.ttf")
const INK := Color("2d1926")
const LEATHER := Color("482531")
const CREAM := Color("fff1c0")
const GOLD := Color("ffbf50")
const BLUE := Color("64ffdf")
const TRIM := Color("cd7f3d")

const SHOP_BUTTON := Rect2(287, 535, 323, 67)
const NEXT_BUTTON := Rect2(650, 535, 343, 67)
const ROWS := ["Main", "Music", "Effects"]
var sliders: Array[HSlider] = []

@onready var mixer: GulchSound = $"../../Sound"
@onready var game: Gulch = $"../.."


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
	_plaque(Rect2(20, 18, 218, 83))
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
	_text("M   Unmute" if GulchSound.muted else "M   Mute", 640, 473, 21, CREAM)
	_plaque(Rect2(505, 530, 270, 61))
	_text("ESC   Resume", 640, 569, 26, GOLD)
	_controls()


func _draw() -> void:
	if game.at_stop() and not game.paused:
		_stop_menu()
		return
	_status()
	if game.hit_flash > 0:
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.95, 0.08, 0.03, game.hit_flash))
	if game.paused or game.phase in [Gulch.Phase.WON, Gulch.Phase.LOST]:
		draw_rect(Rect2(0, 0, 1280, 720), Color("170d22a8"))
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
		_plaque(Rect2(505, 411, 270, 61))
		_text("R   Ride again", 640, 450, 26, GOLD)
		return
	if game.phase == Gulch.Phase.READY:
		_title("COPPER GULCH", 238, 58)
		_plaque(Rect2(460, 263, 360, 48))
		_star(Vector2(490, 287), 11)
		_star(Vector2(790, 287), 11)
		_text("Move or shoot to start", 640, 294, 22, GOLD)
		_controls()
	elif game.phase == Gulch.Phase.BREAK:
		_title("WAVE CLEARED", 225, 44)
		_plaque(Rect2(499, 250, 282, 48))
		_text("Wave 2 in %d" % ceili(game.break_timer), 640, 282, 23, GOLD, ThemeDB.fallback_font)
	_crosshair(get_viewport().get_mouse_position())


func _crosshair(p: Vector2) -> void:
	for width in [5, 2]:
		var color := INK if width == 5 else CREAM
		draw_arc(p, 12, 0, TAU, 24, color, width)
		for v in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(p + v * 7, p + v * 19, color, width)
	draw_circle(p, 3, INK)
	draw_circle(p, 1.5, Color.WHITE)


func _card_rect(slot: int) -> Rect2:
	return Rect2(132 + 348 * slot, 194, 320, 302)


func _unhandled_input(event: InputEvent) -> void:
	if not game.at_stop() or game.paused or not event.is_action_pressed("fire"):
		return
	get_viewport().set_input_as_handled()
	var cursor := get_viewport().get_mouse_position()
	if event is InputEventMouseButton:
		cursor = event.position
	for i in 3:
		if _card_rect(i).has_point(cursor):
			game.select_card(i)
			return
	if SHOP_BUTTON.has_point(cursor):
		game.visit_shop()
	elif NEXT_BUTTON.has_point(cursor):
		game.ride_on()


func _stop_menu() -> void:
	var deck := game.upgrades
	var shop := game.phase == Gulch.Phase.SHOP
	draw_rect(Rect2(0, 0, 1280, 720), Color("170e20c9"))
	_status()
	_title("GENERAL STORE" if shop else "ROOM CLEARED", 110, 51)
	var prompt := "Pick one free upgrade for this run"
	if shop:
		prompt = "Spend your cash or save it for the trail"
	elif deck.selected >= 0:
		prompt = Upgrades.TITLES[deck.selected] + " equipped"
	_text(prompt, 640, 160, 25, BLUE if deck.selected >= 0 else CREAM)
	for i in 3:
		_card(i, shop)
	if deck.selected < 0:
		_text("Click a card or press 1, 2 or 3", 640, 570, 23, CREAM, ThemeDB.fallback_font)
		return
	if not shop:
		_button(SHOP_BUTTON, "B    Visit shop")
	else:
		_text("No purchase required", 450, 577, 22)
	_button(NEXT_BUTTON, "Enter    Ride on")
	_text("Next stop   " + Gulch.ROOMS[game.room + 1], 640, 660, 23, CREAM)


func _button(box: Rect2, caption: String) -> void:
	var hover := box.has_point(get_viewport().get_mouse_position())
	_plaque(box)
	if hover:
		draw_rect(box.grow(-2), BLUE, false, 3)
	_text(caption, box.get_center().x, box.get_center().y + 9, 27, BLUE if hover else GOLD)


func _card(slot: int, shop: bool) -> void:
	var deck := game.upgrades
	var item := deck.stock[slot] if shop else deck.choices[slot]
	var box := _card_rect(slot)
	var x := box.get_center().x
	var status := ""
	if shop:
		status = deck.unavailable(item, game.hero, game.cash)
	elif deck.selected >= 0:
		status = "Equipped" if deck.selected == item else "Passed"
	var hover := status.is_empty() and box.has_point(get_viewport().get_mouse_position())
	var highlight := hover or status in ["Equipped", "Sold"]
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
	draw_rect(Rect2(x - 125, y + 222, 250, 2), TRIM)
	var label := "Free" if not shop else "Buy   $%d" % Upgrades.PRICES[item]
	if status.is_empty():
		label = "%d     %s" % [slot + 1, label]
	else:
		label = status
	_text(label, x, y + 267, 22, BLUE if highlight else GOLD, ThemeDB.fallback_font)
	if status == "Passed":
		draw_rect(box.grow(-5), Color("20152586"))
