class_name SixShooter
extends RefCounted

signal reloaded

enum State { READY, LOADING, MISSED, QUICK, PERFECT }

const BASE_CAPACITY := 6
const DURATION := 1.25
const MISS_PENALTY := 0.35
const QUICK_ZONE := Vector2(0.36, 0.64)
const PERFECT_ZONE := Vector2(0.45, 0.55)

var capacity := BASE_CAPACITY
var rounds := capacity
var state := State.READY
var bonus_ready := false
var progress: float:
	get:
		return _elapsed / (DURATION + MISS_PENALTY if state == State.MISSED else DURATION)
var _elapsed := 0.0


func is_reloading() -> bool:
	return state == State.LOADING or state == State.MISSED


func tick(delta: float) -> void:
	if state == State.READY:
		return
	_elapsed += delta
	if is_reloading():
		if progress >= 1.0:
			refill()
	elif _elapsed >= 0.55:
		# Keep the result visible briefly, even when holding fire.
		state = State.READY


func press_reload() -> void:
	if rounds == capacity or state == State.MISSED:
		return
	if state != State.LOADING:
		_elapsed = 0.0
		state = State.LOADING
	elif progress >= PERFECT_ZONE.x and progress <= PERFECT_ZONE.y:
		refill(State.PERFECT)
	elif progress >= QUICK_ZONE.x and progress <= QUICK_ZONE.y:
		refill(State.QUICK)
	else:
		state = State.MISSED


func refill(result := State.READY) -> void:
	var was_reloading := is_reloading()
	rounds = capacity
	state = result
	bonus_ready = result == State.PERFECT
	_elapsed = 0.0
	if was_reloading:
		reloaded.emit()


func fire(base_damage: int) -> int:
	if is_reloading():
		return 0
	var damage := base_damage + int(bonus_ready)
	bonus_ready = false
	rounds -= 1
	if rounds == 0:
		press_reload()
	return damage
