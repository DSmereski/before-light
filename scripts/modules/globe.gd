extends "res://scripts/module_base.gd"
## Globe — GLOBE.AD (1993, Starhouse / After Dark 2), ported from the module.
##
## Its own description: "GLOBE (tm) takes a bitmap, wraps it around a sphere,
## and displays the rotating image. The bitmap must be bigger than 60 by 60 and
## less than 300 vertical by 500 horizontal. Globe art by Igor Gasowski."
##
## Ported from after-dark-ref all/modules/globe.js, checked against the real
## module under Wine (8-bit). It reads its picture from AD_PREFS.INI
## ([After Dark] GlobeFile=); with none it says "No picture is selected." Given
## EARTH.BMP (322x156): the globe is the map's height across — 150x154 px — at
## the same size on any screen, the map stretched round it. The axis is upright
## and nothing is shaded; the panel's "Rotation" is a spin rate in degrees, not
## a tilt, so the tilt here is the reference's own option and defaults to none.
## It travels only on the diagonals, bouncing off the edges; Mirror (None,
## Horizontal, Vertical, Both) flips the picture.
##
## The sphere is projected once per map (every pixel of the disc gets the map
## pixel it shows); spinning is then just a shift of the longitude, so a frame
## costs one pass over the disc and one texture upload.

@export var params := {
	"map": 0,        # 0 earth, 1 "after dark", 2 toaster
	"speed": 2,      # 0 slowest (1.5 turns/min) ... 4 fastest (24)
	"tilt": 0,       # 0, 23, 45 or 90 degrees toward the viewer
	"mirror": 0,     # 0 none, 1 horizontal, 2 vertical, 3 both
}

const ART := "globe"
const MAPS := ["earth", "after dark", "toaster"]
const TURNS := [1.5, 3.0, 6.0, 12.0, 24.0]     # turns a minute
const TILTS := [0, 23, 45, 90]
const DRIFT := 60.0                             # px a second along each axis

var _rng := RandomNumberGenerator.new()
var _size := Vector2.ZERO
var _turns := 6.0
var _mirror := 0
var _map_w := 0
var _map_h := 0
var _map_bytes := PackedByteArray()
var _disc := 0
var _u := PackedFloat32Array()                 # longitude fraction per disc pixel
var _v := PackedFloat32Array()                 # latitude fraction per disc pixel
var _inside := PackedByteArray()
var _out := PackedByteArray()
var _tex: ImageTexture
var _spin := 0.0
var _pos := Vector2.ZERO
var _vel := Vector2.ZERO


func _ready() -> void:
	_rng.seed = 0x4EA008
	_turns = float(TURNS[clampi(int(params.get("speed", 2)), 0, 4)])
	_mirror = clampi(int(params.get("mirror", 0)), 0, 3)
	_load_map()


func _load_map() -> void:
	var tex: Texture2D = AdArt.for_module(ART).bitmap_texture(MAPS[clampi(int(params.get("map", 0)), 0, 2)])
	if tex == null:
		return
	var img: Image = tex.get_image().duplicate()
	if img == null:
		return
	# An opaque PNG is imported as RGB8 (3 bytes a pixel), not RGBA8; the
	# per-pixel indexing below assumes 4, so normalise it once here.
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	_map_w = img.get_width()
	_map_h = img.get_height()
	_map_bytes = img.get_data()
	_build_sphere(maxi(32, int(round(float(_map_h) / 2.0))),
		float(TILTS[clampi(int(params.get("tilt", 0)), 0, 3)]))


## For every pixel of a disc of radius r, where it lands on the map: u is
## longitude as a fraction of a turn, v latitude from the north pole down.
func _build_sphere(r: int, tilt_deg: float) -> void:
	_disc = r * 2
	var n := _disc * _disc
	_u = PackedFloat32Array()
	_v = PackedFloat32Array()
	_inside = PackedByteArray()
	_out = PackedByteArray()
	_u.resize(n)
	_v.resize(n)
	_inside.resize(n)
	_out.resize(n * 4)
	var t := tilt_deg * PI / 180.0
	var ct := cos(t)
	var st := sin(t)
	for j in _disc:
		for i in _disc:
			var k := j * _disc + i
			var nx := (float(i) + 0.5 - float(r)) / float(r)
			var ny := (float(j) + 0.5 - float(r)) / float(r)
			var d := nx * nx + ny * ny
			if d > 1.0:
				_inside[k] = 0
				continue
			_inside[k] = 1
			var nz := sqrt(1.0 - d)
			# Tip the sphere forward about the screen's x axis.
			var y := ny * ct - nz * st
			var z := ny * st + nz * ct
			_u[k] = atan2(nx, z) / TAU + 0.5
			_v[k] = acos(clampf(-y, -1.0, 1.0)) / PI


func _frame(_now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if _map_bytes.is_empty():
		return
	if size != _size:
		_size = size
		_pos = Vector2(_rng.randf_range(0.0, maxf(0.0, size.x - float(_disc))),
			_rng.randf_range(0.0, maxf(0.0, size.y - float(_disc))))
		# It only ever travels on the diagonals, bouncing off the edges.
		_vel = Vector2(
			DRIFT if _rng.randf_range(0.0, 1.0) < 0.5 else -DRIFT,
			DRIFT if _rng.randf_range(0.0, 1.0) < 0.5 else -DRIFT)
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, true)
	# Drawn at its own pixel size, as the original was on any screen.
	_spin = fposmod(_spin + _turns / 60.0 * delta, 1.0)
	_pos.x = clampf(_pos.x + _vel.x * delta, 0.0, maxf(0.0, size.x - float(_disc)))
	_pos.y = clampf(_pos.y + _vel.y * delta, 0.0, maxf(0.0, size.y - float(_disc)))
	if _pos.x <= 0.0:
		_vel.x = absf(_vel.x)
	if _pos.y <= 0.0:
		_vel.y = absf(_vel.y)
	if _pos.x + float(_disc) >= size.x:
		_vel.x = -absf(_vel.x)
	if _pos.y + float(_disc) >= size.y:
		_vel.y = -absf(_vel.y)
	_paint()
	if _tex != null:
		draw_texture_rect(_tex, Rect2(_pos.round(), Vector2(_disc, _disc)), false)


## Wrap the map round the projected disc for the current spin.
func _paint() -> void:
	var n := _disc * _disc
	var mw := _map_w
	var mh := _map_h
	var src := _map_bytes
	for k in n:
		var o := k * 4
		if _inside[k] == 0:
			_out[o + 3] = 0
			continue
		var mu := _u[k] - _spin
		mu -= floor(mu)
		var mx := mini(mw - 1, int(mu * float(mw)))
		var my := mini(mh - 1, int(_v[k] * float(mh)))
		if _mirror & 1 != 0:
			mx = mw - 1 - mx
		if _mirror & 2 != 0:
			my = mh - 1 - my
		var s := (my * mw + mx) * 4
		_out[o] = src[s]
		_out[o + 1] = src[s + 1]
		_out[o + 2] = src[s + 2]
		_out[o + 3] = 255
	var img := Image.create_from_data(_disc, _disc, false, Image.FORMAT_RGBA8, _out)
	if img == null:
		return
	if _tex == null:
		_tex = ImageTexture.create_from_image(img)
	else:
		_tex.update(img)
