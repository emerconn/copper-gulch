class_name Gulch
extends Node2D

signal pause_changed(value: bool)

enum Phase { READY, FIGHT, SWEEP, BREAK, PICK, SHOP, WON, LOST }

const BACKDROPS := [
	preload("res://assets/gulch.png"),
	preload("res://assets/mine.png"),
	preload("res://assets/depot.png")
]
const ROOMS := ["Copper Gulch", "Cinder Mine", "Sundown Depot"]
const BOUNDS := Rect2(136, 190, 1008, 436)
const START := Vector2(640, 410)
const WALK := 260.0
const FIRE_DELAY := 0.22
const ACTIONS := [
	&"toggle_audio", &"restart", &"toggle_pause", &"ride_on", &"roll", &"reload", &"fire"
]
const GATES := [
	Vector2(145, 215),
	Vector2(1135, 590),
	Vector2(900, 200),
	Vector2(370, 611),
	Vector2(1135, 240),
	Vector2(145, 575),
	Vector2(650, 200),
	Vector2(880, 611)
]
# Each pair is [brawlers, ranged bandits]. The first group is visible before play.
const WAVES := [[[2, 1], [2, 0], [1, 1], [2, 1]], [[2, 2], [3, 1], [2, 1], [2, 2]]]


class Shot:
	var origin: Vector2
	var point: Vector2
	var velocity: Vector2
	var hostile: bool
	var damage: int

	func _init(start: Vector2, direction: Vector2, enemy: bool, power := 1) -> void:
		hostile = enemy
		damage = power
		origin = start
		point = start
		velocity = direction * (320.0 if enemy else 1120.0)


var phase := Phase.READY
var paused := false
var focused := true
var room := 0
var upgrades := Upgrades.new()
var wave := 0
var group := 0
var group_timer := 0.0
var break_timer := 0.0
var gate := 0
var hero: Gunhand
var gun: SixShooter:
	get:
		return hero.gun
var foes: Array[Gunhand] = []
var shots: Array[Shot] = []
var coins: Array[Vector2] = []
var cash := 0
var defeated := 0
var elapsed := 0.0
var shake := 0.0
var hit_flash := 0.0
var fire_buffer := 0.0
var roll_queued := false
var wait_for_release := false
var touch := TouchControls.new()

@onready var actors: Node2D = $Actors
@onready var fx: DustEffects = $Effects
@onready var sound: GulchSound = $Sound


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	touch.configure(get_window(), touch.prefers_touch())
	sound.sync_music(not touch.portrait)
	get_window().size_changed.connect(_resize)
	hero = _create(Gunhand.Role.COWBOY, START)
	gun.reloaded.connect(sound.play.bind("reload"))
	_spawn_group()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _resize() -> void:
	touch.resize(get_window())
	sound.sync_music(focused and not touch.portrait)
	if phase == Phase.READY:
		fire_buffer = 0
		roll_queued = false
	if touch.portrait and phase in [Phase.FIGHT, Phase.SWEEP, Phase.BREAK]:
		_pause(true)
	queue_redraw()


func _notification(what: int) -> void:
	if (
		is_node_ready()
		and what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_IN]
	):
		focused = what == NOTIFICATION_APPLICATION_FOCUS_IN
		sound.sync_music(focused and not touch.portrait)
	if (
		what == NOTIFICATION_APPLICATION_FOCUS_OUT
		and phase in [Phase.FIGHT, Phase.SWEEP, Phase.BREAK]
	):
		_pause(true)


func _pause(value: bool) -> void:
	paused = value
	pause_changed.emit(value)
	touch.reset()
	fire_buffer = 0
	roll_queued = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused or at_stop() else Input.MOUSE_MODE_HIDDEN


func _input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		if event.pressed and not touch.enabled:
			touch.configure(get_window(), true)
		if not event.pressed or event.canceled:
			touch.release(event, get_window())
	elif event is InputEventScreenDrag:
		touch.drag(event.index, event.position)
	elif (
		touch.enabled
		and (event is InputEventKey or event is InputEventMouseButton)
		and event.is_pressed()
	):
		# iOS can deliver a compatibility click while opening a Home Screen app.
		# Consume it before the same event can switch modes and fire.
		if touch.mobile:
			get_viewport().set_input_as_handled()
		else:
			touch.configure(get_window(), false)


