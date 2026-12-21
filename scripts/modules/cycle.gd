extends "res://scripts/module_base.gd"
## Cycle -- a stick rider on a spoked bicycle crossing the night screen; the
## wheels roll with the travel distance and a glowing trail marks the path.

const SPEED := 0.16          # screen-widths per second
const GROUND_Y := 0.82
var _rng := RandomNumberGenerator.new()
var _stars: PackedVector2Array = PackedVector2Array()
var _circ: PackedVector2Array = PackedVector2Array()
var _trail: PackedVector2Array = PackedVector2Array()
var _bg: GradientTexture2D = null

func _ready() -> void:
	_rng.seed = 0xC0C0
	for i in 45:
		_stars.append(Vector2(_rng.randf(), _rng.randf() * 0.7))
	for k in 24:
		var a: float = float(k) * TAU / 24.0
		_circ.append(Vector2(cos(a), sin(a)))
	_circ.append(_circ[0])

func _wheel_pts(hub: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(_circ.size())
	for j in _circ.size():
		out[j] = hub + _circ[j] * r
	return out

func _frame(now: float, _delta: float, size: Vector2) -> void:
	var s := Vector2(maxf(size.x, 1.0), maxf(size.y, 1.0))
	if _bg == null:
		var g := Gradient.new()
		g.set_color(0, Color(0.02, 0.03, 0.09))
		g.set_color(1, Color(0.10, 0.08, 0.16))
		_bg = GradientTexture2D.new()
		_bg.gradient = g
		_bg.fill = 1
	draw_texture_rect(_bg, Rect2(Vector2.ZERO, s), false)
	for i in _stars.size():
		var tw: float = 0.3 + 0.3 * sin(now * 2.0 + float(i))
		draw_circle(_stars[i] * s, 1.3, Color(1, 1, 1, tw))
	# moon
	draw_circle(Vector2(s.x * 0.86, s.y * 0.16), s.y * 0.05, Color(0.92, 0.9, 0.78))
	draw_circle(Vector2(s.x * 0.85, s.y * 0.15), s.y * 0.008, Color(0.8, 0.78, 0.66))
	draw_circle(Vector2(s.x * 0.87, s.y * 0.18), s.y * 0.005, Color(0.8, 0.78, 0.66))
	# ground
	var gy: float = s.y * GROUND_Y
	draw_line(Vector2(0, gy), Vector2(s.x, gy), Color(0.35, 0.38, 0.5), 2.0)
	# bicycle kinematics
	var u: float = fmod(now * SPEED, 1.4) - 0.2
	var x: float = u * s.x
	var rr: float = clampf(minf(s.x, s.y) * 0.07, 4.0, 1.0e9)
	var hr := Vector2(x - rr * 1.5, gy)
	var hf := Vector2(x + rr * 1.5, gy)
	var roll: float = x / rr
	var steel := Color(0.75, 0.8, 0.88)
	# trail (rear-wheel path)
	var np := Vector2(clampf(u, -0.25, 1.25), GROUND_Y)
	if _trail.is_empty() or np.distance_to(_trail[_trail.size() - 1]) > 0.004:
		_trail.append(np)
		if _trail.size() > 90:
			_trail.remove_at(0)
	for i in _trail.size():
		var a: float = float(i) / float(maxi(_trail.size() - 1, 1))
		draw_circle(_trail[i] * s, 1.2 + 2.2 * a, Color(0.3, 0.85, 1.0, 0.5 * a))
	# wheels + spokes
	for hub in [hr, hf]:
		draw_polyline(_wheel_pts(hub, rr), steel, 2.0)
		for k in 8:
			var sa: float = roll + float(k) * PI / 4.0
			draw_line(hub, hub + Vector2(cos(sa), sin(sa)) * rr * 0.96, Color(0.6, 0.65, 0.75, 0.7), 1.0)
		draw_circle(hub, rr * 0.08, steel)
	# frame
	var cr: Vector2 = (hr + hf) * 0.5 + Vector2(0, -rr * 0.1)
	var se: Vector2 = hr + Vector2(-rr * 0.15, -rr * 1.5)
	var hb: Vector2 = hf + Vector2(-rr * 0.1, -rr * 1.6)
	var fw: float = maxf(s.y * 0.0035, 1.5)
	for seg in [[hr, cr], [cr, se], [cr, hb], [hr, hb], [hb, hf]]:
		draw_line(seg[0], seg[1], steel, fw)
	# rider silhouette
	var dark := Color(0.08, 0.08, 0.1)
	var hi: Vector2 = se + Vector2(rr * 0.05, -rr * 0.15)
	var sh: Vector2 = hi + Vector2(rr * 0.45, -rr * 1.15)
	draw_line(hi, sh, dark, maxf(s.y * 0.005, 2.0))
	draw_circle(sh + Vector2(rr * 0.18, -rr * 0.42), rr * 0.28, dark)
	draw_line(sh, hb, dark, maxf(s.y * 0.0035, 1.5))
	var p1: Vector2 = cr + Vector2(cos(roll), sin(roll)) * rr * 0.42
	var kn1: Vector2 = (hi + p1) * 0.5 + Vector2(rr * 0.15, 0)
	draw_line(hi, kn1, dark, maxf(s.y * 0.0035, 1.5))
	draw_line(kn1, p1, dark, maxf(s.y * 0.0035, 1.5))
	var p2: Vector2 = cr - Vector2(cos(roll), sin(roll)) * rr * 0.42
	var kn2: Vector2 = (hi + p2) * 0.5 + Vector2(rr * 0.15, 0)
	var dim := Color(0.08, 0.08, 0.1, 0.6)
	draw_line(hi, kn2, dim, maxf(s.y * 0.003, 1.5))
	draw_line(kn2, p2, dim, maxf(s.y * 0.003, 1.5))
	draw_circle(p1, rr * 0.07, steel)
	draw_circle(p2, rr * 0.07, dim)
