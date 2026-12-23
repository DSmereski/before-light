extends "res://scripts/module_base.gd"
## Port of After Dark's Mountains (MOUNTAIN.AD), from the reference JS
## (after-dark-ref all/modules/mountains.js, checked against the module running
## under Wine at 8-bit with default settings).
##
## Fractal landscapes of the nine planets. MOUNTAIN.AD ships no artwork: the
## land is midpoint displacement - diamond-square - on a square grid, drawn a
## row at a time from the back, the planet choosing its colours and how much
## sea it has. As captured: the landscape fills the screen's width and runs off
## both sides, from a horizon about 30% down to a near edge near the bottom;
## the sky is plain black; the land is faceted into flat-shaded triangles, rough
## and spiky. "Mountains" is solid facets; "Webs" is a wire web of triangles
## over a flat sheet of water; Boundaries marks contours; Constructions stands
## columns on the plain; Highlands dots the ground. A finished picture stays up
## for a minute (60 s here; the capture stayed 45 s).
##
## The facets are filled without the JS's same-colour stroke (invisible on flat
## facets); colours are the reference's inferred ones (the 8-bit grab cannot
## show them). The canvas is capped at 1280 px wide - the original drew at
## 1024x768 and the facets are large, so the upscale stays true.

const VIEWS: Array = ["boundaries", "webs", "mountains", "constructions", "highlands", "random"]
const WATERS: Array = ["frame", "shell", "sheet", "surface", "solid", "random"]
const PLANETS: Array = ["mercury", "venus", "earth", "mars", "jupiter", "saturn", "uranus", "neptune", "pluto", "random"]
const COMPLEXITIES: Array = ["low", "medium", "high"]
const SIZE: Array = [5.0, 6.0, 7.0]
const ZOOMS: Array = ["far", "medium", "near"]
const DISTANCE: Array = [1.5, 1.15, 0.85]
## Low ground, high ground, peaks, sea ("" = none), sky and the water level.
const WORLDS: Dictionary = {
	"mercury": {"land": ["#4a4644", "#8a847c", "#d6d0c4"], "sea": "", "sky": "#000000", "level": 0.0},
	"venus": {"land": ["#6a4a10", "#c89a3a", "#f2dc90"], "sea": "#a8541a", "sky": "#40280c", "level": 0.3},
	"earth": {"land": ["#2e6a24", "#7a6a3c", "#f4f4f4"], "sea": "#1c4ca0", "sky": "#0a0a28", "level": 0.42},
	"mars": {"land": ["#6a200e", "#b44a22", "#e8a070"], "sea": "", "sky": "#1a0806", "level": 0.0},
	"jupiter": {"land": ["#7a4a2a", "#d8a870", "#f4e8d0"], "sea": "#a86a3a", "sky": "#1c1008", "level": 0.5},
	"saturn": {"land": ["#6a5a3a", "#c8b07a", "#f4ead0"], "sea": "#9a8a5a", "sky": "#14100a", "level": 0.35},
	"uranus": {"land": ["#2a6a70", "#6ac0c4", "#d0f4f4"], "sea": "#1a8a9a", "sky": "#04141a", "level": 0.45},
	"neptune": {"land": ["#101c6a", "#3a5ac8", "#a8c0f4"], "sea": "#1a2aa0", "sky": "#02041a", "level": 0.5},
	"pluto": {"land": ["#5a5a6a", "#a8aab8", "#f4f6ff"], "sea": "#8890a8", "sky": "#000000", "level": 0.2},
}
## Working-resolution cap (the original drew at 1024x768).
const CAP_W: int = 1280
## Seconds a finished picture stays up.
const REST_TIME: float = 60.0

@export var params: Dictionary = {"view": "random", "water": "surface", "planet": "random", "complexity": 1, "zoom": 1}

