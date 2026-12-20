extends "res://scripts/module_base.gd"
## Bugs — procedural six-legged beetles marching along the screen border,
## alternating tripod gaits and faint fading trails behind them.

@export var bug_count := 4
var _bugs: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 0x866
	for i in bug_count:
		_bugs.append({
			"t": _rng.randf(),
			"dir": 1.0 if i % 2 == 0 else -1.0,
			"spd": _rng.randf_range(0.010, 0.020),
			"hue": _rng.randf_range(0.30, 0.60),
			"trail": [],
			"acc": 0.0,
		})

func _edge_point(t: float) -> Vector2:
	var d: float = fmod(t, 1.0) * 4.0
	var e: int = int(d)
	var f: float = d - float(e)
	var m := 0.03
	var w: float = 1.0 - 2.0 * m
	match e:
		0: return Vector2(m + f * w, m)
		1: return Vector2(1.0 - m, m + f * w)
		2: return Vector2(1.0 - m - f * w, 1.0 - m)
		_: return Vector2(m, 1.0 - m - f * w)

func _edge_angle(t: float, dir: float) -> float:
	var d: float = fmod(t, 1.0) * 4.0
	var e: int = int(d)
	var base_a: float = 0.0
	match e:
		0: base_a = 0.0
		1: base_a = PI / 2.0
		2: base_a = PI
		_: base_a = -PI / 2.0
	if dir < 0.0:
		base_a += PI
	return fmod(base_a, TAU)

func _frame(now: float, delta: float, size: Vector2) -> void:
	var bg := Gradient.new()
	bg.set_color(0, Color(0.04, 0.05, 0.08))
	bg.set_color(1, Color(0.10, 0.09, 0.10))
	var gt := GradientTexture2D.new(); gt.gradient = bg; gt.fill = 1
	draw_texture_rect(gt, Rect2(Vector2.ZERO, size), false)
	for b in _bugs:
		var t: float = b["t"]
		var dir: float = b["dir"]
		var spd: float = b["spd"]
		var hue: float = b["hue"]
		t = fmod(t + dir * spd * delta, 1.0)
		if t < 0.0:
			t += 1.0
		b["t"] = t
		var pos := _edge_point(t)
		var ang := _edge_angle(t, dir)
		# trail: age existing points, drop dead ones, add fresh
		var acc: float = float(b["acc"]) + delta
		var nt: Array = []
		for e in b["trail"]:
			var ev: Vector3 = e
			if ev.z < 2.5:
				nt.append(Vector3(ev.x, ev.y, ev.z + delta))
		if acc > 0.06:
			acc = 0.0
			nt.append(Vector3(pos.x, pos.y, 0.0))
		while nt.size() > 45:
			nt.pop_front()
		b["trail"] = nt
		b["acc"] = acc
		for e in nt:
			var tv: Vector3 = e
			draw_circle(Vector2(tv.x, tv.y) * size, 1.6,
				Color(0.7, 0.8, 0.5, 0.25 * (1.0 - tv.z / 2.5)))
		# beetle body frame
		var s: float = size.y * 0.028
		var p: Vector2 = pos * size
		var X := Vector2(cos(ang), sin(ang))
		var Y := Vector2(-sin(ang), cos(ang))
		for li in 6:
			var lxf: float = float([-0.35, 0.0, 0.35][li % 3]) * s
			var sgn: float = 1.0 if li < 3 else -1.0
			var swing: float = sin(now * 7.0 + float(li) * 1.05) * 0.18 * s
			var hip: Vector2 = p + X * lxf + Y * (sgn * s * 0.28)
			var foot: Vector2 = p + X * (lxf + swing) + Y * (sgn * s * 0.85)
			var knee: Vector2 = (hip + foot) * 0.5 + Y * sgn * s * 0.18
			draw_line(hip, knee, Color(0.35, 0.25, 0.15), s * 0.07)
			draw_line(knee, foot, Color(0.35, 0.25, 0.15), s * 0.07)
		var ab := PackedVector2Array()
		for k2 in 10:
			var aa: float = float(k2) / 10.0 * TAU
			ab.append(p + X * (cos(aa) * s * 0.55 - s * 0.1) + Y * (sin(aa) * s * 0.34))
		draw_colored_polygon(ab, Color.from_hsv(hue, 0.6, 0.45))
		draw_circle(p + X * s * 0.55, s * 0.22, Color.from_hsv(hue, 0.5, 0.3))
		draw_line(p - X * s * 0.62, p + X * s * 0.35, Color(0.15, 0.12, 0.08), s * 0.05)
		for ai in [-1.0, 1.0]:
			var af: float = ai
			var awig: float = sin(now * 6.0 + af) * s * 0.06
			draw_line(p + X * s * 0.7 + Y * af * s * 0.1,
				p + X * (s * 1.05 + awig) + Y * af * s * 0.35,
				Color(0.35, 0.25, 0.15), s * 0.05)
