extends "res://scripts/module_base.gd"
## Fireplace — crackling hearth: crossed logs, layered flame tongues with sine
## wobble, rising embers, and a flickering warm glow on the dark room.

@export var params := {"flame_height": 1.0, "spark_count": 42, "flicker": 1.0}

const MAX_SPARKS := 80

var _rng := RandomNumberGenerator.new()
var _sp_x: Array[float] = []
var _sp_y: Array[float] = []
var _sp_v: Array[float] = []
var _sp_ph: Array[float] = []
var _sp_life: Array[float] = []

func _ready() -> void:
	_rng.seed = 0xF1A3
	for i in MAX_SPARKS:
		_sp_x.append(0.0)
		_sp_y.append(0.0)
		_sp_v.append(0.0)
		_sp_ph.append(0.0)
		_sp_life.append(0.0)
	for i in MAX_SPARKS:
		_respawn(i, true)

func _respawn(i: int, scatter: bool = false) -> void:
	_sp_x[i] = _rng.randf_range(0.38, 0.62)
	_sp_y[i] = _rng.randf() if scatter else 0.0
	_sp_v[i] = _rng.randf_range(0.10, 0.26)
	_sp_ph[i] = _rng.randf_range(0.0, TAU)
	_sp_life[i] = _rng.randf_range(0.5, 1.0)

func _log(cx: float, base_y: float, m: float, tilt: float) -> void:
	var ln: float = m * 0.34
	var th: float = m * 0.028
	var d := Vector2(cos(tilt), sin(tilt)) * ln * 0.5
	var p1 := Vector2(cx, base_y) - d
	var p2 := Vector2(cx, base_y) + d
	draw_line(p1, p2, Color(0.20, 0.11, 0.06), th * 2.0)
	draw_circle(p1, th, Color(0.30, 0.17, 0.09))
	draw_circle(p2, th, Color(0.30, 0.17, 0.09))
	draw_line(p1 + Vector2(0.0, -th * 0.55), p2 + Vector2(0.0, -th * 0.55), Color(0.42, 0.25, 0.12), th * 0.5)

func _tongue(cx: float, base_y: float, w: float, h: float, ph: float, col: Color, t: float) -> void:
	if h <= 1.0 or w <= 0.5:
		return
	var K := 14
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for k in K + 1:
		var u: float = float(k) / float(K)
		var y: float = base_y - h * u
		var taper: float = pow(1.0 - u, 1.25)
		var hw: float = w * (0.25 + 0.75 * taper)
		var wob: float = sin(t * 1.7 + u * 5.5 + ph) * w * 0.38 * u
		var wob2: float = cos(t * 1.3 + u * 4.1 + ph * 1.7) * w * 0.30 * u
		left.append(Vector2(cx - hw + wob, y))
		right.append(Vector2(cx + hw + wob2, y))
	var pts := PackedVector2Array()
	for k in K + 1:
		pts.append(left[k])
	for k in range(K, -1, -1):
		pts.append(right[k])
	draw_colored_polygon(pts, col)

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var fh: float = float(params.get("flame_height", 1.0))
	var spark_count: int = clampi(int(params.get("spark_count", 42)), 0, MAX_SPARKS)
	var flick: float = float(params.get("flicker", 1.0))
	# dark room gradient
	var bg := Gradient.new()
	bg.set_color(0, Color(0.07, 0.045, 0.04))
	bg.set_color(1, Color(0.02, 0.012, 0.012))
	var gt := GradientTexture2D.new()
	gt.gradient = bg
	gt.fill = 1
	draw_texture_rect(gt, Rect2(Vector2.ZERO, size), false)
	var m: float = minf(size.x, size.y)
	var base_y: float = size.y * 0.855
	var flame_h: float = size.y * 0.42 * fh
	var cx: float = size.x * 0.5
	# deterministic flicker noise from stacked sines
	var fl: float = 1.0 + flick * (0.10 * sin(now * 7.3) + 0.06 * sin(now * 13.1 + 2.1) + 0.05 * sin(now * 23.7 + 4.2))
	# warm glow washing the room (concentric alpha circles)
	var glow_c := Vector2(cx, base_y - flame_h * 0.45)
	for k in range(7, 0, -1):
		draw_circle(glow_c, m * 0.09 * k * fl, Color(1.0, 0.55, 0.2, 0.03))
	# hearth floor
	draw_rect(Rect2(0.0, size.y * 0.87, size.x, size.y * 0.13), Color(0.045, 0.03, 0.028), true)
	# crossed logs
	_log(cx, base_y, m, 0.0)
	_log(cx, base_y, m, -0.28)
	_log(cx, base_y, m, 0.24)
	# flame tongues: flanking outer, tall center, then mid and inner layers
	_tongue(cx - m * 0.075, base_y, m * 0.085, flame_h * 0.62 * fl, 1.3, Color(0.85, 0.22, 0.04, 0.8), now * 5.1)
	_tongue(cx + m * 0.08, base_y, m * 0.08, flame_h * 0.58 * fl, 2.7, Color(0.85, 0.22, 0.04, 0.8), now * 4.7 + 1.0)
	_tongue(cx, base_y, m * 0.115, flame_h * fl, 0.6, Color(0.95, 0.35, 0.06, 0.85), now * 5.7 + 2.0)
	_tongue(cx, base_y, m * 0.075, flame_h * 0.74 * fl, 1.9, Color(1.0, 0.62, 0.12, 0.9), now * 6.3 + 0.5)
	_tongue(cx, base_y, m * 0.045, flame_h * 0.5 * fl, 3.1, Color(1.0, 0.88, 0.45, 0.95), now * 7.1 + 3.0)
	# rising embers with sway and fade
	for i in spark_count:
		_sp_y[i] += _sp_v[i] * delta * (0.6 + fl * 0.5)
		_sp_life[i] -= delta * 0.22
		if _sp_y[i] >= 1.0 or _sp_life[i] <= 0.0:
			_respawn(i)
			continue
		var sway: float = sin(now * 2.2 + _sp_ph[i]) * m * 0.012 * _sp_y[i]
		var p := Vector2(_sp_x[i] * size.x + sway, base_y - _sp_y[i] * flame_h * 1.5)
		var a: float = clampf(_sp_life[i], 0.0, 1.0) * (1.0 - _sp_y[i] * 0.6)
		var col := Color(1.0, lerpf(0.45, 0.85, 1.0 - _sp_y[i]), 0.25, a)
		draw_circle(p, maxf(1.0, m * 0.0035 * (0.5 + _sp_life[i])), col)