var _rng := RandomNumberGenerator.new()
var _view_param: String = "random"
var _water_param: String = "surface"
var _planet_param: String = "random"
var _n: int = 6
var _distance: float = 1.15
var _cw: int = 0
var _ch: int = 0
var _pix := PackedByteArray()
var _tex: ImageTexture
## Current picture's resolved choices.
var _v: String = "mountains"
var _wv: String = "surface"
var _lc0: Color = Color.GRAY
var _lc1: Color = Color.GRAY
var _lc2: Color = Color.WHITE
var _sea_id: String = ""
var _sea_c: Color = Color.BLUE
var _lvl: float = -1.0
## Diamond-square height field, flat (gsize x gsize), 0..1.
var _grid := PackedFloat32Array()
var _gsize: int = 0
var _row: int = 0
var _rest: float = 0.0

func _ready() -> void:
	_rng.seed = 0x4D544E
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_view_param = str(params.get("view", "random")).to_lower()
	if not VIEWS.has(_view_param):
		_view_param = "random"
	_water_param = str(params.get("water", "surface")).to_lower()
	if not WATERS.has(_water_param):
		_water_param = "surface"
	_planet_param = str(params.get("planet", "random")).to_lower()
	if not PLANETS.has(_planet_param):
		_planet_param = "random"
	_n = int(SIZE[clampi(int(params.get("complexity", 1)), 0, SIZE.size() - 1)])
	_distance = float(DISTANCE[clampi(int(params.get("zoom", 1)), 0, DISTANCE.size() - 1)])

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	var k: float = minf(1.0, float(CAP_W) / maxf(1.0, size.x))
	var cw: int = maxi(1, roundi(size.x * k))
	var ch: int = maxi(1, roundi(size.y * k))
	if cw != _cw or ch != _ch:
		_cw = cw
		_ch = ch
		_pix.resize(_cw * _ch * 4)
		_begin()
	if _grid.is_empty():
		return
	var rows_total: int = _gsize - 1
	if _row < rows_total:
		# The higher the complexity, the longer it takes - as it said.
		var rows: int = maxi(1, roundi(float(rows_total) * delta / 6.0))
		for i in range(rows):
			if _row >= rows_total:
				break
			_draw_row(_row)
			_row += 1
		_update_tex()
		if _row >= rows_total:
			_finish()
	else:
		_rest += delta
		# The captured picture stayed up for the whole 45 seconds.
		if _rest > REST_TIME:
			_begin()
			_update_tex()
	if _tex != null:
		draw_texture_rect(_tex, Rect2(Vector2.ZERO, size), false)

func _update_tex() -> void:
	var img := Image.create_from_data(_cw, _ch, false, Image.FORMAT_RGBA8, _pix)
	if img == null:
		return
	if _tex == null:
		_tex = ImageTexture.create_from_image(img)
	else:
		_tex.update(img)

func _pick(list: Array, count: int) -> String:
	var li := 0
	return str(list[_rng.randi_range(0, count - 1)])

func _begin() -> void:
	_v = _pick(VIEWS, 5) if _view_param == "random" else _view_param
	_wv = _pick(WATERS, 5) if _water_param == "random" else _water_param
	var planet := _pick(PLANETS, 9) if _planet_param == "random" else _planet_param
	var world: Dictionary = WORLDS[planet]
	var land: Array = world["land"]
	var li := 0
	_lc0 = _hex_col(str(land[li]))
	_lc1 = _hex_col(str(land[li + 1]))
	_lc2 = _hex_col(str(land[li + 2]))
	_sea_id = str(world["sea"])
	_sea_c = _hex_col(_sea_id) if _sea_id != "" else Color.BLUE
	_lvl = float(world["level"]) if _sea_id != "" else -1.0
	_grid = _terrain(_n, _rng.randf_range(0.55, 0.7))
	_row = 0
	_rest = 0.0
	# The original's sky is plain black.
	for o in range(0, _pix.size(), 4):
		_pix[o] = 0
		_pix[o + 1] = 0
		_pix[o + 2] = 0
		_pix[o + 3] = 255

