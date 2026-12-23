extends "res://scripts/module_base.gd"
## GeoBounce — GEOBOUNC.AD, ported from the decoded geobounce.js reference.
##
## GEOBOUNC.AD ships no artwork. Its own description: "GEOBOUNCE(tm) distorts
## the space-time continuum, permitting glimpses through the fourth dimension
## to the other side of the universe, which is populated by an intelligent and
## happy community of Platonic solids. If you listen carefully (by using the
## sound control), you can hear them exclaim as they bounce off the walls."
##
## Its controls, out of TYPE_1000, with their stored defaults: Shape (Tetrahedron,
## Cube, Octahedron, Dodecahedron, Icosahedron — no random; Tetrahedron), Size
## (slider 10-100; 54), Speed (slider 0-100; 28) and Faces (Shading, Colors,
## Both; Both). Checked against the original under Wine at 1024x768: one small
## solid tumbling and bouncing round a black screen, its circumradius 0.4 x Size
## px (about 22 px at the default 54), scaled here with the screen height.
## Faces are flat polygons with a 1-px black outline. Colors: each face one
## bright VGA colour, unshaded — red, green, blue, yellow, cyan, magenta in
## turn. Shading: white and grey. Both: the face's colour lit by a 2x2 ordered
## dither ladder black -> dark -> bright. Not measured: speed and spin (Wine ran
## it flat out), so how fast it moves and turns at each Speed setting is chosen;
## the light direction is guessed, as in the reference.

@export var params := {"shape": "tetrahedron", "size": 54.0, "speed": 28.0, "faces": "both"}

const SHAPES := ["tetrahedron", "cube", "octahedron", "dodecahedron", "icosahedron"]
const SIZE_NAMES := {"small": 25.0, "medium": 54.0, "large": 90.0}
const SPEED_NAMES := {"slow": 10.0, "medium": 28.0, "fast": 60.0}
const FACES := ["shading", "colors", "both"]
## Bright and dark of each face colour, in face order; then the greys.
const HUES := [
	{"hi": "#ff0000", "lo": "#800000"}, {"hi": "#00ff00", "lo": "#008000"}, {"hi": "#0000ff", "lo": "#000080"},
	{"hi": "#ffff00", "lo": "#808000"}, {"hi": "#00ffff", "lo": "#008080"}, {"hi": "#ff00ff", "lo": "#800080"},
]
const GREYS := [{"hi": "#ffffff", "lo": "#808080"}]
## 2x2 ordered dither: which quarter-steps light which pixel.
const BAYER := [[0.0, 2.0], [3.0, 1.0]]
const PHI := 1.618033988749895

var _rng := RandomNumberGenerator.new()
var _shape := "tetrahedron"
var _size := 54.0
var _speed := 28.0
var _faces_mode := 2          # 0 shading, 1 colors, 2 both
var _solid: Dictionary = {}   # {"v": [Vector3], "faces": [[int]]}
var _w := 0
var _h := 0
var _r := 10.0
var _x := 0.0
var _y := 0.0
var _vx := 0.0
var _vy := 0.0
var _rx := 0.0
var _ry := 0.0
var _wx := 1.0
var _wy := 1.0
var _dimg: Image              # dithered-solid buffer (shading/both modes)
var _dtex: ImageTexture


func _ready() -> void:
	_rng.seed = 0xB0B6E5
	_shape = str(SHAPES[_choice(SHAPES, params.get("shape", "tetrahedron"), 0)])
	_size = _amount(SIZE_NAMES, params.get("size", 54.0), 54.0, 10.0, 100.0)
	_speed = _amount(SPEED_NAMES, params.get("speed", 28.0), 28.0, 0.0, 100.0)
	_faces_mode = _choice(FACES, params.get("faces", "both"), 2)
	_solid = _build_solid(_shape)


func _choice(names: Array, val: Variant, dflt: int) -> int:
	var i := names.find(str(val).strip_edges().to_lower())
	return i if i >= 0 else dflt


