extends "res://scripts/module_base.gd"
## Confetti Factory — paper pieces flutter down and pile onto a moving conveyor band.

const FALLING := 150
const MAX_LANDED := 240
const BAND_Y := 0.92
const BAND_H := 0.055
const BELT_SPEED := 0.16
const BG := Color(0.03, 0.03, 0.05)

var _rng := RandomNumberGenerator.new()
var _pieces: Array[Dictionary] = []
var _landed: Array[Dictionary] = []

func _ready() -> void:
	_rng.seed = 0xCF
	for i in FALLING:
		_pieces.append(_make_piece(_rng.randf()))
	for i in 40:
		_landed.append({"x": _rng.randf(), "ang": _rng.randf_range(-0.5, 0.5),
			"hue": _rng.randf(), "w": _rng.randf_range(0.006, 0.013),
			"age": _rng.randf_range(0.0, 6.0)})

func _make_piece(y: float) -> Dictionary:
	return {"p": Vector2(_rng.randf(), y), "vy": _rng.randf_range(0.10, 0.30),
		"amp": _rng.randf_range(0.004, 0.02), "sf": _rng.randf_range(1.5, 4.0),
		"sp": _rng.randf() * TAU, "ang": _rng.randf() * TAU,
		"av": _rng.randf_range(-3.0, 3.0), "hue": _rng.randf(),
		"w": _rng.randf_range(0.006, 0.013), "h": _rng.randf_range(0.010, 0.020)}

func _quad_poly(c: Vector2, w: float, h: float, ang: float, col: Color) -> void:
	var pts := PackedVector2Array([
		c + Vector2(-w, -h).rotated(ang),
		c + Vector2(w, -h).rotated(ang),
		c + Vector2(w, h).rotated(ang),
		c + Vector2(-w, h).rotated(ang)])
	draw_colored_polygon(pts, col)

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), BG, true)
	var sy := size.y
	draw_rect(Rect2(0.0, BAND_Y * sy, size.x, BAND_H * sy), Color(0.10, 0.10, 0.13), true)
	var tick_step: float = size.x / 40.0
	var shift: float = fmod(now * BELT_SPEED * size.x, tick_step)
	var ty := (BAND_Y + BAND_H * 0.5) * sy
	var ti := int(-shift / tick_step)
	while float(ti) * tick_step + shift < size.x:
		var tx: float = float(ti) * tick_step + shift
		draw_line(Vector2(tx, BAND_Y * sy + 2.0), Vector2(tx, ty), Color(0.22, 0.22, 0.28), 2.0)
		ti += 1
	for i in _pieces.size():
		var pc: Dictionary = _pieces[i]
		var p: Vector2 = pc["p"]
		p.y += float(pc["vy"]) * delta
		if p.y >= BAND_Y:
			if _landed.size() >= MAX_LANDED:
				_landed.pop_front()
			_landed.append({"x": p.x, "ang": float(pc["ang"]), "hue": float(pc["hue"]),
				"w": float(pc["w"]), "age": 0.0})
			_pieces[i] = _make_piece(-0.03 - _rng.randf() * 0.05)
		else:
			pc["p"] = p
		var wob: float = sin(now * float(pc["sf"]) + float(pc["sp"])) * float(pc["amp"])
		var ang: float = float(pc["ang"])
		var spin: float = 0.25 + 0.75 * absf(cos(ang))
		_quad_poly(Vector2((p.x + wob) * size.x, p.y * sy),
			float(pc["w"]) * sy * spin, float(pc["h"]) * sy, ang,
			Color.from_hsv(float(pc["hue"]), 0.85, 1.0))
	for j in range(_landed.size() - 1, -1, -1):
		var ld: Dictionary = _landed[j]
		var age: float = float(ld["age"]) + delta
		var lx: float = float(ld["x"]) + BELT_SPEED * delta
		if age > 16.0 or lx > 1.06:
			_landed.remove_at(j)
			continue
		ld["age"] = age
		ld["x"] = lx
		var la: float = 1.0 if age < 14.0 else clampf((16.0 - age) / 2.0, 0.0, 1.0)
		var lcol: Color = Color.from_hsv(float(ld["hue"]), 0.85, 1.0, la * 0.9)
		_quad_poly(Vector2(lx * size.x, (BAND_Y + 0.012) * sy),
			float(ld["w"]) * sy, float(ld["w"]) * sy * 0.35, float(ld["ang"]) * 0.15, lcol)
