extends "res://scripts/module_base.gd"
## Hard Rain — slanted rain streaks, splash arcs at the ground line, lightning events.

const DROPS := 420
var _drops: Array[Dictionary] = []
var _splashes: Array[Dictionary] = []
var _flash := 0.0
var _bolt: PackedVector2Array = []
var _rng := RandomNumberGenerator.new()
@export var wind := 0.22

func _ready() -> void:
	_rng.seed = 0x07
	for i in DROPS:
		_drops.append(_mk(true))

func _mk(anywhere := false) -> Dictionary:
	var s := get_viewport_rect().size
	return {"p": Vector2(_rng.randf() * s.x, (_rng.randf() if anywhere else -0.05) * s.y),
		"len": _rng.randf_range(0.012, 0.03) * s.y, "spd": _rng.randf_range(0.9, 1.6)}

func _frame(now: float, delta: float, size: Vector2) -> void:
	var grad := Gradient.new(); grad.set_color(0, Color(0.03, 0.04, 0.07)); grad.set_color(1, Color(0.10, 0.12, 0.16))
	var gt := GradientTexture2D.new(); gt.gradient = grad; gt.fill = 1
	draw_texture_rect(gt, Rect2(Vector2.ZERO, size), false)
	if _flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, _flash * 0.5), true)
		_flash = maxf(0.0, _flash - delta * 2.4)
		if _bolt.size() > 1:
			draw_polyline(_bolt, Color(0.9, 0.95, 1.0, _flash), 2.0)
	if _rng.randf() < delta * 0.12 and _flash <= 0.05:
		_flash = 1.0
		_bolt = PackedVector2Array()
		var p := Vector2(_rng.randf() * size.x, 0.0)
		while p.y < size.y * 0.72:
			_bolt.append(p)
			p += Vector2(_rng.randf_range(-0.06, 0.06) * size.x, _rng.randf_range(0.04, 0.12) * size.y)
	for d in _drops:
		d["p"] += Vector2(wind, 1.0) * d["spd"] * size.y * delta
		if d["p"].y > size.y:
			_splashes.append({"p": Vector2(d["p"].x, size.y * _rng.randf_range(0.86, 0.99)), "t": 0.0})
			var nd := _mk()
			d["p"] = nd["p"]; d["len"] = nd["len"]; d["spd"] = nd["spd"]
		var tail: Vector2 = Vector2(wind, 1.0).normalized() * d["len"]
		draw_line(d["p"] - tail, d["p"], Color(0.75, 0.85, 1.0, 0.4), 1.0)
	var keep: Array[Dictionary] = []
	for s2 in _splashes:
		s2["t"] += delta
		if s2["t"] < 0.5:
			var r: float = 2.0 + s2["t"] * 26.0
			draw_arc(s2["p"], r, PI, TAU, 12, Color(0.8, 0.9, 1.0, 0.5 * (1.0 - s2["t"] * 2.0)), 1.0)
			keep.append(s2)
	_splashes = keep
