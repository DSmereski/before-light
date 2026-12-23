extends "res://scripts/module_base.gd"
## Port of After Dark's Zooommm! (ZOOM.AD), from the reference JS
## (after-dark-ref all/modules/zoom.js, checked against the module under Wine).
##
## Colour tubes rushing at you: a tube is a regular polygon - 3 to 8 sides, a
## new shape each time - drawn as nested filled rings, each ring turned a
## little further than the last so the tube twists (some hardly twist). The
## rings are evenly spaced in depth (ring n out has radius A/n); the tube is
## painted from the middle outwards until it covers the screen, and then its
## pixels never move - the rush towards you is the palette rotating under
## them, exactly like the original's AnimatePalette. All 21 shipped palettes
## load from assets/ad/zoom/index.json (252 entries each); "random" is one of
## them, not a random choice of scheme.
##
## The original ran on 256-colour displays and was captured at 1024x768; the
## index buffer is capped at that width and upscaled nearest-neighbour, which
## is faithful rather than a compromise. The palette only remaps when it
## crosses an entry boundary - the original's palette animation steps per
## entry too.

const SCHEMES: Array = ["smooth", "saw", "saw2", "saw3", "saw4", "ramped", "ramped2", "ramped3",
	"electric", "crest", "rainbows", "sine", "sine2", "sine3", "cycloid", "icycloid",
	"icycloid2", "oscillate", "oscillate2", "random", "banded"]
const SPEEDS: Array = ["slowest", "slow", "medium", "fast", "faster", "zooommmin"]
## Seconds to draw one tube from a dot until it fills the screen. Medium and
## Zooommin are measured; the rest are spaced between and beyond them.
const DURATION: Array = [45.0, 30.0, 17.6, 7.0, 2.5, 0.65]
const DELAYS: Array = ["shortest", "short", "medium", "long", "longer", "longest"]
## Seconds between one tube filling the screen and the next starting.
const GAP: Array = [0.0, 12.0, 40.0, 60.0, 80.0, 100.0]
const ENTRIES: int = 252
## Ring radius is A / n; A as a fraction of the screen width (measured rings
## at 175, 110, 80, 62, 50 px on a 1024-wide screen).
const A_FRAC: float = 286.0 / 1024.0
## The dot a tube starts as, as a fraction of the width.
const START_FRAC: float = 3.0 / 1024.0
## Palette entries a second the colours advance, at Medium.
const CYCLE: float = 24.0
## Index of "medium" in SPEEDS/DURATION (the reference default).
const MEDIUM: int = 2
## Working-resolution cap - the original's capture size.
const CAP_W: int = 1024

@export var params: Dictionary = {"colors": "smooth", "speed": 2, "delay": 0}

var _rng := RandomNumberGenerator.new()
var _w: int = 0
var _h: int = 0
var _index := PackedByteArray()
var _pix := PackedByteArray()
var _tex: ImageTexture
var _scheme: String = "smooth"
var _duration: float = 17.6
var _cycle: float = CYCLE
var _gap: float = 0.0
var _pals: Dictionary = {}
var _offset: float = 0.0
var _last_off: int = -1
## {} between tubes, else the current tube's dict (see _new_tube).
var _tube: Dictionary = {}
var _wait: float = 0.0
var _next: int = 0
var _started: bool = false

func _ready() -> void:
	_rng.seed = 0x200001
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_scheme = str(params.get("colors", "smooth"))
	if not SCHEMES.has(_scheme):
		_scheme = "smooth"
	var spd: int = clampi(int(params.get("speed", 2)), 0, SPEEDS.size() - 1)
	_duration = float(DURATION[spd])
	# The colours speed up with the tubes.
	_cycle = CYCLE * float(DURATION[MEDIUM]) / _duration
	_gap = float(GAP[clampi(int(params.get("delay", 0)), 0, GAP.size() - 1)])
	_load_palettes()

func _load_palettes() -> void:
	var p := "res://assets/ad/zoom/index.json"
	if not FileAccess.file_exists(p):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
	if d is Dictionary and (d as Dictionary).has("palettes"):
		_pals = (d as Dictionary)["palettes"]

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	var k: float = minf(1.0, float(CAP_W) / maxf(1.0, size.x))
	var ww: int = maxi(1, roundi(size.x * k))
	var wh: int = maxi(1, roundi(size.y * k))
	if ww != _w or wh != _h:
		_w = ww
		_h = wh
		_index.resize(_w * _h)
		_index.fill(0)
		_pix.resize(_w * _h * 4)
		_tube = {}
		_wait = 0.0
		_last_off = -1
	if _index.is_empty():
		return
	if _tube.is_empty():
		_wait -= delta
		if _wait <= 0.0:
			_new_tube()
	var t: Dictionary = _tube
	if not t.is_empty():
		t["time"] = float(t["time"]) + delta
		var want: int = mini(int(ceilf(float(t["first"]) - float(t["last"]))) + 1,
				floori(float(t["time"]) * float(t["rate"])) + 1)
		if want > int(t["rings"]):
			t["rings"] = want
			_paint()
		if float(t["first"]) - (float(t["rings"]) - 1.0) <= float(t["last"]):
			_tube = {}
			_wait = _gap
	# The palette turns so the colours run outwards, towards you.
	_offset = fposmod(_offset + _cycle * delta, float(ENTRIES))
	var off: int = floori(_offset)
	if off != _last_off:
		_last_off = off
		_remap(off)
	if _tex != null:
		draw_texture_rect(_tex, Rect2(Vector2.ZERO, size), false)

