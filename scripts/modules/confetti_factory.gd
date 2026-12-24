extends "res://scripts/module_base.gd"
## Confetti Factory — CONFETTI.AD, ported from the shipped artwork.
##
## The index says it outright: "There is no picture of the factory: the belts
## are put together from the pieces." So this port builds it the way the module
## did: the metal belt's left end, sections, hopper port and right end
## (2111-2114) laid across the bottom of the screen, its two pulleys turning
## (2121-2124 at one end, 2131-2134 at the other), a support post under the
## middle (2125) — and the same kit in wood (2211-2234) when Material is Wood.
## The duck who owns the place waddles past along the floor (210-216) under
## his sign (217).
##
## The confetti itself was drawn by the code, not the art: paper squares
## flutter down from the top of the screen onto the moving belt and ride off
## the end.
##
## The old port drew a grey rectangle for the belt and ignored every bitmap;
## this one blits them at their own size, scaled up only on big screens.

const ART := "confetti"
## Per material: the belt piece ids, the two pulley animations and the support.
const SETS: Dictionary = {
	"metal": {
		"end_l": "2111", "section": "2112", "port": "2113", "end_r": "2114",
		"pulley_l": ["2121", "2122", "2123", "2124"],
		"pulley_r": ["2131", "2132", "2133", "2134"],
		"support": "2125",
	},
	"wood": {
		"end_l": "2211", "section": "2212", "port": "2213", "end_r": "2214",
		"pulley_l": ["2221", "2222", "2223", "2224"],
		"pulley_r": ["2231", "2232", "2233", "2234"],
		"support": "2225",
	},
}
const DUCK := ["210", "211", "212", "213", "214", "215", "216"]
const DUCK_SIGN := "217"
const DUCK_FPS := 8.0
const PULLEY_FPS := 6.0
## Belt travel, screen widths per second (the belt carries the landed paper).
const BELT_SPEED := 0.06
## Falling paper: count, fall speed range (screen heights/s), drift.
const FALLING := 90
const MAX_LANDED := 200

@export var params: Dictionary = {"material": "metal"}

var _rng := RandomNumberGenerator.new()
var _art: AdArt
var _set: Dictionary = SETS["metal"]
var _size := Vector2.ZERO
var _s: float = 1.0
## Belt geometry, rebuilt on resize: baseline y and the placed belt pieces
## [{id, x}] left to right, plus the hopper port's x.
var _belt_y: float = 0.0
var _belt_row: Array = []
var _hopper_x: float = 0.0
## Paper still falling: {p(Vector2 norm), vy, amp, sf, sp, ang, av, hue, w, h}.
var _pieces: Array[Dictionary] = []
## Paper on the belt: {x(norm), ang, hue, w}.
var _landed: Array[Dictionary] = []
## Duck walk state: x (px), dir, and the frame clock.
var _duck_x: float = 0.0
var _duck_dir: float = -1.0
var _duck_t: float = 0.0

func _ready() -> void:
	_rng.seed = 0xCF
	_art = AdArt.for_module(ART)
	var m := str(params.get("material", "metal")).to_lower()
	_set = SETS["wood"] if m == "wood" else SETS["metal"]
	for i in FALLING:
		_pieces.append(_make_piece(_rng.randf()))
	for i in 30:
		_landed.append({"x": _rng.randf(), "ang": _rng.randf_range(-0.5, 0.5),
				"hue": _rng.randf(), "w": _rng.randf_range(0.004, 0.009)})

func _make_piece(y: float) -> Dictionary:
	return {"p": Vector2(_rng.randf(), y), "vy": _rng.randf_range(0.06, 0.16),
			"amp": _rng.randf_range(0.004, 0.02), "sf": _rng.randf_range(1.5, 4.0),
			"sp": _rng.randf() * TAU, "ang": _rng.randf() * TAU,
			"av": _rng.randf_range(-3.0, 3.0), "hue": _rng.randf(),
			"w": _rng.randf_range(0.004, 0.009), "h": _rng.randf_range(0.006, 0.012)}

