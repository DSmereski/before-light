extends "res://scripts/module_base.gd"
## Meadow — dusk grassland: gusts ripple through the grass and flowers,
## fireflies blink above the blades and a butterfly flutters past.

const BLADES := 150
const FLW := 14
const FLIES := 22
const HORIZON := 0.62

var _rng := RandomNumberGenerator.new()
var _bx: Array[float] = []
var _by: Array[float] = []
var _bh: Array[float] = []
var _btint: Array[float] = []
var _fx: Array[float] = []
var _fy: Array[float] = []
var _fh: Array[float] = []
var _fcol: Array[int] = []
var _fly_x: Array[float] = []
var _fly_y: Array[float] = []
var _fly_ph: Array[float] = []
var _fly_sp: Array[float] = []

func _ready() -> void:
	_rng.seed = 0x4E4541
	for i in BLADES:
		var yy: float = _rng.randf_range(0.66, 1.02)
		var depth: float = (yy - HORIZON) / (1.02 - HORIZON)
		_bx.append(_rng.randf())
		_by.append(yy)
		_bh.append(_rng.randf_range(0.05, 0.10) + depth * _rng.randf_range(0.04, 0.10))
		_btint.append(_rng.randf())
	for i in FLW:
		_fx.append(_rng.randf_range(0.03, 0.97))
		_fy.append(_rng.randf_range(0.72, 1.0))
		_fh.append(_rng.randf_range(0.08, 0.15))
		_fcol.append(int(_rng.randf_range(0.0, 4.0)))
	for i in FLIES:
		_fly_x.append(_rng.randf())
		_fly_y.append(_rng.randf_range(0.35, 0.9))
		_fly_ph.append(_rng.randf_range(0.0, TAU))
		_fly_sp.append(_rng.randf_range(0.6, 1.6))

func _wind(x: float, now: float) -> float:
	var gust: float = pow(clampf(sin(now * 0.35 - x * 1.8), 0.0, 1.0), 2.0)
	return (0.4 * sin(now * 1.1 + x * 7.0) + 0.28 * sin(now * 2.3 + x * 15.0 + 1.7)) * (0.55 + 0.9 * gust)

