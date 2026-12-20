extends "res://scripts/module_base.gd"
## Flocks — generic murmuration: sixty triangle birds wheeling around a
## slowly wandering attractor with separation, alignment and a swirl bias.

@export var bird_count := 60
var _birds: Array[Dictionary] = []
var _stars: Array[Vector2] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 0xFC1C
	for i in bird_count:
		var sp0: float = _rng.randf_range(0.10, 0.16)
		var a0: float = _rng.randf_range(0.0, TAU)
		_birds.append({
			"x": _rng.randf_range(0.2, 0.8),
			"y": _rng.randf_range(0.2, 0.8),
			"vx": cos(a0) * sp0,
			"vy": sin(a0) * sp0,
			"spd": sp0,
			"ph": _rng.randf_range(0.0, TAU),
			"sz": _rng.randf_range(0.7, 1.3),
		})
	for i in 40:
		_stars.append(Vector2(_rng.randf(), _rng.randf()))

func _frame(now: float, delta: float, size: Vector2) -> void:
	var bg := Gradient.new()
	bg.set_color(0, Color(0.03, 0.05, 0.12))
	bg.set_color(1, Color(0.18, 0.10, 0.16))
	var gt := GradientTexture2D.new(); gt.gradient = bg; gt.fill = 1
	draw_texture_rect(gt, Rect2(Vector2.ZERO, size), false)
	for st in _stars:
		var sv: Vector2 = st
		draw_circle(sv * size, 1.2, Color(1, 1, 1, 0.4))
	# wandering attractor — the whole cloud wheels around it
	var C := Vector2(0.5 + 0.30 * sin(now * 0.11) + 0.07 * sin(now * 0.37),
		0.5 + 0.24 * sin(now * 0.13 + 1.7) + 0.06 * sin(now * 0.29))
	var n := _birds.size()
	for i in n:
		var f: Dictionary = _birds[i]
		var x: float = f["x"]
		var y: float = f["y"]
		var vx: float = f["vx"]
		var vy: float = f["vy"]
		var ts: float = f["spd"]
		var ph: float = f["ph"]
		var sz: float = f["sz"]
		var sx := 0.0
		var sy := 0.0
		var ax := 0.0
		var ay := 0.0
		var cnt := 0
		for j in n:
			if i == j:
				continue
			var o: Dictionary = _birds[j]
			var dx: float = float(o["x"]) - x
			var dy: float = float(o["y"]) - y
			var d2: float = dx * dx + dy * dy
			if d2 < 0.0009 and d2 > 1e-9:
				sx -= dx / d2
				sy -= dy / d2
			if d2 < 0.01:
				ax += float(o["vx"])
				ay += float(o["vy"])
				cnt += 1
		var off: Vector2 = C - Vector2(x, y)
		var des := Vector2(0.0, 0.0)
		if off.length() > 1e-6:
			des += off.normalized()
			des += Vector2(-off.y, off.x).normalized() * 0.35
		var sep := Vector2(sx, sy)
		if sep.length_squared() > 1e-12:
			des += sep.normalized() * 0.8
		if cnt > 0:
			var av := Vector2(ax / float(cnt), ay / float(cnt))
			if av.length_squared() > 1e-12:
				des += av.normalized() * 0.5
		if des.length() > 1e-6:
			var blend: float = clampf(delta * 2.5, 0.0, 1.0)
			var nv: Vector2 = Vector2(vx, vy).lerp(des.normalized(), blend)
			if nv.length() > 1e-6:
				vx = nv.x / nv.length() * ts
				vy = nv.y / nv.length() * ts
		x += vx * delta
		y += vy * delta
		f["x"] = x
		f["y"] = y
		f["vx"] = vx
		f["vy"] = vy
		# draw flapping triangle
		var p := Vector2(x, y) * size
		var vpx := Vector2(vx * size.x, vy * size.y)
		var d: Vector2 = vpx.normalized() if vpx.length_squared() > 1e-9 else Vector2(1.0, 0.0)
		var nrm := Vector2(-d.y, d.x)
		var wf: float = 0.3 + 0.7 * absf(sin(now * 9.0 + ph))
		var l: float = size.y * 0.011 * sz
		draw_colored_polygon(PackedVector2Array([
			p + d * l,
			p - d * l * 0.7 + nrm * l * (0.3 + 0.9 * wf),
			p - d * l * 0.7 - nrm * l * (0.3 + 0.9 * wf)]),
			Color(0.10, 0.11, 0.16, 0.95))
