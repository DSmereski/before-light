extends "res://scripts/module_base.gd"
## Rocketry — stylized rockets launching through stars and drifting clouds,
## with flickering exhaust flames and smoke trails.

const ROCKETS := 5
const TRAIL := 22
const STAR_N := 170
const CLOUDS := 5

var _rng := RandomNumberGenerator.new()
var _sx: Array[float] = []
var _sy: Array[float] = []
var _ss: Array[float] = []
var _cx0: Array[float] = []
var _cy0: Array[float] = []
var _cs: Array[float] = []
var _cd: Array[float] = []
var _cp: Array[float] = []

func _ready() -> void:
	_rng.seed = 0x8C3
	for i in STAR_N:
		_sx.append(_rng.randf())
		_sy.append(_rng.randf())
		_ss.append(_rng.randf_range(0.4, 1.6))
	for i in CLOUDS:
		_cx0.append(_rng.randf())
		_cy0.append(_rng.randf_range(0.30, 0.75))
		_cs.append(_rng.randf_range(0.7, 1.5))
		_cd.append(_rng.randf_range(0.004, 0.012) * (1.0 if i % 2 == 0 else -1.0))
		for k in 6:
			_cp.append(_rng.randf_range(-1.0, 1.0))

func _rocket_pos(u: float, k: int, size: Vector2) -> Vector2:
	var up: float = clampf((u - 0.10) / 0.85, 0.0, 1.0)
	var e: float = pow(up, 1.55)
	var y: float = lerp(size.y * 1.12, -size.y * 0.18, e)
	var nx: float = 0.14 + 0.18 * float(k)
	var sway: float = sin(up * TAU * 1.5 + float(k) * 1.7) * size.x * 0.012 * (1.0 - up * 0.6)
	var arc: float = sin(up * PI) * size.x * 0.02 * (1.0 if k % 2 == 0 else -1.0)
	return Vector2(nx * size.x + sway + arc, y)

func _draw_rocket(p: Vector2, rot: float, s: float, flick: float) -> void:
	draw_set_transform(p, rot, Vector2(s, s))
	var body := PackedVector2Array([
		Vector2(0, -0.66), Vector2(0.15, -0.34), Vector2(0.17, -0.05),
		Vector2(0.17, 0.38), Vector2(-0.17, 0.38), Vector2(-0.17, -0.05), Vector2(-0.15, -0.34)])
	draw_colored_polygon(body, Color(0.85, 0.87, 0.92))
	draw_colored_polygon(PackedVector2Array([Vector2(0, -0.66), Vector2(0.15, -0.34), Vector2(-0.15, -0.34)]), Color(0.9, 0.25, 0.2))
	draw_colored_polygon(PackedVector2Array([Vector2(-0.17, 0.08), Vector2(-0.36, 0.52), Vector2(-0.17, 0.38)]), Color(0.9, 0.25, 0.2))
	draw_colored_polygon(PackedVector2Array([Vector2(0.17, 0.08), Vector2(0.36, 0.52), Vector2(0.17, 0.38)]), Color(0.9, 0.25, 0.2))
	draw_rect(Rect2(-0.17, 0.18, 0.34, 0.07), Color(0.9, 0.25, 0.2))
	draw_circle(Vector2(0, -0.12), 0.085, Color(0.2, 0.3, 0.45))
	draw_circle(Vector2(0, -0.12), 0.06, Color(0.55, 0.8, 1.0))
	var fl: float = 0.34 + 0.22 * flick
	draw_colored_polygon(PackedVector2Array([Vector2(-0.11, 0.40), Vector2(0.11, 0.40), Vector2(0, 0.40 + fl)]), Color(1.0, 0.55, 0.1, 0.9))
	draw_colored_polygon(PackedVector2Array([Vector2(-0.06, 0.40), Vector2(0.06, 0.40), Vector2(0, 0.40 + fl * 0.6)]), Color(1.0, 0.9, 0.4))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var bg := Gradient.new()
	bg.set_color(0, Color(0.01, 0.015, 0.06))
	bg.set_color(1, Color(0.10, 0.06, 0.12))
	var gt := GradientTexture2D.new(); gt.gradient = bg; gt.fill = 1
	draw_texture_rect(gt, Rect2(Vector2.ZERO, size), false)
	for i in STAR_N:
		var a: float = 0.25 + 0.45 * absf(sin(now * 0.9 + float(i) * 1.7))
		draw_circle(Vector2(_sx[i], _sy[i]) * size, maxf(1.0, size.y * 0.0012) * _ss[i], Color(0.85, 0.9, 1.0, a))
	# moon with soft glow
	draw_circle(Vector2(size.x * 0.84, size.y * 0.16), size.y * 0.075, Color(0.9, 0.92, 0.8, 0.06))
	draw_circle(Vector2(size.x * 0.84, size.y * 0.16), size.y * 0.045, Color(0.92, 0.93, 0.82, 0.5))
	# drifting cloud clusters (puffy circle blobs)
	for c in CLOUDS:
		var xc: float = fmod(_cx0[c] + now * _cd[c], 1.4) - 0.2
		for k in 6:
			var h: float = _cp[c * 6 + k]
			var px: float = (xc + h * 0.055) * size.x
			var py: float = (_cy0[c] + _cp[c * 6 + (k + 3) % 6] * 0.02) * size.y
			var pr: float = size.y * 0.045 * _cs[c] * (0.7 + 0.3 * absf(h))
			draw_circle(Vector2(px, py), pr, Color(0.13, 0.14, 0.22, 0.38))
	# rockets with exhaust trails
	for k in ROCKETS:
		var T: float = 9.0 + 1.9 * float(k)
		var u: float = fmod(now + k * 2.63, T) / T
		var p := _rocket_pos(u, k, size)
		var p2 := _rocket_pos(minf(u + 0.004, 1.0), k, size)
		var d: Vector2 = p2 - p
		var rot: float = atan2(d.y, d.x) + PI * 0.5 if d.length_squared() > 1e-9 else 0.0
		# smoke trail (stateless: sample the path backwards)
		for j in TRAIL:
			var uj: float = u - float(j) * 0.006
			if uj < 0.08:
				break
			var pj := _rocket_pos(uj, k, size)
			var tf: float = float(j) / float(TRAIL)
			var tr: float = size.y * (0.004 + 0.010 * tf)
			if j < 4:
				draw_circle(pj, tr * 1.6, Color(1.0, 0.6, 0.15, 0.35 * (1.0 - tf)))
			else:
				draw_circle(pj, tr, Color(0.6, 0.62, 0.7, 0.28 * (1.0 - tf)))
		var flick: float = absf(sin(now * 21.0 + k * 2.4)) + 0.3 * absf(sin(now * 47.0 + k))
		var s: float = size.y * 0.075 * (0.85 + 0.1 * float(k % 3))
		_draw_rocket(p, rot, s, flick)