## The control's amount(): a named step or a number clamped to the slider's range.
func _amount(names: Dictionary, val: Variant, dflt: float, lo: float, hi: float) -> float:
	if val == null:
		return dflt
	var s := str(val).strip_edges().to_lower()
	if names.has(s):
		return float(names[s])
	if s.is_valid_float() or s.is_valid_int():
		return clampf(float(s), lo, hi)
	return dflt


## ------------------------------------------------------------- geometry --

func _near(v: Array, edge: float, a: int, b: int) -> bool:
	return absf((v[a] - v[b]).length() - edge) < edge * 0.01


## Triangles of mutually nearest vertices: the faces of the deltahedra.
func _triangles(v: Array) -> Array:
	var edge := INF
	for i in v.size():
		for j in range(i + 1, v.size()):
			edge = minf(edge, (v[i] - v[j]).length())
	var faces: Array = []
	for i in v.size():
		for j in range(i + 1, v.size()):
			for k in range(j + 1, v.size()):
				if _near(v, edge, i, j) and _near(v, edge, j, k) and _near(v, edge, i, k):
					faces.append([i, j, k])
	return faces


## The dual: a vertex at each face's centre, a face round each old vertex.
func _dual(solid_v: Array, solid_faces: Array) -> Dictionary:
	var verts: Array = []
	for f in solid_faces:
		var c := Vector3.ZERO
		for k in f:
			c += solid_v[int(k)]
		verts.append(c.normalized())
	var faces: Array = []
	for vi in solid_v.size():
		var p: Vector3 = solid_v[vi]
		var ring: Array = []
		for fi in solid_faces.size():
			var f: Array = solid_faces[fi]
			for k in f:
				if int(k) == vi:
					ring.append(fi)
					break
		if ring.size() < 3:
			continue
		# Round the vertex in order.
		var n := p.normalized()
		var ref: Vector3 = verts[int(ring.front())] - p
		var up := n.cross(ref)
		ring.sort_custom(func(a, b):
			var da: Vector3 = verts[int(a)] - p
			var db: Vector3 = verts[int(b)] - p
			return atan2(da.dot(up), da.dot(ref)) < atan2(db.dot(up), db.dot(ref)))
		faces.append(ring)
	return {"v": verts, "faces": faces}


func _face_el(f: Array, which: int) -> int:
	var ei := 0
	for vi in f:
		if ei == which:
			return int(vi)
		ei += 1
	return -1


func _face_reverse(f: Array) -> Array:
	return [_face_el(f, 2), _face_el(f, 1), _face_el(f, 0)]


func _build_solid(name: String) -> Dictionary:
	var v: Array = []
	if name == "tetrahedron":
		v = [Vector3(1, 1, 1), Vector3(1, -1, -1), Vector3(-1, 1, -1), Vector3(-1, -1, 1)]
	if name == "octahedron" or name == "cube":
		v = [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]
	if name == "icosahedron" or name == "dodecahedron":
		for a in [-1.0, 1.0]:
			for b in [-PHI, PHI]:
				v.append(Vector3(0, a, b))
				v.append(Vector3(a, b, 0))
				v.append(Vector3(b, 0, a))
	var nv: Array = []
	for p in v:
		nv.append((p as Vector3).normalized())
	var s := {"v": nv, "faces": _triangles(nv)}
	if name == "cube" or name == "dodecahedron":
		s = _dual(nv, s["faces"])
	# Wind every face outward.
	var wf: Array = []
	for f in s["faces"]:
		var a2: Vector3 = s["v"][_face_el(f, 0)]
		var e1: Vector3 = s["v"][_face_el(f, 1)] - a2
		var e2: Vector3 = s["v"][_face_el(f, 2)] - a2
		if e1.cross(e2).dot(a2) < 0.0:
			wf.append(_face_reverse(f))
		else:
			wf.append(f)
	s["faces"] = wf
	return s


