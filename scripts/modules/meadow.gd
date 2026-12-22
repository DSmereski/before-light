extends "res://scripts/module_base.gd"
## Meadow — MEADOW.AD (1992, Berkeley Systems), ported from the module itself.
##
## Its own description: "MEADOW (tm) Just a calm little thing."
##
## Ported from after-dark-ref all/modules/meadow.js, which was checked against
## the real module running under Wine (October 2026). The meadow is the whole
## screen below a horizon built from four random points in the top half and
## redrawn every run; nothing moves. It picks random points and each one inside
## the meadow gets a blade of grass — a 9 px vertical line set one pixel at a
## time from a base colour fading to a fifth of it at the bottom (traced bases
## (30,114,32), (0,176,8), (41,157,29), (132,145,19), (152,175,0)). 80 blades
## a second; from the second season on, 3 flowers a second from the 196x37
## strip, smaller towards the horizon. The field is never cleared.
##
## The original drew onto a persistent offscreen canvas and blitted that. Here
## the blades live in per-colour, per-pixel PackedVector2Arrays drawn with
## draw_multiline: one call per colour per pixel of the blade instead of one
## rect per blade, so the field can hold 15000 blades for 45 draw calls. The
## per-colour cap (PER_COLOUR) is ours; the original's canvas just kept filling.

@export var params := {
	"season": 0,          # 0 Spring, 1 Summer, 2 Fall, 3 Winter
	"seasons_last": 1,    # 0 10 s, 1 30 s (the panel default) ... 9 forever
	"advance": true,      # seasons roll over on their own
}

const ART := "meadow"
const LENGTH := [10.0, 30.0, 60.0, 300.0, 600.0, 1800.0, 3600.0, 86400.0, 604800.0, INF]
const FLOWERS := [[4, 30], [37, 30], [66, 28], [97, 31], [132, 24], [158, 26]]
const GRASS := [
	[Color8(30, 114, 32), Color8(0, 176, 8), Color8(41, 157, 29), Color8(132, 145, 19), Color8(152, 175, 0)],
	[Color8(30, 114, 32), Color8(0, 176, 8), Color8(41, 157, 29), Color8(132, 145, 19), Color8(152, 175, 0)],
	[Color8(132, 145, 19), Color8(175, 150, 70), Color8(150, 110, 40), Color8(152, 175, 0)],
	[Color8(200, 200, 200), Color8(160, 160, 170), Color8(235, 235, 245)],
]
const BLADES := 80.0          # blades a second
const BLOOMS := 3.0           # flowers a second, once they are out
const BLADE := 9              # px, as traced
const PER_COLOUR := 3000      # our cap per colour (the original never cleared)
const MAX_BLOOMS := 1200

var _rng := RandomNumberGenerator.new()
var _size := Vector2.ZERO
var _season := 0
var _length := 30.0
var _t := 0.0
var _age := 0.0
var _blade_acc := 0.0
var _bloom_acc := 0.0
var _pts := PackedFloat64Array()
## Colour -> 9 PackedVector2Arrays, one per pixel of the blade, so each pixel
## can keep its own brightness (the fade) while still drawing as one call.
var _seg: Dictionary = {}
var _counts: Dictionary = {}
var _blooms: Array = []
var _has_art := false


func _ready() -> void:
	_rng.seed = 0x4EA000
	_season = clampi(int(params.get("season", 0)), 0, 3)
	_length = float(LENGTH[clampi(int(params.get("seasons_last", 1)), 0, 9)])


func _frame(_now: float, delta: float, size: Vector2) -> void:
	if size != _size:
		_reset(size)
	if bool(params.get("advance", true)):
		_t += delta
		_age += delta
		if _t >= _length:
			_t = 0.0
			_season = (_season + 1) % 4
	_blade_acc += BLADES * delta
	while _blade_acc >= 1.0:
		_blade_acc -= 1.0
		_blade()
	# Flowers from the second season on, while it is not winter.
	if (_season == 1 or _season == 2 or _age >= _length) and _season != 3:
		_bloom_acc += BLOOMS * delta
		while _bloom_acc >= 1.0:
			_bloom_acc -= 1.0
			_bloom()
	_draw_field()


func _reset(size: Vector2) -> void:
	_size = size
	_pts = PackedFloat64Array()
	for i in 4:
		_pts.append(_rng.randf_range(0.1, 0.5) * size.y)
	_seg.clear()
	_counts.clear()
	_blooms.clear()
	_blade_acc = 0.0
	_bloom_acc = 0.0
	_has_art = AdArt.for_module(ART).bitmap_texture("flowers") != null


## The horizon: four points across the top half, cosine-eased between them.
func _horizon(x: float) -> float:
	var n := _pts.size() - 1
	var f := x / _size.x * float(n)
	var k := mini(n - 1, int(floor(f)))
	var t := f - float(k)
	return _pts[k] + (_pts[k + 1] - _pts[k]) * (0.5 - cos(t * TAU) / 2.0)


func _blade() -> void:
	var x := float(int(_rng.randf_range(0.0, _size.x)))
	var y := float(int(_rng.randf_range(0.0, _size.y)))
	if y < _horizon(x):
		return
	var set: Array = GRASS[_season]
	var c: Color = set[int(_rng.randi_range(0, set.size() - 1))]
	if not _seg.has(c):
		var fresh: Array = []
		for i in BLADE:
			fresh.append(PackedVector2Array())
		_seg[c] = fresh
		_counts[c] = 0
	var arr: Array = _seg[c]
	for k in BLADE:
		var line: PackedVector2Array = arr[k]
		line.append(Vector2(x, y - 4.0 + float(k)))
		line.append(Vector2(x, y - 4.0 + float(k) + 1.0))
	_counts[c] = int(_counts[c]) + 1
	if int(_counts[c]) > PER_COLOUR:
		for k in BLADE:
			var line: PackedVector2Array = arr[k]
			line.remove_at(0)
			line.remove_at(0)
		_counts[c] = int(_counts[c]) - 1


func _bloom() -> void:
	if not _has_art or _blooms.size() >= MAX_BLOOMS:
		return
	var x := _rng.randf_range(0.0, _size.x)
	var y := _rng.randf_range(0.0, _size.y)
	var top := _horizon(x)
	if y < top:
		return
	var cell: Array = FLOWERS[int(_rng.randi_range(0, FLOWERS.size() - 1))]
	var k := 0.4 + 0.6 * (y - top) / maxf(1.0, _size.y - top)
	_blooms.append({
		"x": x - maxf(1.0, round(float(cell[1]) * k)) / 2.0,
		"y": y - maxf(1.0, round(37.0 * k)),
		"cell": cell,
		"w": maxf(1.0, round(float(cell[1]) * k)),
		"h": maxf(1.0, round(37.0 * k)),
	})


func _draw_field() -> void:
	draw_rect(Rect2(Vector2.ZERO, _size), Color.BLACK, true)
	var art := AdArt.for_module(ART)
	for b in _blooms:
		var cell: Array = b["cell"]
		art.draw_bitmap_region(self, "flowers",
			Rect2(float(cell[0]), 0.0, float(cell[1]), 37.0),
			Rect2(float(b["x"]), float(b["y"]), float(b["w"]), float(b["h"])))
	for c in _seg.keys():
		var col: Color = c
		var arr: Array = _seg[c]
		for k in BLADE:
			var f := 1.0 - 0.8 * float(k) / float(BLADE - 1)
			draw_multiline(arr[k], Color(col.r * f, col.g * f, col.b * f), 1.0)
