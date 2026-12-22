extends "res://scripts/module_base.gd"
## Spheres — SPHERES.AD (1993, Starhouse / After Dark 2), ported from the module.
##
## Its own description: "SPHERES (tm) makes 3D-looking colorful orbs that fill
## your screen. 'Max Size' is the maximum size of a sphere. 'Offset' controls
## the shape of the sphere. The larger the offset, the more egg-shaped the
## sphere will be. 'Clear Every' sets the number of spheres drawn before
## clearing the screen. Based on Spheres by Bruce Burkhalter."
##
## Ported from after-dark-ref all/modules/spheres.js, checked against the
## original under Wine (October 2026) with +relay traces of its GDI calls (over
## 700 spheres) and an 8-bit capture. A sphere is 34 filled circles, NULL pen,
## one per tick, each smaller, brighter and nearer the highlight:
##
##   R = 30 + random(Max Size)            centre anywhere on the screen
##   ring k (0..33): radius R * sqrt(1 - k/33) (the last about R/10),
##     centre moved right and up by R * Offset/20 * sqrt(k/33) each way,
##     colour level 24 + 7k (24 .. 255) in one of six hues, evenly picked:
##     red, green, blue, magenta, cyan, and azure (blue at the level, green
##     at 29 + 3k).
##
## So Offset 10 puts the highlight half a radius up and right; past about 20 the
## rings leave the sphere and it becomes a comet or an egg. After Clear Every
## spheres the screen is filled black. Clear Screen First is off by default: the
## first spheres land on your desktop — which here is the Win95 desktop from
## DesktopSource, or black until it arrives.
##
## The original drew onto a persistent canvas, one ring per tick. The rings are
## kept here instead and redrawn, which is the same picture and lets Clear Every
## wipe them the way the original filled the screen black.

@export var params := {
	"max_size": 73,      # the default; R = 30 + random(max_size), scaled by width/1024
	"offset": 10,        # 0-100; how far the highlight sits from the centre
	"clear_every": 30,   # spheres before the screen is filled black (0 = never)
	"clear_screen": false,
}

const RINGS := 34
const RINGS_PER_FRAME := 4
const SEG := 16

var _rng := RandomNumberGenerator.new()
var _size := Vector2.ZERO
var _max_size := 73
var _offset := 10
var _clear_every := 30
var _clear_screen := false
var _done: Array = []
var _sphere: Dictionary = {}
var _ring := 0
var _drawn := 0
var _base_black := false
var _src: DesktopSource
var _desk_tex: ImageTexture
var _unit := PackedVector2Array()


func _ready() -> void:
	_rng.seed = 0x4EA00B
	_max_size = clampi(int(params.get("max_size", 73)), 10, 100)
	_offset = clampi(int(params.get("offset", 10)), 0, 100)
	_clear_every = maxi(0, int(params.get("clear_every", 30)))
	_clear_screen = bool(params.get("clear_screen", false))
	for i in SEG:
		var a := TAU * float(i) / float(SEG)
		_unit.append(Vector2(cos(a), sin(a)))
	if not _clear_screen:
		_src = DesktopSource.new()
		add_child(_src)


func _frame(_now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if size != _size:
		_size = size
		_reset()
	if _src != null:
		_src.request(size)
		if _src.texture != _desk_tex:
			_desk_tex = _src.texture
	# The base: black, or the desktop it was drawn over (Clear Screen off).
	if _clear_screen or _desk_tex == null:
		draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, true)
	else:
		draw_texture_rect(_desk_tex, Rect2(Vector2.ZERO, size), false)
	for s in _done:
		_paint_sphere(s, RINGS)
	if not _sphere.is_empty():
		_paint_sphere(_sphere, _ring)
	_tick()


func _reset() -> void:
	_done = []
	_sphere = {}
	_ring = 0
	_drawn = 0
	_base_black = false


## One orb: centre, radius, hue and the 34 rings it is drawn as.
func _make_sphere(w: float, h: float) -> Dictionary:
	var scale := w / 1024.0
	var r := (30.0 + float(_rng.randi_range(0, _max_size - 1))) * scale
	var x := float(_rng.randi_range(0, int(w) - 1))
	var y := float(_rng.randi_range(0, int(h) - 1))
	var hue := int(_rng.randi_range(0, 5))
	var push := r * float(_offset) / 20.0
	var rings: Array = []
	for k in RINGS:
		var t := float(k) / float(RINGS - 1)
		rings.append({
			"x": x + push * sqrt(t),
			"y": y - push * sqrt(t),
			"r": r * maxf(sqrt(maxf(0.0, 1.0 - t)), 0.095),
			"c": _hue(hue, 24 + 7 * k, k),
		})
	return {"rings": rings}


## The six hues the module picks between, as a function of the ring's level.
func _hue(hue: int, v: int, k: int) -> Color:
	match hue:
		0: return Color8(v, 0, 0)
		1: return Color8(0, v, 0)
		2: return Color8(0, 0, v)
		3: return Color8(v, 0, v)
		4: return Color8(0, v, v)
		_: return Color8(0, mini(255, 29 + 3 * k), v)


func _paint_sphere(s: Dictionary, count: int) -> void:
	var rings: Array = s["rings"]
	var n := mini(count, rings.size())
	for i in n:
		var ring: Dictionary = rings[i]
		var centre := Vector2(float(ring["x"]), float(ring["y"]))
		var radius := float(ring["r"])
		var pts := PackedVector2Array()
		for p in _unit:
			pts.append(centre + (p as Vector2) * radius)
		draw_colored_polygon(pts, ring["c"])


## Four rings a frame, as the original drew one per tick.
func _tick() -> void:
	for i in RINGS_PER_FRAME:
		if _sphere.is_empty():
			if _clear_every > 0 and _drawn >= _clear_every:
				_done = []
				_drawn = 0
				_base_black = true
			_sphere = _make_sphere(_size.x, _size.y)
			_ring = 1
		else:
			_ring += 1
			if _ring >= RINGS:
				_done.append(_sphere)
				_sphere = {}
				_drawn += 1
				_ring = 0
