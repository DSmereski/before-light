extends "res://scripts/module_base.gd"
## Boris — the tabby cat springs left and right after a butterfly that rides
## a wandering curve; each hop arcs toward where she just was.

@export var cycle_time := 2.2
var _cycle: int = -1
var _start_x: float = 0.5
var _target_x: float = 0.5
var _cat_x: float = 0.5
var _face: float = 1.0
var _trail: Array = []
var _trail_acc: float = 0.0

func _frame(now: float, delta: float, size: Vector2) -> void:
	var bg := Gradient.new()
	bg.set_color(0, Color(0.10, 0.10, 0.25))
	bg.set_color(1, Color(0.45, 0.25, 0.15))
	var gt := GradientTexture2D.new(); gt.gradient = bg; gt.fill = 1
	draw_texture_rect(gt, Rect2(Vector2.ZERO, size), false)
	var ground_y: float = size.y * 0.86
	draw_rect(Rect2(Vector2(0, ground_y), Vector2(size.x, size.y - ground_y)),
		Color(0.09, 0.15, 0.09), true)
	# butterfly on a wandering curve
	var bx: float = clampf(0.5 + 0.36 * sin(now * 0.21) + 0.05 * sin(now * 0.93), 0.04, 0.96)
	var by: float = clampf(0.42 + 0.20 * sin(now * 0.29 + 1.1) + 0.04 * sin(now * 1.31)
		+ 0.012 * sin(now * 9.0), 0.10, 0.80)
	var bp := Vector2(bx, by) * size
	# sparkle trail
	_trail_acc += delta
	var nt: Array = []
	for e in _trail:
		var ev: Vector3 = e
		if ev.z < 1.2:
			nt.append(Vector3(ev.x, ev.y, ev.z + delta))
	if _trail_acc > 0.05:
		_trail_acc = 0.0
		nt.append(Vector3(bx, by, 0.0))
	while nt.size() > 26:
		nt.pop_front()
	_trail = nt
	for e in nt:
		var tv: Vector3 = e
		draw_circle(Vector2(tv.x, tv.y) * size, 2.0,
			Color(1.0, 0.85, 0.5, 0.5 * (1.0 - tv.z / 1.2)))
	# butterfly
	var ws: float = size.y * 0.05
	var flap: float = 0.4 + 0.6 * absf(sin(now * 11.0))
	for sgn in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([
			bp,
			bp + Vector2(sgn * ws * flap, -ws * 0.8),
			bp + Vector2(sgn * ws * 0.55, -ws * 0.1)]), Color(0.98, 0.72, 0.35, 0.85))
		draw_colored_polygon(PackedVector2Array([
			bp,
			bp + Vector2(sgn * ws * flap * 0.8, ws * 0.5),
			bp + Vector2(sgn * ws * 0.4, ws * 0.15)]), Color(0.95, 0.55, 0.75, 0.75))
	draw_line(bp + Vector2(0, -ws * 0.25), bp + Vector2(0, ws * 0.3), Color(0.3, 0.2, 0.1), ws * 0.12)
	for ai in [-1.0, 1.0]:
		draw_line(bp + Vector2(0, -ws * 0.25), bp + Vector2(ai * ws * 0.35 * flap, -ws * 0.6),
			Color(0.3, 0.2, 0.1), ws * 0.05)
	# pounce cycle: capture new target at each cycle start
	var cyc: int = int(floor(now / cycle_time))
	if cyc != _cycle:
		_cycle = cyc
		_start_x = _cat_x
		_target_x = clampf(bx, 0.06, 0.94)
		if absf(_target_x - _start_x) > 0.01:
			_face = 1.0 if _target_x > _start_x else -1.0
	var u: float = fmod(now, cycle_time) / cycle_time
	var ease: float = u * u * (3.0 - 2.0 * u)
	_cat_x = lerpf(_start_x, _target_x, ease)
	var stretch: float = sin(u * PI)
	var cp := Vector2(_cat_x * size.x, ground_y - stretch * 0.10 * size.y)
	var s: float = size.y * 0.11
	# shadow
	var shd := PackedVector2Array()
	for i in 10:
		var a2: float = float(i) / 10.0 * TAU
		shd.append(Vector2(cp.x + cos(a2) * s * 0.9, ground_y + sin(a2) * s * 0.12))
	draw_colored_polygon(shd, Color(0, 0, 0, 0.35 * (1.0 - 0.5 * stretch)))
	# body stretches mid-leap
	var body_c: Vector2 = cp + Vector2(0.0, -s * (0.55 - 0.12 * stretch))
	var bw: float = s * (1.0 + 0.22 * stretch)
	var bh: float = s * 0.5 * (1.0 - 0.18 * stretch)
	draw_colored_polygon(PackedVector2Array([
		body_c + Vector2(-bw, -bh), body_c + Vector2(bw, -bh),
		body_c + Vector2(bw * 1.15, 0), body_c + Vector2(bw, bh),
		body_c + Vector2(-bw, bh), body_c + Vector2(-bw * 1.15, 0)]),
		Color(0.85, 0.55, 0.25))
	for i in 3:
		var sxo: float = (-0.5 + 0.5 * float(i)) * bw
		draw_line(body_c + Vector2(sxo, -bh), body_c + Vector2(sxo + s * 0.06, -bh * 0.2),
			Color(0.6, 0.35, 0.15), s * 0.06)
	# legs tuck while airborne
	for i in 4:
		var lxf: float = float([-0.7, -0.35, 0.35, 0.7][i]) * s
		var fy: float = lerpf(cp.y, body_c.y + bh * 0.6, stretch)
		draw_line(body_c + Vector2(lxf, bh * 0.6), Vector2(body_c.x + lxf, fy),
			Color(0.85, 0.55, 0.25), s * 0.10)
	# tail
	var twag: float = sin(now * 2.0) * 0.15
	var tail_pts := PackedVector2Array()
	for i in 6:
		var tt: float = float(i) / 5.0
		tail_pts.append(body_c + Vector2(-_face * (1.0 + 0.5 * tt) * s,
			(-0.2 - 0.7 * tt + twag * tt) * s))
	draw_polyline(tail_pts, Color(0.85, 0.55, 0.25), s * 0.12)
	draw_circle(tail_pts[tail_pts.size() - 1], s * 0.08, Color(0.6, 0.35, 0.15))
	# head + ears + eyes tracking the butterfly
	var head_c: Vector2 = body_c + Vector2(_face * bw * 1.05, -bh * 0.9)
	draw_colored_polygon(PackedVector2Array([
		head_c + Vector2(-0.30, -0.18) * s, head_c + Vector2(-0.10, -0.30) * s,
		head_c + Vector2(-0.32, -0.42) * s]), Color(0.7, 0.42, 0.18))
	draw_colored_polygon(PackedVector2Array([
		head_c + Vector2(0.30, -0.18) * s, head_c + Vector2(0.10, -0.30) * s,
		head_c + Vector2(0.32, -0.42) * s]), Color(0.7, 0.42, 0.18))
	draw_circle(head_c, s * 0.34, Color(0.85, 0.55, 0.25))
	var look: Vector2 = (bp - head_c).normalized() * s * 0.05
	draw_circle(head_c + Vector2(_face * 0.10, -0.04) * s + look, s * 0.05, Color(0.15, 0.5, 0.2))
	draw_circle(head_c + Vector2(_face * 0.26, 0.02) * s + look, s * 0.05, Color(0.15, 0.5, 0.2))
	draw_circle(head_c + Vector2(_face * 0.34, 0.10) * s, s * 0.04, Color(0.9, 0.5, 0.6))
