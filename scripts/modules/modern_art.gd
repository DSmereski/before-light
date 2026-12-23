extends "res://scripts/module_base.gd"
## Modern Art — MODERN.AD, ported from the decoded modern.js reference.
##
## MODERN.AD's control panel has one real control, Style: Griddy, Fuzzy,
## Splotchy or Random. (The rest — Idle Time in kWh, Defrost, Washer Karma —
## was left over from Om Appliances, which the Windows version was built from,
## and does nothing.) What is left of its description names two of the
## painters: "...of Russian-born American Abstract Expressionist painter Mark
## Rothko (1903 - 1970). POLLOCK-LIKE reminds us ever so slightly of the work
## of Jackson Pollock (1912 - 1956), the American Abstract Expressionist drip
## painter. Splotch artwork by Igor Gasowski." Griddy is Mondrian.
##
## Checked against MODERN.AD under Wine (8-bit, 1024x768, Style Random): every
## picture is on a black screen and lasts seven to eleven seconds, and the
## styles come round in turn. Splotchy throws the module's own splotch (shaded
## in 256 colours, recoloured through its five palettes) one every second and
## a half or so, at sizes from a quarter to about the whole 256-pixel bitmap;
## now and then one runs — a single drip creeps straight down from its foot.
## Fuzzy appears all at once: three soft-edged, round-cornered bands stacked
## down the screen on a dark ground. Griddy is a small square canvas about a
## third of the screen's height: full-length black lines ruling it into a grid,
## a few of their segments left out, and a block or two of colour. The 8-bit
## capture's colours are not to be trusted, so the Rothko grounds and the
## Mondrian primaries are chosen here, as are the exact line counts and
## timings. The picture lives in an offscreen Image buffer — the original's
## canvas; the band edge is a linear feather approximating the reference's
## canvas blur.

@export var params := {"style": "random"}

const ART := "modern"
const STYLES := ["griddy", "fuzzy", "splotchy"]   # 'random' rotates these in turn
const COLOURS := ["red", "blue", "orange", "purple", "green"]
## Mondrian primaries and the five Rothko sets (bands use b0-b2, ground gnd).
const PRIMARY := ["#d42020", "#1c3fa8", "#f2d21e"]
const ROTHKO := [
	{"b0": "#6e1a14", "b1": "#c43c1c", "b2": "#e8862a", "gnd": "#3a0e10"},
	{"b0": "#1a2440", "b1": "#3c5a8c", "b2": "#8aa6c4", "gnd": "#101828"},
	{"b0": "#c46a1c", "b1": "#f2c040", "b2": "#e8e2c8", "gnd": "#8a3a10"},
	{"b0": "#3a1030", "b1": "#7c2450", "b2": "#d86a54", "gnd": "#1c0a18"},
	{"b0": "#28341c", "b1": "#5c7c3c", "b2": "#b4b46c", "gnd": "#141a0c"},
]

var _rng := RandomNumberGenerator.new()
var _img: Image                 # the picture buffer — the original's canvas
var _tex: ImageTexture
var _w := 0
var _h := 0
var _turn := -1                 # the random rotation starts anywhere
var _style := "splotchy"        # the current picture's kind
var _age := 0.0
var _life := 8.0
var _at := 0                    # job cursor into _plan
var _plan: Array = []
var _drips: Array = []
var _lw := 2                    # Mondrian line width
var _splat_imgs: Dictionary = {}   # colour -> RGBA8 Image
var _drip_imgs: Dictionary = {}
var _dirty := false


func _ready() -> void:
	_rng.seed = 0x6D6F6472
	var art := AdArt.for_module(ART)
	for c in COLOURS:
		var stex := art.bitmap_texture("splotch-" + str(c))
		if stex != null:
			var im := stex.get_image().duplicate()
			im.convert(Image.FORMAT_RGBA8)
			_splat_imgs[str(c)] = im
		var dtex := art.bitmap_texture("drip-" + str(c))
		if dtex != null:
			var dim := dtex.get_image().duplicate()
			dim.convert(Image.FORMAT_RGBA8)
			_drip_imgs[str(c)] = dim


func _rebuild(w: int, h: int) -> void:
	_w = w
	_h = h
	_img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	_img.fill(Color.BLACK)
	_tex = ImageTexture.create_from_image(_img)
	_begin()


