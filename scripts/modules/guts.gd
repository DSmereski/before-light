extends "res://scripts/module_base.gd"
## Guts -- pulsing organic mass: two beating heart lobes joined by a vein,
## orbited by wobbling wandering cells, all driven by a double-thump pulse.

const BEAT := 1.15
var _rng := RandomNumberGenerator.new()
var _cells: Array[Dictionary] = []
var _specks: PackedVector2Array = PackedVector2Array()
var _bg: GradientTexture2D = null

func _ready() -> void:
	_rng.seed = 0x6C75
	_cells.append(_cell(1, 0.47, 0.47, 0.16, Color(0.85, 0.15, 0.25)))
	_cells.append(_cell(1, 0.55, 0.52, 0.14, Color(0.75, 0.12, 0.35)))
	for i in 4:
		var cols := [Color(0.55, 0.25, 0.75), Color(0.2, 0.6, 0.7), Color(0.85, 0.5, 0.15), Color(0.3, 0.7, 0.4)]
		_cells.append(_cell(0, _rng.randf_range(0.15, 0.85), _rng.randf_range(0.15, 0.85),
			_rng.randf_range(0.05, 0.09), cols[i % cols.size()]))
	for i in 24:
		_specks.append(Vector2(_rng.randf(), _rng.randf()))

func _cell(role: int, cx0: float, cy0: float, r: float, col: Color) -> Dictionary:
	return {
		"role": role,
		"cx0": cx0, "ax": _rng.randf_range(0.0, 0.06), "wx": _rng.randf_range(0.1, 0.3),
		"cy0": cy0, "ay": _rng.randf_range(0.0, 0.06), "wy": _rng.randf_range(0.1, 0.3),
		"ph": _rng.randf_range(0.0, TAU),
		"r": r,
		"col": col,
		"mp": _rng.randf_range(0.0, TAU),
	}

func _blob_pts(center: Vector2, rad: float, morph: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for v in n:
		var a: float = float(v) * TAU / float(maxi(n, 3))
		var rr: float = rad * (1.0 + 0.10 * sin(5.0 * a + morph) + 0.07 * sin(8.0 * a - morph * 0.7))
		pts.append(center + Vector2(cos(a), sin(a)) * rr)
	pts.append(pts[0])
	return pts

func _frame(now: float, _delta: float, size: Vector2) -> void:
	var s := Vector2(maxf(size.x, 1.0), maxf(size.y, 1.0))
	if _bg == null:
		var g := Gradient.new()
		g.set_color(0, Color(0.06, 0.02, 0.05))
		g.set_color(1, Color(0.14, 0.04, 0.08))
		_bg = GradientTexture2D.new()
		_bg.gradient = g
		_bg.fill = 1
	draw_texture_rect(_bg, Rect2(Vector2.ZERO, s), false)
	# double-thump pulse envelope
	var t: float = fmod(now, BEAT) / BEAT
	var e: float = pow(maxf(sin(PI * t), 0.0), 3.0) + 0.5 * pow(maxf(sin(PI * (t - 0.16)), 0.0), 3.0)
	e = clampf(e, 0.0, 1.2)
	# floating specks
	for i in _specks.size():
		var sp: Vector2 = _specks[i]
		var px: float = 0.5 + 0.42 * sin(now * 0.13 + float(i) * 2.4)
		var py: float = 0.5 + 0.42 * sin(now * 0.17 + float(i) * 1.7)
		var al: float = 0.15 + 0.15 * sin(now * 3.0 + float(i))
		draw_circle(Vector2(px, py) * s, 1.4, Color(1, 0.9, 0.9, al))
	# heartbeat glow behind lobes
	var mid := Vector2(0.51, 0.495) * s
	draw_circle(mid, minf(s.x, s.y) * 0.2 * (1.0 + 0.3 * e), Color(1, 0.2, 0.3, 0.06 + 0.10 * e))
	# vein between the two lobes
	if _cells.size() >= 2:
		var c0: Dictionary = _cells[0]
		var c1: Dictionary = _cells[1]
		var p0: Vector2 = Vector2(c0["cx0"] + c0["ax"] * sin(now * c0["wx"] + c0["ph"]),
			c0["cy0"] + c0["ay"] * sin(now * c0["wy"] + c0["ph"])) * s
		var p1: Vector2 = Vector2(c1["cx0"] + c1["ax"] * sin(now * c1["wx"] + c1["ph"]),
			c1["cy0"] + c1["ay"] * sin(now * c1["wy"] + c1["ph"])) * s
		draw_line(p0, p1, Color(0.7, 0.1, 0.2, 0.5), maxf(s.y * 0.008 * (0.4 + e), 1.0))
	# cells
	for i in _cells.size():
		var cd: Dictionary = _cells[i]
		var role: int = cd["role"]
		var cx: float = cd["cx0"] + cd["ax"] * sin(now * cd["wx"] + cd["ph"])
		var cy: float = cd["cy0"] + cd["ay"] * sin(now * cd["wy"] + cd["ph"] * 1.3)
		var center: Vector2 = Vector2(clampf(cx, 0.02, 0.98), clampf(cy, 0.02, 0.98)) * s
		var rbase: float = cd["r"]
		var col: Color = cd["col"]
		var mp: float = cd["mp"]
		var scale: float = 1.0 + (0.14 if role == 1 else 0.05) * e
		var rad: float = rbase * minf(s.x, s.y) * scale
		var pts: PackedVector2Array = _blob_pts(center, rad, now * 1.3 + mp, 24)
		draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.32))
		draw_polyline(pts, Color(minf(col.r + 0.25, 1.0), minf(col.g + 0.25, 1.0), minf(col.b + 0.25, 1.0), 0.8),
			maxf(s.y * 0.0022, 1.0))
		# nucleus drifting inside
		var nuc: Vector2 = center + Vector2(cos(now * 0.5 + float(i)), sin(now * 0.4 + float(i))) * rad * 0.15
		draw_circle(nuc, maxf(rad * 0.32, 1.0), Color(col.r * 0.6, col.g * 0.6, col.b * 0.6, 0.85))
		# organelles
		for o in 2:
			var oa: float = now * (1.0 + float(i) * 0.1) + float(o) * PI
			draw_circle(center + Vector2(cos(oa), sin(oa)) * rad * 0.55, maxf(rad * 0.09, 1.0),
				Color(col.r, col.g, col.b, 0.6))
