class_name DustEffects
extends Node2D


class Speck:
	var p: Vector2
	var v: Vector2
	var life: float
	var color: Color
	var number := 0


var specks: Array[Speck] = []
@onready var font: Font = ThemeDB.fallback_font
@onready var arena: Gulch = get_parent()


func dust(point: Vector2, count: int) -> void:
	for i in count:
		var s := Speck.new()
		s.p = point + Vector2(randf_range(-18, 18), 22)
		s.v = Vector2(randf_range(-85, 85), randf_range(-110, -15))
		s.life = randf_range(0.18, 0.4)
		s.color = Color("ffeda9a0")
		specks.append(s)


func impact(point: Vector2, fatal: bool, damage: int) -> void:
	for i in 14 if fatal else 6:
		var s := Speck.new()
		s.p = point
		s.v = Vector2.from_angle(TAU * randf()) * randf_range(100, 250)
		s.life = randf_range(0.12, 0.31)
		s.color = [Color("fff9aa"), Color("e94424"), Color("973448")][i % 3]
		specks.append(s)
	var label := Speck.new()
	label.p = point + Vector2(randf_range(-18, 4), -42)
	label.v = Vector2(20, -220)
	label.life = 0.49
	label.number = damage
	specks.append(label)


func tick(delta: float) -> void:
	queue_redraw()
	for i in range(specks.size() - 1, -1, -1):
		var s := specks[i]
		s.life -= delta
		if s.life <= 0:
			specks.remove_at(i)
		else:
			s.p += s.v * delta
			s.v.y += delta * 450


func _draw() -> void:
	for s in specks:
		if s.number > 0:
			draw_string_outline(font, s.p, str(s.number), 0, -1, 25, 6, Color("3e1725"))
			draw_string(font, s.p, str(s.number), 0, -1, 25, Color("fff6c0"))
		else:
			draw_rect(Rect2(s.p, Vector2.ONE * ceilf(32 * s.life)), s.color)
	for shot in arena.shots:
		var p := shot.point
		var tail := p.move_toward(shot.origin, 19 if shot.hostile else 45)
		if shot.hostile:
			draw_line(tail, p, Color("f11b33aa"), 13)
			draw_circle(p, 12, Color("58152c"))
			draw_circle(p, 9, Color("fd1d3b"))
			draw_circle(p, 5, Color("fff4cd"))
		else:
			draw_line(tail, p, Color("a03820aa"), 8)
			draw_line(tail, p, Color("fff8aa"), 4)
			draw_circle(p, 5, Color.WHITE)
	for actor in arena.foes:
		if actor.windup > 0:
			var pos := actor.position + Vector2(-5, -53)
			draw_string_outline(font, pos, "!", 0, -1, 30, 7, Color("881527"))
			draw_string(font, pos, "!", 0, -1, 30, Color("fffca0"))
