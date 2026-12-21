extends "res://scripts/module_base.gd"
## Doodles — a sketchbook page where one continuous ink line draws itself,
## pauses, fades, and starts again with fresh wanderings.

@export var params := {"draw_speed": 1.0, "steps": 220, "wobble": 1.0}

const CYCLE := 9.0
const MAX_STEPS := 400

var _pts: Array[Vector2] = []
var _st_c: Array[Vector2] = []
var _st_r: Array[float] = []
var _cyc_idx := -1

func _regen(cyc: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 0xD0D1 + cyc * 7919
	_pts.clear()
	var pos := Vector2(0.5, 0.5)
	var heading := r.randf_range(0.0, TAU)
	var ph1 := r.randf_range(0.0, TAU)
	var ph2 := r.randf_range(0.0, TAU)
	var n: int = clampi(int(params.get("steps", 220)), 60, MAX_STEPS)
	var wob: float = clampf(float(params.get("wobble", 1.0)), 0.2, 3.0)
	for k in n:
		_pts.append(pos)
		heading += (sin(k * 0.35 + ph1) * 0.24 + sin(k * 0.113 + ph2) * 0.16) * wob
		pos += Vector2(cos(heading), sin(heading) * 0.72) * 0.016
		if pos.x < 0.1 or pos.x > 0.9:
			heading = PI - heading
			pos.x = clampf(pos.x, 0.1, 0.9)
		if pos.y < 0.12 or pos.y > 0.88:
			heading = -heading
			pos.y = clampf(pos.y, 0.12, 0.88)
	# stable coffee-ring stains for this page
	_st_c.clear()
	_st_r.clear()
	for s in 2:
		_st_c.append(Vector2(r.randf_range(0.15, 0.85), r.randf_range(0.2, 0.8)))
		_st_r.append(r.randf_range(0.05, 0.09))

func _ring_points(c: Vector2, rad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 25:
		var a := TAU * float(k) / 24.0
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	return pts

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var cyc_idx: int = int(now / CYCLE)
	if cyc_idx != _cyc_idx or _pts.is_empty():
		_regen(cyc_idx)
		_cyc_idx = cyc_idx
	var t_in: float = fposmod(now, CYCLE)
	# paper + faint ruled lines
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.95, 0.93, 0.87), true)
	var rl: float = size.y / 16.0
	var y := rl
	while y < size.y:
		draw_line(Vector2(0.0, y), Vector2(size.x, y), Color(0.55, 0.6, 0.7, 0.1), maxf(1.0, size.y * 0.001))
		y += rl
	# coffee rings
	var mdim := minf(size.x, size.y)
	for s in _st_c.size():
		draw_polyline(_ring_points(_st_c[s] * size, mdim * _st_r[s]), Color(0.55, 0.4, 0.25, 0.1), maxf(2.0, size.y * 0.003))
	# ink progress: draw for draw_dur, hold 1.2s, fade over the last 0.8s
	var n := _pts.size()
	var draw_dur: float = clampf(7.0 / maxf(0.2, float(params.get("draw_speed", 1.0))), 1.5, 8.0)
	var drawn_f: float = clampf(t_in / draw_dur, 0.0, 1.0)
	drawn_f = drawn_f * drawn_f * (3.0 - 2.0 * drawn_f)
	var m: int = int(drawn_f * float(n - 1)) + 1
	var alpha := 1.0
	if t_in > CYCLE - 0.8:
		alpha = clampf(1.0 - (t_in - (CYCLE - 0.8)) / 0.8, 0.0, 1.0)
	var ink := Color(0.16, 0.18, 0.38, alpha * 0.9)
	var bw: float = maxf(1.5, size.y * 0.0035)
	for k in range(1, m):
		var pw: float = bw * (0.7 + 0.3 * sin(k * 0.31))
		draw_line(_pts[k - 1] * size, _pts[k] * size, ink, pw)
	# pen tip while the line is still growing
	if m < n and alpha > 0.05:
		draw_circle(_pts[m - 1] * size, bw * 1.6, Color(0.16, 0.18, 0.38, alpha))
