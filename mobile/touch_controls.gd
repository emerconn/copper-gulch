class_name TouchControls
extends RefCounted
## Positions and touch events use the same centered, 1280 × 720 arena coordinates.

const STAGE := Vector2(1280, 720)
const STICK_RADIUS := 105.0
const STICK_TRAVEL := 68.0
const DEAD_ZONE := 10.0
const FIRE_RADIUS := 84.0
const ROLL_RADIUS := 60.0
const FULLSCREEN := Rect2(490, 500, 300, 88)
const RESTART := Rect2(477, 410, 326, 90)

var mobile := _is_mobile()
var enabled := false
var portrait := false
var can_fullscreen := false
var safari_fullscreen: JavaScriptObject
var exit_box: Rect2
var fullscreen_press: Rect2
var area := Rect2(Vector2.ZERO, STAGE)
var left_status := Vector2.ZERO
var right_status := Vector2.ZERO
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


func _is_mobile() -> bool:
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return true
	if not OS.has_feature("web"):
		return false
	# iPadOS can identify as a Mac, including in Home Screen apps.
	var browser := JavaScriptBridge.get_interface("window")
	return (
		browser.navigator.maxTouchPoints > 0
		and (
			browser.navigator.standalone != null
			or browser.matchMedia("(display-mode: standalone)").matches
		)
	)


func prefers_touch() -> bool:
	if mobile:
		return true
	if OS.has_feature("web"):
		# A desktop with a secondary touchscreen should still start with mouse controls.
		var browser := JavaScriptBridge.get_interface("window")
		return browser.matchMedia("(pointer: coarse) and (hover: none)").matches
	return false


func configure(window: Window, active: bool) -> void:
	enabled = active
	if active and OS.has_feature("web"):
		var browser := JavaScriptBridge.get_interface("window")
		var document: JavaScriptObject = browser.document
		var standalone: bool = (
			browser.navigator.standalone or browser.matchMedia("(display-mode: standalone)").matches
		)
		can_fullscreen = (
			not standalone and (document.fullscreenEnabled or document.webkitFullscreenEnabled)
		)
		if OS.has_feature("web_ios") and not standalone and not can_fullscreen:
			safari_fullscreen = browser.gulchFullscreen
			can_fullscreen = safari_fullscreen != null
	mute_box = Rect2(213 if can_fullscreen else 371, 500, 250, 88)
	resume_box = Rect2(817 if can_fullscreen else 659, 500, 250, 88)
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
	_layout(_web_insets() if enabled and OS.has_feature("web") else Vector4.ZERO)


func _web_insets() -> Vector4:
	# CSS pixels and Godot canvas coordinates differ with device density and stretch.
	var browser := JavaScriptBridge.get_interface("window")
	var style: JavaScriptObject = browser.getComputedStyle(browser.document.documentElement)
	var insets := Vector4(
		String(style.getPropertyValue("--safe-left")).to_float(),
		String(style.getPropertyValue("--safe-top")).to_float(),
		String(style.getPropertyValue("--safe-right")).to_float(),
		String(style.getPropertyValue("--safe-bottom")).to_float()
	)
	return insets * (area.size.x / maxf(1, browser.innerWidth))


func _layout(insets: Vector4) -> void:
	# The side cutout is at mid-height. Use the corners for the status panels
	# and lower controls, keeping a smaller margin for the screen's curve.
	var top := area.position.y + maxf(0, insets.y - 12)
	left_status = Vector2(area.position.x + maxf(0, insets.x * 0.5 - 20), top)
	right_status = Vector2(area.end.x - STAGE.x - maxf(0, insets.z * 0.5 - 20), top)
	pause_box = Rect2(right_status + Vector2(780, 15), Vector2(84, 84))
	exit_box = Rect2(right_status + Vector2(1180, 115), Vector2(80, 80))
	stick = Vector2(area.position.x + maxf(136, insets.x + 24), area.end.y - 165)
	fire = Vector2(area.end.x - maxf(118, insets.z + 10), area.end.y - 163)
	# Roll sits beside the cutout, so keep its label inside the safe area.
	roll = Vector2(area.end.x - maxf(96, insets.z + 40), area.end.y - 328)
	reload_box = Rect2(fire + Vector2(-235, 18), Vector2(138, 94))
	# Center the hints and meter between the thumbs, up to the center of the screen.
	var bottom := area.end.y - maxf(0, insets.w - 12)
	bottom_offset = Vector2(minf(area.end.x - STAGE.x, 56), bottom - STAGE.y)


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


func is_fullscreen(window: Window) -> bool:
	if safari_fullscreen != null:
		return safari_fullscreen.active
	return window.mode == Window.MODE_FULLSCREEN


func release(event: InputEventScreenTouch, window: Window) -> void:
	if event.index == stick_id:
		stick_id = -1
		movement = Vector2.ZERO
	if event.index == fire_id:
		fire_id = -1
	if event.index == fullscreen_id:
		fullscreen_id = -1
		# Browsers grant user activation on touch end.
		if event.canceled or not fullscreen_press.has_point(event.position):
			return
		var full := is_fullscreen(window)
		if safari_fullscreen == null:
			window.mode = Window.MODE_WINDOWED if full else Window.MODE_FULLSCREEN
		elif full:
			safari_fullscreen.exit()
		else:
			safari_fullscreen.enter()
