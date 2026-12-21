extends Node2D
## Rebound — balls bouncing off walls and each other with fading motion trails.

const BALLS := 7
const TRAIL_LEN := 26
var _pos: Array[Vector2] = []
var _vel: Array[Vector2] = []
var _rad: Array[float] = []
var _trail: Array[PackedVector2Array] = []
var _cols: Array[Color] = []
var _inited := false
var _sz := Vector2.ZERO
var _rng := RandomNumberGenerator.new()

func _spawn(s: Vector2) -> void:
	_rng.seed = 90210
	_pos.clear()
	_vel.clear()
	_rad.clear()
	_trail.clear()
	_cols = [
		Color(1.0, 0.35, 0.35), Color(0.35, 0.85, 1.0), Color(0.55, 1.0, 0.45),
		Color(1.0, 0.85, 0.30), Color(0.85, 0.45, 1.0), Color(1.0, 0.55, 0.75),
		Color(0.45, 1.0, 0.85),
	]
	var m := minf(s.x, s.y)
	var r_base := clampf(m * 0.022, 6.0, 24.0)
	for i in range(BALLS):
		var r := r_base * _rng.randf_range(0.8, 1.2)
		_rad.append(r)
		_pos.append(Vector2(
			_rng.randf_range(minf(r, s.x * 0.5), maxf(r, s.x - r)),
			_rng.randf_range(minf(r, s.y * 0.5), maxf(r, s.y - r))))
		_vel.append(Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.10, 0.28) * m)
		_trail.append(PackedVector2Array())

func _phys(d: float, s: Vector2) -> void:
	var m := minf(s.x, s.y)
	var vmin := m * 0.05
	var vmax := m * 0.5
	for i in range(_pos.size()):
		var r: float = _rad[i]
		var p := _pos[i]
		var v := _vel[i]
		var lox := minf(r, s.x * 0.5)
		var hix := maxf(lox, s.x - lox)
		var loy := minf(r, s.y * 0.5)
		var hiy := maxf(loy, s.y - loy)
		if p.x <= lox and v.x < 0.0:
			v.x = absf(v.x)
		elif p.x >= hix and v.x > 0.0:
			v.x = -absf(v.x)
		if p.y <= loy and v.y < 0.0:
			v.y = absf(v.y)
		elif p.y >= hiy and v.y > 0.0:
			v.y = -absf(v.y)
		p += v * d
		p.x = clampf(p.x, lox, hix)
		p.y = clampf(p.y, loy, hiy)
		var lv := v.length()
		if lv > 0.001:
			v = v * (clampf(lv, vmin, vmax) / lv)
		_pos[i] = p
		_vel[i] = v
	for i in range(_pos.size()):
		for j in range(i + 1, _pos.size()):
			var n := _pos[j] - _pos[i]
			var dist := n.length()
			var min_d: float = _rad[i] + _rad[j]
			if dist <= 0.0001 or dist >= min_d:
				continue
			var un := n / dist
			var push := (min_d - dist) * 0.5
			_pos[i] -= un * push
			_pos[j] += un * push
			var rv := (_vel[j] - _vel[i]).dot(un)
			if rv < 0.0:
				_vel[i] += un * rv
				_vel[j] -= un * rv
	for i in range(_pos.size()):
		var tr := _trail[i]
		tr.append(_pos[i])
		while tr.size() > TRAIL_LEN:
			tr.remove_at(0)

func _process(delta: float) -> void:
	var s := get_viewport_rect().size
	if s.x < 2.0 or s.y < 2.0:
		return
	if not _inited:
		_spawn(s)
		_inited = true
	_phys(clampf(delta, 0.0, 0.05), s)
	_sz = s
	queue_redraw()

func _draw() -> void:
	if _sz.x < 2.0 or _sz.y < 2.0:
		return
	draw_rect(Rect2(Vector2.ZERO, _sz), Color(0.03, 0.03, 0.07), true)
	for i in range(_pos.size()):
		var col: Color = _cols[i % _cols.size()]
		var r: float = _rad[i]
		var tr := _trail[i]
		var n := maxi(tr.size() - 1, 1)
		for k in range(tr.size() - 1):
			var f := float(k) / float(n)
			draw_line(tr[k], tr[k + 1], Color(col.r, col.g, col.b, f * f * 0.45),
				maxf(r * 0.7 * f, 1.0))
		draw_circle(_pos[i], r, col)
		draw_circle(_pos[i] + Vector2(-r * 0.3, -r * 0.3), r * 0.3,
			Color(1.0, 1.0, 1.0, 0.5))
