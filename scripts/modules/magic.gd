extends "res://scripts/module_base.gd"
## Magic — a wandering wand paints a sparkling trail while tricks puff into
## existence and vanish again under a field of twinkling stars.

const TRICK_LIFE := 4.2

var _rng := RandomNumberGenerator.new()
var _trail: Array[Dictionary] = []
var _tricks: Array[Dictionary] = []
var _next_trick := 1.5
var _stars: Array[Vector2] = []
var _star_ph: Array[float] = []

func _ready() -> void:
	_rng.seed = 0xA4A6C
	for i in 90:
		_stars.append(Vector2(_rng.randf(), _rng.randf()))
		_star_ph.append(_rng.randf_range(0.0, TAU))

func _wand_pos(now: float) -> Vector2:
	var x: float = 0.5 + 0.36 * sin(now * 0.61 + 1.2) + 0.07 * sin(now * 1.73)
	var y: float = 0.44 + 0.28 * sin(now * 0.93) + 0.05 * cos(now * 2.31 + 0.5)
	return Vector2(x, y)

func _puff(p: Vector2, e: float, m: float) -> void:
	var ee: float = clampf(e, 0.0, 1.0)
	for k in 7:
		var a: float = TAU * float(k) / 7.0 + k * 1.7
		var rr: float = m * (0.02 + 0.09 * ee)
		var pp := p + Vector2(cos(a), sin(a)) * rr + Vector2(0.0, -m * 0.03 * ee)
		draw_circle(pp, m * (0.012 + 0.030 * ee), Color(0.78, 0.72, 0.92, 0.38 * (1.0 - ee)))

