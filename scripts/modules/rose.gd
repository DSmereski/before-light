extends "res://scripts/module_base.gd"
## Rose — ROSE.AD (1993, Starhouse / After Dark 2), ported from the module.
##
## Its own description: "ROSE (tm) Original design and concept by Ben Haller.
## Rose was first conceived, in a rudimentary way, on an IBM PC in BASIC many
## years ago ... It's based on trigonometry, that most hated and most beautiful
## of mathematical subjects."
##
## Ported from after-dark-ref all/modules/rose.js, checked against the original
## (October 2026) with a WINEDEBUG=+relay trace of its SetPixel calls and a
## disassembly of its drawing code. Every frame it draws one closed figure of
## 240/step dots,
##   x = cx + C (B sin(A u) + sin(t + u)),  y = cy + C (B cos(A u) + cos(t + u)),
## u stepping by step * 1.5 degrees, t turning 1.5 degrees a frame. A is 0, 1,
## 4, 9 or 16, B one of -1.28..1.24 (the RCDATA 1 table), C = R sqrt(i) / 5.7
## for i in 0..31, R = 4/9 of the smaller half-screen. A, B and C glide
## linearly to new random targets over 250 frames. sin(A u) comes from a
## 128-step table (the angle is floored to it), sin(t + u) from a 1.5 degree
## one. Each dot is one pixel (Big Dots: 2x2); a ring buffer of the last N dots
## is kept and the oldest is blacked out as each new one is drawn. Colour: 50
## entries — red x8, magenta x8, blue x8, cyan x8, green x9, yellow x9 —
## indexed by floor(u * 50 / 2pi) + frame, mod 50.
##
## Inferred by the reference: the frame rate (30/s is a choice). The original
## drew persistently and erased the oldest dot by painting black over it; this
## keeps the ring buffer's dots and redraws them each frame, which is the same
## picture without needing a persistent canvas.

@export var params := {
	"speed": 5,          # 0 lethargic (step 1) ... 5 quick (step 20, the tag default)
	"trail_length": 2,   # 0 shortest ... 2 medium (the tag default) ... 4 longest
	"big_dots": false,
}

const SPEEDS := ["lethargic", "slow", "moving", "fast", "swift", "quick"]
const STEP := [1, 2, 4, 10, 15, 20]
const TRAILS := ["shortest", "short", "medium", "long", "longest"]
const FPS := 30.0
const DEG := PI / 120.0          # 1.5 degrees
const A_TAB := [0, 1, 4, 9, 16]
const COLORS := [
	Color8(255, 0, 0), Color8(255, 0, 255), Color8(0, 0, 255), Color8(0, 255, 255),
	Color8(0, 255, 0), Color8(255, 255, 0),
]

var _rng := RandomNumberGenerator.new()
var _step := 20
var _trail := 2
var _big := false
var _size := Vector2.ZERO
var _cx := 0
var _cy := 0
var _R := 0
var _n := 0
var _xs := PackedInt32Array()
var _ys := PackedInt32Array()
var _cols := PackedColorArray()
var _head := 0
var _frame_n := 0
var _t := 0
var _s := 0.0
var _a0 := 0.0
var _b0 := 0.0
var _c0 := 0.0
var _a1 := 0.0
var _b1 := 0.0
var _c1 := 0.0
var _owed := 0.0
var _b_tab := PackedFloat64Array()
var _colors50 := PackedColorArray()


func _ready() -> void:
	_rng.seed = 0x4EA006
	_step = STEP[clampi(int(params.get("speed", 5)), 0, 5)]
	_trail = clampi(int(params.get("trail_length", 2)), 0, 4)
	_big = bool(params.get("big_dots", false))
	_build_tables()