func _unhandled_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	for action in ACTIONS:
		if event.is_action_pressed(action):
			press_action(action)


func press_action(action: StringName) -> void:
	if touch.needs_fullscreen():
		return
	if action == &"toggle_audio":
		sound.toggle_mute()
	if phase in [Phase.LOST, Phase.WON]:
		if action == &"restart":
			get_tree().reload_current_scene()
		return
	if action == &"toggle_pause":
		_pause(not paused)
	if paused:
		return
	if at_stop():
		if action == &"ride_on":
			ride_on()
		return
	if action == &"roll":
		roll_queued = true
	if phase == Phase.FIGHT and action == &"reload":
		gun.press_reload()
	if action == &"fire":
		fire_buffer = 0.11


func nearest_foe() -> Gunhand:
	var target: Gunhand
	var closest := INF
	for foe in foes:
		var distance := hero.position.distance_squared_to(foe.position)
		if distance < closest:
			closest = distance
			target = foe
	return target


func _physics_process(delta: float) -> void:
	if touch.portrait:
		return
	if touch.needs_fullscreen():
		# Safari can reveal its toolbar without rotating or taking focus.
		if not paused and phase in [Phase.FIGHT, Phase.SWEEP, Phase.BREAK]:
			_pause(true)
		return
	if touch.enabled:
		var target := nearest_foe()
		var aim := target.position if target else hero.position
		var firing := target != null and (touch.fire_id != -1 or fire_buffer > 0)
		advance(delta, touch.movement, aim, firing, roll_queued)
	else:
		var movement := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if not Input.is_action_pressed("fire"):
			wait_for_release = false
		var shooting := (
			(Input.is_action_pressed("fire") or fire_buffer > 0) and not wait_for_release
		)
		advance(delta, movement, get_viewport().get_mouse_position(), shooting, roll_queued)
	roll_queued = false
	fire_buffer = maxf(fire_buffer - delta, 0)


func advance(delta: float, movement: Vector2, cursor: Vector2, firing: bool, roll: bool) -> void:
	if paused:
		return
	fx.tick(delta)
	queue_redraw()
	shake = move_toward(shake, 0, 42 * delta)
	position = Vector2.from_angle(randf() * TAU) * shake
	hit_flash = move_toward(hit_flash, 0, delta * 2.5)
	if at_stop() or phase in [Phase.WON, Phase.LOST]:
		return
	if cursor.distance_squared_to(hero.position) > 1:
		hero.aim = hero.position.direction_to(cursor)
	if phase == Phase.READY:
		if movement.is_zero_approx() and not firing and not roll:
			for actor in [hero] + foes:
				actor.forward_animation(delta)
			return
		phase = Phase.FIGHT
		sound.set_combat(true)

	_move_player(delta, movement, firing, roll)
	_collect(delta)
	if phase == Phase.SWEEP:
		if coins.is_empty():
			if wave == WAVES.size() - 1:
				_clear_room()
			else:
				phase = Phase.BREAK
				break_timer = 2.4
				sound.play("clear")
		return
	if phase == Phase.BREAK:
		break_timer -= delta
		if break_timer <= 0:
			wave += 1
			group = 0
			phase = Phase.FIGHT
			_spawn_group()
		return

	elapsed += delta
	for foe in foes:
		_update_foe(foe, delta)
	_move_shots(delta)
	if hero.hp <= 0:
		_finish(false)
		return
	if group < WAVES[wave].size():
		group_timer -= delta
		if group_timer <= 0 or foes.is_empty():
			_spawn_group()
	elif foes.is_empty():
		shots.clear()
		gun.refill()
		phase = Phase.SWEEP


func at_stop() -> bool:
	return phase in [Phase.PICK, Phase.SHOP]


