extends "res://scripts/module_base.gd"
## Wormhole — hyperspace vortex: stars streaking outward from a glowing core,
## tunnel rings expanding and fading behind them.

@export var params := {"warp_speed": 0.5, "star_count": 140, "ring_count": 8}

const MAX_STARS := 220
const RING_SEGS := 28

var _rng := RandomNumberGenerator.new()
var _ang: Array[float] = []
var _z: Array[float] = []
var _hue: Array[float] = []

func _ready() -> void:
	_rng.seed = 0xB1ACC
	for i in MAX_STARS:
		_ang.append(_rng.randf_range(0.0, TAU))
		_z.append(_rng.randf_range(0.05, 1.0))
		_hue.append(_rng.randf())

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var speed: float = float(params.get("warp_speed", 0.5))
	var star_count: int = clampi(int(params.get("star_count", 140)), 8, MAX_STARS)
	var ring_count: int = clampi(int(params.get("ring_count", 8)), 0, 24)
	var c := size * 0.5
	var max_r: float = (size * 0.5).length() * 1.15
	# deep-space background with a faint core glow
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.006, 0.035), true)
	for k in range(6, 0, -1):
		draw_circle(c, max_r * 0.05 * k, Color(0.25, 0.15, 0.5, 0.05))
	# tunnel rings rushing outward
	if ring_count > 0:
		for j in ring_count:
			var ph: float = fposmod(now * speed * 0.35 + float(j) / float(ring_count), 1.0)
			var rr: float = pow(ph, 1.7) * max_r
			var a: float = (1.0 - ph) * 0.4 * minf(1.0, ph * 6.0)
			var col := Color.from_hsv(fposmod(0.6 + ph * 0.25, 1.0), 0.7, 0.9, a)
			var pts := PackedVector2Array()
			for k in RING_SEGS:
				var aa: float = TAU * float(k) / float(RING_SEGS)
				pts.append(c + Vector2(cos(aa), sin(aa)) * rr)
			pts.append(pts[0])
			draw_polyline(pts, col, maxf(1.0, size.y * 0.003 * (0.3 + ph)))
	# streaking stars (depth z shrinks; they accelerate as they approach)
	for i in star_count:
		_z[i] -= delta * speed * (0.25 + _z[i] * _z[i])
		if _z[i] <= 0.03:
			_z[i] = 1.0
			_ang[i] = _rng.randf_range(0.0, TAU)
			_hue[i] = _rng.randf()
		var dir := Vector2(cos(_ang[i]), sin(_ang[i]))
		var t: float = 1.0 - _z[i]
		var t2: float = maxf(0.0, t - 0.05 - speed * 0.06)
		var p := c + dir * (pow(t, 2.2) * max_r)
		var p2 := c + dir * (pow(t2, 2.2) * max_r)
		var a2: float = clampf(t * 1.6, 0.0, 1.0)
		draw_line(p2, p, Color.from_hsv(fposmod(0.55 + _hue[i] * 0.3, 1.0), 0.5, 1.0, a2), maxf(1.0, size.y * 0.004 * t))
	# bright pulsing core
	var pulse: float = 0.85 + 0.15 * sin(now * 2.4)
	draw_circle(c, max_r * 0.035 * pulse, Color(0.9, 0.85, 1.0, 0.9))