## A new picture: black ground, and the styles come round in turn.
func _begin() -> void:
	_img.fill(Color.BLACK)
	_dirty = true
	var s := str(params.get("style", "random")).to_lower()
	if s == "random":
		_turn = (_turn + 1) % 3 if _turn >= 0 else _rng.randi_range(0, 2)
		_style = STYLES[_turn]
	elif STYLES.has(s):
		_style = s
	else:
		_style = "splotchy"   # unknown styles fall through to the Pollock manner
	_age = 0.0
	_at = 0
	_drips = []
	if _style == "griddy":
		_plan = _mondrian()
		_life = 8.0
	elif _style == "fuzzy":
		var set: Dictionary = ROTHKO[_rng.randi_range(0, ROTHKO.size() - 1)]
		_plan = _rothko(set)
		_life = 11.0
	else:
		_plan = _pollock()
		_life = 8.0


## --------------------------------------------------------- the plans --
## Each is a list of jobs, each with the second it is done at.

func _cuts(side: int) -> Array:
	var n := 4 + _rng.randi_range(0, 2)
	var out: Array = [0.0]
	for i in range(1, n + 1):
		out.append(float(int(floorf(float(side) * (float(i) + _rng.randf_range(-0.3, 0.3)) / float(n + 1) + 0.5))))
	out.append(float(side))
	return out


func _mondrian() -> Array:
	var side := int(floorf(float(mini(_w, _h)) * 0.35 + 0.5))
	var x0 := int(floorf(_rng.randf_range(0.0, float(maxi(1, _w - side))) + 0.5))
	var y0 := int(floorf(_rng.randf_range(0.0, float(maxi(1, _h - side))) + 0.5))
	_lw = maxi(2, int(floorf(float(side) / 80.0 + 0.5)))
	var jobs: Array = [{"kind": "canvas", "x": x0, "y": y0, "side": side}]
	var xs := _cuts(side)
	var ys := _cuts(side)
	# A block or two of colour, filling a cell.
	var blocks := 1 + _rng.randi_range(0, 1)
	for k in blocks:
		var c := 1 + _rng.randi_range(0, maxi(0, xs.size() - 3))
		var r := 1 + _rng.randi_range(0, maxi(0, ys.size() - 3))
		jobs.append({"kind": "fill",
			"x": x0 + int(xs[c - 1]), "y": y0 + int(ys[r - 1]),
			"w": int(xs[c]) - int(xs[c - 1]), "h": int(ys[r]) - int(ys[r - 1]),
			"colour": PRIMARY[_rng.randi_range(0, PRIMARY.size() - 1)]})
	# The rules, cell edge by cell edge, some segments left out.
	for i in range(1, xs.size() - 1):
		for k in range(0, ys.size() - 1):
			if _rng.randf() < 0.85:
				jobs.append({"kind": "line", "x1": x0 + int(xs[i]), "y1": y0 + int(ys[k]),
					"x2": x0 + int(xs[i]), "y2": y0 + int(ys[k + 1])})
	for i in range(1, ys.size() - 1):
		for k in range(0, xs.size() - 1):
			if _rng.randf() < 0.85:
				jobs.append({"kind": "line", "x1": x0 + int(xs[k]), "y1": y0 + int(ys[i]),
					"x2": x0 + int(xs[k + 1]), "y2": y0 + int(ys[i])})
	jobs.append({"kind": "frame", "x": x0, "y": y0, "side": side})
	return jobs


func _rothko(set: Dictionary) -> Array:
	var jobs: Array = [{"kind": "ground", "colour": str(set["gnd"])}]
	var mx := float(_w) * 0.04
	var gap := float(_h) * 0.06
	var my := float(_h) * 0.05
	var parts := [0.2, 0.3, 0.38]
	var keys := ["b0", "b1", "b2"]
	var total := float(_h) - 2.0 * my - 2.0 * gap
	var y := my
	for i in 3:
		var bh := total * float(parts[i]) / 0.88
		jobs.append({"kind": "band", "x": mx + _rng.randf_range(-0.5, 0.5) * mx, "y": y,
			"w": float(_w) - 2.0 * mx, "h": bh, "colour": str(set[keys[i]])})
		y += bh + gap
	return jobs


func _pollock() -> Array:
	var jobs: Array = []
	var t := 0.2
	while t < 7.5:
		var colour := str(COLOURS[_rng.randi_range(0, COLOURS.size() - 1)])
		var k := _rng.randf_range(0.25, 1.0) * maxf(1.0, float(mini(_w, _h)) / 768.0)
		var x := _rng.randf_range(0.0, float(_w))
		var y := _rng.randf_range(0.0, float(_h))
		jobs.append({"kind": "splat", "at": t, "colour": colour, "x": x, "y": y, "k": k, "flip": _rng.randf() < 0.5})
		if _rng.randf() < 0.4:
			# The run: a drip that creeps down from the splotch's foot.
			jobs.append({"kind": "drip", "at": t + 0.3, "colour": colour, "x": x + _rng.randf_range(-10.0, 10.0) * k,
				"y": y + 40.0 * k, "len": _rng.randf_range(40.0, 100.0) * k, "k": k})
		t += _rng.randf_range(1.2, 1.9)
	return jobs


