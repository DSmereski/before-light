extends "res://scripts/module_base.gd"
## Bouncing Ball — one oversized ball ricochets corner to corner with squash and trail.

const R_FRAC := 0.11
const SPEED := 0.24
const TRAIL_MAX := 46
const BG := Color(0.04, 0.04, 0.07)

var _pos := Vector2(0.25, 0.25)
var _vel := Vector2(SPEED, SPEED)
var _trail: Array[Vector2] = []
var _hit_axis := 0
var _hit_age := 10.0

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), BG, true)
	var dt: float = minf(delta, 0.05)
	var r: float = R_FRAC * minf(size.x, size.y)
	var mx: float = r / size.x
	var my: float = r / size.y
	_hit_age += dt
	_pos += _vel * dt
	if _pos.x < mx:
		_pos.x = mx
		if _vel.x < 0.0:
			_vel.x = -_vel.x
			_hit_axis = 0
			_hit_age = 0.0
	elif _pos.x > 1.0 - mx:
		_pos.x = 1.0 - mx
		if _vel.x > 0.0:
			_vel.x = -_vel.x
			_hit_axis = 0
			_hit_age = 0.0
	if _pos.y < my:
		_pos.y = my
		if _vel.y < 0.0:
			_vel.y = -_vel.y
			_hit_axis = 1
			_hit_age = 0.0
	elif _pos.y > 1.0 - my:
		_pos.y = 1.0 - my
		if _vel.y > 0.0:
			_vel.y = -_vel.y
			_hit_axis = 1
			_hit_age = 0.0
	_trail.append(_pos)
	while _trail.size() > TRAIL_MAX:
		_trail.pop_front()
	var ball: Color = Color.from_hsv(fmod(now * 0.06, 1.0), 0.75, 0.95)
	var c := Vector2(_pos.x * size.x, _pos.y * size.y)
	var sq: float = exp(-_hit_age * 9.0)
	var rx := r
	var ry := r
	if _hit_axis == 0:
		rx = r * (1.0 - 0.30 * sq)
		ry = r * (1.0 + 0.20 * sq)
	else:
		rx = r * (1.0 + 0.20 * sq)
		ry = r * (1.0 - 0.30 * sq)
	for i in _trail.size():
		var tf: float = float(i) / float(TRAIL_MAX)
		draw_circle(Vector2(_trail[i].x * size.x, _trail[i].y * size.y), r * 0.85 * tf,
			Color(ball, 0.10 * tf))
	draw_circle(c, r * 1.45, Color(ball, 0.16))
	var pts := PackedVector2Array()
	for s in 28:
		var ang: float = TAU * float(s) / 28.0
		pts.append(c + Vector2(cos(ang) * rx, sin(ang) * ry))
	draw_colored_polygon(pts, ball)
	draw_circle(c + Vector2(-rx * 0.30, -ry * 0.35), r * 0.28, Color(1, 1, 1, 0.5))
