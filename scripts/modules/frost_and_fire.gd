extends "res://scripts/module_base.gd"
## Frost and Fire — FROST.AD (1993, Starhouse / After Dark 2), ported from the module.
##
## Its own description: "Frost and Fire uses a form of video feedback to produce
## patterns reminiscent of paint splattering a piece of spinning paper. It works
## best in video modes with 256 colors or more. Size controls the size of the
## image. Speed varies with the inverse square of the size. The Palette selector
## allows you to choose between several color schemes. The Maximize Speed option
## increases performance on most systems, though some detail is lost. Original
## concept by Oliver Steele. Programming by Craig Dickson."
##
## Ported from after-dark-ref all/modules/frost.js. The feedback: every frame is
## the last one turned a little and pushed out from the middle, each pixel one
## step further along the palette, with new splashes of paint landing on it.
## Checked against the real module under Wine (8-bit, defaults Size 45 of
## 10-100, Bright): the picture is a square, 320 px at 1024x768, in the middle
## of a black screen, filled right into its corners, and it swirls — spiral arms,
## rings and two- and four-fold pinwheels. The pinwheels are made here by landing
## each splash two or four times round, as the reference does.
##
## The palettes are the module's own PAL resources (252 colours each), which the
## vendored index.json carries; Bright, Stormy and Plasma were built in code by
## the original and are generated here the same way.
##
## One deliberate difference: the buffer is capped at 256 a side. The original's
## own value at 1024x768 / Size 45 was 322, and the feedback is an n^2 loop that
## GDScript cannot run at 60 fps past that; Maximize Speed halves it, as the
## original's switch did.

@export var params := {
	"size": 1,                 # 0 small, 1 medium (the tag default), 2 large, 3 huge
	"palette": 0,              # 0 bright (the tag default) ... 10 icycloid, per the panel
	"maximize_speed": false,
}

const ART := "frost"
const SIZES := ["small", "medium", "large", "huge"]
## The square's side as a share of the screen's height; medium is the default 45.
const SHARE := [0.25, 0.42, 0.65, 0.95]
const PALETTES := ["bright", "stormy", "gray scale", "ramped", "electric",
	"rainbows", "sine", "plasma", "cycloid", "random", "icycloid"]
const LISTED := 9
const PAL_OF := {"ramped": "ramped2"}
const MAX_N := 256
const PAL_LEN := 252

var _rng := RandomNumberGenerator.new()
var _size := Vector2.ZERO
var _share := 0.42
var _palette := 0
var _fast := false
var _pals: Dictionary = {}
var _colours := PackedByteArray()
var _next_choice := INF
var _n := 0
var _a := PackedByteArray()
var _b := PackedByteArray()
var _map := PackedInt32Array()
var _pix := PackedByteArray()
var _tex: ImageTexture
var _spin := 0.0
var _grow := 1.0
var _fold := 2
var _t := 0.0


func _ready() -> void:
	_rng.seed = 0x4EA00C
	_share = float(SHARE[clampi(int(params.get("size", 1)), 0, 3)])
	_palette = clampi(int(params.get("palette", 0)), 0, PALETTES.size() - 1)
	_fast = bool(params.get("maximize_speed", false))
	_pals = _load_pals()


## The vendored PAL resources, as name -> 252*3 bytes.
func _load_pals() -> Dictionary:
	var out: Dictionary = {}
	var path := "res://assets/ad/%s/index.json" % ART
	if not FileAccess.file_exists(path):
		return out
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return out
	var pals: Variant = parsed.get("palettes", {})
	if typeof(pals) != TYPE_DICTIONARY:
		return out
	for name in pals:
		var arr: Variant = pals[name]
		if typeof(arr) != TYPE_ARRAY:
			continue
		var bytes := PackedByteArray()
		for c in arr:
			if typeof(c) == TYPE_ARRAY and (c as Array).size() >= 3:
				bytes.append(int(c[0]))
				bytes.append(int(c[1]))
				bytes.append(int(c[2]))
		if bytes.size() >= 3:
			out[str(name)] = bytes
	return out


## The palettes the original made in code: guesses at what the names describe.
func _made(name: String) -> PackedByteArray:
	var bytes := PackedByteArray()
	for i in PAL_LEN:
		var t := float(i) / float(PAL_LEN) * TAU
		var c: Array
		if name == "bright":
			c = [128.0 + 127.0 * cos(t), 128.0 + 127.0 * cos(t - 2.09), 128.0 + 127.0 * cos(t + 2.09)]
		elif name == "stormy":
			var v := 0.5 + 0.5 * cos(t * 3.0)
			c = [40.0 + 120.0 * v, 50.0 + 130.0 * v, 90.0 + 150.0 * v]
		elif name == "gray scale":
			var g := float(i) / float(PAL_LEN - 1) * 255.0
			c = [g, g, g]
		else:
			c = [128.0 + 127.0 * sin(t * 3.0), 128.0 + 127.0 * sin(t * 5.0 + 1.0),
				128.0 + 127.0 * sin(t * 7.0 + 2.0)]
		bytes.append(int(round(clampf(c[0], 0.0, 255.0))))
		bytes.append(int(round(clampf(c[1], 0.0, 255.0))))
		bytes.append(int(round(clampf(c[2], 0.0, 255.0))))
	return bytes


