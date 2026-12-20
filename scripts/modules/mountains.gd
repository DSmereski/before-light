extends "res://scripts/module_base.gd"
## Mountains — wireframe ridge flythrough built from layered looping 1D heightmaps.

const LAYERS := 4
const PERIOD := 256
const PTS := 140
const COUNTS: Array[int] = [4, 8, 16, 32, 64, 128, 256]

var _heights: Array[PackedFloat32Array] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 0xBEEF
	for l in LAYERS:
		_heights.append(_make_layer())

func _make_layer() -> PackedFloat32Array:
	var tables: Array[PackedFloat32Array] = []
	var amps: Array[float] = []
	var amp := 1.0
	for c in COUNTS:
		var t := PackedFloat32Array()
		t.resize(c)
		for i in c:
			t[i] = _rng.randf()
		tables.append(t)
		amps.append(amp)
		amp *= 0.55
	var tot := 0.0
	for a in amps:
		tot += a
	var out := PackedFloat32Array()
	out.resize(PERIOD)
	for i in PERIOD:
		var s := 0.0
		for o in tables.size():
			var n: int = tables[o].size()
			var g := float(i) * float(n) / float(PERIOD)
			var idx := int(floorf(g))
			var f := g - float(idx)
			f = f * f * (3.0 - 2.0 * f)
			var v0: float = tables[o][idx % n]
			var v1: float = tables[o][(idx + 1) % n]
			s += lerpf(v0, v1, f) * amps[o]
		out[i] = s / tot
	return out

func _sample(arr: PackedFloat32Array, x: float) -> float:
	var i := int(floorf(x)) % PERIOD
	var f := x - floorf(x)
	return lerpf(float(arr[i]), float(arr[(i + 1) % PERIOD]), f)

func _ridge(pts: PackedVector2Array, base_y: float, fill: Color, line: Color, lw: float) -> void:
	var poly := PackedVector2Array()
	poly.append(Vector2(pts[0].x, base_y))
	for p in pts:
		poly.append(p)
	poly.append(Vector2(pts[pts.size() - 1].x, base_y))
	draw_colored_polygon(poly, fill)
	draw_polyline(pts, line, lw)
	for k in range(0, pts.size(), 6):
		draw_line(pts[k], Vector2(pts[k].x, base_y),
				Color(line.r, line.g, line.b, line.a * 0.35), 1.0)

func _frame(now: float, _delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.02, 0.05), true)
	for b in 8:
		var t := float(b) / 8.0
		draw_rect(Rect2(Vector2(0, size.y * t), Vector2(size.x, size.y * 0.125)),
				Color(0.02, 0.03, 0.07).lerp(Color(0.32, 0.16, 0.1), t * t))
	draw_circle(Vector2(size.x * 0.76, size.y * 0.26), minf(size.x, size.y) * 0.035,
			Color(1.0, 0.9, 0.7, 0.9))
	for l in LAYERS:
		var t2 := float(l) / float(LAYERS - 1)
		var span := lerpf(192.0, 96.0, t2)
		var speed := lerpf(6.0, 26.0, t2)
		var off := fmod(now * speed, float(PERIOD))
		var base_y := lerpf(size.y * 0.55, size.y * 0.99, t2)
		var amp := size.y * lerpf(0.05, 0.16, t2)
		var pts := PackedVector2Array()
		for p in PTS:
			var xf := float(p) / float(PTS - 1)
			var h := _sample(_heights[l], fmod(xf * span + off, float(PERIOD)))
			pts.append(Vector2(xf * size.x, base_y - h * amp))
		var line := Color(0.25, 0.5, 0.8).lerp(Color(0.5, 0.95, 1.0), t2)
		line.a = lerpf(0.45, 0.95, t2)
		var fill := Color(line.r, line.g, line.b, 1.0).darkened(0.78)
		_ridge(pts, base_y, fill, line, lerpf(1.0, 2.0, t2))
