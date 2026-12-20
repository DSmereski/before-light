extends "res://scripts/module_base.gd"
## Particles -- thousands-point swarm orbiting moving attractors with
## streaked fading trails. Positions stored as viewport fractions so any
## window size works; physics runs in pixel space rebuilt from `size`.

const N := 2200
const A_COUNT := 3

var _frac: PackedVector2Array = PackedVector2Array()
var _vel: PackedVector2Array = PackedVector2Array()
var _hue: PackedFloat32Array = PackedFloat32Array()
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 0xA11
	_frac.resize(N)
	_vel.resize(N)
	_hue.resize(N)
	for i in N:
		_frac[i] = Vector2(_rng.randf(), _rng.randf())
		_vel[i] = Vector2(_rng.randf_range(-30, 30), _rng.randf_range(-30, 30))
		_hue[i] = _rng.randf()

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.02), true)
	var att: Array[Vector2] = []
	for j in A_COUNT:
		var t: float = now * (0.13 + 0.05 * float(j)) + float(j) * 2.094
		att.append(Vector2(size.x * (0.5 + 0.36 * sin(t)),
			size.y * (0.5 + 0.36 * sin(t * 1.37 + float(j)))))
	var d: float = minf(delta, 0.05)
	var maxv: float = size.y * 0.55
	var k: float = size.y * 60000.0
	var rect := Rect2(Vector2.ZERO, size)
	for i in N:
		var f0: Vector2 = _frac[i]
		var p: Vector2 = Vector2(f0.x * size.x, f0.y * size.y)
		var v: Vector2 = _vel[i]
		var acc: Vector2 = Vector2.ZERO
		for j in A_COUNT:
			var dv: Vector2 = att[j] - p
			var dist: float = dv.length() + 40.0
			acc += (dv / dist) * (k / (dist * dist))
			acc += dv.orthogonal() / dist * (k / (dist * dist)) * 0.35
		var nv: Vector2 = (v + acc * d) * exp(-0.6 * d)
		if nv.length() > maxv:
			nv = nv.normalized() * maxv
		var np: Vector2 = p + nv * d
		var nf := Vector2(np.x / size.x, np.y / size.y)
		if nf.x < -0.06 or nf.x > 1.06 or nf.y < -0.06 or nf.y > 1.06:
			nf = Vector2(_rng.randf(), _rng.randf())
			nv = Vector2(_rng.randf_range(-30, 30), _rng.randf_range(-30, 30))
		_frac[i] = nf
		_vel[i] = nv
		var sp: float = nv.length() / max(maxv, 1.0)
		var col: Color = Color.from_hsv(_hue[i], 0.7, clampf(0.45 + sp, 0.45, 1.0))
		var tail: Vector2 = p - nv * 0.05
		if not rect.has_point(tail):
			tail = p - (p - size * 0.5).normalized() * 6.0
		draw_line(tail, p, Color(col.r, col.g, col.b, 0.12 + 0.55 * sp), 1.0 + 1.4 * sp)
