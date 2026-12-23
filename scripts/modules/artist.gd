extends "res://scripts/module_base.gd"
## Port of After Dark's The Artist (ARTIST.AD), from the reference JS
## (after-dark-ref all/modules/artist.js, checked against the module under Wine).
##
## Ever aspire to be a Van Gogh or a Matisse? Watch the Artist at work as it
## applies a variety of interesting effects to pictures. It puts the picture up
## as it is, then paints over it stroke by stroke - each painting takes about
## eight seconds and then stands for the Delay, and the next is painted straight
## over the last, in another medium: no fresh paper. The felt-tips are solid
## lines 3-4 px wide in the colour under them, all at the one slant; Aquarelle
## is round flat washes half see-through; Chalk is thin short slanting lines;
## Pastel is soft curved strokes (inferred - the reference notes it).
##
## The originals painted the site's Windows 95 desktop or Slide Show photos;
## here the subject is a procedural Win95-style desktop (teal, taskbar,
## windows, icons) or one of the vendored slide pictures, cropped/scaled per
## the Image control like the JS's subject(). Medium Random picks a new medium
## for every painting. Detail sets the stroke size; Delay the pause between
## paintings. Working resolution is capped at 1024 px wide (the original's
## capture size) so the GDScript dab raster stays cheap.

const MEDIA: Array = ["aquarelle", "chalk", "pastel", "felt-tip /", "felt-tip \\", "felt-tip --", "felt-tip |", "random"]
const DETAILS: Array = ["abstract", "coarse", "fine"]
## Stroke size per Detail (the JS's STROKE).
const STROKE: Array = [26.0, 12.0, 6.0]
const DELAYS: Array = ["no delay", "5 seconds", "10 seconds", "15 seconds", "30 seconds", "1 minute",
	"5 minutes", "10 minutes", "15 minutes", "30 minutes", "1 hour"]
## Seconds each painting stands for, per Delay setting.
const WAIT: Array = [0.5, 5.0, 10.0, 15.0, 30.0, 60.0, 300.0, 600.0, 900.0, 1800.0, 3600.0]
## Seconds a painting takes.
const PAINTING: float = 8.0
const IMAGES: Array = ["desktop", "window", "icons", "pictures", "all"]
## Working-resolution cap - the original's capture size.
const CAP_W: int = 1024

@export var params: Dictionary = {"medium": "random", "detail": 1, "delay": 3, "image": "desktop"}

var _rng := RandomNumberGenerator.new()
var _medium: String = "random"
var _stroke: float = 12.0
var _wait: float = 15.0
var _image: String = "desktop"
var _slides: PackedStringArray = PackedStringArray()
var _w: int = 0
var _h: int = 0
## The picture being painted (subject pixels, RGBA) and the accumulating canvas.
var _subj := PackedByteArray()
var _canvas := PackedByteArray()
var _desk := PackedByteArray()
var _tex: ImageTexture
## The current painting's medium (Random is resolved per painting).
var _now: String = "aquarelle"
var _size: float = 12.0
var _total: int = 0
var _done: int = 0
var _rest: float = 0.0
var _started: bool = false

func _ready() -> void:
	_rng.seed = 0xA77157
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_medium = str(params.get("medium", "random"))
	if not MEDIA.has(_medium):
		_medium = "random"
	_stroke = float(STROKE[clampi(int(params.get("detail", 1)), 0, STROKE.size() - 1)])
	_wait = float(WAIT[clampi(int(params.get("delay", 3)), 0, WAIT.size() - 1)])
	_image = str(params.get("image", "desktop"))
	if not IMAGES.has(_image):
		_image = "desktop"
	_list_slides()

