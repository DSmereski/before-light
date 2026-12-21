extends "res://scripts/module_base.gd"
## Neon grid — synthwave perspective grid scrolling toward a striped horizon sun.

@export var params := {"scroll_speed": 0.32, "rows": 16, "sun_scale": 1.0}

const COLS := 21
const STARS := 60

var _rng := RandomNumberGenerator.new()
var _sx: Array[float] = []
var _sy: Array[float] = []
var _sph: Array[float] = []

func _ready() -> void:
	_rng.seed = 0x4E30
	for i in STARS:
		_sx.append(_rng.randf())
		_sy.append(_rng.randf_range(0.0, 1.0))
		_sph.append(_rng.randf_range(0.0, TAU))

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var speed: float = float(params.get("scroll_speed", 0.32))
	var rows: int = clampi(int(params.get("rows", 16)), 4, 40)
	var sun_scale: float = float(params.get("sun_scale", 1.0))
	# night-sky gradient
	var bg := Gradient.new()
	bg.set_color(0, Color(0.10, 0.02, 0.17))
	bg.set_color(1, Color(0.02, 0.01, 0.06))
	var gt := GradientTexture2D.new()
	gt.gradient = bg
	gt.fill = 1
	draw_texture_rect(gt, Rect2(Vector2.ZERO, size), false)
	var horizon: float = size.y * 0.58
	# twinkling stars in the upper sky
	for i in STARS:
		var tw: float = 0.3 + 0.7 * pow(0.5 + 0.5 * sin(now * 1.4 + _sph[i] * 7.0), 2.0)
		draw_circle(Vector2(_sx[i], _sy[i] * horizon * 0.9), maxf(0.8, size.y * 0.0016), Color(0.9, 0.85, 1.0, tw * 0.8))
	# retro sun: banded disc (horizontal strips = vertical gradient + stripe gaps)
	var sun_r: float = minf(size.x, size.y) * 0.17 * sun_scale
	var sun_c := Vector2(size.x * 0.5, horizon - sun_r * 0.30)
	for k in range(5, 0, -1):
		draw_circle(sun_c, sun_r * (1.0 + 0.24 * k), Color(1.0, 0.35, 0.55, 0.04))
	var strips := 26
	for i in strips:
		var t0: float = float(i) / float(strips)
		var t1: float = float(i + 1) / float(strips)
		var dy_mid: float = ((t0 + t1) * 0.5 * 2.0 - 1.0) * sun_r
		if dy_mid > sun_r * 0.10 and int((dy_mid / sun_r - 0.10) / 0.90 * 7.0) % 2 == 0:
			continue # stripe gaps in the lower sun
		var hw: float = sqrt(maxf(0.0, sun_r * sun_r - dy_mid * dy_mid))
		var y0: float = sun_c.y + t0 * 2.0 * sun_r - sun_r
		var col := Color(1.0, 0.85, 0.35).lerp(Color(0.95, 0.2, 0.5), clampf((dy_mid / sun_r + 1.0) * 0.5, 0.0, 1.0))
		draw_rect(Rect2(sun_c.x - hw, y0, hw * 2.0, (t1 - t0) * 2.0 * sun_r + 1.0), col)
	# horizontal grid lines scrolling toward the viewer (quadratic spacing)
	for i in rows:
		var t: float = fposmod(float(i) / float(rows) + now * speed, 1.0)
		var y: float = horizon + (size.y - horizon) * t * t
		var a: float = 0.12 + 0.7 * t
		draw_line(Vector2(0.0, y), Vector2(size.x, y), Color(1.0, 0.2, 0.7, a), maxf(1.0, size.y * 0.0022 * (0.4 + t)))
	# vertical fan converging on the vanishing point
	var vpx: float = size.x * 0.5
	for j in COLS:
		var xb: float = vpx + (float(j) - float(COLS - 1) * 0.5) * size.x * 0.085
		draw_line(Vector2(vpx, horizon), Vector2(xb, size.y), Color(0.3, 0.8, 1.0, 0.45), maxf(1.0, size.y * 0.0018))
	# glowing horizon line
	draw_line(Vector2(0.0, horizon), Vector2(size.x, horizon), Color(1.0, 0.5, 0.8, 0.9), maxf(2.0, size.y * 0.004))
