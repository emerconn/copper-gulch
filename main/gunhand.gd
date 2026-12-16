class_name Gunhand
extends Node2D
## One position represents the center of the character, including for hit detection.

enum Role { COWBOY, BRAWLER, BANDIT }

const ROLL_TIME := 0.32
const RECOVERY := 2.0
const STRIKE_RADIUS := 65.0
const INK := Color("281628")
const HATS := [
	[Color("fff6c5"), Color("ffdc88"), Color("b26232")],
	[Color("bc5938"), Color("773033"), Color("462039")],
	[Color("786398"), Color("443450"), Color("281b32")]
]
const CLOTH := [
	[Color("72fff1"), Color("10bcb8"), Color("135371")],
	[Color("ff934e"), Color("ee3330"), Color("9c1636")],
	[Color("ff9bcd"), Color("bb4485"), Color("652356")]
]

var roll_cooldown := RECOVERY
var damage := 1
var speed_scale := 1.0
var fire_scale := 1.0
var gun: SixShooter
var hit_protection := 1.05
var role: Role
var hp: int
var max_hp: int
var aim := Vector2.RIGHT
var roll_dir := Vector2.ZERO
var roll_left := 0.0
var recovery := 0.0
var immunity := 0.0
var flash := 0.0
var cooldown := 0.0
var windup := 0.0
var recoil := 0.0
var stride := 0.0
var walking := false
var idle := 0.0
var knock := Vector2.ZERO


func _init(kind: Role, point: Vector2) -> void:
	role = kind
	if role == Role.COWBOY:
		gun = SixShooter.new()
	position = point
	max_hp = [5, 2, 3][kind]
	hp = max_hp
	idle = point.x
	cooldown = 0.0 if kind == Role.COWBOY else randf_range(0.5, 1.2)


func tick(delta: float) -> void:
	forward_animation(delta)
	flash = maxf(0, flash - delta)
	immunity = maxf(0, immunity - delta)
	cooldown = maxf(0, cooldown - delta)
	recovery = maxf(0, recovery - delta)
	recoil = maxf(0, recoil - delta)
	roll_left = maxf(0, roll_left - delta)


func forward_animation(delta: float) -> void:
	idle += delta * 3
	if walking:
		stride += delta * (19 if role == Role.COWBOY else 11)
	queue_redraw()


func move_actor(velocity: Vector2, delta: float, bounds: Rect2) -> void:
	walking = velocity.length_squared() > 1.0
	position += (velocity + knock) * delta
	position = position.clamp(bounds.position, bounds.end)
	knock = knock.move_toward(Vector2.ZERO, 1350.0 * delta)


func begin_roll(direction: Vector2) -> void:
	roll_dir = aim if direction.is_zero_approx() else direction.normalized()
	roll_left = ROLL_TIME
	recovery = roll_cooldown


func charge_time() -> float:
	return 0.75 if role == Role.BANDIT else 0.38


func _bob() -> float:
	return roundf(sin(idle)) if not walking else -roundf(abs(sin(stride)) * 4)


func _hand_pose() -> Transform2D:
	var offset := Vector2(0, _bob() + 4) + aim * (18 - recoil * 60)
	return Transform2D(aim.angle(), Vector2(3, 3 if aim.x >= 0 else -3), 0, offset)


func shot_origin() -> Vector2:
	# The barrel ends at sprite column 9, halfway between rows -2 and 1.
	return position + _hand_pose() * Vector2(9, -0.5)


func _draw() -> void:
	var facing := -1 if aim.x < 0.0 else 1
	var bob := _bob()
	draw_set_transform(Vector2(6, 27), 0, Vector2(1.0, 0.36))
	draw_circle(Vector2.ZERO, 30, Color("51223765"))
	draw_circle(Vector2(-5, 0), 20, Color("36132870"))
	draw_set_transform(Vector2.ZERO)
	if role == Role.COWBOY:
		draw_set_transform(Vector2(0, 25), 0, Vector2(1, 0.37))
		draw_arc(Vector2.ZERO, 34, 0, TAU, 48, Color("133442"), 7)
		draw_arc(Vector2.ZERO, 34, 0, TAU, 48, Color("55fff4"), 4)
		draw_set_transform(Vector2.ZERO)
	if immunity > 0 and fmod(immunity, 0.14) < 0.045:
		return

	var turn := 0.0
	if roll_left > 0:
		var t := 1.0 - roll_left / ROLL_TIME
		turn = TAU * t * (-1 if roll_dir.x < 0 else 1)
		bob = -sin(t * PI) * 14
	var center := Vector2(0, bob)
	var scale_px := 3.1 if role == Role.COWBOY else 2.85
	draw_set_transform(center, turn, Vector2(facing, 1) * scale_px)
	_body()
	_hat()
	if role != Role.BRAWLER and roll_left <= 0.0:
		_hand()
	draw_set_transform(Vector2.ZERO)
	if role != Role.COWBOY and hp < max_hp:
		draw_rect(Rect2(-18, -47, 36, 7), INK)
		draw_rect(Rect2(-16, -45, 32.0 * hp / max_hp, 3), Color("ff5950"))