## Rebuild the belt row from the set's pieces, edge to edge, with the hopper
## port somewhere in the middle third instead of one of the plain sections.
func _rebuild_belt(size: Vector2) -> void:
	_size = size
	_s = maxf(1.0, floori(minf(size.x, size.y) / 768.0))
	# The duck walks the floor (46 px tall at scale 1); the belt sits above him.
	_belt_y = size.y - 48.0 * _s
	_belt_row = []
	var end_tex: Texture2D = _art.bitmap_texture(str(_set["end_l"]))
	var end_w: float = float(end_tex.get_width()) * _s if end_tex != null else 10.0 * _s
	var sec_tex: Texture2D = _art.bitmap_texture(str(_set["section"]))
	var sec_w: float = float(sec_tex.get_width()) * _s if sec_tex != null else 10.0 * _s
	var port_tex: Texture2D = _art.bitmap_texture(str(_set["port"]))
	var port_w: float = float(port_tex.get_width()) * _s if port_tex != null else sec_w
	var port_x: float = roundf(_rand(size.x * 0.34, size.x * 0.66))
	_belt_row.append({"id": str(_set["end_l"]), "x": 0.0})
	var x: float = end_w
	while x + sec_w <= port_x:
		_belt_row.append({"id": str(_set["section"]), "x": x})
		x += sec_w
	_belt_row.append({"id": str(_set["port"]), "x": port_x})
	x = maxf(x, port_x + port_w)
	while x + sec_w <= size.x - end_w:
		_belt_row.append({"id": str(_set["section"]), "x": x})
		x += sec_w
	_belt_row.append({"id": str(_set["end_r"]), "x": maxf(x, size.x - end_w)})
	_hopper_x = port_x

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.y <= 0.0 or size.x <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, true)
	if _art == null:
		return
	if size != _size:
		_rebuild_belt(size)
	# --- the factory: belt, pulleys, support, sign
	for p in _belt_row:
		_art.draw_bitmap(self, str(p["id"]), Vector2(float(p["x"]), _belt_y),
				false, _s, false)
	var pf: int = int(now * PULLEY_FPS) % 4
	_art.draw_bitmap(self, str((_set["pulley_l"] as Array)[pf]),
			Vector2(8.0 * _s, _belt_y - 6.0 * _s), false, _s, true)
	_art.draw_bitmap(self, str((_set["pulley_r"] as Array)[pf]),
			Vector2(_size.x - 8.0 * _s, _belt_y - 6.0 * _s), false, _s, true)
	_art.draw_bitmap(self, str(_set["support"]),
			Vector2(roundf(_size.x / 2.0), _size.y), false, _s, false)
	_art.draw_bitmap(self, DUCK_SIGN, Vector2(24.0 * _s, _belt_y - 10.0 * _s),
			false, _s, false)
	# --- the duck waddling the length of the room
	var df: int = int(fmod(_duck_t * DUCK_FPS, float(DUCK.size())))
	_duck_t += delta
	_duck_x += _duck_dir * _size.x * 0.05 * delta
	if _duck_x > _size.x + 60.0 * _s:
		_duck_dir = -1.0
	elif _duck_x < -60.0 * _s:
		_duck_dir = 1.0
	_art.draw_bitmap(self, DUCK[df], Vector2(_duck_x, _size.y), _duck_dir > 0.0,
			_s, false)
	# --- the confetti: falling paper and paper riding the belt
	for i in range(_pieces.size() - 1, -1, -1):
		var pc: Dictionary = _pieces[i]
		var p2: Vector2 = pc["p"]
		p2.y += float(pc["vy"]) * delta
		if p2.y >= 1.0 - (48.0 * _s) / _size.y:
			if _landed.size() >= MAX_LANDED:
				_landed.pop_front()
			_landed.append({"x": p2.x, "ang": float(pc["ang"]),
					"hue": float(pc["hue"]), "w": float(pc["w"])})
			_pieces[i] = _make_piece(_rand(-0.05, 0.0))
		else:
			pc["p"] = p2
		var wob: float = sin(now * float(pc["sf"]) + float(pc["sp"])) * float(pc["amp"])
		var ang: float = float(pc["ang"])
		pc["ang"] = ang + float(pc["av"]) * delta
		var spin: float = 0.25 + 0.75 * absf(cos(ang))
		_quad(Vector2((p2.x + wob) * size.x, p2.y * size.y),
				float(pc["w"]) * size.y * spin, float(pc["h"]) * size.y, ang,
				Color.from_hsv(float(pc["hue"]), 0.85, 1.0))
	for j in range(_landed.size() - 1, -1, -1):
		var ld: Dictionary = _landed[j]
		var lx: float = float(ld["x"]) + BELT_SPEED * delta
		if lx > 1.02:
			_landed.remove_at(j)
			continue
		ld["x"] = lx
		_quad(Vector2(lx * size.x, _belt_y - 3.0 * _s),
				float(ld["w"]) * size.y, float(ld["w"]) * size.y * 0.35,
				float(ld["ang"]) * 0.15,
				Color.from_hsv(float(ld["hue"]), 0.85, 1.0, 0.9))

func _quad(c: Vector2, w: float, h: float, ang: float, col: Color) -> void:
	var pts := PackedVector2Array([
			c + Vector2(-w, -h).rotated(ang),
			c + Vector2(w, -h).rotated(ang),
			c + Vector2(w, h).rotated(ang),
			c + Vector2(-w, h).rotated(ang)])
	draw_colored_polygon(pts, col)

func _rand(a: float, b: float) -> float:
	return _rng.randf_range(a, b)