## A new tube: its shape, its twist and where in the palette it begins.
func _new_tube() -> void:
	var sides: int = 3 + _rng.randi_range(0, 5)
	var a: float = A_FRAC * float(_w)
	# Done once the ring's inscribed circle clears the corners.
	var reach: float = sqrt(float(_w) * float(_w) + float(_h) * float(_h)) / 2.0 / cos(PI / float(sides))
	var first: float = a / maxf(1.0, START_FRAC * float(_w))
	var last: float = a / reach
	_tube = {
		"sides": sides, "a": a, "first": first, "last": last,
		"angle": _rng.randf() * TAU,
		"twist": 0.0 if _rng.randf() < 0.25 else _rng.randf_range(0.01, 0.06) * (1.0 if _rng.randf() < 0.5 else -1.0),
		"base": _next, "rings": 0,
		# Rings a second, so that the whole tube takes Duration.
		"rate": (first - last) / _duration,
		# The first tube is already well on its way: in the capture it fills
		# the screen about 2 s in, whatever the speed.
		"time": 0.0 if _started else maxf(0.0, _duration - 2.0),
	}
	_started = true
	_next = (_next + roundi(first - last)) % ENTRIES

## Redraw the current tube, outermost ring first, over what is there.
func _paint() -> void:
	var cx: float = float(_w) / 2.0
	var cy: float = float(_h) / 2.0
	var sides: int = int(_tube["sides"])
	var rings: int = int(_tube["rings"])
	for kk in range(rings - 1, -1, -1):
		var n: float = float(_tube["first"]) - float(kk)
		var last: float = float(_tube["last"])
		var r: float = float(_tube["a"]) / last if n <= last else float(_tube["a"]) / n
		var turn: float = float(_tube["angle"]) + float(_tube["twist"]) * float(kk)
		var pts := PackedFloat32Array()
		for s in range(sides):
			var ang: float = turn + float(s) / float(sides) * TAU
			pts.push_back(cx + cos(ang) * r)
			pts.push_back(cy + sin(ang) * r)
		_fill_polygon(pts, 1 + (int(_tube["base"]) + kk) % ENTRIES)

## Fill a convex polygon into the index buffer with value v (scanline).
func _fill_polygon(pts: PackedFloat32Array, v: int) -> void:
	var ymin := INF
	var ymax := -INF
	for i in range(0, pts.size(), 2):
		ymin = minf(ymin, pts[i + 1])
		ymax = maxf(ymax, pts[i + 1])
	var y0: int = maxi(0, ceili(ymin - 0.5))
	var y1: int = mini(_h - 1, floori(ymax - 0.5))
	var n: int = pts.size() / 2
	for y in range(y0, y1 + 1):
		var sy: float = float(y) + 0.5
		var xl := INF
		var xr := -INF
		for i in range(n):
			var ax: float = pts[i * 2]
			var ay: float = pts[i * 2 + 1]
			var bx: float = pts[((i + 1) % n) * 2]
			var by: float = pts[((i + 1) % n) * 2 + 1]
			if (ay <= sy and by > sy) or (by <= sy and ay > sy):
				var x: float = ax + (sy - ay) / (by - ay) * (bx - ax)
				xl = minf(xl, x)
				xr = maxf(xr, x)
		if xl > xr:
			continue
		var a: int = maxi(0, ceili(xl - 0.5))
		var b: int = mini(_w - 1, floori(xr - 0.5))
		for x in range(a, b + 1):
			_index[y * _w + x] = v

## Map the index buffer through the rotating palette into the pixel buffer.
func _remap(off: int) -> void:
	var pal: Array = _pals.get(_scheme, []) as Array
	if pal.is_empty():
		pal = _wheel()
	# LUT over palette values 1..ENTRIES; index 0 is black, handled in the loop.
	var lut := PackedByteArray()
	lut.resize(ENTRIES * 4)
	for v in range(1, ENTRIES + 1):
		var c: Array = pal[((v - 1 - off) % ENTRIES + ENTRIES) % ENTRIES]
		var o: int = (v - 1) * 4
		for ch in range(3):
			lut[o + ch] = int(c[ch])
	var n: int = _index.size()
	for p in range(n):
		var q: int = p * 4
		var k: int = _index[p]
		if k > 0:
			var lo: int = (k - 1) * 4
			_pix[q] = lut[lo]
			_pix[q + 1] = lut[lo + 1]
			_pix[q + 2] = lut[lo + 2]
		else:
			_pix[q] = 0
			_pix[q + 1] = 0
			_pix[q + 2] = 0
		_pix[q + 3] = 255
	var img := Image.create_from_data(_w, _h, false, Image.FORMAT_RGBA8, _pix)
	if img == null:
		return
	if _tex == null:
		_tex = ImageTexture.create_from_image(img)
	else:
		_tex.update(img)

## A stand-in ramp for when the palettes cannot be loaded: a hue wheel.
func _wheel() -> Array:
	var out: Array = []
	for i in range(ENTRIES):
		var h: float = float(i) / float(ENTRIES) * 6.0
		var x: int = roundi(255.0 * (1.0 - absf(fposmod(h, 2.0) - 1.0)))
		match floori(h):
			0: out.append([255, x, 0])
			1: out.append([x, 255, 0])
			2: out.append([0, 255, x])
			3: out.append([0, x, 255])
			4: out.append([x, 0, 255])
			_: out.append([255, 0, x])
	return out
