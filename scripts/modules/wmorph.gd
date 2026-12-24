extends "res://scripts/module_base.gd"
## Word Morph — After Dark's WMORPH.AD ships its real content in
## assets/ad/wmorph/index.json: seven words ('clock', 'pipecleaner man',
## 'the athletes', 'underwater', 'ribit', 'all aboard', 'my first morph'),
## each defined as pixel outlines (frames of polylines of [x,y] points with an
## rgb colour and the word's box size). The module morphs these pictures into
## each other. The previous port ignored the shipped geometry and flew font
## glyphs around; this version draws the actual point clouds and interpolates
## points between consecutive words. Where the two words have different point
## counts, the extra points fade in/out at their own spots.

const INDEX_PATH := "res://assets/ad/wmorph/index.json"
const HOLD := 1.6
const MORPH := 1.4
const MAX_PTS := 4000


class Shape:
	var pts: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var size: Vector2 = Vector2.ONE


var _shapes: Array = []          # Array[Shape] in word order
var _names: PackedStringArray = PackedStringArray()
var _loaded := false


func _ready() -> void:
	if not FileAccess.file_exists(INDEX_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(INDEX_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var morphs: Variant = parsed.get("morphs", {})
	if typeof(morphs) != TYPE_DICTIONARY:
		return
	var names: Array = morphs.keys()
	names.sort()
	for n in names:
		var entry: Variant = morphs[n]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var sh := Shape.new()
		var sz: Array = entry.get("size", [1, 1])
		sh.size = Vector2(maxf(float(sz[0]), 1.0), maxf(float(sz[1]), 1.0))
		var frames: Array = entry.get("frames", [])
		if frames.is_empty():
			continue
		# frame 0 is the resting pose of the word picture
		var polys: Array = frames[0]
		var total: int = 0
		for p in polys:
			total += int(p.get("pts", []).size()) / 2
		var step: int = maxi(1, int(ceilf(float(total) / float(MAX_PTS))))
		var si: int = 0
		for poly in polys:
			var rgb: Array = poly.get("rgb", [255, 255, 255])
			var col := Color(float(rgb[0]) / 255.0, float(rgb[1]) / 255.0,
					float(rgb[2]) / 255.0)
			var pts: Array = poly.get("pts", [])
			var i: int = 0
			while i + 1 < pts.size():
				if si % step == 0:
					sh.pts.append(Vector2(float(pts[i]), float(pts[i + 1])))
					sh.cols.append(col)
				i += 2
				si += 1
		if sh.pts.size() > 0:
			_shapes.append(sh)
			_names.append(str(n))
	_loaded = _shapes.size() > 0


func _scale_for(sh: Shape, size: Vector2) -> float:
	return minf(size.x * 0.7 / maxf(sh.size.x, 1.0),
			size.y * 0.55 / maxf(sh.size.y, 1.0))


func _place(sh: Shape, p: Vector2, size: Vector2) -> Vector2:
	var k: float = _scale_for(sh, size)
	return size * 0.5 + (p - sh.size * 0.5) * k


func _dot_size(sh: Shape, size: Vector2) -> float:
	return maxf(1.0, floorf(_scale_for(sh, size)))


func _draw_shape(sh: Shape, size: Vector2, alpha: float, now: float,
		wobble: float) -> void:
	var d: float = _dot_size(sh, size)
	for i in sh.pts.size():
		var p: Vector2 = _place(sh, sh.pts[i], size)
		if wobble > 0.0:
			p += Vector2(sin(now * 7.0 + float(i)), cos(now * 6.0 + float(i) * 1.7)) \
					* wobble * d
		var c: Color = sh.cols[i]
		draw_rect(Rect2(p, Vector2(d, d)), Color(c.r, c.g, c.b, alpha))


func _frame(now: float, _delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.08), true)
	if not _loaded:
		return
	var cycle: float = HOLD + MORPH
	var n: int = _shapes.size()
	var cyc_idx: int = int(floorf(now / cycle)) % n
	var next_idx: int = (cyc_idx + 1) % n
	var raw: float = fmod(now, cycle)
	var p: float = 0.0 if raw < HOLD else clampf((raw - HOLD) / MORPH, 0.0, 1.0)
	p = smoothstep(0.0, 1.0, p)
	var a: Shape = _shapes[cyc_idx]
	var b: Shape = _shapes[next_idx]
	if p <= 0.001:
		_draw_shape(a, size, 1.0, now, 0.0)
	elif p >= 0.999:
		_draw_shape(b, size, 1.0, now, 0.0)
	else:
		# shared points travel from A's cloud to B's cloud; leftovers fade
		var shared: int = mini(a.pts.size(), b.pts.size())
		var d: float = maxf(_dot_size(a, size), _dot_size(b, size))
		for i in shared:
			var pa: Vector2 = _place(a, a.pts[i], size)
			var pb: Vector2 = _place(b, b.pts[i], size)
			var pos: Vector2 = pa.lerp(pb, p)
			pos += Vector2(sin(now * 9.0 + float(i)), cos(now * 8.0 + float(i))) \
					* sin(PI * p) * d
			var ca: Color = a.cols[i]
			var cb: Color = b.cols[i]
			var col := Color(lerpf(ca.r, cb.r, p), lerpf(ca.g, cb.g, p),
					lerpf(ca.b, cb.b, p), 1.0)
			draw_rect(Rect2(pos, Vector2(d, d)), col)
		if a.pts.size() > shared:
			_draw_tail(a, size, 1.0 - p, shared)
		if b.pts.size() > shared:
			_draw_tail(b, size, p, shared)
	# caption with the two words in play
	var font: Font = ThemeDB.fallback_font
	if font != null:
		var cap: String = _names[cyc_idx].to_upper()
		if p > 0.0:
			cap += "  ->  " + _names[next_idx].to_upper()
		var fs: int = maxi(8, int(size.y * 0.024))
		var m: Vector2 = font.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(font, Vector2((size.x - m.x) * 0.5, size.y * 0.9), cap,
				HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.7, 0.7, 0.85, 0.5))


func _draw_tail(sh: Shape, size: Vector2, alpha: float, from: int) -> void:
	var d: float = _dot_size(sh, size)
	for i in range(from, sh.pts.size()):
		var p: Vector2 = _place(sh, sh.pts[i], size)
		var c: Color = sh.cols[i]
		draw_rect(Rect2(p, Vector2(d, d)), Color(c.r, c.g, c.b, alpha))
