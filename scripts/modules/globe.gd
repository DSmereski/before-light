extends "res://scripts/module_base.gd"
## Globe -- glowing wireframe Earth: lat/long grid rings plus a dot-cloud of
## pseudo-random continents, spinning on a tilted axis with depth shading.

var _rng := RandomNumberGenerator.new()
var _rings: Array[PackedVector3Array] = []
var _land: PackedVector3Array = PackedVector3Array()
var _stars: PackedVector2Array = PackedVector2Array()
var _bg: GradientTexture2D = null

func _ready() -> void:
	_rng.seed = 0x6B0BE
	var lats := [-60, -40, -20, 0, 20, 40, 60]
	for la_d in lats:
		var la: float = float(la_d) * PI / 180.0
		var rr: float = cos(la)
		var yy: float = sin(la)
		var ring := PackedVector3Array()
		for j in 37:
			var th: float = float(j % 36) * TAU / 36.0
			ring.append(Vector3(rr * cos(th), yy, rr * sin(th)))
		_rings.append(ring)
	for k in 11:
		var lam: float = float(k) * PI / 11.0
		var ring2 := PackedVector3Array()
		for j in 37:
			var a2: float = float(j % 36) * TAU / 36.0
			ring2.append(Vector3(cos(a2) * cos(lam), sin(a2), cos(a2) * sin(lam)))
		_rings.append(ring2)
	var tries := 0
	while _land.size() < 900 and tries < 4000:
		tries += 1
		var z: float = _rng.randf_range(-1.0, 1.0)
		var th2: float = _rng.randf_range(0.0, TAU)
		var r2: float = sqrt(maxf(1.0 - z * z, 0.0))
		var px: float = r2 * cos(th2)
		var py: float = r2 * sin(th2)
		var f: float = sin(px * 1.9 + 0.7) * sin(py * 2.3 + 1.1) * sin(z * 1.7 + 2.9) \
			+ 0.5 * sin(px * 4.1 + 2.2) * sin(z * 3.7 + 0.5)
		if f > 0.35:
			_land.append(Vector3(px, py, z))
	for i in 60:
		_stars.append(Vector2(_rng.randf(), _rng.randf()))

static func _proj(p: Vector3, r: float, c: Vector2, cy: float, sy: float, ct: float, stt: float) -> Vector3:
	var xr: float = p.x * cy - p.z * sy
	var zr: float = p.x * sy + p.z * cy
	var yr: float = p.y * ct - zr * stt
	var zf: float = p.y * stt + zr * ct
	return Vector3(c.x + xr * r, c.y - yr * r, zf)

func _frame(now: float, _delta: float, size: Vector2) -> void:
	var s := Vector2(maxf(size.x, 1.0), maxf(size.y, 1.0))
	if _bg == null:
		var g := Gradient.new()
		g.set_color(0, Color(0.01, 0.02, 0.06))
		g.set_color(1, Color(0.06, 0.05, 0.12))
		_bg = GradientTexture2D.new()
		_bg.gradient = g
		_bg.fill = 1
	draw_texture_rect(_bg, Rect2(Vector2.ZERO, s), false)
	for i in _stars.size():
		var tw: float = 0.25 + 0.25 * sin(now * 2.0 + float(i))
		draw_circle(_stars[i] * s, 1.2, Color(1, 1, 1, tw))
	var r: float = clampf(minf(s.x, s.y) * 0.36, 10.0, 1.0e9)
	var c: Vector2 = s * 0.5
	# atmosphere glow
	draw_circle(c, r * 1.18, Color(0.2, 0.6, 1.0, 0.04))
	draw_circle(c, r * 1.06, Color(0.25, 0.7, 1.0, 0.07))
	var yaw: float = now * 0.25
	var tilt: float = 0.41
	var cy: float = cos(yaw)
	var sy: float = sin(yaw)
	var ct: float = cos(tilt)
	var stt: float = sin(tilt)
	# wireframe rings with depth-shaded alpha
	for ri in _rings.size():
		var pts: PackedVector3Array = _rings[ri]
		var base: float = 0.32 if ri == 3 else 0.16
		var pp := PackedVector2Array()
		var zz := PackedFloat32Array()
		pp.resize(pts.size())
		zz.resize(pts.size())
		for j in pts.size():
			var pr: Vector3 = _proj(pts[j], r, c, cy, sy, ct, stt)
			pp[j] = Vector2(pr.x, pr.y)
			zz[j] = pr.z
		for j in pp.size() - 1:
			var zm: float = (zz[j] + zz[j + 1]) * 0.5
			var al: float = clampf(base * (0.35 + 0.65 * (zm * 0.5 + 0.5)), 0.03, 1.0)
			draw_line(pp[j], pp[j + 1], Color(0.3, 0.8, 1.0, al), 1.0)
	# continent dots, front hemisphere brighter
	for j in _land.size():
		var pr2: Vector3 = _proj(_land[j], r, c, cy, sy, ct, stt)
		if pr2.z > 0.0:
			draw_circle(Vector2(pr2.x, pr2.y), 2.4, Color(0.35, 0.95, 0.5, 0.85))
		else:
			draw_circle(Vector2(pr2.x, pr2.y), 1.1, Color(0.2, 0.5, 0.7, 0.18))
	# rim highlight
	draw_circle(c, r, Color(0.5, 0.85, 1.0, 0.10))