## RCDATA 1: two interleaved runs of -1.28 + 0.04 k.
func _build_tables() -> void:
	_b_tab = PackedFloat64Array()
	for i in 32:
		_b_tab.append(float(-128 + 16 * (i >> 1) + 4 * (i & 1)) / 100.0)
	for i in 32:
		_b_tab.append(float(-120 + 16 * (i >> 1) + 4 * (i & 1)) / 100.0)
	# 50 entries: red x8, magenta x8, blue x8, cyan x8, green x9, yellow x9.
	_colors50 = PackedColorArray()
	var runs := [[0, 8], [1, 8], [2, 8], [3, 8], [4, 9], [5, 9]]
	for r in runs:
		for k in int(r[1]):
			_colors50.append(COLORS[int(r[0])])


## Trail length in dots, as ROSE.AD works it out from both controls.
func _trail_length(step: int, trail: int) -> int:
	var t := 5 - trail
	if t <= 2:
		return [960, 720, 480][t]
	if step == 1:
		return 480 if t == 3 else 240
	if step == 2:
		return [360, 240, 120][t - 3]
	if step == 4 or step == 6:
		return [240, 120, 60 if step == 4 else 40][t - 3]
	return [288, 96, 24 if step == 10 else (16 if step == 15 else 12)][t - 3]


func _pick(tab: PackedFloat64Array) -> float:
	return tab[int(_rng.randi_range(0, tab.size() - 1))]


func _pick_a() -> float:
	return float(A_TAB[int(_rng.randi_range(0, A_TAB.size() - 1))])


func _rand_c() -> float:
	return float(_R) * sqrt(float(int(_rng.randi_range(0, 31)))) * 10.0 / 57.0


func _reset(size: Vector2) -> void:
	_size = size
	_cx = int(size.x / 2.0)
	_cy = int(size.y / 2.0)
	_R = int(minf(float(_cx), float(_cy)) * 4.0 / 9.0)
	_n = _trail_length(_step, _trail)
	_xs = PackedInt32Array()
	_ys = PackedInt32Array()
	_cols = PackedColorArray()
	for i in _n:
		_xs.append(-10)
		_ys.append(-10)
		_cols.append(Color.TRANSPARENT)
	_head = 0
	_frame_n = 0
	_t = 0
	_s = 0.0
	# Starts from A, B as random picks and C = 0, gliding out.
	_a0 = _pick_a()
	_b0 = _pick(_b_tab)
	_c0 = 0.0
	_a1 = _pick_a()
	_b1 = _pick(_b_tab)
	_c1 = _rand_c()
	_owed = 0.0


func _frame(_now: float, delta: float, size: Vector2) -> void:
	if size != _size and size.x > 0.0 and size.y > 0.0:
		_reset(size)
	_owed = minf(_owed + delta * FPS, 4.0)
	while _owed >= 1.0:
		_owed -= 1.0
		_frame_once()
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, true)
	var dot := 2 if _big else 1
	for i in _n:
		if _xs[i] >= 0:
			draw_rect(Rect2(Vector2(_xs[i], _ys[i]), Vector2(dot, dot)), _cols[i], true)


func _frame_once() -> void:
	var s := _s
	var a := _a0 + (_a1 - _a0) * s
	var b := _b0 + (_b1 - _b0) * s
	var c := _c0 + (_c1 - _c0) * s
	var k := 1
	while k * _step <= 240:
		var u := float(k * _step) * DEG
		var ti := (_t + k * _step) % 240
		var di := int(floor(u * a * 128.0 / TAU)) & 127
		var ang := float(di) * TAU / 128.0
		var x := _cx + int(floor(c * (b * sin(ang) + sin(float(ti) * DEG))))
		var y := _cy + int(floor(c * (b * cos(ang) + cos(float(ti) * DEG))))
		_xs[_head] = x
		_ys[_head] = y
		_cols[_head] = _colors50[(int(floor(u * 50.0 / TAU)) + _frame_n) % 50]
		_head = (_head + 1) % _n
		k += 1
	_s += 0.004
	if _s >= 0.999:
		_a0 = _a1
		_b0 = _b1
		_c0 = _c1
		_a1 = _pick_a()
		_b1 = _pick(_b_tab)
		_c1 = _rand_c()
		_s = 0.0
	_frame_n = (_frame_n + 1) % 50
	_t = (_t + 1) % 240