func _list_slides() -> void:
	var d := DirAccess.open("res://assets/ad/slide")
	if d == null:
		return
	d.list_dir_begin()
	var f := d.get_next()
	while f != "":
		if not d.current_is_dir() and f.get_extension().to_lower() == "png":
			_slides.append(f)
		f = d.get_next()
	d.list_dir_end()

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	var k: float = minf(1.0, float(CAP_W) / maxf(1.0, size.x))
	var ww: int = maxi(1, roundi(size.x * k))
	var wh: int = maxi(1, roundi(size.y * k))
	if ww != _w or wh != _h:
		_w = ww
		_h = wh
		_subj.resize(_w * _h * 4)
		_canvas.resize(_w * _h * 4)
		_desk.resize(_w * _h * 4)
		_started = false
		_build_desk()
		_begin()
	if _subj.is_empty():
		return
	if _done < _total:
		var n: int = int(ceilf(float(_total) * delta / PAINTING))
		var applied: int = 0
		for i in range(n):
			if _done >= _total:
				break
			_dab()
			_done += 1
			applied += 1
		if applied > 0:
			_update_tex()
	else:
		_rest += delta
		if _rest > _wait:
			_begin()
	if _tex != null:
		draw_texture_rect(_tex, Rect2(Vector2.ZERO, size), false)

## The picture to paint, as pixels the size of the working screen.
func _subject() -> void:
	# Teal paper first, like the JS's subject().
	for o in range(0, _subj.size(), 4):
		_subj[o] = 0
		_subj[o + 1] = 128
		_subj[o + 2] = 128
		_subj[o + 3] = 255
	var kind := _image
	if kind == "all":
		kind = str(IMAGES[_rng.randi_range(0, 3)])
	if kind == "pictures" and _slides.is_empty():
		kind = "desktop"
	if kind == "pictures":
		var f := str(_slides[_rng.randi_range(0, _slides.size() - 1)])
		var tex := ResourceLoader.load("res://assets/ad/slide/" + f) as Texture2D
		if tex == null:
			return
		var img := tex.get_image()
		if img != null:
			img.convert(Image.FORMAT_RGBA8)
			var kk: float = minf(float(_w) / float(img.get_width()), float(_h) / float(img.get_height()))
			img.resize(maxi(1, roundi(float(img.get_width()) * kk)), maxi(1, roundi(float(img.get_height()) * kk)))
			_blit_region(img.get_data(), img.get_width(), 0, 0, img.get_width(), img.get_height())
		return
	if kind == "window":
		# The window, filling a middle band of the screen.
		var sx: int = roundi(float(_w) * 0.2)
		var sy: int = roundi(float(_h) * 0.3)
		var sw: int = mini(400, roundi(float(_w) * 0.5))
		var sh: int = mini(260, roundi(float(_h) * 0.5))
		_blit_region(_desk, _w, sx, sy, maxi(1, sw), maxi(1, sh))
	elif kind == "icons":
		var iw: int = maxi(24, roundi(float(_w) * 0.078))
		var ih: int = mini(_h - 28, roundi(float(_h) * 0.56))
		_blit_region(_desk, _w, 0, 0, iw, maxi(1, ih))
	else:
		_blit_region(_desk, _w, 0, 0, _w, _h)

## Nearest-neighbour copy of a source region, centred and scaled to fit.
func _blit_region(src: PackedByteArray, src_w: int, sx: int, sy: int, sw: int, sh: int) -> void:
	var k: float = minf(float(_w) / maxf(1.0, float(sw)), float(_h) / maxf(1.0, float(sh)))
	var dw: int = maxi(1, roundi(float(sw) * k))
	var dh: int = maxi(1, roundi(float(sh) * k))
	var dx: int = roundi((float(_w) - float(dw)) / 2.0)
	var dy: int = roundi((float(_h) - float(dh)) / 2.0)
	for y in range(dh):
		var syy: int = sy + mini(sh - 1, int(float(y) * float(sh) / maxf(1.0, float(dh))))
		if syy < 0 or syy * src_w >= src.size() / 4:
			continue
		for x in range(dw):
			var px: int = dx + x
			var py: int = dy + y
			if px < 0 or py < 0 or px >= _w or py >= _h:
				continue
			var sxx: int = sx + mini(sw - 1, int(float(x) * float(sw) / maxf(1.0, float(dw))))
			var so: int = (syy * src_w + sxx) * 4
			if so + 3 >= src.size():
				continue
			var doff: int = (py * _w + px) * 4
			_subj[doff] = src[so]
			_subj[doff + 1] = src[so + 1]
			_subj[doff + 2] = src[so + 2]
			_subj[doff + 3] = 255

