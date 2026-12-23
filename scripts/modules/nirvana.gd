extends "res://scripts/module_base.gd"
## Port of After Dark's Nirvana (NIRVANA.AD), from the reference JS
## (after-dark-ref all/modules/nirvana.js, checked against the module under
## Wine with a trace of its GDI calls).
##
## An end in itself: it stamps one big filled ellipse after another - each in
## the next colour of its palette, the ellipse sliding a pixel or two and
## changing shape between stamps - so the stamps leave contour stripes behind
## them: small quatrefoils at first, then eyes and lenses, then striped
## melons. Only the top-left quarter of the screen is drawn; after each stamp
## it is copied to the other three quarters, so the screen is the same picture
## two by two. The palette is animated between stamps (here: stepped per entry,
## like the original's AnimatePalette). Caps Lock gives a shot of flavour - a
## fresh texture.
##
## Controls: Color (Smooth, Stripes, Contrast, Rainbow, Metal, Lines, Enamel,
## Random), Redraw Every (3-60 min), Activity (Serene..Frenetic = stamps per
## second), Change Color (Never/Rarely/Often/Always). Defaults as shipped:
## Random, 10 min, Serene, Never. The quarter canvas is capped at ~260k px so
## the GDScript remap stays cheap; the original ran at 512x384 quarters.

const COLORS: Array = ["smooth", "stripes", "contrast", "rainbow", "metal", "lines", "enamel", "random"]
const REDRAWS: Array = ["3 min", "5 min", "10 min", "30 min", "60 min"]
const MINUTES: Array = [3.0, 5.0, 10.0, 30.0, 60.0]
const ACTIVITIES: Array = ["serene", "calm", "alert", "busy", "frenetic"]
## Stamps a second for each Activity.
const RATE: Array = [30.0, 45.0, 60.0, 90.0, 130.0]
const CHANGES: Array = ["never", "rarely", "often", "always"]
## Seconds between new textures for each Change Color; 0 is never.
const CYCLE: Array = [0.0, 120.0, 30.0, 5.0]
## Quarter-canvas pixel cap (the original's quarter was 512x384).
const QUARTER_CAP: int = 260000

@export var params: Dictionary = {"color": "random", "redraw_every": 2, "activity": 0, "change_color": 0}

var _rng := RandomNumberGenerator.new()
var _color: String = "random"
var _redraw: float = 600.0
var _rate: float = 30.0
var _cycle: float = 0.0
var _shot: bool = false
var _scale: int = 1
var _qw: int = 0
var _qh: int = 0
var _index := PackedByteArray()
var _pix := PackedByteArray()
var _tex: ImageTexture
## The wandering stamp state: {v, to, lo, hi} dicts.
var _cx: Dictionary = {}
var _cy: Dictionary = {}
var _rx: Dictionary = {}
var _ry: Dictionary = {}
var _pal: Array = []
var _stamp: int = 0
var _due: float = 0.0
var _age: float = 0.0
var _offset: float = 0.0
var _last_off: int = -1
var _since: float = 0.0

func _ready() -> void:
	_rng.seed = 0x171717
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_color = str(params.get("color", "random"))
	if not COLORS.has(_color) or _color == "random":
		_color = "random"
	_redraw = float(MINUTES[clampi(int(params.get("redraw_every", 2)), 0, MINUTES.size() - 1)]) * 60.0
	_rate = float(RATE[clampi(int(params.get("activity", 0)), 0, RATE.size() - 1)])
	_cycle = float(CYCLE[clampi(int(params.get("change_color", 0)), 0, CYCLE.size() - 1)])

func _unhandled_input(event: InputEvent) -> void:
	# Caps Lock: a shot of flavour.
	if event is InputEventKey and event.pressed and event.keycode == KEY_CAPSLOCK:
		_shot = true
		_flavour()

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	var sc: int = maxi(1, floori(minf(size.x, size.y) / 600.0))
	var qw: int = maxi(1, ceili(size.x / 2.0 / float(sc)))
	var qh: int = maxi(1, ceili(size.y / 2.0 / float(sc)))
	while qw * qh > QUARTER_CAP and sc < 64:
		sc *= 2
		qw = maxi(1, ceili(size.x / 2.0 / float(sc)))
		qh = maxi(1, ceili(size.y / 2.0 / float(sc)))
	if qw != _qw or qh != _qh:
		_scale = sc
		_qw = qw
		_qh = qh
		_index.resize(_qw * _qh)
		_pix.resize(_qw * _qh * 4)
		_last_off = -1
		_begin()
	if _index.is_empty():
		return
	_age += delta
	if _age > _redraw:
		_begin()
	_due += _rate * delta
	while _due >= 1.0:
		_due -= 1.0
		_ellipse()
		# A pixel or two between stamps, as traced.
		_drift(_cx, 0.004)
		_drift(_cy, 0.004)
		_drift(_rx, 0.006)
		_drift(_ry, 0.006)
	if _cycle > 0.0:
		_since += delta
		if _since > _cycle:
			_since = 0.0
			_flavour()
	# The palette turns between stamps.
	_offset = fposmod(_offset + _rate * delta * 0.5, 255.0)
	var off: int = floori(_offset)
	if off != _last_off:
		_last_off = off
		_remap(off)
	if _tex == null:
		return
	# One quarter of the screen is drawn; the other three are copies.
	var sw: float = float(_qw) * float(_scale)
	var sh: float = float(_qh) * float(_scale)
	for j in range(2):
		for i in range(2):
			draw_texture_rect(_tex, Rect2(Vector2(float(i) * sw, float(j) * sh), Vector2(sw, sh)), false)

