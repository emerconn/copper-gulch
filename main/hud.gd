extends Node2D

const DISPLAY := preload("res://assets/fonts/Rye-Regular.ttf")
const PIXEL := preload("res://assets/fonts/PixelifySans.ttf")
const INK := Color("2d1926")
const LEATHER := Color("482531")
const CREAM := Color("fff1c0")
const GOLD := Color("ffbf50")
const BLUE := Color("64ffdf")
const TRIM := Color("cd7f3d")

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
		_heart(Vector2(53 + 38 * i, 37), i < game.hero.hp)
	_text("ROLL", 64, 84, 18)
	draw_rect(Rect2(95, 70, 122, 15), INK)
	var ready := 1.0 - game.hero.recovery / Gunhand.RECOVERY
	draw_rect(Rect2(98, 73, roundf(116 * ready), 9), BLUE if ready >= 1 else TRIM)

	_plaque(Rect2(1011, 18, 249, 62))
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
	_status()
	if game.hit_flash > 0:
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.95, 0.08, 0.03, game.hit_flash))
	if game.paused or game.phase in [Gulch.Phase.WON, Gulch.Phase.LOST]:
		draw_rect(Rect2(0, 0, 1280, 720), Color("170d22a8"))
		if game.paused:
			_pause_menu()
			return
		var headline := "GULCH CLEARED" if game.phase == Gulch.Phase.WON else "DUSTED"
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