## ---------------------------------------------------------- painting --

func _fill_rect(x: int, y: int, w: int, h: int, col: Color) -> void:
	var x0 := maxi(x, 0)
	var y0 := maxi(y, 0)
	var x1 := mini(x + w, _w)
	var y1 := mini(y + h, _h)
	if x1 <= x0 or y1 <= y0:
		return
	_img.fill_rect(Rect2i(x0, y0, x1 - x0, y1 - y0), col)


func _do_job(job: Dictionary) -> void:
	var kind := str(job["kind"])
	if kind == "canvas":
		_fill_rect(int(job["x"]), int(job["y"]), int(job["side"]), int(job["side"]), Color("#f4f1e8"))
	elif kind == "fill":
		_fill_rect(int(job["x"]), int(job["y"]), int(job["w"]), int(job["h"]), Color(str(job["colour"])))
	elif kind == "line":
		var x1 := int(job["x1"])
		var y1 := int(job["y1"])
		var x2 := int(job["x2"])
		var y2 := int(job["y2"])
		_fill_rect(mini(x1, x2) - int(_lw / 2.0), mini(y1, y2) - int(_lw / 2.0),
			absi(x2 - x1) + _lw, absi(y2 - y1) + _lw, Color("#111111"))
	elif kind == "frame":
		var fx := int(job["x"])
		var fy := int(job["y"])
		var fs := int(job["side"])
		var col := Color("#111111")
		_fill_rect(fx, fy, fs, _lw, col)
		_fill_rect(fx, fy + fs - _lw, fs, _lw, col)
		_fill_rect(fx, fy, _lw, fs, col)
		_fill_rect(fx + fs - _lw, fy, _lw, fs, col)
	elif kind == "ground":
		_img.fill(Color(str(job["colour"])))
		_dirty = true
		return
	elif kind == "band":
		_fill_band(float(job["x"]), float(job["y"]), float(job["w"]), float(job["h"]), Color(str(job["colour"])))
	elif kind == "splat":
		var src: Image = _splat_imgs.get(str(job["colour"]))
		if src != null:
			var ss := src.get_size() * float(job["k"])
			_blit(_img, src, Rect2i(0, 0, src.get_width(), src.get_height()),
				Vector2i(int(roundf(float(job["x"]) - ss.x * 0.5)), int(roundf(float(job["y"]) - ss.y * 0.5))),
				Vector2i(maxi(1, int(ss.x)), maxi(1, int(ss.y))), bool(job["flip"]))
	_dirty = true


## One Rothko band: a round-cornered rect with a soft edge — the hard core via
## per-row spans at fill speed, then a linear feather approximating the
## reference's canvas blur over about +-soft px of the boundary.
func _fill_band(bx: float, by: float, bw: float, bh: float, col: Color) -> void:
	var soft := maxf(2.0, minf(bw, bh) * 0.04)
	var rad := soft * 2.0
	# Per-row x-spans of the rounded rect (row = pixel centre).
	var spans: Dictionary = {}
	for yy in range(int(floorf(by)), int(ceilf(by + bh))):
		var t := float(yy) + 0.5 - by
		var xa := bx
		var xb := bx + bw
		if t < rad:
			var dx: float = sqrt(rad * rad - (rad - t) * (rad - t))
			xa = bx + rad - dx
			xb = bx + bw - rad + dx
		elif t > bh - rad:
			var dx2: float = sqrt(rad * rad - (t - (bh - rad)) * (t - (bh - rad)))
			xa = bx + rad - dx2
			xb = bx + bw - rad + dx2
		spans[yy] = {"xa": xa, "xb": xb}
	# Hard core.
	for yy in spans:
		var s2: Dictionary = spans[yy]
		var cx0 := int(ceilf(float(s2["xa"])))
		var cx1 := int(floorf(float(s2["xb"])))
		if cx1 >= cx0:
			_fill_rect(cx0, yy, cx1 - cx0 + 1, 1, col)
	# Feathered halo.
	var fx0 := maxi(int(floorf(bx - soft)), 0)
	var fx1 := mini(int(ceilf(bx + bw + soft)), _w)
	for yy in range(maxi(int(floorf(by - soft)), 0), mini(int(ceilf(by + bh + soft)), _h)):
		var py := float(yy) + 0.5
		var dy_out := maxf(0.0, maxf(by - py, py - (by + bh)))
		if dy_out >= soft:
			continue    # the whole row is outside the feather
		var sp: Variant = spans.get(yy)
		if sp == null:
			# A halo row above or below the band: full width, vertical distance only.
			for xx in range(fx0, fx1):
				var px := float(xx) + 0.5
				var dxo := maxf(0.0, maxf(bx - px, px - (bx + bw)))
				var d1: float = sqrt(dxo * dxo + dy_out * dy_out)
				_feather_px(xx, yy, d1, soft, col)
			continue
		var s3: Dictionary = sp
		var xa := float(s3["xa"])
		var xb := float(s3["xb"])
		for xx in range(fx0, mini(int(ceilf(xa - soft)), fx1)):
			var pxl := float(xx) + 0.5
			var dxl := xa - pxl
			if dxl > soft:
				continue
			var d2: float = sqrt(maxf(0.0, dxl) * maxf(0.0, dxl) + dy_out * dy_out)
			_feather_px(xx, yy, d2, soft, col)
		for xx in range(maxi(fx0, int(xb) + 1), fx1):
			var pxr := float(xx) + 0.5
			var dxr := pxr - xb
			if dxr > soft:
				continue
			var d3: float = sqrt(dxr * dxr + dy_out * dy_out)
			_feather_px(xx, yy, d3, soft, col)