func _block(x: int, y: int, w: int, h: int, tint: Color) -> void:
	draw_rect(Rect2(x, y, w, h), Color("fffad8") if flash > 0 else tint)


func _body() -> void:
	var band: Array = CLOTH[role]
	var step := roundi(sin(stride) * 2) if walking else 0
	for side in [-1, 1]:
		var x: int = side * 3 - 2
		var y: int = 5 + mini(0, side * step)
		_block(x, y, 5, 5, INK)
		_block(x + 1, y + 1, 3, 2, Color("485070"))
		_block(x + 2, y + 3, 2, 1, Color("a45430"))
	# Duster, cuffs, belt and buckle.
	_block(-6, 0, 12, 7, INK)
	_block(-7, 2, 3, 6, INK)
	_block(-6, 2, 2, 5, band[2])
	_block(-5, 1, 10, 4, band[1])
	_block(-4, 3, 8, 2, band[2])
	_block(0, 4, 3, 2, Color("f69c31"))
	_block(0, 4, 2, 1, Color("fff499"))
	_block(-7, 0, 4, 5, INK)
	_block(-6, 1, 2, 2, band[0])
	_block(-6, 3, 2, 1, Color("e07839"))
	if role == Role.BRAWLER:
		var fist := -3 if windup > 0 else 1
		_block(4, fist, 5, 5, INK)
		_block(5, fist + 1, 3, 3, Color("9f422a"))
		_block(5, fist + 1, 3, 1, Color("ffbf63"))
	# Face, eyes and scarf.
	_block(-6, -6, 13, 8, INK)
	_block(-3, -5, 9, 4, Color("b86339"))
	_block(-2, -4, 8, 3, Color("ffb966"))
	_block(-1, -4, 2, 3, INK)
	_block(4, -4, 1, 3, INK)
	_block(-4, -1, 10, 2, band[1])
	_block(-3, -1, 5, 1, band[0])
	_block(-2, 1, 6, 1, band[1])
	_block(0, 2, 3, 1, band[0])
	_block(-9, 0, 4, 2, INK)
	_block(-8, 0, 3, 1, band[1])


func _hat() -> void:
	var hat: Array = HATS[role]
	_block(-6, -12, 11, 7, INK)
	_block(-5, -13, 9, 2, INK)
	_block(-5, -11, 9, 4, hat[1])
	_block(-4, -12, 7, 1, hat[0])
	_block(-5, -11, 2, 3, hat[0])
	_block(2, -11, 2, 3, hat[2])
	_block(-5, -8, 10, 2, INK)
	_block(-4, -8, 8, 1, Color("af4831"))
	_block(-10, -8, 4, 3, INK)
	_block(5, -8, 5, 3, INK)
	_block(-9, -7, 18, 3, INK)
	_block(-7, -5, 14, 2, INK)
	_block(-9, -7, 2, 1, hat[0])
	_block(6, -7, 3, 1, hat[0])
	_block(-8, -6, 16, 1, hat[0])
	_block(-6, -5, 13, 1, hat[2])
	_block(-1, -8, 2, 2, Color("ffb735"))
	_block(-1, -8, 1, 1, Color("fff795"))


func _hand() -> void:
	draw_set_transform_matrix(_hand_pose())
	_block(0, -2, 9, 3, INK)
	_block(1, -3, 4, 5, INK)
	_block(0, 0, 3, 4, INK)
	_block(2, -2, 3, 3, Color("73839c"))
	_block(2, -2, 2, 1, Color("dbe9fb"))
	_block(5, -1, 3, 1, Color("bcc8d6"))
	_block(0, 1, 2, 2, Color("f99e4a"))
	if recoil > 0.045:
		_block(9, -2, 6, 3, Color("ff851b"))
		_block(10, -4, 2, 7, Color("ffcf46"))
		_block(9, -1, 7, 1, Color.WHITE)