func _ring_pts(c: Vector2, r: float, n: int, rot: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n + 1:
		var a: float = TAU * float(k) / float(n) + rot
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts

func _draw_trick(kind: int, p: Vector2, s: float, now: float, m: float) -> void:
	if kind == 0:
		# gold star
		var r: float = m * 0.075 * s
		var pts := PackedVector2Array()
		for k in 10:
			var a: float = -PI * 0.5 + TAU * float(k) / 10.0 + now * 0.8
			var rr: float = r if k % 2 == 0 else r * 0.45
			pts.append(p + Vector2(cos(a), sin(a)) * rr)
		draw_colored_polygon(pts, Color(1.0, 0.85, 0.3, 0.95))
		draw_circle(p, r * 1.6, Color(1.0, 0.85, 0.3, 0.12))
	elif kind == 1:
		# top hat with red band
		var w: float = m * 0.11 * s
		var hgt: float = m * 0.12 * s
		draw_colored_polygon(PackedVector2Array([
			p + Vector2(-w, hgt * 0.35), p + Vector2(w, hgt * 0.35),
			p + Vector2(w * 0.72, -hgt * 0.65), p + Vector2(-w * 0.72, -hgt * 0.65)]), Color(0.08, 0.06, 0.12))
		draw_rect(Rect2(p.x - w * 1.3, p.y + hgt * 0.35 - m * 0.008 * s, w * 2.6, m * 0.016 * s), Color(0.08, 0.06, 0.12))
		draw_rect(Rect2(p.x - w * 0.74, p.y + hgt * 0.05, w * 1.48, m * 0.02 * s), Color(0.7, 0.2, 0.25))
	elif kind == 2:
		# ring of orbiting lights
		var rr2: float = m * 0.07 * s
		draw_polyline(_ring_pts(p, rr2, 24, now), Color(0.6, 0.9, 1.0, 0.9), maxf(1.5, m * 0.004))
		for k in 8:
			var a3: float = TAU * float(k) / 8.0 + now * 2.0
			draw_circle(p + Vector2(cos(a3), sin(a3)) * rr2, m * 0.008 * s, Color(0.8, 0.95, 1.0))
	else:
		# crystal ball on a stand
		var rb: float = m * 0.07 * s
		draw_circle(p, rb * 1.4, Color(0.5, 0.7, 1.0, 0.12))
		draw_circle(p, rb, Color(0.55, 0.75, 1.0, 0.35))
		draw_circle(p + Vector2(rb * 0.25 * sin(now * 1.3), rb * 0.25 * cos(now * 1.7)), rb * 0.4, Color(0.8, 0.9, 1.0, 0.5))
		draw_circle(p + Vector2(-rb * 0.3, -rb * 0.3), rb * 0.16, Color(1.0, 1.0, 1.0, 0.7))
		draw_colored_polygon(PackedVector2Array([
			p + Vector2(-rb * 0.5, rb), p + Vector2(rb * 0.5, rb),
			p + Vector2(rb * 0.7, rb * 1.5), p + Vector2(-rb * 0.7, rb * 1.5)]), Color(0.3, 0.2, 0.1))

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.08), true)
	var m: float = minf(size.x, size.y)
	for i in _stars.size():
		var sp := _stars[i] * size
		var a: float = 0.15 + 0.6 * pow(0.5 + 0.5 * sin(now * (0.8 + _star_ph[i] * 0.4) + _star_ph[i] * 9.0), 3.0)
		draw_circle(sp, maxf(1.0, m * 0.0016), Color(0.9, 0.92, 1.0, a))
	# faint stage floor
	draw_rect(Rect2(0.0, size.y * 0.86, size.x, size.y * 0.14), Color(0.05, 0.03, 0.10), true)
	draw_line(Vector2(0.0, size.y * 0.86), Vector2(size.x, size.y * 0.86), Color(0.5, 0.4, 0.7, 0.15), maxf(1.0, m * 0.002))
	# schedule tricks
	if _next_trick < now - 30.0:
		_next_trick = now + 0.5
	while now >= _next_trick:
		if _tricks.size() < 6:
			_tricks.append({
				"x": _rng.randf_range(0.15, 0.85),
				"y": _rng.randf_range(0.18, 0.72),
				"t0": _next_trick,
				"kind": int(_rng.randf_range(0.0, 4.0)),
			})
		_next_trick += TRICK_LIFE * _rng.randf_range(0.75, 1.25)
	# update + draw tricks (puff in, hold, puff out)
	var keep: Array[Dictionary] = []
	for tr in _tricks:
		var age: float = now - float(tr["t0"])
		if age >= TRICK_LIFE:
			continue
		keep.append(tr)
		var p := Vector2(float(tr["x"]), float(tr["y"])) * size
		var kind: int = int(tr["kind"])
		var s: float = 1.0
		if age < 0.5:
			var u: float = age / 0.5
			var um: float = u - 1.0
			s = maxf(0.0, 1.0 + 2.70158 * um * um * um + 1.70158 * um * um)
			_puff(p, u, m)
		elif age > TRICK_LIFE - 0.6:
			var u2: float = (age - (TRICK_LIFE - 0.6)) / 0.6
			s = maxf(0.0, 1.0 - u2 * u2)
			_puff(p, u2, m)
		if s > 0.01:
			var bobv := Vector2(0.0, sin(now * 2.0 + float(tr["t0"])) * m * 0.008)
			_draw_trick(kind, p + bobv, s, now, m)
	_tricks = keep
	# wand trail (stored normalized so resizes stay sane)
	var wp := _wand_pos(now)
	_trail.append({"n": wp, "t": now})
	while _trail.size() > 0 and now - float(_trail[0]["t"]) > 1.3:
		_trail.remove_at(0)
	for tp in _trail:
		var age2: float = now - float(tp["t"])
		var k: float = 1.0 - age2 / 1.3
		var pp := Vector2(float((tp["n"] as Vector2).x), float((tp["n"] as Vector2).y)) * size
		var jit := Vector2(sin(age2 * 40.0 + pp.x), cos(age2 * 37.0 + pp.y)) * m * 0.004
		draw_circle(pp + jit, maxf(1.0, m * 0.006 * k), Color(1.0, 0.95, 0.7, 0.5 * k))
		if int(age2 * 30.0) % 3 == 0:
			var cl: float = m * 0.01 * k
			draw_line(pp + jit + Vector2(-cl, 0.0), pp + jit + Vector2(cl, 0.0), Color(1.0, 1.0, 0.8, 0.35 * k), maxf(1.0, m * 0.002))
			draw_line(pp + jit + Vector2(0.0, -cl), pp + jit + Vector2(0.0, cl), Color(1.0, 1.0, 0.8, 0.35 * k), maxf(1.0, m * 0.002))
	# the wand itself: analytic tangent gives a smooth stick direction
	var vx: float = 0.36 * 0.61 * cos(now * 0.61 + 1.2) + 0.07 * 1.73 * cos(now * 1.73)
	var vy: float = 0.28 * 0.93 * cos(now * 0.93) - 0.05 * 2.31 * sin(now * 2.31 + 0.5)
	var d := Vector2(vx, vy)
	if d.length_squared() < 1e-6:
		d = Vector2(1.0, 0.0)
	d = d.normalized()
	var tip_px := wp * size
	var stick_len: float = m * 0.13
	var back := tip_px - d * stick_len
	draw_circle(back, m * 0.022, Color(0.95, 0.95, 0.98))
	draw_line(back, tip_px, Color(0.55, 0.38, 0.2), maxf(2.0, m * 0.006))
	draw_line(tip_px - d * stick_len * 0.25, tip_px, Color(0.9, 0.75, 0.4), maxf(2.0, m * 0.006))
	# glowing tip with a four-point sparkle
	var tw: float = 0.8 + 0.3 * sin(now * 9.0)
	draw_circle(tip_px, m * 0.03 * tw, Color(1.0, 0.95, 0.6, 0.15))
	draw_circle(tip_px, m * 0.014 * tw, Color(1.0, 0.97, 0.8, 0.8))
	var sl: float = m * 0.035 * tw
	draw_line(tip_px + Vector2(-sl, 0.0), tip_px + Vector2(sl, 0.0), Color(1.0, 1.0, 0.9, 0.9), maxf(1.5, m * 0.003))
	draw_line(tip_px + Vector2(0.0, -sl), tip_px + Vector2(0.0, sl), Color(1.0, 1.0, 0.9, 0.9), maxf(1.5, m * 0.003))