## Midpoint displacement - diamond-square - on a (2^n + 1) grid, 0..1.
func _terrain(n: int, rough: float) -> PackedFloat32Array:
	var size: int = (1 << n) + 1
	_gsize = size
	var h := PackedFloat32Array()
	h.resize(size * size)
	var ci := 0
	h[ci] = _rng.randf()
	ci = size - 1
	h[ci] = _rng.randf()
	ci = (size - 1) * size
	h[ci] = _rng.randf()
	ci = (size - 1) * size + (size - 1)
	h[ci] = _rng.randf()
	var scale: float = 1.0
	var step: int = size - 1
	while step > 1:
		var half: int = step / 2
		for y in range(half, size, step):
			for x in range(half, size, step):
				var o: int = y * size + x
				h[o] = (h[(y - half) * size + (x - half)] + h[(y - half) * size + (x + half)] +
						h[(y + half) * size + (x - half)] + h[(y + half) * size + (x + half)]) / 4.0 \
						+ _rng.randf_range(-1.0, 1.0) * scale
		for y in range(0, size, half):
			var x_start: int = 0 if (y / half) % 2 == 1 else half
			for x in range(x_start, size, step):
				var sum := 0.0
				var cnt := 0
				if y >= half:
					sum += h[(y - half) * size + x]
					cnt += 1
				if y + half < size:
					sum += h[(y + half) * size + x]
					cnt += 1
				if x >= half:
					sum += h[y * size + (x - half)]
					cnt += 1
				if x + half < size:
					sum += h[y * size + (x + half)]
					cnt += 1
				h[y * size + x] = sum / float(cnt) + _rng.randf_range(-1.0, 1.0) * scale
		scale *= rough
		step = half
	var lo := INF
	var hi := -INF
	for o in range(h.size()):
		lo = minf(lo, h[o])
		hi = maxf(hi, h[o])
	var span: float = maxf(1e-9, hi - lo)
	for o in range(h.size()):
		h[o] = (h[o] - lo) / span
	return h

## Grid point to screen: the grid lies flat, seen from above the near edge.
func _project(gx: int, gy: int, z: float) -> Vector2:
	var size: int = _gsize - 1
	var X: float = float(gx) / float(size) - 0.5
	var Y: float = 1.0 - float(gy) / float(size)
	# As captured: the land runs off both sides, its far edge about 30% of the
	# way down the screen, its near edge about 90%; Zoom moves the eye in or out.
	var depth: float = 1.0 + Y * 0.8
	var near: float = 1.15 / _distance
	var ground: float = float(_ch) * 0.30 + float(_ch) * 0.72 * pow(1.0 - Y, 1.4)
	return Vector2(float(_cw) / 2.0 + X * float(_cw) * 1.5 * near / depth,
			ground - z * float(_ch) * 0.32 * near / depth)

func _z(gx: int, gy: int) -> float:
	var v: float = _grid[gy * _gsize + gx]
	if _lvl >= 0.0:
		v = maxf(v, _lvl)
	return v

func _colour(z: float, light: float) -> Color:
	var t: float = clampf(z, 0.0, 1.0)
	var c: Color
	if t < 0.5:
		c = _lc0.lerp(_lc1, t / 0.5)
	else:
		var m: float = maxf(0.0, (t - 0.5) / 0.5)
		m *= m
		c = _lc1.lerp(_lc2, m)
	return Color(c.r * light, c.g * light, c.b * light)

