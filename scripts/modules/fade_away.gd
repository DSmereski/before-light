extends "res://scripts/module_base.gd"
## Fade away — soft light blobs drift and breathe, dissolving to nothing and
## returning over a field of slow dust.

@export var params := {"drift": 0.6, "breath": 0.35, "blobs": 14}

const MAX_BLOBS := 24
const DUST := 40

var _rng := RandomNumberGenerator.new()
var _bx: Array[float] = []
var _by: Array[float] = []
var _bvx: Array[float] = []
var _bvy: Array[float] = []
var _br: Array[float] = []
var _bh: Array[float] = []
var _bph: Array[float] = []
var _bsp: Array[float] = []
var _dx: Array[float] = []
var _dy: Array[float] = []
var _dph: Array[float] = []

func _ready() -> void:
	_rng.seed = 0xFADE
	for i in MAX_BLOBS:
		_bx.append(_rng.randf())
		_by.append(_rng.randf())
		_bvx.append(_rng.randf_range(-0.02, 0.02))
		_bvy.append(_rng.randf_range(-0.015, 0.015))
		_br.append(_rng.randf_range(0.05, 0.14))
		_bh.append(_rng.randf())
		_bph.append(_rng.randf_range(0.0, TAU))
		_bsp.append(_rng.randf_range(0.6, 1.5))
	for i in DUST:
		_dx.append(_rng.randf())
		_dy.append(_rng.randf())
		_dph.append(_rng.randf_range(0.0, TAU))

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var drift := float(params.get("drift", 0.6))
	var breath := float(params.get("breath", 0.35))
	var blobs: int = clampi(int(params.get("blobs", 14)), 0, MAX_BLOBS)
	# deep indigo background
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.03, 0.08), true)
	var mdim := minf(size.x, size.y)
	# slow dust motes drifting upward with a twinkle
	for i in DUST:
		var dyy: float = fposmod(_dy[i] - now * 0.008 * drift, 1.0)
		var tw: float = 0.25 + 0.75 * pow(0.5 + 0.5 * sin(now * 0.8 + _dph[i]), 2.0)
		draw_circle(Vector2(_dx[i], dyy) * size, maxf(0.7, mdim * 0.0012), Color(0.8, 0.85, 1.0, tw * 0.35))
	# breathing blobs: the envelope fades fully to zero and back (seamless)
	for i in blobs:
		var env: float = pow(0.5 + 0.5 * sin(now * breath * _bsp[i] * TAU * 0.25 + _bph[i]), 1.7)
		if env < 0.01:
			continue
		var px: float = fposmod(_bx[i] + _bvx[i] * now * drift, 1.3) - 0.15
		var py: float = fposmod(_by[i] + _bvy[i] * now * drift, 1.3) - 0.15
		var p := Vector2(px, py) * size
		var r: float = mdim * _br[i]
		var hue := fposmod(0.5 + _bh[i] * 0.6, 1.0)
		for k in range(4, -1, -1):
			var rr: float = r * (1.0 + 0.35 * k)
			var a: float = env * 0.16 if k == 0 else env * 0.05
			draw_circle(p, rr, Color.from_hsv(hue, 0.55, 1.0, a))
