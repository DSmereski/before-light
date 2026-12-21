extends Node2D
## Splight — moving spotlights reveal hidden words and shapes on a dark wall.

const WORDS := ["AFTER DARK", "SPLIGHT", "MOONLIGHT", "NEON", "SHADOWS",
	"DREAMS", "1989", "GLOW", "MIDNIGHT"]
var _t := 0.0
var _sz := Vector2.ZERO
var _lay_s := Vector2.ZERO
var _font: Font = ThemeDB.fallback_font
var _words: Array[Dictionary] = []
var _polys: Array[Dictionary] = []
const SHAPE_COLS: Array[Color] = [
	Color(1.0, 0.4, 0.45), Color(0.4, 0.8, 1.0), Color(0.6, 1.0, 0.5),
	Color(1.0, 0.85, 0.3), Color(0.85, 0.5, 1.0), Color(1.0, 0.6, 0.8),
]

func _process(delta: float) -> void:
	_t += clampf(delta, 0.0, 0.1)
	var s := get_viewport_rect().size
	if s.x < 2.0 or s.y < 2.0:
		return
	if _lay_s != s:
		_layout(s)
	_sz = s
	queue_redraw()

func _star_pts(c: Vector2, r_out: float, r_in: float, rot: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(11):
		var rr := r_out if i % 2 == 0 else r_in
		var a := rot + TAU * float(i) / 10.0
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	return pts

func _shape_pts(rng: RandomNumberGenerator, size: float) -> PackedVector2Array:
	var kind := rng.randi_range(0, 2)
	var pts := PackedVector2Array()
	match kind:
		0:
			for i in range(4):
				var a := -PI / 2.0 + TAU * float(i) / 3.0
				pts.append(Vector2(cos(a), sin(a)) * size)
		1:
			return _star_pts(Vector2.ZERO, size, size * 0.45, rng.randf() * TAU)
		_:
			for i in range(17):
				var a := TAU * float(i) / 16.0
				pts.append(Vector2(cos(a), sin(a)) * size)
	return pts

func _layout(s: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	_words.clear()
	_polys.clear()
	_lay_s = s
	for w in WORDS:
		var fs := int(rng.randf_range(18.0, 64.0))
		var pos := Vector2(rng.randf_range(s.x * 0.04, s.x * 0.82),
			rng.randf_range(s.y * 0.12, s.y * 0.94))
		_words.append({"text": w, "pos": pos, "size": fs,
			"anchor": pos + Vector2(float(w.length()) * float(fs) * 0.28, -float(fs) * 0.35)})
	for i in range(14):
		var size := rng.randf_range(minf(s.x, s.y) * 0.02, minf(s.x, s.y) * 0.06)
		var anchor := Vector2(rng.randf_range(s.x * 0.04, s.x * 0.94),
			rng.randf_range(s.y * 0.06, s.y * 0.94))
		var raw := _shape_pts(rng, size)
		var pts := PackedVector2Array()
		for v in raw:
			pts.append(v + anchor)
		_polys.append({"pts": pts,
			"col": SHAPE_COLS[i % SHAPE_COLS.size()], "anchor": anchor})

func _illum(p: Vector2, lights: Array, rad: float) -> float:
	var best := 0.0
	for L in lights:
		var d: float = p.distance_to(L)
		best = maxf(best, pow(clampf(1.0 - d / maxf(rad, 1.0), 0.0, 1.0), 1.6))
	return best

func _draw() -> void:
	if _sz.x < 2.0 or _sz.y < 2.0 or _lay_s == Vector2.ZERO:
		return
	draw_rect(Rect2(Vector2.ZERO, _sz), Color(0.045, 0.045, 0.06), true)
	var rad := clampf(minf(_sz.x, _sz.y) * 0.16, 40.0, 400.0)
	var lights: Array = [
		_sz * 0.5 + Vector2(sin(_t * 0.31) * _sz.x * 0.33, sin(_t * 0.23 + 1.3) * _sz.y * 0.30),
		_sz * 0.5 + Vector2(sin(_t * 0.19 + 2.6) * _sz.x * 0.30, sin(_t * 0.27 + 0.4) * _sz.y * 0.33),
	]
	for wd in _words:
		var illum := _illum(wd["anchor"], lights, rad)
		var fs: int = wd["size"]
		draw_string(_font, wd["pos"], String(wd["text"]), HORIZONTAL_ALIGNMENT_LEFT,
			-1, fs, Color(0.6, 0.65, 0.8, 0.05))
		if illum > 0.01:
			draw_string(_font, wd["pos"], String(wd["text"]), HORIZONTAL_ALIGNMENT_LEFT,
				-1, fs, Color(0.95, 0.95, 1.0, illum * 0.95))
	for pd in _polys:
		var illum2 := _illum(pd["anchor"], lights, rad)
		var col: Color = pd["col"]
		draw_colored_polygon(pd["pts"], Color(col.r, col.g, col.b, 0.05))
		if illum2 > 0.01:
			draw_colored_polygon(pd["pts"], Color(col.r, col.g, col.b, illum2 * 0.9))
	for L in lights:
		for k in range(6):
			var rr := rad * float(k + 1) / 6.0
			draw_circle(L, maxf(rr * 0.98, 1.0),
				Color(1.0, 0.97, 0.88, 0.045 * float(6 - k)))
		draw_circle(L, maxf(rad * 0.12, 2.0), Color(1.0, 1.0, 0.95, 0.5))