## One row of the grid, from the back forward.
func _draw_row(gy: int) -> void:
	var size: int = _gsize - 1
	for gx in range(size):
		var zs0: float = _z(gx, gy)
		var zs1: float = _z(gx + 1, gy)
		var zs2: float = _z(gx + 1, gy + 1)
		var zs3: float = _z(gx, gy + 1)
		var p0: Vector2 = _project(gx, gy, zs0)
		var p1: Vector2 = _project(gx + 1, gy, zs1)
		var p2: Vector2 = _project(gx + 1, gy + 1, zs2)
		var p3: Vector2 = _project(gx, gy + 1, zs3)
		var wet: bool = _lvl >= 0.0 and _grid[gy * _gsize + gx] <= _lvl and _grid[(gy + 1) * _gsize + (gx + 1)] <= _lvl
		var avg: float = (zs0 + zs1 + zs2 + zs3) / 4.0
		# Light from the left and behind: brighter where the ground faces it.
		var slope: float = (zs0 + zs3 - zs1 - zs2) * 3.0 + (zs0 + zs1 - zs2 - zs3) * 2.0
		var light: float = clampf(0.85 + slope, 0.35, 1.3)
		if wet:
			_sea(p0, p1, p2, p3)
			continue
		match _v:
			"mountains":
				# Two flat-shaded triangles a cell, as the original's facets are.
				var l1: float = clampf(0.85 + (zs0 - zs1) * 4.0 + (zs0 - zs3) * 3.0, 0.35, 1.3)
				var l2: float = clampf(0.85 + (zs3 - zs2) * 4.0 + (zs1 - zs2) * 3.0, 0.35, 1.3)
				_fill_tri(p0, p1, p3, _colour((zs0 + zs1 + zs3) / 3.0, l1), 1.0)
				_fill_tri(p1, p2, p3, _colour((zs1 + zs2 + zs3) / 3.0, l2), 1.0)
			"webs":
				_quad_line(p0, p1, p2, p3, _colour(avg, 1.1), 1.0)
			"boundaries":
				# Only where the height crosses a contour.
				var band: int = floori(zs0 * 10.0)
				if band != floori(zs1 * 10.0) or band != floori(zs3 * 10.0):
					var col := _colour(float(band) / 10.0, 1.2)
					_rect_fill(p0.x, p0.y, 2.0, 2.0, col, 1.0)
					_rect_fill((p0.x + p1.x) / 2.0, (p0.y + p1.y) / 2.0, 2.0, 2.0, col, 1.0)
			"constructions":
				# Columns standing on the plain, each as high as its ground.
				var base: Vector2 = _project(gx, gy, 0.0 if _lvl < 0.0 else _lvl)
				var wide: float = p1.x - p0.x
				_rect_fill(p0.x, p0.y, wide * 0.8, base.y - p0.y, _colour(zs0, light * 0.8), 1.0)
				_rect_fill(p0.x, p0.y - 2.0, wide * 0.8, 3.0, _colour(zs0, 1.25), 1.0)
			_:
				# Highlands: the ground as points, thicker where it is high.
				var r: float = 1.0 + avg * 2.5
				_rect_fill(p0.x, p0.y, r, r, _colour(avg, light), 1.0)

