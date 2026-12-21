extends "res://scripts/module_base.gd"
## Galaxies — slow-rotating spiral galaxy: star clusters along logarithmic arms,
## warm core, blue-white arms with pink HII knots, deep-space palette.

const STARS := 950
const ARMS := 3
const BG_N := 240

var _rng := RandomNumberGenerator.new()
var _t: Array[float] = []
var _jit_a: Array[float] = []
var _jit_r: Array[float] = []
var _sz: Array[float] = []
var _tw: Array[float] = []
var _bgx: Array[float] = []
var _bgy: Array[float] = []
var _bgs: Array[float] = []

func _ready() -> void:
	_rng.seed = 0x6A14
	_t.resize(STARS)
	_jit_a.resize(STARS)
	_jit_r.resize(STARS)
	_sz.resize(STARS)
	_tw.resize(STARS)
	for i in STARS:
		var t: float = pow(_rng.randf(), 1.35) if i % 3 != 0 else _rng.randf()
		_t[i] = 0.06 + 0.94 * t
		_jit_a[i] = _rng.randf_range(-0.26, 0.26) * (1.2 - 0.7 * _t[i])
		_jit_r[i] = _rng.randf_range(-0.18, 0.18)
		_sz[i] = _rng.randf_range(0.5, 2.3)
		_tw[i] = _rng.randf_range(0.0, TAU)
	for i in BG_N:
		_bgx.append(_rng.randf())
		_bgy.append(_rng.randf())
		_bgs.append(_rng.randf_range(0.35, 1.5))

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.006, 0.007, 0.02), true)
	var px: float = maxf(1.0, size.y * 0.0016)
	# background starfield (fills ultrawide margins)
	for i in BG_N:
		var a: float = 0.2 + 0.3 * absf(sin(now * 0.6 + _bgs[i] * 11.0))
		draw_circle(Vector2(_bgx[i], _bgy[i]) * size, _bgs[i] * px * 0.7, Color(0.8, 0.85, 1.0, a))
	# faint nebula haze patches
	draw_circle(Vector2(size.x * 0.14, size.y * 0.30), minf(size.x, size.y) * 0.22, Color(0.25, 0.15, 0.45, 0.05))
	draw_circle(Vector2(size.x * 0.82, size.y * 0.68), minf(size.x, size.y) * 0.26, Color(0.10, 0.20, 0.45, 0.05))
	draw_circle(Vector2(size.x * 0.62, size.y * 0.16), minf(size.x, size.y) * 0.18, Color(0.35, 0.12, 0.30, 0.04))
	var cx: float = size.x * 0.5
	var cy: float = size.y * 0.5
	var R: float = minf(size.x, size.y) * 0.42
	var rot: float = now * 0.06
	# faint disk haze
	for k in 7:
		draw_circle(Vector2(cx, cy), R * (1.0 - float(k) / 8.0), Color(0.09, 0.11, 0.28, 0.05))
	# core glow
	for k in 6:
		draw_circle(Vector2(cx, cy), R * 0.17 * (1.0 - float(k) / 7.0) + R * 0.015, Color(1.0, 0.88, 0.66, 0.09))
	draw_circle(Vector2(cx, cy), R * 0.045, Color(1.0, 0.96, 0.85, 0.95))
	# spiral arm stars — differential rotation (inner faster)
	for i in STARS:
		var t: float = _t[i]
		var r: float = R * t * (1.0 + _jit_r[i])
		var ang: float = float(i % ARMS) * TAU / float(ARMS) + t * 4.8 + _jit_a[i] + rot * (1.0 + 1.7 * (1.0 - t))
		var p := Vector2(cx + cos(ang) * r, cy + sin(ang) * r * 0.94)
		var twk: float = 0.7 + 0.3 * sin(now * 2.1 + _tw[i])
		var col: Color
		if t < 0.3:
			col = Color(1.0, 0.9, 0.7)
		elif t < 0.75:
			col = Color(0.78, 0.86, 1.0)
		else:
			col = Color(0.6, 0.72, 1.0)
		draw_circle(p, _sz[i] * px, Color(col.r, col.g, col.b, (0.3 + 0.65 * (1.0 - t)) * twk))
	# pink HII knots along the arms
	for h in 18:
		var ht: float = 0.25 + 0.7 * float(h) / 18.0
		var hr: float = R * ht
		var hang: float = float(h % ARMS) * TAU / float(ARMS) + ht * 4.8 + rot * (1.0 + 1.7 * (1.0 - ht))
		var hp := Vector2(cx + cos(hang) * hr, cy + sin(hang) * hr * 0.94)
		draw_circle(hp, R * 0.022, Color(1.0, 0.45, 0.65, 0.16))
		draw_circle(hp, R * 0.008, Color(1.0, 0.7, 0.8, 0.5))