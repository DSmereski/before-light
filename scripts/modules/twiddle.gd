extends "res://scripts/module_base.gd"
## Twiddle -- fractal line figures built by recursive subdivision, rotating
## slowly and cycling between midpoint-displaced line, Koch snowflake and
## H-tree variants. Geometry is unit-space; scaled from `size` every frame.

const PERIOD := 7.0
const DEPTH := 6

var _segs: PackedVector2Array = PackedVector2Array()
var _cols: PackedColorArray = PackedColorArray()
var _gen_t: float = 1.0e9
var _variant: int = 0
var _speed: float = 0.5
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 0x77D1
	_rebuild()

func _push(a: Vector2, b: Vector2) -> void:
	_segs.append(a)
	_segs.append(b)

func _gen_line() -> void:
	var pts := PackedVector2Array([Vector2(-1, 0), Vector2(1, 0)])
	for lvl in DEPTH:
		var nxt := PackedVector2Array()
		for k in range(pts.size() - 1):
			var a: Vector2 = pts[k]
			var b: Vector2 = pts[k + 1]
			var dv: Vector2 = b - a
			var mid: Vector2 = (a + b) * 0.5 + dv.normalized().orthogonal() \
				* dv.length() * _rng.randf_range(-0.4, 0.4)
			nxt.append(a)
			nxt.append(mid)
		nxt.append(pts[pts.size() - 1])
		pts = nxt
	for k in range(pts.size() - 1):
		_push(pts[k], pts[k + 1])

func _koch_seg(a: Vector2, b: Vector2, depth: int) -> void:
	if depth <= 0:
		_push(a, b)
		return
	var dv: Vector2 = (b - a) / 3.0
	var p1: Vector2 = a + dv
	var p3: Vector2 = a + dv * 2.0
	var p2: Vector2 = a + dv + dv.rotated(-PI / 3.0)
	_koch_seg(a, p1, depth - 1)
	_koch_seg(p1, p2, depth - 1)
	_koch_seg(p2, p3, depth - 1)
	_koch_seg(p3, b, depth - 1)

func _gen_koch() -> void:
	var corners: Array[Vector2] = []
	for k in 3:
		corners.append(Vector2.RIGHT.rotated(TAU * float(k) / 3.0 - PI / 2.0))
	for k in 3:
		_koch_seg(corners[k], corners[(k + 1) % 3], 3)

func _htree_pair(a: Vector2, b: Vector2, depth: int) -> void:
	_push(a, b)
	if depth <= 1:
		return
	var half: Vector2 = (b - a) * 0.3536
	var off: Vector2 = half.orthogonal()
	_htree_pair(a + off, a - off, depth - 1)
	_htree_pair(b + off, b - off, depth - 1)

func _gen_htree() -> void:
	_htree_pair(Vector2(-0.5, 0), Vector2(0.5, 0), 6)

func _rebuild() -> void:
	_segs = PackedVector2Array()
	_cols = PackedColorArray()
	match _variant % 3:
		0:
			_gen_line()
		1:
			_gen_koch()
		2:
			_gen_htree()
	_speed = _rng.randf_range(0.25, 0.7) * (1.0 if _rng.randf() > 0.5 else -1.0)
	_gen_t = 0.0
	var total: int = maxi(_segs.size() / 2, 1)
	for s_i in range(total):
		_cols.append(Color.from_hsv(float(s_i) / float(maxi(total - 1, 1)), 0.75, 1.0))

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.014, 0.03), true)
	_gen_t += delta
	if _gen_t >= PERIOD:
		_variant += 1
		_rebuild()
	var ang: float = now * _speed
	var fade: float = clampf(_gen_t * 1.6, 0.0, 1.0)
	var c0: Vector2 = size * 0.5
	var rad: float = minf(size.x, size.y) * 0.42
	var total: int = maxi(_segs.size() / 2, 1)
	for s_i in range(total):
		var ca: Vector2 = (_segs[s_i * 2] * rad).rotated(ang) + c0
		var cb: Vector2 = (_segs[s_i * 2 + 1] * rad).rotated(ang) + c0
		var col: Color = _cols[s_i]
		draw_line(ca, cb, Color(col.r, col.g, col.b, 0.14 * fade), 5.0)
		draw_line(ca, cb, Color(col.r, col.g, col.b, 0.9 * fade), 1.6)
	var eang: float = -now * _speed * 0.6
	var er: float = rad * 0.45
	for e_i in range(0, total, 3):
		var ea: Vector2 = (_segs[e_i * 2] * er).rotated(eang) + c0
		var eb: Vector2 = (_segs[e_i * 2 + 1] * er).rotated(eang) + c0
		var ecol: Color = _cols[e_i]
		draw_line(ea, eb, Color(ecol.r, ecol.g, ecol.b, 0.25 * fade), 1.2)