func _choose() -> void:
	var listed: String = PALETTES[_palette]
	var name := str(PALETTES[int(_rng.randi_range(0, LISTED - 1))]) if listed == "random" else listed
	name = str(PAL_OF.get(name, name))
	if name == "gray scale" or name == "bright" or name == "stormy" or name == "plasma":
		_colours = _made(name)
	elif _pals.has(name):
		_colours = _pals[name]
	else:
		_colours = _made(name)
	_next_choice = _rng.randf_range(30.0, 60.0) if listed == "random" else INF


func _frame(_now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if size != _size:
		_size = size
		_resize()
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, true)
	if _colours.is_empty():
		_choose()
	if _colours.is_empty():
		return
	_t += delta
	_next_choice -= delta
	if _next_choice <= 0.0:
		_choose()
	# A few splashes of paint land, then the frame is the last one turned.
	for i in range(2 + int(_rng.randi_range(0, 3))):
		_splash()
	var n := _n
	var a := _a
	var b := _b
	var map := _map
	var pal := _colours
	var plen := int(floor(float(pal.size()) / 3.0))
	for i in n * n:
		var v := int(a[map[i]])
		var nv := ((v % 251) + 1) if v != 0 else 0
		b[i] = nv
		var o := i * 4
		if nv == 0:
			_pix[o] = 0
			_pix[o + 1] = 0
			_pix[o + 2] = 0
		else:
			var j := (nv % plen) * 3
			_pix[o] = pal[j]
			_pix[o + 1] = pal[j + 1]
			_pix[o + 2] = pal[j + 2]
		_pix[o + 3] = 255
	_a = b
	_b = a
	var img := Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, _pix)
	if img == null:
		return
	if _tex == null:
		_tex = ImageTexture.create_from_image(img)
	else:
		_tex.update(img)
	# Square, in the middle, its size the Size control's.
	var side := minf(size.x, size.y) * _share
	draw_texture_rect(_tex, Rect2(Vector2(roundf((size.x - side) / 2.0),
		roundf((size.y - side) / 2.0)), Vector2(side, side)), false)


## A pixel of feedback per screen pixel (one per two at Maximize Speed), and
## where each destination pixel's source is — worked out once per size.
func _resize() -> void:
	_n = clampi(int(round(minf(_size.x, _size.y) * _share / (2.0 if _fast else 1.0))), 32, MAX_N)
	var n := _n
	_a = PackedByteArray()
	_b = PackedByteArray()
	_pix = PackedByteArray()
	_a.resize(n * n)
	_b.resize(n * n)
	_pix.resize(n * n * 4)
	_spin = _rng.randf_range(0.02, 0.06) * (1.0 if _rng.randf_range(0.0, 1.0) < 0.5 else -1.0)
	_grow = _rng.randf_range(1.004, 1.02)
	_fold = [1, 2, 2, 4][int(_rng.randi_range(0, 3))]
	_t = 0.0
	_choose()
	_map = PackedInt32Array()
	_map.resize(n * n)
	var c := float(n - 1) / 2.0
	var cs := cos(_spin)
	var sn := sin(_spin)
	for y in n:
		for x in n:
			var dx := (float(x) - c) / _grow
			var dy := (float(y) - c) / _grow
			var sx := int(round(c + dx * cs - dy * sn))
			var sy := int(round(c + dx * sn + dy * cs))
			# The picture is square and filled into its corners: what turns in
			# from off the edge wraps round.
			_map[y * n + x] = fposmod(float(sy), float(n)) * n + fposmod(float(sx), float(n))


func _splash() -> void:
	var n := _n
	var c := float(n) / 2.0
	var r := _rng.randf_range(n * 0.006, n * 0.022)
	var d := pow(_rng.randf_range(0.0, 1.0), 1.5) * n * 0.3
	var ang := _rng.randf_range(0.0, TAU)
	var v := 1 + int(_rng.randi_range(0, 249))
	# The captured pictures were often two- or four-fold pinwheels: the paint
	# lands that many times round.
	for k in _fold:
		var a := ang + float(k) * TAU / float(_fold)
		var x0 := c + cos(a) * d
		var y0 := c + sin(a) * d
		for y in range(int(floor(y0 - r)), int(floor(y0 + r)) + 1):
			for x in range(int(floor(x0 - r)), int(floor(x0 + r)) + 1):
				if x < 0 or y < 0 or x >= n or y >= n:
					continue
				var ddx := float(x) - x0
				var ddy := float(y) - y0
				if ddx * ddx + ddy * ddy <= r * r:
					_a[y * n + x] = v
