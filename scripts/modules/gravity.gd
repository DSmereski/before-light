extends "res://scripts/module_base.gd"
## Port of After Dark's Gravity (GRAVITY.AD), from the reference JS
## (after-dark-ref all/modules/gravity.js, checked against the module running
## under Wine at 8-bit 1024x768, colours grabbed through the saver window's
## own colormap).
##
## Newtonian gravity with bouncing balls - but not textbook: a set of balls is
## dropped in together from the top edge, each its own VGA colour (no two
## alike) with a steady sideways drift that bounces off the side walls without
## loss. The step grows by about 27% each step away from the top of the arc
## (plus a pixel) and shrinks the same way on the way up, so the tops of the
## arcs are flat and the drops steep; each bounce comes back to about 0.88 of
## the height. The balls are flat circles outlined in black and they are never
## erased: every step stamps the ball again, so each one leaves a dotted trail
## of parabola-ish arcs. When the bounces die away the screen is cleared (if
## Clear Screen is on) and a new set falls with new colours.
##
## Size is the diameter in pixels (10-30; the capture with no settings ran 7
## balls of 30 px). The step rate is inferred - 30 steps a second is a guess at
## a 1992 PC (under Wine it ran unthrottled). Trails are kept as stamp
## positions and redrawn each frame, so they stay crisp at any resolution.

const MIN_BALLS: int = 1
const MAX_BALLS: int = 7
## Diameters. The slider ran 10-30; the list names its ends and middle.
const SIZES: Dictionary = {"small": 10, "medium": 20, "large": 30}
## The VGA colours the balls came in (no black; silver never turned up).
const PALETTE: Array = [0x800000, 0x008000, 0x808000, 0x000080, 0x800080, 0x008080, 0x808080,
	0xff0000, 0x00ff00, 0xffff00, 0x0000ff, 0xff00ff, 0x00ffff, 0xffffff]
const STEPS_PER_SEC: float = 30.0
## Each step falls this much further than the last... plus NUDGE pixels.
const GROW: float = 1.27
const NUDGE: float = 1.0
## Height kept at each bounce.
const KEEP: float = 0.88
## Sideways pixels per step.
const MAX_DRIFT: float = 8.0
## A bounce lower than this ends the ball.
const DONE: float = 3.0

@export var params: Dictionary = {"balls": 7, "size": "large", "clear_screen": true}

var _rng := RandomNumberGenerator.new()
var _count: int = 7
var _size: float = 30.0
var _clear_screen: bool = true
## Each ball: {"x","y","apex","fall","rising","vx","colour": int hex, "done"}.
var _balls: Array = []
## Stamped positions (the trails): {"x","y","hex"} - never erased within a set.
var _stamps: Array = []
var _clock: float = 0.0
var _fresh: bool = true
var _started: bool = false
var _last_w: float = -1.0

func _ready() -> void:
	_rng.seed = 0x6E1175
	_count = clampi(int(params.get("balls", 7)), MIN_BALLS, MAX_BALLS)
	var s := str(params.get("size", "large")).to_lower()
	if SIZES.has(s):
		_size = float(SIZES[s])
	elif s.is_valid_int():
		_size = clampi(int(s), 10, 30)
	else:
		_size = float(SIZES["large"])
	_clear_screen = bool(params.get("clear_screen", true))

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	if size.x != _last_w:
		_last_w = size.x
		_started = false
		_reset(size.x)
	if _fresh:
		if _clear_screen or not _started:
			_stamps.clear()
		_started = true
		_fresh = false
		for b in _balls:
			_stamp(b)
	_clock += delta * STEPS_PER_SEC
	while _clock >= 1.0:
		_clock -= 1.0
		var live := false
		for b in _balls:
			if not bool(b["done"]):
				_move(b, size.x, size.y)
				_stamp(b)
				live = true
		if not live:
			_reset(size.x)
			break
	# The trails: flat circles outlined in black, stamped every step.
	var r: float = _size / 2.0
	for s in _stamps:
		var p := Vector2(float(s["x"]), float(s["y"]))
		draw_circle(p, r, Color.BLACK)
		draw_circle(p, maxf(1.0, r - 1.0), _hex_col(int(s["hex"])))

func _hex_col(h: int) -> Color:
	return Color(((h >> 16) & 255) / 255.0, ((h >> 8) & 255) / 255.0, (h & 255) / 255.0)

func _stamp(b: Dictionary) -> void:
	_stamps.append({"x": roundf(float(b["x"])), "y": roundf(float(b["y"])), "hex": int(b["colour"])})

func _reset(w: float) -> void:
	var n: int = clampi(_count, MIN_BALLS, MAX_BALLS)
	var colours: Array = PALETTE.duplicate()
	var r: float = _size / 2.0
	_balls = []
	for i in range(n):
		var ci: int = _rng.randi_range(0, colours.size() - 1)
		var c: int = colours[ci]
		colours.remove_at(ci)
		_balls.append({
			"x": _rng.randf_range(r, maxf(r + 1.0, w - r)),
			"y": 0.0,
			# Top of the current arc / how far below the apex the ball is.
			"apex": 0.0,
			"fall": 0.0,
			"rising": false,
			"vx": float(roundi(_rng.randf_range(-MAX_DRIFT, MAX_DRIFT))),
			"colour": c,
			"done": false,
		})
	_fresh = true

## One step of one ball; h is the screen height, w its width.
func _move(b: Dictionary, w: float, h: float) -> void:
	if bool(b["done"]):
		return
	var r: float = _size / 2.0
	var floor_y: float = h - r
	b["x"] = float(b["x"]) + float(b["vx"])
	if float(b["x"]) < r:
		b["x"] = 2.0 * r - float(b["x"])
		b["vx"] = -float(b["vx"])
	elif float(b["x"]) > w - r:
		b["x"] = 2.0 * (w - r) - float(b["x"])
		b["vx"] = -float(b["vx"])
	if bool(b["rising"]):
		b["fall"] = (float(b["fall"]) - NUDGE) / GROW
		if float(b["fall"]) <= NUDGE:
			b["fall"] = 0.0
			b["rising"] = false
	else:
		b["fall"] = float(b["fall"]) * GROW + NUDGE
	b["y"] = float(b["apex"]) + float(b["fall"])
	if not bool(b["rising"]) and float(b["y"]) >= floor_y:
		var height: float = (floor_y - float(b["apex"])) * KEEP
		if height < DONE:
			b["y"] = floor_y
			b["done"] = true
			return
		b["apex"] = floor_y - height
		b["fall"] = height
		b["y"] = floor_y
		b["rising"] = true
