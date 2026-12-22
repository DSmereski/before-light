extends "res://scripts/module_base.gd"
## Punch Out — PUNCH.AD (1993, Starhouse / After Dark 2), ported from the module.
##
## Its own description: "PUNCH OUT (tm) punches holes in your monitor and
## slides the pieces off the screen in random directions. Original concept by
## Bob Schumaker & Chip Morningstar. Use the 'Shape' drop down list box to
## select different shapes to be punched. Use the 'Size' slider to vary the
## size of pieces and the 'Speed' slider to vary the speed the punched pieces
## move."
##
## Ported from after-dark-ref all/modules/punch.js. The original cut the shape
## out of a screenshot of the desktop, painted the hole black, and flew the
## piece off; when the desktop has been punched enough (its own budget: enough
## to have been everywhere a couple of times over) it puts the desktop back and
## starts again. Here the desktop is Desktop95 through DesktopSource, so the
## piece really is the pixels that were there: the piece Image is copied out of
## the screen Image before the hole is painted into it, exactly as the original
## order requires.
##
## Not checkable against the real module — under Wine its view of the desktop
## is black whatever is on screen, so the capture is a black screen. The
## defaults are the panel's own (TYPE_1000): Shape Circle, Size medium, Speed
## the fastest.

@export var params := {
	"shape": 0,   # 0 circle (the panel default), 1 oval, 2 square, 3 rectangle, 4 random
	"size": 1,    # 0 small (36 px), 1 medium (64), 2 large (110)
	"speed": 2,   # 0 slow (120 px/s), 1 medium (260), 2 fast (520)
}

const SIDE := [36, 64, 110]
const PACE := [120.0, 260.0, 520.0]
const RATE := 4.0          # punches a second
const PIECE_DELAY := 0.25  # a moment's pause in the hole, then away
const REST := 1.5          # before the desktop comes back

var _rng := RandomNumberGenerator.new()
var _size := Vector2.ZERO
var _src: DesktopSource
var _screen: Image
var _screen_tex: ImageTexture
var _src_image: Image
var _dirty := false
var _pieces: Array = []
var _owed := 0.0
var _punched := 0
var _budget := 0
var _unit := 64.0
var _rest := 0.0


func _ready() -> void:
	_rng.seed = 0x4EA004
	_src = DesktopSource.new()
	add_child(_src)


func _frame(_now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	_src.request(size)
	if _src.image == null or _src.image == _src_image:
		if _screen == null:
			return
	else:
		_src_image = _src.image
		_fresh()
	if size != _size:
		_size = size
		_fresh()
	_punch_phase(delta)
	_draw_screen()
	_move_pieces(delta)


## A new desktop: the screen is a copy of it, nothing punched yet.
func _fresh() -> void:
	if _src_image == null:
		return
	_screen = _src_image.duplicate()
	if _screen_tex == null:
		_screen_tex = ImageTexture.create_from_image(_screen)
	else:
		_screen_tex.update(_screen)
	_pieces = []
	_owed = 0.0
	_punched = 0
	_rest = 0.0
	var scale := maxf(1.0, minf(_size.x, _size.y) / 480.0)
	_unit = float(SIDE[clampi(int(params.get("size", 1)), 0, 2)]) * scale
	# Enough punches to have been everywhere a couple of times over.
	_budget = int(round(_size.x * _size.y / (_unit * _unit) * 2.2))
	_dirty = false


func _punch_phase(delta: float) -> void:
	var pace: float = float(PACE[clampi(int(params.get("speed", 2)), 0, 2)])
	if _punched < _budget:
		_owed += RATE * delta * maxf(1.0, sqrt(_size.x * _size.y) / 700.0)
		while _owed >= 1.0:
			_owed -= 1.0
			_punch(pace)
	elif _pieces.is_empty():
		_rest += delta
		if _rest > REST:
			_fresh()
	if _dirty and _screen_tex != null:
		_screen_tex.update(_screen)
		_dirty = false


func _punch(pace: float) -> void:
	var shape_sel := clampi(int(params.get("shape", 0)), 0, 4)
	var shape := int(_rng.randi_range(0, 3)) if shape_sel == 4 else shape_sel
	var u := _unit * _rng.randf_range(0.8, 1.2)
	var pw := u
	var ph := u
	if shape == 1 or shape == 3:
		if _rng.randf_range(0.0, 1.0) < 0.5:
			pw *= 1.7
		else:
			ph *= 1.7
	pw = roundf(pw)
	ph = roundf(ph)
	var x := roundf(_rng.randf_range(-pw / 3.0, _size.x - pw * 2.0 / 3.0))
	var y := roundf(_rng.randf_range(-ph / 3.0, _size.y - ph * 2.0 / 3.0))
	# The piece first (the pixels as they were), then the hole.
	var piece := _cut(shape, int(pw), int(ph), int(x), int(y))
	var a := _rng.randf_range(0.0, TAU)
	var v := pace * _rng.randf_range(0.7, 1.3)
	_pieces.append({
		"tex": piece, "x": x, "y": y, "w": pw, "h": ph,
		"vx": cos(a) * v, "vy": sin(a) * v, "delay": PIECE_DELAY,
	})
	_punched += 1


## True if (px, py) is inside the punched shape of size pw x ph.
func _in_shape(shape: int, px: int, py: int, pw: int, ph: int) -> bool:
	if shape == 0 or shape == 1:
		var rx := float(pw) / 2.0
		var ry := float(ph) / 2.0
		var dx := (float(px) + 0.5 - rx) / rx
		var dy := (float(py) + 0.5 - ry) / ry
		return dx * dx + dy * dy <= 1.0
	return true


## Copy the shape's pixels out of the screen into their own texture.
func _cut(shape: int, pw: int, ph: int, x: int, y: int) -> ImageTexture:
	var img := Image.create(maxi(1, pw), maxi(1, ph), false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for py in ph:
		var sy := y + py
		if sy < 0 or sy >= _screen.get_height():
			continue
		for px in pw:
			var sx := x + px
			if sx < 0 or sx >= _screen.get_width():
				continue
			if not _in_shape(shape, px, py, pw, ph):
				continue
			img.set_pixel(px, py, _screen.get_pixel(sx, sy))
			_screen.set_pixel(sx, sy, Color.BLACK)
	_dirty = true
	var tex := ImageTexture.create_from_image(img)
	return tex


func _draw_screen() -> void:
	draw_texture_rect(_screen_tex, Rect2(Vector2.ZERO, _size), false)


func _move_pieces(delta: float) -> void:
	for i in range(_pieces.size() - 1, -1, -1):
		var p: Dictionary = _pieces[i]
		if float(p["delay"]) > 0.0:
			p["delay"] = float(p["delay"]) - delta
		else:
			p["x"] = float(p["x"]) + float(p["vx"]) * delta
			p["y"] = float(p["y"]) + float(p["vy"]) * delta
		var px := float(p["x"])
		var py := float(p["y"])
		var pw := float(p["w"])
		var ph := float(p["h"])
		if px > _size.x or py > _size.y or px + pw < 0.0 or py + ph < 0.0:
			_pieces.remove_at(i)
			continue
		draw_texture_rect(p["tex"], Rect2(roundf(px), roundf(py), pw, ph), false)