## ------------------------------------------------------------- rendering --

func _reinit(w: int, h: int) -> void:
	_w = w
	_h = h
	_solid = _build_solid(_shape)
	# Its circumradius is 0.4 x Size px at 768 lines; scaled with the screen height.
	_r = maxf(2.0, 0.4 * _size * float(h) / 768.0)
	var xlo := minf(_r, float(w) - _r)
	var xhi := maxf(_r, float(w) - _r)
	_x = _rng.randf_range(xlo, xhi)
	var ylo := minf(_r, float(h) - _r)
	var yhi := maxf(_r, float(h) - _r)
	_y = _rng.randf_range(ylo, yhi)
	var a := _rng.randf_range(0.0, TAU)
	var v := (40.0 + _speed * 6.0) * float(h) / 768.0
	_vx = cos(a) * v
	_vy = sin(a) * v
	_rx = _rng.randf_range(0.0, 6.0)
	_ry = _rng.randf_range(0.0, 6.0)
	_wx = _rng.randf_range(0.6, 1.4) * (0.5 + _speed / 40.0)
	_wy = _rng.randf_range(0.5, 1.2) * (0.5 + _speed / 40.0)


## Fill for brightness step 0..8 of a face: 0 black, 4 the dark colour, 8 the
## bright one, and dithered mixes between — the 2x2 pattern anchored at the
## canvas origin, like the reference's createPattern.
func _dither_colour(pair: Dictionary, step: int, px: int, py: int) -> Color:
	if step >= 8:
		return Color(str(pair["hi"]))
	if step == 4:
		return Color(str(pair["lo"]))
	if step <= 0:
		return Color.BLACK
	var k := float(step % 4)
	var lo_c := Color.BLACK if step < 4 else Color(str(pair["lo"]))
	var hi_c := Color(str(pair["lo"])) if step < 4 else Color(str(pair["hi"]))
	var bayer := float(BAYER[py % 2][px % 2])
	return hi_c if bayer < k else lo_c


func _pip(poly: PackedVector2Array, p: Vector2) -> bool:
	var inside := false
	var j := poly.size() - 1
	for i in poly.size():
		var a := poly[i]
		var b := poly[j]
		if (a.y > p.y) != (b.y > p.y) and p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x:
			inside = not inside
		j = i
	return inside


func _outline(poly: PackedVector2Array) -> void:
	var j := poly.size() - 1
	for i in poly.size():
		draw_line(poly[j], poly[i], Color.BLACK, 1.0)
		j = i


