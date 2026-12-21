extends "res://scripts/module_base.gd"
## Flying Toilets -- winged porcelain silhouettes flapping across the sky in a
## V formation led by the lead bowl, straight out of After Dark 3.2.

static var BODY: PackedVector2Array = PackedVector2Array([
	Vector2(-0.60, -0.50), Vector2(0.10, -0.50), Vector2(0.12, -0.32),
	Vector2(0.50, -0.18), Vector2(0.58, -0.02), Vector2(0.44, 0.50),
	Vector2(0.16, 0.62), Vector2(-0.14, 0.62), Vector2(-0.24, 0.48),
	Vector2(-0.30, 0.10), Vector2(-0.60, -0.28),
])
static var WING: PackedVector2Array = PackedVector2Array([
	Vector2(0.05, -0.05), Vector2(-0.20, -0.70), Vector2(-0.85, -1.00),
	Vector2(-0.55, -0.42), Vector2(-1.05, -0.30), Vector2(-0.30, -0.10),
])
const OFFS: Array[Vector2] = [
	Vector2(0.00, 0.00), Vector2(-0.09, 0.05), Vector2(-0.09, -0.05),
	Vector2(-0.18, 0.10), Vector2(-0.18, -0.10), Vector2(-0.27, 0.15),
	Vector2(-0.27, -0.15),
]

var _rng := RandomNumberGenerator.new()
var _clouds: PackedVector3Array = PackedVector3Array()
var _bg: GradientTexture2D = null

func _ready() -> void:
	_rng.seed = 0x7017
	for i in 7:
		_clouds.append(Vector3(_rng.randf(), _rng.randf_range(0.1, 0.9), _rng.randf_range(0.03, 0.07)))

static func _xf(pts: PackedVector2Array, ang: float, us: float, pos: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(pts.size())
	for j in pts.size():
		out[j] = (pts[j] * us).rotated(ang) + pos
	return out

static func _flap(wing: PackedVector2Array, pivot: Vector2, fy: float, mirror: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(wing.size())
	for j in wing.size():
		var y: float = wing[j].y
		if mirror:
			y = -y
		out[j] = Vector2(wing[j].x, pivot.y + (y - pivot.y) * fy)
	return out

static func _lead(t: float) -> Vector2:
	var xx: float = fmod(t * 0.07, 1.3) - 0.15
	return Vector2(xx, 0.42 + 0.10 * sin(t * 0.9))

func _frame(now: float, _delta: float, size: Vector2) -> void:
	var s := Vector2(maxf(size.x, 1.0), maxf(size.y, 1.0))
	if _bg == null:
		var g := Gradient.new()
		g.set_color(0, Color(0.35, 0.55, 0.82))
		g.set_color(1, Color(0.78, 0.86, 0.94))
		_bg = GradientTexture2D.new()
		_bg.gradient = g
		_bg.fill = 1
	draw_texture_rect(_bg, Rect2(Vector2.ZERO, s), false)
	# drifting clouds
	for i in _clouds.size():
		var c: Vector3 = _clouds[i]
		var cx: float = fmod(c.x + now * 0.012, 1.2) - 0.1
		var cp := Vector2(cx, c.y) * s
		var cr: float = c.z * minf(s.x, s.y)
		draw_circle(cp, cr, Color(1, 1, 1, 0.05))
		draw_circle(cp + Vector2(cr * 0.8, cr * 0.15), cr * 0.7, Color(1, 1, 1, 0.05))
		draw_circle(cp + Vector2(-cr * 0.7, cr * 0.1), cr * 0.6, Color(1, 1, 1, 0.05))
	# formation heading from leader motion
	var cur: Vector2 = _lead(now)
	var prev: Vector2 = _lead(now - 0.08)
	var hd: float = 0.0
	if cur.distance_to(prev) > 1.0e-6:
		hd = (cur - prev).angle()
	var us: float = minf(s.x, s.y) * 0.055
	for i in OFFS.size():
		var pos: Vector2 = (cur + OFFS[i].rotated(hd + PI)) * s
		var sn: float = sin(now * 6.0 + float(i) * 0.9)
		var fu: float = 0.35 + 0.65 * (0.5 + 0.5 * sn)
		var fd: float = 0.35 + 0.65 * (0.5 - 0.5 * sn)
		var piv: Vector2 = Vector2(0.05, -0.05)
		# far (below) wing behind body
		draw_colored_polygon(_xf(_flap(WING, piv, fd, true), hd, us, pos), Color(0.09, 0.11, 0.16, 0.9))
		draw_colored_polygon(_xf(BODY, hd, us, pos), Color(0.12, 0.14, 0.20))
		draw_colored_polygon(_xf(_flap(WING, piv, fu, false), hd, us, pos), Color(0.22, 0.26, 0.36, 0.95))
		# tank lid highlight
		var lip: Vector2 = (Vector2(-0.6, -0.5) * us).rotated(hd) + pos
		draw_circle(lip, maxf(us * 0.06, 1.0), Color(0.75, 0.78, 0.85, 0.5))