## A procedural stand-in for the site's Windows 95 desktop: teal, a taskbar,
## two windows and a column of icons - enough colour variety to paint over.
func _build_desk() -> void:
	for o in range(0, _desk.size(), 4):
		_desk[o] = 0
		_desk[o + 1] = 128
		_desk[o + 2] = 128
		_desk[o + 3] = 255
	var tab_h: int = maxi(20, roundi(float(_h) * 0.045))
	_fill_rect(0, _h - tab_h, _w, tab_h, 192, 192, 192)
	_fill_rect(2, _h - tab_h + 2, tab_h - 4, tab_h - 4, 0, 96, 0)
	_fill_rect(tab_h + 4, _h - tab_h + 3, maxi(30, roundi(float(_w) * 0.12)), tab_h - 6, 128, 128, 128)
	# Two windows, overlapping like a real desktop.
	_window(roundi(float(_w) * 0.14), roundi(float(_h) * 0.10), roundi(float(_w) * 0.46), roundi(float(_h) * 0.52))
	_window(roundi(float(_w) * 0.42), roundi(float(_h) * 0.30), roundi(float(_w) * 0.40), roundi(float(_h) * 0.46))
	# A column of icons on the left.
	var iy: int = 8
	var cols := [[96.0, 96.0, 224.0], [224.0, 192.0, 96.0], [128.0, 200.0, 128.0], [200.0, 128.0, 200.0]]
	for i in range(4):
		var c: Array = cols[i % cols.size()]
		var ci := 0
		_fill_rect(10, iy, maxi(18, roundi(float(_w) * 0.03)), maxi(18, roundi(float(_h) * 0.05)),
			int(c[ci]), int(c[ci + 1]), int(c[ci + 2]))
		_fill_rect(8, iy + maxi(20, roundi(float(_h) * 0.055)), maxi(22, roundi(float(_w) * 0.036)), 4, 220, 220, 220)
		iy += maxi(30, roundi(float(_h) * 0.11))

func _window(x: int, y: int, w: int, h: int) -> void:
	if w < 20 or h < 20:
		return
	var title_h: int = maxi(12, roundi(float(h) * 0.10))
	_fill_rect(x, y, w, h, 192, 192, 192)
	_fill_rect(x, y, w, title_h, 0, 0, 128)
	_fill_rect(x + 3, y + 3, title_h - 6, title_h - 6, 192, 192, 192)
	_fill_rect(x + 4, y + title_h + 4, w - 8, h - title_h - 8, 255, 255, 255)

func _fill_rect(x: int, y: int, w: int, h: int, r: int, g: int, b: int) -> void:
	for yy in range(maxi(0, y), mini(_h, y + h)):
		for xx in range(maxi(0, x), mini(_w, x + w)):
			var o: int = (yy * _w + xx) * 4
			_desk[o] = r
			_desk[o + 1] = g
			_desk[o + 2] = b
			_desk[o + 3] = 255

## Start a new painting: a fresh subject, a new medium, painted over what is
## there (the first one goes over blank paper; there is no fresh paper after).
func _begin() -> void:
	_subject()
	_now = str(MEDIA[_rng.randi_range(0, 6)]) if _medium == "random" else _medium
	if not _started:
		for o in range(0, _canvas.size(), 4):
			_canvas[o] = _subj[o]
			_canvas[o + 1] = _subj[o + 1]
			_canvas[o + 2] = _subj[o + 2]
			_canvas[o + 3] = 255
		_started = true
	_size = _stroke * maxf(1.0, minf(float(_w), float(_h)) / 480.0)
	# Enough strokes to cover the paper a few times over, big ones first.
	_total = int(roundi(float(_w) * float(_h) / (_size * _size) * (6.0 if _now == "aquarelle" else 4.0)))
	_done = 0
	_rest = 0.0
	_update_tex()

func _update_tex() -> void:
	var img := Image.create_from_data(_w, _h, false, Image.FORMAT_RGBA8, _canvas)
	if img == null:
		return
	if _tex == null:
		_tex = ImageTexture.create_from_image(img)
	else:
		_tex.update(img)