func _hills(size: Vector2, amp: float, freq: float, ph: float, col: Color) -> void:
	var pts := PackedVector2Array()
	pts.append(Vector2(0.0, HORIZON * size.y))
	for k in 41:
		var u: float = float(k) / 40.0
		var yy: float = HORIZON * size.y - amp * size.y * (0.5 + 0.5 * sin(u * freq + ph)) * (0.6 + 0.4 * sin(u * 9.7 + ph * 2.0))
		pts.append(Vector2(u * size.x, yy))
	pts.append(Vector2(size.x, HORIZON * size.y))
	draw_colored_polygon(pts, col)

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var hy: float = HORIZON * size.y
	# dusk sky bands
	var top := Color(0.05, 0.06, 0.18)
	var mid := Color(0.30, 0.14, 0.28)
	var hor := Color(0.90, 0.48, 0.26)
	var bands := 22
	for i in bands:
		var t: float = float(i) / float(bands - 1)
		var c: Color
		if t < 0.6:
			c = top.lerp(mid, t / 0.6)
		else:
			c = mid.lerp(hor, (t - 0.6) / 0.4)
		draw_rect(Rect2(0.0, hy * t, size.x, hy / float(bands) + 1.5), c, true)
	# low sun glow on the horizon
	var sc := Vector2(size.x * 0.70, hy)
	for k in 4:
		var u: float = 1.0 - float(k) / 4.0
		draw_circle(sc, size.y * (0.10 + 0.16 * float(k)), Color(1.0, 0.65, 0.35, 0.05 + 0.02 * u))
	draw_circle(sc, size.y * 0.045, Color(1.0, 0.8, 0.5, 0.55))
	# hills + ground bands
	_hills(size, 0.10, 5.0, 1.2, Color(0.13, 0.10, 0.20))
	_hills(size, 0.06, 8.0, 4.0, Color(0.07, 0.10, 0.10))
	var gb := 8
	for i in gb:
		var t2: float = float(i) / float(gb - 1)
		draw_rect(Rect2(0.0, hy + (size.y - hy) * t2, size.x, (size.y - hy) / float(gb) + 1.5),
			Color(0.13, 0.22, 0.12).lerp(Color(0.02, 0.05, 0.03), t2), true)
	# grass blades swaying in the wind field
	for i in BLADES:
		var anchor := Vector2(_bx[i] * size.x, _by[i] * size.y)
		var hgt: float = _bh[i] * size.y
		var wv: float = _wind(_bx[i], now)
		var pts := PackedVector2Array()
		for s in 5:
			var t3: float = float(s) / 4.0
			pts.append(anchor + Vector2(wv * hgt * 0.45 * t3 * t3, -hgt * t3))
		var col := Color(0.03, 0.09, 0.04).lerp(Color(0.16, 0.32, 0.14), _btint[i])
		col = col.lerp(Color(0.8, 0.55, 0.3), maxf(0.0, _btint[i] - 0.8) * 2.0)
		draw_polyline(pts, col, maxf(1.2, size.y * 0.0028 * (0.7 + _btint[i])))
	# flowers on swaying stems
	var pet_cols := [Color(0.9, 0.88, 0.8), Color(0.95, 0.55, 0.65), Color(0.7, 0.6, 0.95), Color(0.95, 0.8, 0.4)]
	for i in FLW:
		var fanchor := Vector2(_fx[i] * size.x, _fy[i] * size.y)
		var fh: float = _fh[i] * size.y
		var fw: float = _wind(_fx[i], now)
		var stem := PackedVector2Array()
		for s in 4:
			var t4: float = float(s) / 3.0
			stem.append(fanchor + Vector2(fw * fh * 0.3 * t4 * t4, -fh * t4))
		draw_polyline(stem, Color(0.08, 0.2, 0.09), maxf(1.2, size.y * 0.0022))
		var head: Vector2 = stem[3]
		var hr: float = size.y * 0.010
		var pc: Color = pet_cols[_fcol[i]]
		for k in 6:
			var a: float = TAU * float(k) / 6.0 + _fx[i] * TAU
			draw_circle(head + Vector2(cos(a), sin(a)) * hr * 1.15, hr * 0.75, pc)
		draw_circle(head, hr * 0.7, Color(1.0, 0.8, 0.3))
	# butterflies crossing now and then
	for b in 2:
		var per: float = 24.0 + 7.0 * float(b)
		var off: float = float(b) * 0.53
		var u: float = fposmod(now / per + off, 1.0)
		var dirn: float = 1.0 if b == 0 else -1.0
		var xn: float = u if dirn > 0.0 else 1.0 - u
		var yn: float = 0.30 + 0.12 * sin(u * TAU * 2.5 + off * 7.0) + 0.04 * sin(now * 3.0 + off)
		var bp := Vector2(xn * size.x, yn * size.y)
		var fade: float = clampf(minf(u, 1.0 - u) * 8.0, 0.0, 1.0)
		var flap: float = sin(now * 15.0 + off * 9.0)
		var ws: float = 0.3 + 0.7 * absf(flap)
		var wl: float = size.y * 0.028
		var bcol := Color(0.95, 0.6, 0.2, fade) if b == 0 else Color(0.9, 0.9, 0.95, fade)
		for si in 2:
			var sgn: float = -1.0 if si == 0 else 1.0
			draw_colored_polygon(PackedVector2Array([
				bp, bp + Vector2(sgn * wl * ws, -wl * 0.9), bp + Vector2(sgn * wl * 0.8 * ws, wl * 0.5)]), bcol)
		draw_circle(bp, wl * 0.18, Color(0.1, 0.08, 0.06, fade))
	# fireflies blinking over the grass
	for i in FLIES:
		var fx2: float = _fly_x[i] + 0.02 * sin(now * 0.3 + _fly_ph[i])
		var fy2: float = _fly_y[i] + 0.015 * cos(now * 0.23 + _fly_ph[i] * 1.7)
		var blink: float = pow(0.5 + 0.5 * sin(now * _fly_sp[i] * 2.0 + _fly_ph[i] * 5.0), 5.0)
		if blink < 0.03:
			continue
		var fp := Vector2(fx2 * size.x, fy2 * size.y)
		draw_circle(fp, size.y * 0.012 * blink, Color(0.75, 1.0, 0.45, 0.22 * blink))
		draw_circle(fp, maxf(1.0, size.y * 0.003), Color(0.85, 1.0, 0.6, blink))