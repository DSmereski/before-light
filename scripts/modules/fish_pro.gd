extends "res://scripts/module_base.gd"
## Fish.pro — thirty procedural fish schooling right-to-left in loose boid
## formation, tails wiggling at individual phases.

@export var fish_count := 30
var _fish: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 0xF12A
	for i in fish_count:
		var sp0: float = _rng.randf_range(0.05, 0.08)
		_fish.append({
			"x": _rng.randf(),
			"y": _rng.randf_range(0.12, 0.88),
			"vx": -sp0,
			"vy": _rng.randf_range(-0.015, 0.015),
			"spd": sp0,
			"ph": _rng.randf_range(0.0, TAU),
			"sz": _rng.randf_range(0.7, 1.3),
			"hue": _rng.randf_range(0.45, 0.62),
		})

func _frame(now: float, delta: float, size: Vector2) -> void:
	var bg := Gradient.new()
	bg.set_color(0, Color(0.02, 0.08, 0.16))
	bg.set_color(1, Color(0.03, 0.16, 0.24))
	var gt := GradientTexture2D.new(); gt.gradient = bg; gt.fill = 1
	draw_texture_rect(gt, Rect2(Vector2.ZERO, size), false)
	var n := _fish.size()
	for i in n:
		var f: Dictionary = _fish[i]
		var x: float = f["x"]
		var y: float = f["y"]
		var vx: float = f["vx"]
		var vy: float = f["vy"]
		var ts: float = f["spd"]
		var ph: float = f["ph"]
		var fsz: float = f["sz"]
		var hue: float = f["hue"]
		var sx := 0.0
		var sy := 0.0
		var ax := 0.0
		var ay := 0.0
		var cx := 0.0
		var cy := 0.0
		var cnt := 0
		for j in n:
			if i == j:
				continue
			var o: Dictionary = _fish[j]
			var dx: float = float(o["x"]) - x
			var dy: float = float(o["y"]) - y
			var d2: float = dx * dx + dy * dy
			if d2 < 0.0121 and d2 > 1e-9:
				sx -= dx / d2
				sy -= dy / d2
			if d2 < 0.0484:
				ax += float(o["vx"])
				ay += float(o["vy"])
				cx += float(o["x"])
				cy += float(o["y"])
				cnt += 1
		var des := Vector2(-ts, 0.0)
		var sep := Vector2(sx, sy)
		if sep.length_squared() > 1e-12:
			des += sep.normalized() * ts * 0.7
		if cnt > 0:
			var av := Vector2(ax / float(cnt), ay / float(cnt))
			if av.length_squared() > 1e-12:
				des += av.normalized() * ts * 0.5
			var off := Vector2(cx / float(cnt), cy / float(cnt)) - Vector2(x, y)
			if off.length_squared() > 1e-12:
				des += off.normalized() * ts * 0.25
		des.y += (0.5 - y) * ts * 0.6
		if des.length() > 1e-6:
			var blend: float = clampf(delta * 3.0, 0.0, 1.0)
			var nv: Vector2 = Vector2(vx, vy).lerp(des.normalized(), blend)
			if nv.length() > 1e-6:
				vx = nv.x / nv.length() * ts
				vy = nv.y / nv.length() * ts
			else:
				vx = -ts
				vy = 0.0
		x += vx * delta
		y += vy * delta
		if x < -0.06:
			x = 1.06
		elif x > 1.06:
			x = -0.06
		y = clampf(y, 0.04, 0.96)
		f["x"] = x
		f["y"] = y
		f["vx"] = vx
		f["vy"] = vy
		# draw
		var p := Vector2(x, y) * size
		var vpx := Vector2(vx * size.x, vy * size.y)
		var L: float = size.y * 0.035 * fsz
		var d: Vector2 = vpx.normalized() if vpx.length_squared() > 1e-9 else Vector2(-1.0, 0.0)
		var nrm := Vector2(-d.y, d.x)
		var wig := sin(now * 7.0 + ph)
		draw_colored_polygon(PackedVector2Array([
			p + d * L, p - d * L * 0.45 + nrm * L * 0.38, p - d * L * 0.45 - nrm * L * 0.38]),
			Color.from_hsv(hue, 0.65, 0.9, 1.0))
		var tf: Vector2 = p - d * L * 1.05 + nrm * wig * L * 0.35
		draw_colored_polygon(PackedVector2Array([
			p - d * L * 0.4, tf + nrm * L * 0.3, tf - nrm * L * 0.3]),
			Color.from_hsv(hue, 0.75, 0.7, 0.9))
		draw_circle(p + d * L * 0.55 + nrm * L * 0.1, L * 0.06, Color(0.05, 0.05, 0.08))