## One dab of paint, in the colour under it.
func _dab() -> void:
	var x: float = _rng.randf() * float(_w)
	var y: float = _rng.randf() * float(_h)
	var o: int = (int(y) * _w + int(x)) * 4
	o = clampi(o, 0, maxi(0, _subj.size() - 4))
	var cr: int = _subj[o]
	var cg: int = _subj[o + 1]
	var cb: int = _subj[o + 2]
	# The first strokes are broad; later ones fine in the detail.
	var s: float = _size * (2.0 if float(_done) < float(_total) * 0.3 else 1.0) * _rng.randf_range(0.6, 1.2)
	match _now:
		"aquarelle":
			# Round washes of one flat colour, half letting the paint below through.
			_disc(x, y, s, cr, cg, cb, 0.6)
		"chalk":
			# Thin, short, slanting lines.
			var ang: float = -PI / 4.0 + _rng.randf_range(-0.3, 0.3)
			var hl: float = s * 0.6
			_thick_line(x - cos(ang) * hl, y - sin(ang) * hl, x + cos(ang) * hl, y + sin(ang) * hl,
					maxf(1.0, s * 0.08), cr, cg, cb, 1.0)
		"pastel":
			# Soft curved strokes (inferred by the reference).
			var pa: float = _rng.randf() * PI
			var mx: float = x + _rng.randf_range(-0.4, 0.4) * s
			var my: float = y + _rng.randf_range(-0.4, 0.4) * s
			_thick_line(x - cos(pa) * s, y - sin(pa) * s, mx, my, s * 0.45, cr, cg, cb, 0.6)
			_thick_line(mx, my, x + cos(pa) * s, y + sin(pa) * s, s * 0.45, cr, cg, cb, 0.6)
		_:
			# Felt-tips: solid lines in the colour under them, all at the one slant.
			var fa: float = 0.0
			match _now:
				"felt-tip /":
					fa = -PI / 4.0
				"felt-tip \\":
					fa = PI / 4.0
				"felt-tip |":
					fa = PI / 2.0
			_thick_line(x - cos(fa) * s, y - sin(fa) * s, x + cos(fa) * s, y + sin(fa) * s,
					maxf(1.5, s * 0.22), cr, cg, cb, 1.0)

## Alpha-composite one pixel of the canvas.
func _blend(doff: int, cr: int, cg: int, cb: int, a: float) -> void:
	if doff < 0 or doff + 3 >= _canvas.size():
		return
	if a >= 1.0:
		_canvas[doff] = cr
		_canvas[doff + 1] = cg
		_canvas[doff + 2] = cb
	else:
		var ia: float = 1.0 - a
		_canvas[doff] = int(roundf(float(cr) * a + float(_canvas[doff]) * ia))
		_canvas[doff + 1] = int(roundf(float(cg) * a + float(_canvas[doff + 1]) * ia))
		_canvas[doff + 2] = int(roundf(float(cb) * a + float(_canvas[doff + 2]) * ia))
	_canvas[doff + 3] = 255

func _disc(cx: float, cy: float, rad: float, cr: int, cg: int, cb: int, a: float) -> void:
	var x0: int = maxi(0, floori(cx - rad))
	var x1: int = mini(_w - 1, ceili(cx + rad))
	var y0: int = maxi(0, floori(cy - rad))
	var y1: int = mini(_h - 1, ceili(cy + rad))
	var r2: float = rad * rad
	for y in range(y0, y1 + 1):
		var dy: float = float(y) - cy
		for x in range(x0, x1 + 1):
			var dx: float = float(x) - cx
			if dx * dx + dy * dy <= r2:
				_blend((y * _w + x) * 4, cr, cg, cb, a)

func _thick_line(x0: float, y0: float, x1: float, y1: float, width: float,
		cr: int, cg: int, cb: int, a: float) -> void:
	var dist: float = sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0))
	var steps: int = maxi(1, int(dist / maxf(1.0, width / 3.0)))
	var rad: float = width / 2.0
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		_disc(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, rad, cr, cg, cb, a)
