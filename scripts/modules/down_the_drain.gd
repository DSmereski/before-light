extends "res://scripts/module_base.gd"
## Down the drain — objects spiral inward and shrink toward a dark vortex core,
## dragged along by rotating swirl arms.

@export var params := {"fall_speed": 1.0, "swirl": 1.0, "object_count": 26}

const MAX_OBJS := 40
const ARMS := 5
const ARM_SEGS := 26

var _rng := RandomNumberGenerator.new()
var _r: Array[float] = []
var _ang: Array[float] = []
var _fall: Array[float] = []
var _spin: Array[float] = []
var _typ: Array[int] = []
var _hue: Array[float] = []
var _sz: Array[float] = []

func _ready() -> void:
	_rng.seed = 0xD41A
	for i in MAX_OBJS:
		_r.append(0.0)
		_ang.append(0.0)
		_fall.append(0.0)
		_spin.append(0.0)
		_typ.append(0)
		_hue.append(0.0)
		_sz.append(1.0)
	for i in MAX_OBJS:
		_respawn(i, true)

func _respawn(i: int, scatter: bool = false) -> void:
	if scatter:
		_r[i] = _rng.randf_range(0.15, 1.05)
	else:
		_r[i] = _rng.randf_range(0.98, 1.06)
	_ang[i] = _rng.randf_range(0.0, TAU)
	_fall[i] = _rng.randf_range(0.05, 0.13)
	var sgn := 1.0
	if _rng.randf() < 0.5:
		sgn = -1.0
	_spin[i] = _rng.randf_range(0.6, 1.6) * sgn
	_typ[i] = i % 3
	_hue[i] = _rng.randf()
	_sz[i] = _rng.randf_range(0.5, 1.0)

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var fs := float(params.get("fall_speed", 1.0))
	var sw := float(params.get("swirl", 1.0))
	var count: int = clampi(int(params.get("object_count", 26)), 0, MAX_OBJS)
	var c := size * 0.5
	var max_r: float = (size * 0.5).length()
	# deep radial background (concentric fills, darkest outside)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.014, 0.03), true)
	for k in range(18, 0, -1):
		var t: float = float(k) / 18.0
		draw_circle(c, max_r * t * 1.05, Color(0.02 + 0.03 * (1.0 - t), 0.03 + 0.03 * (1.0 - t), 0.07 + 0.06 * (1.0 - t), 1.0))
	# swirl arms fading into the dark center
	for a in ARMS:
		var base_a: float = TAU * float(a) / float(ARMS) + now * 0.35 * sw
		var prev := c + Vector2(cos(base_a), sin(base_a)) * max_r
		for k in range(1, ARM_SEGS + 1):
			var t: float = float(k) / float(ARM_SEGS)
			var rr: float = pow(1.0 - t, 1.35) * max_r
			var aa: float = base_a + t * 4.2
			var p := c + Vector2(cos(aa), sin(aa)) * rr
			draw_line(prev, p, Color(0.35, 0.55, 0.85, 0.04 + 0.1 * t), maxf(1.5, size.y * 0.004))
			prev = p
	# falling objects: spiral in, spin faster near the core, shrink
	for i in count:
		_r[i] -= _fall[i] * fs * delta * (0.4 + (1.0 - _r[i]) * 1.6)
		_ang[i] += _spin[i] * sw * delta * (0.35 + 1.8 * (1.0 - _r[i]))
		if _r[i] <= 0.02:
			_respawn(i)
			continue
		var rad: float = pow(_r[i], 1.3) * max_r * 0.96
		var p := c + Vector2(cos(_ang[i]), sin(_ang[i])) * rad
		var s: float = minf(size.x, size.y) * 0.016 * _sz[i] * (0.25 + 0.75 * _r[i])
		var al: float = clampf(_r[i] * 4.0, 0.08, 1.0)
		var col := Color.from_hsv(fposmod(0.5 + _hue[i] * 0.4, 1.0), 0.45, 0.9, al)
		if _typ[i] == 0:
			draw_circle(p, s, col)
		elif _typ[i] == 1:
			var d := s * 1.3
			draw_colored_polygon(PackedVector2Array([p + Vector2(d, 0.0), p + Vector2(0.0, d), p - Vector2(d, 0.0), p - Vector2(0.0, d)]), col)
		else:
			var tri := PackedVector2Array()
			for k in 3:
				var aa2: float = _ang[i] * 1.7 + TAU * float(k) / 3.0
				tri.append(p + Vector2(cos(aa2), sin(aa2)) * s * 1.4)
			draw_colored_polygon(tri, col)
	# dark core with a faint rim
	draw_circle(c, max_r * 0.055, Color(0.0, 0.0, 0.0, 0.95))
	var rim := PackedVector2Array()
	for k in 25:
		var aa3: float = TAU * float(k) / 24.0
		rim.append(c + Vector2(cos(aa3), sin(aa3)) * max_r * 0.075)
	draw_polyline(rim, Color(0.4, 0.7, 1.0, 0.3), maxf(1.5, size.y * 0.003))