func _frame(_now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var w := int(size.x)
	var h := int(size.y)
	if w != _w or h != _h:
		_reinit(w, h)
	_x += _vx * delta
	_y += _vy * delta
	if _x < _r:
		_x = _r
		_vx = absf(_vx)
	if _x > float(w) - _r:
		_x = float(w) - _r
		_vx = -absf(_vx)
	if _y < _r:
		_y = _r
		_vy = absf(_vy)
	if _y > float(h) - _r:
		_y = float(h) - _r
		_vy = -absf(_vy)
	_rx += _wx * delta
	_ry += _wy * delta
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, true)
	if _solid.is_empty():
		return
	var cx: float = cos(_rx)
	var sx: float = sin(_rx)
	var cy: float = cos(_ry)
	var sy: float = sin(_ry)
	var pts: Array = []
	for p in _solid["v"]:
		var pv: Vector3 = p
		var y1 := pv.y * cx - pv.z * sx
		var z1 := pv.y * sx + pv.z * cx
		var x2 := pv.x * cy + z1 * sy
		var z2 := -pv.x * sy + z1 * cy
		pts.append(Vector3(x2, y1, z2))
	var light := Vector3(-0.4, -0.5, 1.0).normalized()
	# Visible faces, backface-culled on z like the reference.
	var vis: Array = []
	for fi in _solid["faces"].size():
		var f: Array = _solid["faces"][fi]
		var v0: Vector3 = pts[_face_el(f, 0)]
		var e1: Vector3 = pts[_face_el(f, 1)] - v0
		var e2: Vector3 = pts[_face_el(f, 2)] - v0
		var nrm := e1.cross(e2)
		if nrm.length_squared() <= 0.0:
			continue
		nrm = nrm.normalized()
		if nrm.z <= 0.0:
			continue
		var pair: Dictionary = GREYS.front() if _faces_mode == 0 else HUES[fi % HUES.size()]
		var lit := maxf(0.0, nrm.dot(light))
		var poly := PackedVector2Array()
		for k in f:
			var pk: Vector3 = pts[int(k)]
			poly.append(Vector2(roundf(_x + pk.x * _r), roundf(_y + pk.y * _r)))
		vis.append({"poly": poly, "pair": pair, "step": int(floorf(1.0 + lit * 7.0 + 0.5))})
	if vis.is_empty():
		return
	if _faces_mode == 1:
		# Flat bright colours straight onto the canvas.
		for v in vis:
			var poly1: PackedVector2Array = v["poly"]
			var flat := Color(str(v["pair"]["hi"]))
			var cols := PackedColorArray()
			for i in poly1.size():
				cols.append(flat)
			draw_polygon(poly1, cols)
			_outline(poly1)
		return
	# Shading / Both: fill a buffer around the solid with the dither ladder.
	var minx := INF
	var miny := INF
	var maxx := -INF
	var maxy := -INF
	for v in vis:
		var poly2: PackedVector2Array = v["poly"]
		for p in poly2:
			minx = minf(minx, float(p.x))
			miny = minf(miny, float(p.y))
			maxx = maxf(maxx, float(p.x))
			maxy = maxf(maxy, float(p.y))
	var bx0 := maxi(int(floorf(minx)) - 1, 0)
	var by0 := maxi(int(floorf(miny)) - 1, 0)
	var bx1 := mini(int(ceilf(maxx)) + 1, _w)
	var by1 := mini(int(ceilf(maxy)) + 1, _h)
	if bx1 <= bx0 or by1 <= by0:
		return
	var bw := bx1 - bx0
	var bh := by1 - by0
	if _dimg == null or _dimg.get_width() != bw or _dimg.get_height() != bh:
		_dimg = Image.create(bw, bh, false, Image.FORMAT_RGBA8)
		_dtex = ImageTexture.create_from_image(_dimg)
	_dimg.fill(Color(0, 0, 0, 0))
	# Per-face sub-bboxes so a pixel only tests the faces that could hold it.
	var fbox: Array = []
	for v in vis:
		var poly3: PackedVector2Array = v["poly"]
		var fx0 := INF
		var fy0 := INF
		var fx1 := -INF
		var fy1 := -INF
		for p in poly3:
			fx0 = minf(fx0, float(p.x))
			fy0 = minf(fy0, float(p.y))
			fx1 = maxf(fx1, float(p.x))
			fy1 = maxf(fy1, float(p.y))
		fbox.append({"x0": fx0, "y0": fy0, "x1": fx1, "y1": fy1})
	for yy in range(by0, by1):
		for xx in range(bx0, bx1):
			var p := Vector2(float(xx) + 0.5, float(yy) + 0.5)
			for fi2 in vis.size():
				var fb: Dictionary = fbox[fi2]
				if p.x < float(fb["x0"]) or p.x > float(fb["x1"]) or p.y < float(fb["y0"]) or p.y > float(fb["y1"]):
					continue
				var v2: Dictionary = vis[fi2]
				if _pip(v2["poly"], p):
					_dimg.set_pixel(xx - bx0, yy - by0, _dither_colour(v2["pair"], int(v2["step"]), xx, yy))
	_dtex.update(_dimg)
	draw_texture_rect(_dtex, Rect2(Vector2(float(bx0), float(by0)), Vector2(bw, bh)), false)
	for v in vis:
		_outline(v["poly"])