## A wandering value: where it is, where it is heading, how fast.
func _wander(lo: float, hi: float) -> Dictionary:
	return {"v": _rng.randf_range(lo, hi), "to": _rng.randf_range(lo, hi), "lo": lo, "hi": hi}

func _drift(o: Dictionary, k: float) -> void:
	o["v"] = float(o["v"]) + (float(o["to"]) - float(o["v"])) * k
	if absf(float(o["to"]) - float(o["v"])) < (float(o["hi"]) - float(o["lo"])) * 0.02:
		o["to"] = _rng.randf_range(float(o["lo"]), float(o["hi"]))

func _begin() -> void:
	_index.fill(0)
	_flavour()
	_offset = 0.0
	_age = 0.0
	_stamp = 0
	_due = 0.0
	# The ellipse starts a full screen-height circle at the right edge of the quarter.
	_cx = _wander(0.0, float(_qw))
	_cx["v"] = float(_qw)
	_cy = _wander(0.0, float(_qh))
	_cy["v"] = float(_qh) / 2.0
	_rx = _wander(float(_qw) * 0.05, float(_qw) * 0.6)
	_rx["v"] = float(_qw) / 2.0
	_ry = _wander(float(_qw) * 0.05, float(_qw) * 0.6)
	_ry["v"] = float(_qw) / 2.0

func _flavour() -> void:
	var name := _color
	if name == "random" or _shot:
		name = str(COLORS[_rng.randi_range(0, 6)])
	_pal = _texture(name)

## Fill the ellipse, clipped to the quarter, with the next colour.
func _ellipse() -> void:
	var cx: float = float(_cx["v"])
	var cy: float = float(_cy["v"])
	var rx: float = maxf(1.0, float(_rx["v"]))
	var ry: float = maxf(1.0, float(_ry["v"]))
	var v: int = _stamp % 255 + 1
	_stamp += 1
	var y0: int = maxi(0, ceili(cy - ry))
	var y1: int = mini(_qh - 1, floori(cy + ry))
	for y in range(y0, y1 + 1):
		var t: float = (float(y) - cy) / ry
		var half: float = rx * sqrt(maxf(0.0, 1.0 - t * t))
		var a: int = maxi(0, roundi(cx - half))
		var b: int = mini(_qw - 1, roundi(cx + half))
		for x in range(a, b + 1):
			_index[y * _qw + x] = v

## Map the index buffer through the turning palette into the pixel buffer.
func _remap(off: int) -> void:
	var lut := PackedByteArray()
	lut.resize(256 * 4)
	for k in range(1, 256):
		var c: Array = _pal[((k - 1 + off) % 255) + 1]
		var o: int = k * 4
		for ch in range(3):
			lut[o + ch] = int(c[ch])
	var n: int = _index.size()
	for p in range(n):
		var q: int = p * 4
		var k: int = _index[p]
		if k > 0:
			var lo: int = k * 4
			_pix[q] = lut[lo]
			_pix[q + 1] = lut[lo + 1]
			_pix[q + 2] = lut[lo + 2]
		else:
			_pix[q] = 0
			_pix[q + 1] = 0
			_pix[q + 2] = 0
		_pix[q + 3] = 255
	var img := Image.create_from_data(_qw, _qh, false, Image.FORMAT_RGBA8, _pix)
	if img == null:
		return
	if _tex == null:
		_tex = ImageTexture.create_from_image(img)
	else:
		_tex.update(img)

func _hf(n: float, h: float, a: float, l: float) -> float:
	var k: float = fposmod(n + h / 30.0, 12.0)
	return l - a * maxf(-1.0, minf(k - 3.0, minf(9.0 - k, 1.0)))

## One HSL colour appended to `out`, scaled to 0..255 like the JS's hsl().
func _add_hsl(out: Array, h: float, s: float, l: float) -> void:
	s /= 100.0
	l /= 100.0
	var a: float = s * minf(l, 1.0 - l)
	out.append([roundf(_hf(0.0, h, a, l) * 255.0), roundf(_hf(8.0, h, a, l) * 255.0), roundf(_hf(4.0, h, a, l) * 255.0)])

## 256 colours for a texture (the JS's texture(); the reference notes the
## exact colours are inferred - the 8-bit capture cannot show them).
func _texture(name: String) -> Array:
	var out: Array = []
	var base: float = _rng.randf() * 360.0
	for i in range(256):
		var t: float = float(i) / 256.0
		match name:
			"smooth":
				_add_hsl(out, fposmod(base + t * 120.0, 360.0), 70.0, 30.0 + 30.0 * sin(t * TAU) + 15.0)
			"stripes":
				_add_hsl(out, fposmod(base + float(floori(t * 8.0)) * 45.0, 360.0), 80.0, 55.0 if i % 32 < 16 else 25.0)
			"contrast":
				out.append([255.0, 255.0, 255.0] if i % 32 < 16 else [0.0, 0.0, 0.0])
			"rainbow":
				_add_hsl(out, fposmod(t * 720.0, 360.0), 100.0, 50.0)
			"metal":
				var v: float = 90.0 + 110.0 * pow(absf(sin(t * PI * 4.0)), 3.0)
				out.append([v, v * 1.02, v * 1.08])
			"lines":
				if i % 24 < 4:
					_add_hsl(out, fposmod(base + t * 360.0, 360.0), 100.0, 65.0)
				else:
					out.append([8.0, 8.0, 16.0])
			_:
				# Enamel: deep glossy colour with a white sheen near the top of each band.
				var band: int = i % 64
				if band > 56:
					out.append([250.0, 250.0, 250.0])
				else:
					_add_hsl(out, fposmod(base + float(floori(float(i) / 64.0)) * 90.0, 360.0), 85.0, 25.0 + float(band) * 0.5)
	return out