func _feather_px(xx: int, yy: int, d: float, soft: float, col: Color) -> void:
	var a := clampf(0.5 - d / soft, 0.0, 1.0)
	if a <= 0.0:
		return
	var dst: Color = _img.get_pixel(xx, yy)
	_img.set_pixel(xx, yy, Color(col.r * a + dst.r * (1.0 - a), col.g * a + dst.g * (1.0 - a),
		col.b * a + dst.b * (1.0 - a), 1.0))


## One source rect stretched into the picture at dest size, source-over, with
## an optional x-mirror (the Pollock splats flip); clipped like the canvas.
func _blit(dst: Image, src: Image, srect: Rect2i, dpos: Vector2i, dsize: Vector2i, flip_x: bool = false) -> void:
	if src == null or dsize.x <= 0 or dsize.y <= 0:
		return
	var sw := src.get_width()
	var sh := src.get_height()
	var x0 := maxi(dpos.x, 0)
	var y0 := maxi(dpos.y, 0)
	var x1 := mini(dpos.x + dsize.x, dst.get_width())
	var y1 := mini(dpos.y + dsize.y, dst.get_height())
	for yy in range(y0, y1):
		var sy := srect.position.y + int(float(yy - dpos.y) * float(srect.size.y) / float(dsize.y))
		for xx in range(x0, x1):
			var sx := srect.position.x + int(float(xx - dpos.x) * float(srect.size.x) / float(dsize.x))
			if flip_x:
				sx = srect.position.x + srect.size.x - 1 - (sx - srect.position.x)
			var c := src.get_pixel(sx, sy)
			if c.a <= 0.0:
				continue
			var d: Color = dst.get_pixel(xx, yy)
			dst.set_pixel(xx, yy, Color(c.r * c.a + d.r * (1.0 - c.a), c.g * c.a + d.g * (1.0 - c.a),
				c.b * c.a + d.b * (1.0 - c.a), 1.0))


## A drip, as far down as it has got by `t` seconds after it started: the drop
## repeated down the column every 2*k px, growing to its full length over 1.5 s.
func _draw_drip(job: Dictionary, t: float) -> void:
	var src: Image = _drip_imgs.get(str(job["colour"]))
	if src == null:
		return
	var k := float(job["k"])
	var lenv := float(job["len"]) * clampf(t / 1.5, 0.0, 1.0)
	var ds := src.get_size() * k
	var x := int(roundf(float(job["x"])))
	var y := int(roundf(float(job["y"])))
	var d := 0.0
	while d <= lenv:
		_blit(_img, src, Rect2i(0, 0, src.get_width(), src.get_height()),
			Vector2i(x, y + int(d)), Vector2i(maxi(1, int(ds.x)), maxi(1, int(ds.y))))
		d += 2.0 * k


func _frame(_now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var w := int(size.x)
	var h := int(size.y)
	if w != _w or h != _h:
		_rebuild(w, h)
	_age += delta
	while _at < _plan.size() and float(_plan[_at].get("at", 0.0)) <= _age:
		var job: Dictionary = _plan[_at]
		if str(job["kind"]) == "drip":
			_drips.append(job)
		else:
			_do_job(job)
		_at += 1
	var i := _drips.size() - 1
	while i >= 0:
		var dj: Dictionary = _drips[i]
		var t := _age - float(dj["at"])
		if t > 1.5:
			_drips.remove_at(i)
		else:
			_draw_drip(dj, t)
		i -= 1
	if _dirty:
		_tex.update(_img)
		_dirty = false
	draw_texture_rect(_tex, Rect2(Vector2.ZERO, Vector2(_w, _h)), false)
	if _age > _life:
		# Next picture: black ground and a new plan (its at-0 jobs run next frame).
		_drips = []
		_begin()
