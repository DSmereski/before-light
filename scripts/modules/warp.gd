extends "res://scripts/module_base.gd"
## Warp! — WARP.AD (1993, Starhouse / After Dark 2), ported from the module.
##
## Its own description: "WARP! (tm) 'Speed' controls the speed and direction of
## travel through the stars. 'Size' controls the size of the stars. 'Number of
## Stars' controls the number of stars displayed. 'Color' allows color stars for
## those with color monitors. Rotational stellar effects and black hole designed
## by Bill Stewart and Jack Eastman."
##
## Ported from after-dark-ref all/modules/warp.js, checked against the original
## under Wine (October 2026) with +relay traces of its SetPixel calls at six of
## the eight speeds. Every frame each star is erased and redrawn: its 3-D
## position is projected about the screen centre, its depth steps by 6, 4, 2 or
## 1 (Fast, Medium, Slow, Impulse) against a birth depth of 100, and the whole
## field turns pi/100 radians a frame — clockwise going In, anticlockwise Out.
## That turn is the "rotational stellar effect".
##
## In is the black hole: stars are born on the edge of a box 15/16 of the screen
## and fall away, spiralling into the middle, where they vanish inside a box
## about 50x42 px round the centre and are born again on the edge. Out is the
## familiar starfield: stars are born inside the middle 3/8 and come at you
## until they leave the screen. The frame rate (30) is the reference's choice;
## Big (2x2) and the colour palette are inferred.

@export var params := {
	"speed": 0,        # 0 fast in ... 3 impulse in, 4 impulse out ... 7 fast out
	"stars": 71,       # the panel's default, 1-200
	"size": 0,         # 0 small (1 px), 1 big (2 px), 2 both
	"color": false,    # off = white stars; on = the EGA colours that read as stars
}

const SPEEDS := ["fast in", "medium in", "slow in", "impulse in",
	"impulse out", "slow out", "medium out", "fast out"]
const VELOCITY := [6, 4, 2, 1, -1, -2, -4, -6]   # depth a frame
const BIRTH := 100.0
const TURN := PI / 100.0
const FPS := 30.0
const COLOURS := [
	Color8(255, 255, 255), Color8(255, 255, 85), Color8(85, 255, 255), Color8(255, 85, 85),
	Color8(85, 85, 255), Color8(255, 85, 255), Color8(85, 255, 85),
]

var _rng := RandomNumberGenerator.new()
var _size := Vector2.ZERO
var _w := 0.0
var _h := 0.0
var _velocity := 6
var _count := 71
var _size_sel := 0
var _color := false
var _stars: Array = []
var _roll := 0.0
var _clock := 0.0


func _ready() -> void:
	_rng.seed = 0x4EA007
	_velocity = VELOCITY[clampi(int(params.get("speed", 0)), 0, 7)]
	var stars := int(params.get("stars", 71))
	_count = stars if stars >= 1 and stars <= 200 else 71
	_size_sel = clampi(int(params.get("size", 0)), 0, 2)
	_color = bool(params.get("color", false))


func _frame(_now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if size != _size:
		_resize(size)
	_clock += delta
	var n := 0
	while _clock >= 1.0 / FPS and n < 5:
		_clock -= 1.0 / FPS
		_advance()
		n += 1
	if n == 5:
		_clock = 0.0
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, true)
	for s in _stars:
		var p = _project(s)
		if p == null:
			continue
		var dot := Vector2(2, 2) if bool(s["big"]) else Vector2(1, 1)
		draw_rect(Rect2((p as Vector2).round(), dot), s["rgb"], true)


## A new star at the birth depth. Positions are screen pixels as seen at that
## depth, before the roll, so (x, y) * BIRTH / z is where it shows.
func _place(s: Dictionary) -> void:
	var hw := _w / 2.0
	var hh := _h / 2.0
	s["z"] = BIRTH
	if _velocity > 0:
		# Somewhere on the edge of the 15/16 box.
		var bw := hw * 15.0 / 16.0
		var bh := hh * 15.0 / 16.0
		var along := _rng.randf_range(0.0, 2.0 * (bw + bh))
		var side := -1.0 if _rng.randf_range(0.0, 1.0) < 0.5 else 1.0
		if along < 2.0 * bw:
			s["x"] = along - bw
			s["y"] = side * bh
		else:
			s["x"] = side * bw
			s["y"] = along - 2.0 * bw - bh
	else:
		s["x"] = _rng.randf_range(-hw, hw) * 3.0 / 8.0
		s["y"] = _rng.randf_range(-hh, hh) * 3.0 / 8.0
	# Undo the roll so it is born where it was picked on screen.
	var c := cos(-_roll)
	var sn := sin(-_roll)
	var x := float(s["x"]) * c - float(s["y"]) * sn
	var y := float(s["x"]) * sn + float(s["y"]) * c
	s["x"] = x
	s["y"] = y
	s["big"] = _size_sel == 1 or (_size_sel == 2 and _rng.randf_range(0.0, 1.0) < 0.5)
	s["rgb"] = COLOURS[int(_rng.randi_range(0, COLOURS.size() - 1))] if _color else COLOURS[0]


## Where a star shows, or null once it has gone (into the hole, or off screen).
func _project(s: Dictionary):
	var z := float(s["z"])
	if z <= 0.0:
		return null
	var c := cos(_roll)
	var sn := sin(_roll)
	var k := BIRTH / z
	var x := (float(s["x"]) * c - float(s["y"]) * sn) * k
	var y := (float(s["x"]) * sn + float(s["y"]) * c) * k
	var sx := _w / 1024.0
	var sy := _h / 768.0
	if _velocity > 0:
		# The black hole: stars vanish into a 50x42 box round the centre.
		if absf(x) < 25.0 * sx and y > -23.0 * sy and y < 19.0 * sy:
			return null
	elif absf(x) > _w / 2.0 or absf(y) > _h / 2.0:
		return null
	return Vector2(_w / 2.0 + x, _h / 2.0 + y)


func _resize(size: Vector2) -> void:
	_size = size
	_w = size.x
	_h = size.y
	_stars = []
	# Start in the steady state: each star already some way along.
	for i in _count:
		var s := {"x": 0.0, "y": 0.0, "z": BIRTH, "big": false, "rgb": COLOURS[0]}
		_place(s)
		var steps := int(_rng.randi_range(0, 399))
		for j in steps:
			var z := float(s["z"]) + float(_velocity)
			var t := {"x": s["x"], "y": s["y"], "z": z}
			if _project(t) == null:
				break
			s["z"] = z
		_stars.append(s)


## One frame of the original: every star moves one step and the field turns.
func _advance() -> void:
	_roll += TURN if _velocity > 0 else -TURN
	for s in _stars:
		s["z"] = float(s["z"]) + float(_velocity)
		if _project(s) == null:
			_place(s)
