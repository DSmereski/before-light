extends "res://scripts/module_base.gd"
## Tunnel — TUNNEL.AD (1993, Starhouse / After Dark 2), ported from the module.
##
## Its own description: "TUNNEL (tm) was an After Dark module contest award
## winner. Finally, a module for everyone who can't afford a skateboard! To
## change tunnel direction while Tunnel is running, press the Caps Lock key."
##
## Ported from after-dark-ref all/modules/tunnel.js, checked against the
## original under Wine (October 2026). It never shows up in a screen capture —
## it draws once in palette colours and then only animates the palette — so this
## comes from a +relay trace of its GDI calls and Wine's +palette trace of every
## AnimatePalette:
##
## - The tunnel is drawn once: up to a hundred nested filled frames (Shape R-Rect
##   rounds each corner with an ellipse a quarter of the frame's width and
##   height). The outermost is 1.25x the screen, centred; each one inside it is
##   hw - hw/32 - 1 (and hh likewise), and the run stops after 79-100 of them.
##   The centres step in a straight line from the screen centre to a far end on
##   the diagonal through it. The hole at the far end stays black.
## - Each band between two frames is its own palette entry and the module
##   animates 99 of them ~55 times a second: every tick the colours move one
##   band outwards and a new one comes in at the far end — the last colour plus
##   a per-channel velocity, wrapping round 0-255 as bytes do (so a fading run
##   suddenly jumps to the other end of the channel; that is in the original).
##   The velocity is picked afresh every 29 ticks, and a new tunnel (new far end
##   and length, colours carrying on) every ~2500 ticks.
##
## Caps Lock reverses the flow, as the module's own help says.

@export var params := {
	"direction": 0,  # 0 in (colours enter at the far end), 1 out
	"shape": 1,      # 0 rect, 1 r-rect (rounded, the tag default), 2 random
}

const BANDS := 99
const TICK := 1.0 / 55.0
const TICKS_PER_TURN := 29
const MAX_VELOCITY := 4.0
const TICKS_PER_TUNNEL := 2500
const ARC := 4          # points per rounded corner

var _rng := RandomNumberGenerator.new()
var _size := Vector2.ZERO
var _dir := 1
var _shape := 1
var _rounded := true
var _frames: Array = []        # Rect2, far end first
var _polys: Array = []         # the matching outlines
var _colours: Array = []       # BANDS Colours, index 0 = the newest
var _last := Color8(0, 0, 0)
var _vel := Vector3.ZERO
var _ticks := 0
var _clock := 0.0
var _base := Color8(0, 0, 0)


func _ready() -> void:
	_rng.seed = 0x4EA009
	_dir = 1 if int(params.get("direction", 0)) == 0 else -1
	_shape = clampi(int(params.get("shape", 1)), 0, 2)
	_colours.resize(BANDS)
	for i in BANDS:
		_colours[i] = Color8(0, 0, 0)


func _frame(_now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if size != _size or _frames.is_empty():
		_size = size
		_build()
	_clock += delta
	var n := 0
	while _clock >= TICK and n < 20:
		_clock -= TICK
		_tick()
		n += 1
	if n == 20:
		_clock = 0.0
	_draw()


## A new tunnel: a new far end, length and (for Random) shape, worked out at
## 1024x768 as the module did and then scaled to the screen.
func _build() -> void:
	var w := _size.x
	var h := _size.y
	var count := 79 + int(_rng.randi_range(0, 21))
	var far_y := _rng.randf_range(64.0, 640.0)
	var far := Vector2(far_y + 128.0, far_y)
	var sizes: Array = []
	var hw := 640.0
	var hh := 480.0
	for i in count:
		sizes.push_front([hw, hh])
		hw -= floor(hw / 32.0) + 1.0
		hh -= floor(hh / 32.0) + 1.0
	var sx := w / 1024.0
	var sy := h / 768.0
	_frames = []
	_polys = []
	for k in count:
		var t := float(k) / float(count - 1)
		var c := far.lerp(Vector2(512.0, 384.0), t)
		var s: Array = sizes[k]
		var r := Rect2((c.x - float(s[0])) * sx, (c.y - float(s[1])) * sy,
			float(s[0]) * 2.0 * sx, float(s[1]) * 2.0 * sy)
		_frames.append(r)
	_rounded = _shape == 1 or (_shape == 2 and _rng.randf_range(0.0, 1.0) < 0.5)
	for r in _frames:
		_polys.append(_outline(r as Rect2))


## The frame's outline: a plain rect, or the CreateRoundRectRgn shape with a
## corner ellipse w/4 by h/4 (drawn as w/8 radii, as the reference drew it).
func _outline(f: Rect2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	if not _rounded:
		pts.append(f.position)
		pts.append(Vector2(f.end.x, f.position.y))
		pts.append(f.end)
		pts.append(Vector2(f.position.x, f.end.y))
		return pts
	var rx := f.size.x / 8.0
	var ry := f.size.y / 8.0
	var corners := [
		[Vector2(f.end.x - rx, f.position.y + ry), -PI / 2.0],
		[Vector2(f.end.x - rx, f.end.y - ry), 0.0],
		[Vector2(f.position.x + rx, f.end.y - ry), PI / 2.0],
		[Vector2(f.position.x + rx, f.position.y + ry), PI],
	]
	for c in corners:
		var centre: Vector2 = c[0]
		var from: float = float(c[1])
		for i in ARC:
			var a := from + (PI / 2.0) * float(i) / float(ARC - 1)
			pts.append(centre + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


## One timer tick of the palette animation.
func _tick() -> void:
	if _ticks % TICKS_PER_TURN == 0:
		_vel = Vector3(
			_rng.randf_range(-MAX_VELOCITY, MAX_VELOCITY),
			_rng.randf_range(-MAX_VELOCITY, MAX_VELOCITY),
			_rng.randf_range(-MAX_VELOCITY, MAX_VELOCITY))
	_ticks += 1
	if _ticks % TICKS_PER_TUNNEL == 0 and _size.x > 0.0:
		_build()
	# The new colour is the last plus a velocity per channel, wrapping as bytes do.
	var r := int(fposmod(_last.r * 255.0 + _vel.x, 256.0))
	var g := int(fposmod(_last.g * 255.0 + _vel.y, 256.0))
	var b := int(fposmod(_last.b * 255.0 + _vel.z, 256.0))
	var c := Color8(r, g, b)
	_last = c
	if _dir > 0:
		_colours.pop_back()
		_colours[0] = c
	else:
		_colours.pop_front()
		_colours.append(c)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, _size), Color.BLACK, true)
	# Outermost first; band k lies between frames k and k + 1 and is palette
	# entry k, so the far end's hole is left black.
	var offset := 0 if _dir > 0 else BANDS - (_frames.size() - 1)
	for k in range(_frames.size() - 1, 0, -1):
		var i := clampi(k - 1 + offset, 0, BANDS - 1)
		draw_colored_polygon(_polys[k], _colours[i])
	if not _frames.is_empty():
		draw_colored_polygon(_polys[0], Color.BLACK)