func _clear_room() -> void:
	if room == ROOMS.size() - 1:
		_finish(true)
		return
	phase = Phase.PICK
	touch.reset()
	upgrades.deal()
	fire_buffer = 0
	sound.play("clear")
	sound.set_combat(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func select_card(slot: int) -> void:
	if paused:
		return
	if phase == Phase.PICK and upgrades.choose(slot, hero):
		phase = Phase.SHOP
		sound.play("coin")
	elif phase == Phase.SHOP:
		var cost := upgrades.purchase(slot, hero, cash)
		if cost > 0:
			cash -= cost
			sound.play("coin")


func ride_on() -> void:
	if paused or phase != Phase.SHOP:
		return
	wait_for_release = not touch.enabled and Input.is_action_pressed("fire")
	room += 1
	wave = 0
	group = 0
	gate = room * 2
	hero.position = START
	hero.roll_left = 0
	hero.recovery = 0
	hero.immunity = 0
	hero.cooldown = 0
	hero.walking = false
	hero.flash = 0
	phase = Phase.FIGHT
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	sound.set_combat(true)
	_spawn_group()


func _move_player(delta: float, movement: Vector2, firing: bool, roll: bool) -> void:
	hero.tick(delta)
	gun.tick(delta)
	if roll and hero.recovery <= 0:
		hero.begin_roll(movement)
		sound.play("roll")
	if hero.roll_left > 0:
		hero.move_actor(hero.roll_dir * 590, delta, BOUNDS)
		fx.dust(hero.position, 2)
		return
	hero.move_actor(movement * WALK * hero.speed_scale, delta, BOUNDS)
	if hero.walking and randf() < 0.22:
		fx.dust(hero.position, 1)
	if phase == Phase.FIGHT and firing and hero.cooldown <= 0:
		var damage := gun.fire(hero.damage)
		if damage == 0:
			return
		hero.cooldown = FIRE_DELAY * hero.fire_scale
		hero.recoil = 0.1
		fire_buffer = 0
		shots.append(Shot.new(hero.shot_origin(), hero.aim, false, damage))
		shake = maxf(1.7, shake)
		sound.play("shot")


func _create(kind: Gunhand.Role, point: Vector2) -> Gunhand:
	var actor := Gunhand.new(kind, point)
	actors.add_child(actor)
	if kind != Gunhand.Role.COWBOY:
		actor.aim = point.direction_to(hero.position)
		foes.append(actor)
	return actor


func _spawn_group() -> void:
	var counts: Array = WAVES[wave][group]
	var opening := [Vector2(287, 347), Vector2(947, 513), Vector2(1000, 312)]
	var extra := 1 if group < room else 0
	for i in counts[0] + counts[1] + extra:
		var point: Vector2
		if phase == Phase.READY:
			point = opening[i]
		else:
			point = _next_gate()
			fx.dust(point, 12)
		_create(Gunhand.Role.BRAWLER if i < counts[0] else Gunhand.Role.BANDIT, point)
	group += 1
	group_timer = 4.8 - room * 0.4


func _next_gate() -> Vector2:
	for i in GATES.size():
		var point: Vector2 = GATES[gate]
		gate = (gate + 1) % GATES.size()
		if point.distance_to(hero.position) > 265:
			return point
	return GATES[gate]


func _update_foe(foe: Gunhand, delta: float) -> void:
	foe.tick(delta)
	var distance := foe.position.distance_to(hero.position)
	var ranged := foe.role == Gunhand.Role.BANDIT
	if foe.windup > 0:
		foe.windup = maxf(0, foe.windup - delta)
		if foe.windup <= 0:
			if ranged:
				foe.recoil = 0.11
				shots.append(Shot.new(foe.shot_origin(), foe.aim, true))
				sound.play("enemy")
			else:
				fx.dust(foe.position, 5)
				if distance < Gunhand.STRIKE_RADIUS:
					_hurt_player()
			foe.cooldown = randf_range(1.6, 2.4) if ranged else 0.8
		return
	foe.aim = foe.position.direction_to(hero.position)
	if foe.aim == Vector2.ZERO:
		foe.aim = Vector2.RIGHT
	if foe.cooldown <= 0 and distance < (535 if ranged else 48):
		foe.windup = foe.charge_time()
		return
	var velocity := foe.aim * (95.0 + wave * 25 + room * 10)
	if ranged:
		velocity = foe.aim * clampf(distance - 310, -65, 85)
	elif distance < 34:
		velocity = -foe.aim * 40
	for other in foes:
		if other == foe:
			continue
		var offset := foe.position - other.position
		if offset.length() < 65:
			velocity += offset.normalized() * (65 - offset.length()) * 3.0
	foe.move_actor(velocity, delta, BOUNDS)


func _move_shots(delta: float) -> void:
	for shot: Shot in shots.duplicate():
		var end: Vector2 = shot.point + shot.velocity * delta
		var targets: Array = [hero] if shot.hostile else foes
		var victim: Gunhand
		var first := INF
		for actor: Gunhand in targets:
			var near := Geometry2D.get_closest_point_to_segment(actor.position, shot.point, end)
			var distance := shot.point.distance_squared_to(actor.position)
			if (
				near.distance_to(actor.position) <= (19 if shot.hostile else 27)
				and distance < first
			):
				victim = actor
				first = distance
		if victim:
			if shot.hostile:
				_hurt_player()
			else:
				_hit(victim, shot.velocity.normalized(), shot.damage)
			shots.erase(shot)
		elif not BOUNDS.grow(60).has_point(end):
			shots.erase(shot)
		else:
			shot.point = end


func _hit(foe: Gunhand, direction: Vector2, damage: int) -> void:
	foe.hp -= damage
	foe.flash = 0.08
	foe.knock = direction * 190
	fx.impact(foe.position, foe.hp <= 0, damage)
	sound.play("hit")
	if foe.hp <= 0:
		defeated += 1
		coins.append(foe.position)
		foes.erase(foe)
		foe.queue_free()


func _hurt_player() -> void:
	if hero.immunity > 0 or hero.roll_left > 0 or hero.hp <= 0:
		return
	hero.hp -= 1
	hero.immunity = hero.hit_protection
	hero.flash = 0.13
	hit_flash = 0.42
	shake = 8.0
	sound.play("hurt")


func _collect(delta: float) -> void:
	for i in range(coins.size() - 1, -1, -1):
		if phase == Phase.SWEEP or coins[i].distance_to(hero.position) < 115:
			coins[i] = coins[i].move_toward(
				hero.position, delta * (1400 if phase == Phase.SWEEP else 770)
			)
			if coins[i].distance_to(hero.position) < 18:
				coins.remove_at(i)
				cash += 1
				sound.play("coin")


func _finish(won: bool) -> void:
	phase = Phase.WON if won else Phase.LOST
	touch.reset()
	sound.set_combat(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	sound.play("clear" if won else "lost")


func _draw() -> void:
	var frame := Rect2(-9, -6, 1298, 732)
	if touch.enabled and not touch.portrait:
		# Give the thumbs extra room on wide phones without moving the combat bounds.
		frame = frame.grow_individual(-touch.area.position.x, 0, -touch.area.position.x, 0)
		if touch.area.position.y < 0:
			draw_rect(touch.area.grow(10), Color("321b2a"))
			draw_rect(frame.grow(12), Color("211322"))
			draw_rect(frame.grow(6), Color("cd7f3d"), false, 3)
	draw_texture_rect(BACKDROPS[room], frame, false)
	for point in coins:
		draw_circle(point + Vector2(0, 5), 11, Color("6422349f"))
		draw_circle(point, 11, Color("622434"))
		draw_circle(point, 9, Color("fff685"))
		draw_circle(point, 6, Color("fa951d"))
		draw_rect(Rect2(point - Vector2(2, 5), Vector2(4, 10)), Color("fff5ac"))
	for foe in foes:
		if foe.windup <= 0:
			continue
		var charge := 1.0 - foe.windup / foe.charge_time()
		var p := foe.position
		if foe.role == Gunhand.Role.BANDIT:
			p = foe.shot_origin()
			var end := p + foe.aim * 1300
			draw_line(p, end, Color("9213395a"), 7)
			draw_dashed_line(p, end, Color("ff183b"), 2 + 2 * charge, 14)
		else:
			draw_circle(p, Gunhand.STRIKE_RADIUS, Color("e4172644"))
			draw_arc(
				p, Gunhand.STRIKE_RADIUS, -PI / 2, TAU * charge - PI / 2, 40, Color("e41832"), 5
			)