func _sea(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> void:
	if _wv == "frame":
		return
	match _wv:
		"shell":
			_quad_line(a, b, c, d, _sea_c, 1.0)
		"sheet":
			_quad_fill(a, b, c, d, _sea_c, 0.45)
			_quad_line(a, b, c, d, _sea_c, 1.0)
		"solid":
			_quad_fill(a, b, c, d, _sea_c, 1.0)
			_quad_line(a, b, c, d, _sea_c, 1.0)
		_:
			# Surface: flat fill with a faint white edge.
			_quad_fill(a, b, c, d, _sea_c, 1.0)
			_quad_line(a, b, c, d, Color(1.0, 1.0, 1.0, 0.08), 1.0)

## Frame and Solid water draw round the edge of the sea once the land is done.
func _finish() -> void:
	if _sea_id == "":
		return
	var size: int = _gsize - 1
	var a: Vector2 = _project(0, 0, _lvl)
	var b: Vector2 = _project(size, 0, _lvl)
	var c: Vector2 = _project(size, size, _lvl)
	var d: Vector2 = _project(0, size, _lvl)
	if _wv == "frame":
		_line(a, b, _sea_c, 2.0)
		_line(b, c, _sea_c, 2.0)
		_line(c, d, _sea_c, 2.0)
		_line(d, a, _sea_c, 2.0)
	elif _wv == "solid":
		# The front of the slab of water.
		var down: Vector2 = _project(0, size, 0.0)
		var col := Color(_sea_c.r * 0.55, _sea_c.g * 0.55, _sea_c.b * 0.55)
		_rect_fill(d.x, d.y, c.x - d.x, maxf(4.0, down.y - d.y), col, 1.0)

# ------------------------------------------------------------- raster ----

func _blend_px(o: int, col: Color, alpha: float) -> void:
	if o < 0 or o + 3 >= _pix.size():
		return
	var x: int = roundi(clampf(col.r * 255.0, 0.0, 255.0))
	var y: int = roundi(clampf(col.g * 255.0, 0.0, 255.0))
	var z: int = roundi(clampf(col.b * 255.0, 0.0, 255.0))
	if alpha >= 1.0:
		_pix[o] = x
		_pix[o + 1] = y
		_pix[o + 2] = z
	else:
		var ia: float = 1.0 - alpha
		_pix[o] = int(roundf(float(col.r * 255.0) * alpha + float(_pix[o]) * ia))
		_pix[o + 1] = int(roundf(float(col.g * 255.0) * alpha + float(_pix[o + 1]) * ia))
		_pix[o + 2] = int(roundf(float(col.b * 255.0) * alpha + float(_pix[o + 2]) * ia))
	_pix[o + 3] = 255

func _edge_x(p: Vector2, q: Vector2, sy: float, xs: PackedFloat32Array) -> void:
	if (p.y <= sy and q.y > sy) or (q.y <= sy and p.y > sy):
		xs.append(p.x + (sy - p.y) / (q.y - p.y) * (q.x - p.x))

func _fill_tri(a: Vector2, b: Vector2, c: Vector2, col: Color, alpha: float) -> void:
	var y0: int = maxi(0, floori(minf(a.y, minf(b.y, c.y))))
	var y1: int = mini(_ch - 1, ceili(maxf(a.y, maxf(b.y, c.y))))
	for y in range(y0, y1 + 1):
		var sy: float = float(y) + 0.5
		var xs := PackedFloat32Array()
		_edge_x(a, b, sy, xs)
		_edge_x(b, c, sy, xs)
		_edge_x(c, a, sy, xs)
		if xs.size() < 2:
			continue
		xs.sort()
		var xi := 0
		var xj := 1
		var xa: int = maxi(0, ceili(xs[xi] - 0.5))
		var xb: int = mini(_cw - 1, floori(xs[xj] - 0.5))
		for x in range(xa, xb + 1):
			_blend_px((y * _cw + x) * 4, col, alpha)

func _quad_fill(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color, alpha: float) -> void:
	_fill_tri(a, b, c, col, alpha)
	_fill_tri(a, c, d, col, alpha)

func _line(p: Vector2, q: Vector2, col: Color, width: float) -> void:
	var steps: int = maxi(1, roundi(maxf(absf(q.x - p.x), absf(q.y - p.y))))
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var x: float = p.x + (q.x - p.x) * t
		var y: float = p.y + (q.y - p.y) * t
		if width <= 1.5:
			_blend_px((int(y) * _cw + int(x)) * 4, col, 1.0)
		else:
			var r: float = width / 2.0
			for yy in range(int(y - r), int(y + r) + 1):
				for xx in range(int(x - r), int(x + r) + 1):
					_blend_px((yy * _cw + xx) * 4, col, 1.0)

func _quad_line(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color, width: float) -> void:
	_line(a, b, col, width)
	_line(b, c, col, width)
	_line(c, d, col, width)
	_line(d, a, col, width)

func _rect_fill(x: float, y: float, w: float, h: float, col: Color, alpha: float) -> void:
	var x0: int = maxi(0, floori(x))
	var x1: int = mini(_cw - 1, ceili(x + w) - 1)
	var y0: int = maxi(0, floori(y))
	var y1: int = mini(_ch - 1, ceili(y + h) - 1)
	for yy in range(y0, y1 + 1):
		for xx in range(x0, x1 + 1):
			_blend_px((yy * _cw + xx) * 4, col, alpha)

func _hx(s: String, at: int) -> int:
	var digits := "0123456789abcdef"
	return digits.find(String.chr(s.unicode_at(at))) * 16 + digits.find(String.chr(s.unicode_at(at + 1)))

func _hex_col(c: String) -> Color:
	if c == "" or c.length() < 7:
		return Color.MAGENTA
	var s := c.substr(1, 6)
	return Color(float(_hx(s, 0)) / 255.0, float(_hx(s, 2)) / 255.0, float(_hx(s, 4)) / 255.0)
