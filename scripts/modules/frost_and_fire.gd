extends "res://scripts/module_base.gd"
## Frost and Fire -- left half: ice crystals creep outward from the wall until
## the pane is full, then a new seed grows; right half: procedural flame bands
## flicker with layered sines plus rising embers.

const GROW_TIME := 14.0
const HOLD_TIME := 3.0
const CYCLE := GROW_TIME + HOLD_TIME
const MAX_SEGS := 1400
const FIRE_COLS := 26

var _rng := RandomNumberGenerator.new()
var _segs: Array[Dictionary] = []
var _gen_n: int = 0
var _cycle_start: float = 0.0
var _spark: PackedVector2Array = PackedVector2Array()

func _ready() -> void:
	_gen_n = 0
	_regrow()
	for i in 24:
		_spark.append(Vector2(_rng.randf(), _rng.randf()))
	_cycle_start = 0.0

func _regrow() -> void:
	_rng.seed = 0xF200 + _gen_n
	_segs.clear()
	for i in 6:
		var anchor := Vector2(_rng.randf_range(0.03, 0.45), _rng.randf_range(0.06, 0.94))
		var base_ang: float = _rng.randf_range(-1.2, 1.2)
		_branch(anchor, base_ang, _rng.randf_range(0.06, 0.12), 4)

func _branch(p: Vector2, ang: float, ln: float, depth: int) -> void:
	if depth <= 0 or _segs.size() >= MAX_SEGS:
		return
	var q: Vector2 = p + Vector2(cos(ang), sin(ang)) * ln
	_segs.append({
		"a": p,
		"b": q,
		"w": float(depth),
		"c": Color(0.75, 0.9, 1.0, 0.35 + 0.5 * float(depth) / 4.0),
	})
	_branch(q, ang + _rng.randf_range(0.35, 0.7), ln * 0.62, depth - 1)
	_branch(q, ang - _rng.randf_range(0.35, 0.7), ln * 0.62, depth - 1)
	if _rng.randf() < 0.35:
		_branch(q, ang, ln * 0.5, depth - 1)

func _frame(now: float, _delta: float, size: Vector2) -> void:
	var s := Vector2(maxf(size.x, 1.0), maxf(size.y, 1.0))
	# backgrounds for both halves
	draw_rect(Rect2(Vector2(0, 0), Vector2(s.x * 0.5, s.y)), Color(0.03, 0.06, 0.12))
	draw_rect(Rect2(Vector2(s.x * 0.5, 0), Vector2(s.x * 0.5, s.y)), Color(0.10, 0.04, 0.03))
	# frost cycle bookkeeping
	if now - _cycle_start > CYCLE:
		_gen_n += 1
		_regrow()
		_cycle_start = now
	var n: int = _segs.size()
	if n > 0:
		var shown: int = mini(n, int((now - _cycle_start) / maxf(GROW_TIME, 0.1) * float(n)) + 1)
		for i in shown:
			var sg: Dictionary = _segs[i]
			var a: Vector2 = sg["a"]
			var b: Vector2 = sg["b"]
			var c: Color = sg["c"]
			var w: float = sg["w"]
			draw_line(a * s, b * s, c, maxf(w * s.y / 1080.0, 1.0))
		# sparkles on fresh tips
		for i in 10:
			var idx: int = (i * 37 + int(now * 2.0)) % maxi(n, 1)
			var sp: Dictionary = _segs[idx]
			var sb: Vector2 = sp["b"]
			var tw: float = 0.5 + 0.5 * sin(now * 5.0 + float(i))
			draw_circle(sb * s, 1.5 + 2.0 * tw, Color(1, 1, 1, tw))
	# flame columns on the right half
	var yb: float = 0.92
	for k in FIRE_COLS:
		var kf: float = float(k) / float(maxi(FIRE_COLS - 1, 1))
		var xn: float = 0.545 + 0.44 * kf
		var hgt: float = 0.10 + 0.07 * sin(kf * 22.0 + now * 3.1) \
			+ 0.04 * sin(kf * 38.0 - now * 5.3) + 0.025 * sin(kf * 60.0 + now * 7.7)
		hgt = clampf(hgt, 0.03, 0.34)
		for b in 4:
			var t: float = float(b) / 4.0
			var bh: float = hgt / 4.0
			var col: Color = Color(0.95, 0.25, 0.05).lerp(Color(0.98, 0.85, 0.25), t)
			var wdt: float = s.x * 0.010 * (1.0 - t * 0.7)
			var rect := Rect2(Vector2(xn * s.x - wdt * 0.5, (yb - (float(b) + 1.0) * bh) * s.y), Vector2(wdt, bh * s.y + 1.0))
			draw_rect(rect, col, true)
	# ember glow + sparks
	draw_circle(Vector2(0.765 * s.x, 0.93 * s.y), s.y * 0.16, Color(1, 0.45, 0.1, 0.10 + 0.03 * sin(now * 9.0)))
	for i in _spark.size():
		var sd: Vector2 = _spark[i]
		var rise: float = fmod(now * (0.25 + 0.2 * sd.y) + sd.x, 0.45)
		var yy: float = yb - rise
		var xw: float = 0.55 + 0.43 * sd.x + 0.01 * sin(now * 3.0 + sd.y * 9.0)
		var al: float = clampf(1.0 - rise / 0.45, 0.0, 1.0)
		draw_circle(Vector2(xw * s.x, yy * s.y), 1.6, Color(1, 0.6, 0.15, al))
	# ground lines + divider
	draw_line(Vector2(0, yb * s.y), Vector2(s.x * 0.5, yb * s.y), Color(0.4, 0.5, 0.7, 0.6), 2.0)
	draw_line(Vector2(s.x * 0.5, yb * s.y), Vector2(s.x, yb * s.y), Color(0.7, 0.35, 0.2, 0.6), 2.0)
	draw_rect(Rect2(Vector2(s.x * 0.5 - 1.0, 0), Vector2(2.0, s.y)), Color(0.5, 0.55, 0.65, 0.5))
