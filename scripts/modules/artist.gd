extends "res://scripts/module_base.gd"
## The Artist -- abstract painting robot laying random confident brushstrokes
## onto a canvas over minutes; when the canvas fills up, a fresh one begins.

const MAX_STROKES := 96
const PALETTE: Array[Color] = [
	Color(0.85, 0.16, 0.13),
	Color(0.95, 0.65, 0.10),
	Color(0.13, 0.36, 0.72),
	Color(0.11, 0.55, 0.34),
	Color(0.62, 0.20, 0.55),
	Color(0.10, 0.10, 0.12),
	Color(0.98, 0.85, 0.25),
	Color(0.20, 0.65, 0.75),
]

var _rng := RandomNumberGenerator.new()
var _strokes: Array[Dictionary] = []
var _active: Dictionary = {}
var _next_at: float = 0.4
var _full_since: float = -1.0
var _bg: GradientTexture2D = null

func _ready() -> void:
	_rng.seed = 0xA175

func _make_stroke() -> Dictionary:
	var p0 := Vector2(_rng.randf_range(0.06, 0.94), _rng.randf_range(0.08, 0.92))
	var p2 := Vector2(_rng.randf_range(0.06, 0.94), _rng.randf_range(0.08, 0.92))
	if p0.distance_to(p2) < 0.12:
		p2 = Vector2(clampf(p2.x + 0.3, 0.04, 0.96), clampf(p2.y + 0.2, 0.04, 0.96))
	var ctrl := (p0 + p2) * 0.5 + Vector2(_rng.randf_range(-0.18, 0.18), _rng.randf_range(-0.18, 0.18))
	var pts := PackedVector2Array()
	for i in 9:
		var t: float = float(i) / 8.0
		var a: Vector2 = p0.lerp(ctrl, t)
		var b: Vector2 = ctrl.lerp(p2, t)
		pts.append(a.lerp(b, t) + Vector2(_rng.randf_range(-0.008, 0.008), _rng.randf_range(-0.008, 0.008)))
	return {
		"pts": pts,
		"col": PALETTE[_rng.randi_range(0, PALETTE.size() - 1)],
		"w": _rng.randf_range(0.005, 0.018),
	}

func _frame(now: float, delta: float, size: Vector2) -> void:
	var s := Vector2(maxf(size.x, 1.0), maxf(size.y, 1.0))
	if _bg == null:
		var g := Gradient.new()
		g.set_color(0, Color(0.05, 0.05, 0.08))
		g.set_color(1, Color(0.12, 0.10, 0.14))
		_bg = GradientTexture2D.new()
		_bg.gradient = g
		_bg.fill = 1
	draw_texture_rect(_bg, Rect2(Vector2.ZERO, s), false)
	var pad := Vector2(s.x * 0.05, s.y * 0.05)
	var canvas_rect := Rect2(pad, s - pad * 2.0)
	draw_rect(canvas_rect, Color(0.94, 0.92, 0.87))
	# stroke lifecycle
	if _active.is_empty():
		if _strokes.size() >= MAX_STROKES:
			if _full_since < 0.0:
				_full_since = now
			elif now - _full_since > 3.0:
				_strokes.clear()
				_full_since = -1.0
		elif now >= _next_at:
			_active = _make_stroke()
			_active["i"] = 1
	else:
		var ap: PackedVector2Array = _active["pts"]
		var shown: int = int(_active["i"]) + maxi(1, int(delta * 14.0))
		if shown >= ap.size():
			_strokes.append(_active)
			_active = {}
			_next_at = now + _rng.randf_range(0.5, 1.6)
			if _strokes.size() >= MAX_STROKES:
				_full_since = now
		else:
			_active["i"] = shown
	# finished strokes
	for st in _strokes:
		var sp: PackedVector2Array = st["pts"]
		var sc: Color = st["col"]
		var sw: float = st["w"]
		if sp.size() >= 2:
			var scaled := PackedVector2Array()
			scaled.resize(sp.size())
			for j in sp.size():
				scaled[j] = sp[j] * s
			draw_polyline(scaled, sc, maxf(sw * s.y, 1.0))
	# active stroke being painted + robot arm
	if not _active.is_empty():
		var ap2: PackedVector2Array = _active["pts"]
		var n2: int = mini(int(_active["i"]), ap2.size())
		if n2 >= 2:
			var ac: Color = _active["col"]
			var aw: float = _active["w"]
			var part := PackedVector2Array()
			for j in n2:
				part.append(ap2[j] * s)
			draw_polyline(part, ac, maxf(aw * s.y, 1.0))
			var tip: Vector2 = ap2[n2 - 1] * s
			draw_circle(tip, maxf(s.y * 0.006, 1.5), ac.lightened(0.35))
			var anchor := Vector2(s.x * 0.03, s.y * 0.05)
			var d: Vector2 = tip - anchor
			var n: Vector2 = Vector2.UP
			if d.length() > 1.0e-4:
				n = d.normalized()
			var elbow: Vector2 = (anchor + tip) * 0.5 + Vector2(-n.y, n.x) * minf(s.x, s.y) * 0.05
			var gray := Color(0.45, 0.48, 0.55)
			draw_line(anchor, elbow, gray, maxf(s.y * 0.004, 1.5))
			draw_line(elbow, tip, gray, maxf(s.y * 0.003, 1.0))
			draw_circle(anchor, maxf(s.y * 0.012, 2.0), gray)
			draw_circle(elbow, maxf(s.y * 0.008, 1.5), gray)
	# canvas frame on top
	draw_rect(canvas_rect, Color(0.55, 0.52, 0.45), false, 2.0)
