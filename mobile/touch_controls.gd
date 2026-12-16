class_name TouchControls
extends RefCounted
## Positions and touch events use the same centered, 1280 × 720 arena coordinates.

const STAGE := Vector2(1280, 720)
const STICK_RADIUS := 105.0
const STICK_TRAVEL := 68.0
const DEAD_ZONE := 10.0
const FIRE_RADIUS := 84.0
const ROLL_RADIUS := 60.0
const FULLSCREEN := Rect2(490, 525, 300, 88)
const RESTART := Rect2(477, 410, 326, 90)

var enabled := false
var portrait := false
var can_fullscreen := false
var area := Rect2(Vector2.ZERO, STAGE)
var stick: Vector2
var fire: Vector2
var roll: Vector2
var reload_box: Rect2
var pause_box: Rect2
var resume_box: Rect2
var mute_box: Rect2
var bottom_offset: Vector2
var movement := Vector2.ZERO
var stick_id := -1
var fire_id := -1
var fullscreen_id := -1


func prefers_touch() -> bool:
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return true
	if OS.has_feature("web"):
		# A desktop with a secondary touchscreen should still start with mouse controls.
		var browser := JavaScriptBridge.get_interface("window")
		return browser.matchMedia("(pointer: coarse) and (hover: none)").matches
	return false


func configure(window: Window, active: bool) -> void:
	enabled = active
	if active and OS.has_feature("web"):
		var document := JavaScriptBridge.get_interface("document")
		can_fullscreen = document.fullscreenEnabled or document.webkitFullscreenEnabled
	mute_box = Rect2(213 if can_fullscreen else 371, 525, 250, 88)
	resume_box = Rect2(817 if can_fullscreen else 659, 525, 250, 88)
	window.content_scale_aspect = (
		Window.CONTENT_SCALE_ASPECT_EXPAND if active else Window.CONTENT_SCALE_ASPECT_KEEP
	)
	resize(window)


func resize(window: Window) -> void:
	reset()
	var margin := (window.get_visible_rect().size - STAGE) * 0.5 if enabled else Vector2.ZERO
	window.global_canvas_transform = Transform2D(0, margin)
	area = Rect2(-margin, STAGE + 2 * margin)
	portrait = area.size.y > area.size.x
	pause_box = Rect2(780, area.position.y + 15, 84, 84)
	# Center the hints and meter between the thumbs, up to the center of the screen.
	bottom_offset = Vector2(minf(margin.x, 56), margin.y)
	stick = Vector2(area.position.x + 155, area.end.y - 165)
	fire = area.end - Vector2(145, 163)
	roll = area.end - Vector2(118, 328)
	reload_box = Rect2(area.end - Vector2(380, 145), Vector2(138, 94))


func reset() -> void:
	stick_id = -1
	fire_id = -1
	fullscreen_id = -1
	movement = Vector2.ZERO


func press(id: int, point: Vector2) -> StringName:
	if pause_box.grow(9).has_point(point):
		return &"toggle_pause"
	if point.distance_to(roll) <= ROLL_RADIUS + 10:
		return &"roll"
	if reload_box.grow(8).has_point(point):
		return &"reload"
	if fire_id == -1 and point.distance_to(fire) <= FIRE_RADIUS + 10:
		fire_id = id
		return &"fire"
	if stick_id == -1 and point.distance_to(stick) <= STICK_RADIUS + 30:
		stick_id = id
		drag(id, point)
	return &""


func drag(id: int, point: Vector2) -> void:
	if id == stick_id:
		var offset := point - stick
		var strength := inverse_lerp(DEAD_ZONE, STICK_TRAVEL, offset.length())
		movement = offset.normalized() * clampf(strength, 0, 1)


func release(event: InputEventScreenTouch, window: Window) -> void:
	if event.index == stick_id:
		stick_id = -1
		movement = Vector2.ZERO
	if event.index == fire_id:
		fire_id = -1
	if event.index == fullscreen_id:
		fullscreen_id = -1
		# Browsers grant user activation on touch end.
		if not event.canceled and FULLSCREEN.has_point(event.position):
			var full := window.mode == Window.MODE_FULLSCREEN
			window.mode = Window.MODE_WINDOWED if full else Window.MODE_FULLSCREEN
